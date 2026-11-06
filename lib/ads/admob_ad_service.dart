import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ads_config.dart';
import '../core/immersive.dart';
import '../core/sizes.dart';
import 'ad_director.dart';
import 'ad_flow.dart';
import 'ad_policy.dart';
import 'ad_scheduler.dart';
import 'ad_service.dart';

/// AdMob implementation of [AdService]. Every SDK call is wrapped: nothing here ever throws, and
/// every failure (no consent, no fill, timeout, SDK error) simply means "no ad".
///
/// Flow: UMP consent -> MobileAds.initialize() -> preload rewarded, interstitial and rewarded interstitial.
/// - Rewarded (incl. the free-coins placement): preloaded, shown only on a user tap, never held back
///   by the forced-ad pacing; reward only via onUserEarnedReward. A watched one resets the forced-ad counter.
/// - Forced ads (interstitial, rewarded interstitial): preloaded, so they show instantly; WHEN is decided by
///   [AdScheduler] (every 5 min of active play, alternating, only at a natural moment, see ad_scheduler.dart);
///   the rewarded interstitial starts only after the UI pre-screen returned true. No ad loaded = postponed 60 s.
///
/// Showing goes through [AdCoordinator] (lib/ads/ad_flow.dart): an explicit state machine per ad that always
/// ends (dismiss / failure callback, 8 s after the app resumed from the ad, or a 3 min hard cap), pays a reward
/// that was earned even if the dismiss callback is lost, and logs every transition with debugPrint.
class AdMobAdService extends AdService {
  /// [counters]: the half-price counters the UI loaded from its save (omit for in-memory ones).
  AdMobAdService({AdPolicy? policy, AdCounters? counters}) : _policy = policy ?? AdPolicy(counters: counters) {
    // Built eagerly: the director listens to every ended ad (a rewarded ad the player chose resets the counter).
    _coord = AdCoordinator(log: _log, onChanged: _notify);
    _scheduler = AdScheduler(inGrace: () => _policy.inGrace, log: _log, counters: _policy.limits.counters);
    _director = AdDirector(
      scheduler: _scheduler,
      coordinator: _coord,
      hooks: () => forcedHooks,
      disasterActive: () => _disaster,
      log: _log,
      host: ForcedAdHost(hasAd: _hasForcedAd, present: _presentForced),
    );
  }

  final AdPolicy _policy;

  static void _log(String m) => debugPrint('[ads] $m');

  late final AdCoordinator _coord;
  late final AdScheduler _scheduler;
  late final AdDirector _director;

  late final _AdSlot<RewardedAd> _rewarded = _rewardedSlot(AdsConfig.rewardedId, AdKind.rewarded);

  /// Free-coins placement: its own preloaded ad only when [AdsConfig.freeCoinsId] is a different
  /// unit; with the shared test unit it simply uses the one rewarded ad.
  late final _AdSlot<RewardedAd> _freeCoins =
      AdsConfig.freeCoinsId == AdsConfig.rewardedId ? _rewarded : _rewardedSlot(AdsConfig.freeCoinsId, null);

  _AdSlot<RewardedAd> _rewardedSlot(String unitId, AdKind? flowKind) => _AdSlot<RewardedAd>(
        request: (onLoaded, onFailed) => RewardedAd.load(
          adUnitId: unitId,
          request: const AdRequest(),
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: onLoaded,
            onAdFailedToLoad: (_) => onFailed(),
          ),
        ),
        canLoad: () => _adsReady,
        onChanged: _notify,
        onLoading: flowKind == null ? null : _coord.flow(flowKind).markLoading,
      );

  _AdSlot<RewardedAd> _slotFor(RewardedKind kind) => kind.usesFreeCoinsUnit ? _freeCoins : _rewarded;

  late final _AdSlot<InterstitialAd> _interstitial = _AdSlot<InterstitialAd>(
    request: (onLoaded, onFailed) => InterstitialAd.load(
      adUnitId: AdsConfig.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: onLoaded,
        onAdFailedToLoad: (_) => onFailed(),
      ),
    ),
    canLoad: () => _adsReady,
    onChanged: _notify,
    onLoading: _coord.flow(AdKind.interstitial).markLoading,
  );

  late final _AdSlot<RewardedInterstitialAd> _rewardedInterstitial = _AdSlot<RewardedInterstitialAd>(
    request: (onLoaded, onFailed) => RewardedInterstitialAd.load(
      adUnitId: AdsConfig.rewardedInterstitialId,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: onLoaded,
        onAdFailedToLoad: (_) => onFailed(),
      ),
    ),
    canLoad: () => _adsReady,
    onChanged: _notify,
    onLoading: _coord.flow(AdKind.rewardedInterstitial).markLoading,
  );

  Future<void>? _initFuture;
  bool _initFinished = false;
  bool _canRequestAds = false;
  bool _sdkReady = false;
  bool _privacyRequired = false;
  bool _disposed = false;
  bool _disaster = false;
  Timer? _graceTimer;
  final Map<RewardedKind, Timer> _limitTimers = <RewardedKind, Timer>{};

  bool get _adsReady => !_disposed && _canRequestAds && _sdkReady;

  /// Ads can work or are about to (init still running): a missing ad then means "loading", not "off".
  bool get _adsUsable => !_disposed && (!_initFinished || (_canRequestAds && _sdkReady));

  // ---------------------------------------------------------------- init / consent

  @override
  Future<void> init() => _initFuture ??= _doInit();

  Future<void> _doInit() async {
    try {
      await _gatherConsent();
      await _refreshConsentState();
      if (_canRequestAds) await _startSdk();
    } catch (_) {
      // Ads simply stay unavailable.
    }
    _initFinished = true;
    _notify();
  }

  Future<void> _gatherConsent() async {
    try {
      final updated = Completer<void>();
      if (AdsConfig.umpDebugEea) {
        // Test builds only: forget the stored answer so the form shows again at every start.
        await ConsentInformation.instance.reset();
      }
      ConsentInformation.instance.requestConsentInfoUpdate(
        AdsConfig.umpDebugEea
            ? ConsentRequestParameters(
                consentDebugSettings: ConsentDebugSettings(
                  debugGeography: DebugGeography.debugGeographyEea,
                  testIdentifiers: AdsConfig.umpTestDevice.isEmpty ? null : <String>[AdsConfig.umpTestDevice],
                ),
              )
            : ConsentRequestParameters(),
        () {
          if (!updated.isCompleted) updated.complete();
        },
        (FormError error) {
          if (!updated.isCompleted) updated.complete();
        },
      );
      await updated.future.timeout(
        const Duration(seconds: AdsConfig.sdkInitTimeoutSec),
        onTimeout: () {},
      );
    } catch (_) {
      // Fall through: canRequestAds() below still reflects any cached consent.
    }
    try {
      // The player may take as long as they like to read the form, so no timeout here.
      await ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {});
    } catch (_) {}
  }

  Future<void> _refreshConsentState() async {
    try {
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      _canRequestAds = false;
    }
    try {
      final status = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      _privacyRequired = status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      _privacyRequired = false;
    }
    if (!_canRequestAds) {
      // Consent withdrawn (or never given): drop anything already loaded.
      _rewarded.clear();
      _freeCoins.clear();
      _interstitial.clear();
      _rewardedInterstitial.clear();
    }
    _notify();
  }

  Future<void> _startSdk() async {
    if (!_sdkReady) {
      try {
        await MobileAds.instance.initialize().timeout(
          const Duration(seconds: AdsConfig.sdkInitTimeoutSec),
        );
      } on TimeoutException {
        // Requests issued now are queued by the SDK; carry on.
      } catch (_) {
        return; // SDK unusable: no ads.
      }
      if (AdsConfig.testDeviceIds.isNotEmpty) {
        try {
          await MobileAds.instance.updateRequestConfiguration(
            RequestConfiguration(testDeviceIds: List<String>.of(AdsConfig.testDeviceIds)),
          );
        } catch (_) {}
      }
      _sdkReady = true;
    }
    _rewarded.load();
    _freeCoins.load();
    _interstitial.load();
    _rewardedInterstitial.load();
    _notify();
  }

  // ---------------------------------------------------------------- banner (G14)

  /// One banner per slot width, owned by the SERVICE: the request and its answer survive a rebuilt or replaced screen (the slot
  /// widgets only draw a loaded ad). The first-session grace never applies to the banner; it is asked for as soon as a slot with
  /// a real size is built and the SDK is ready.
  final Map<int, _BannerHolder> _banners = <int, _BannerHolder>{};
  BannerStatus _bannerStatus = const BannerStatus(
    BannerState.notRequested,
    'no banner slot built yet',
  ); // l10n-ok: diagnostic, test builds only

  @override
  BannerStatus get bannerStatus => _bannerStatus;

  void _setBannerStatus(BannerState state, [String? reason]) {
    // a loaded banner stays "loaded" while another width is still asked for
    if (_bannerStatus.state == BannerState.loaded &&
        state != BannerState.loaded) {
      return;
    }
    if (_bannerStatus.state == state && _bannerStatus.reason == reason) return;
    _bannerStatus = BannerStatus(state, reason);
    AdMobAdService._log(
      'banner status: ${state.name}${reason == null ? '' : ' ($reason)'}',
    );
    _notify();
  }

  /// Test seams (no SDK in unit tests): how a banner is created, how a loaded one is drawn, and the init state.
  @visibleForTesting
  BannerAd Function(AdSize size, BannerAdListener listener)? bannerFactory;
  @visibleForTesting
  Widget Function(BannerAd ad)? bannerViewBuilder;
  @visibleForTesting
  void debugSetSdk({bool? initFinished, bool? canRequestAds, bool? sdkReady}) {
    _initFinished = initFinished ?? _initFinished;
    _canRequestAds = canRequestAds ?? _canRequestAds;
    _sdkReady = sdkReady ?? _sdkReady;
    _notify();
  }

  /// A slot could not ask (no size yet).
  void _bannerNotRequested(String why) =>
      _setBannerStatus(BannerState.notRequested, why);

  /// Asks for the banner of [width] if nobody has yet. Safe to call at any time and as often as wanted.
  void _ensureBanner(int width) {
    if (_disposed) return;
    final h = _banners.putIfAbsent(width, () => _BannerHolder(width));
    if (h.ad != null || h.retry != null) {
      return; // loaded, in flight, or waiting to try again
    }
    if (!(_canRequestAds && _sdkReady)) {
      var why = 'SDK starting (consent / init)'; // l10n-ok: diagnostic, test builds only
      if (_initFinished) {
        why = _canRequestAds ? 'SDK not initialised' : 'no consent'; // l10n-ok: diagnostic, test builds only
      }
      _bannerNotRequested(why);
      return;
    }
    // A fixed size with a real height: an inline adaptive banner reports height 0 until it has loaded, which drew it into a 0-high
    // box on a phone (G14). 468x60 when the slot is that wide, else the standard 320x50; both fit the slot's 60 dp.
    final size = width >= AdSize.fullBanner.width ? AdSize.fullBanner : AdSize.banner;
    h.size = size;
    final listener = BannerAdListener(
      onAdLoaded: (_) {
        if (_disposed) return;
        _log('banner loaded (${size.width}x${size.height})');
        h.loaded = true;
        _setBannerStatus(BannerState.loaded);
        _notify();
      },
      onAdFailedToLoad: (failed, error) {
        _log(
          'banner failed to load: code ${error.code} ${error.message}; trying again in ${AdsConfig.loadFailurePostponeSec} s',
        );
        failed.dispose();
        if (h.ad == failed) h.ad = null;
        h.loaded = false;
        _bannerRetryLater(h);
        _bannerFailed(
          'code ${error.code}: ${error.message}',
        ); // l10n-ok: diagnostic
      },
      onAdImpression: (_) => _log('banner impression'),
    );
    final ad = bannerFactory != null
        ? bannerFactory!(size, listener)
        : BannerAd(
            adUnitId: AdsConfig.bannerId,
            size: size,
            request: const AdRequest(),
            listener: listener,
          );
    h.ad = ad;
    _log(
      'banner requesting (unit ${AdsConfig.bannerId}, ${size.width}x${size.height})',
    );
    if (!_banners.values.any((b) => b.loaded)) {
      _bannerStatus = const BannerStatus(BannerState.loading);
      _notify();
    }
    ad.load().catchError((Object e) {
      _log('banner load threw: $e');
      ad.dispose();
      if (h.ad == ad) h.ad = null;
      h.loaded = false;
      _bannerRetryLater(h);
      _bannerFailed('$e'); // l10n-ok: diagnostic
    });
  }

  void _bannerFailed(String why) {
    if (!_banners.values.any((b) => b.loaded)) {
      _bannerStatus = BannerStatus(BannerState.failed, why);
    }
    _notify();
  }

  void _bannerRetryLater(_BannerHolder h) {
    h.retry?.cancel();
    h.retry = Timer(
      const Duration(seconds: AdsConfig.loadFailurePostponeSec),
      () {
        h.retry = null;
        _notify(); // the slots on screen ask again
      },
    );
  }

  @override
  Widget buildBanner(
    BuildContext context, {
    bool visible = true,
    double? width,
    double? height,
  }) => _AdMobBanner(
    service: this,
    visible: visible,
    width: width,
    height: height,
  );

  // ---------------------------------------------------------------- session / availability

  @override
  void onSessionStart({required int firstLaunchMs, required bool firstSession}) {
    // The grace window is measured from the session start (never earlier than the install time),
    // so firstLaunchMs is not needed by the policy.
    _policy.startSession(firstSession: firstSession);
    _graceTimer?.cancel();
    final remaining = _policy.graceRemaining();
    if (remaining > Duration.zero) {
      // Tell the UI when rewarded buttons become allowed.
      _graceTimer = Timer(remaining + const Duration(milliseconds: 250), _notify);
    }
    _notify();
  }

  @override
  bool get rewardedAvailable => rewardedStatusFor(RewardedKind.incomeBoost) == RewardedStatus.ready;

  @override
  RewardedStatus rewardedStatusFor(RewardedKind kind) => _policy.rewardedStatus(
        adsUsable: _adsUsable,
        adLoaded: _adsReady && _slotFor(kind).ready,
        busy: _coord.busy, // a pre-screen, an on-demand load or an ad on screen
        kind: kind,
        disasterActive: _disaster,
      );

  @override
  AdCounters get counters => _policy.limits.counters;

  @override
  int get halfPriceLeftToday => _policy.limits.halfPriceLeftToday;

  @override
  Duration rewardedCooldownLeft(RewardedKind kind) => _policy.limits.cooldownLeft(kind);

  @override
  bool get disasterActive => _disaster;

  @override
  void setDisasterActive(bool active) {
    if (_disposed || _disaster == active) return;
    _disaster = active;
    _log('disaster ${active ? 'started: forced ads and lowMoney paused' : 'over'}'); // l10n-ok: debug log, never shown to the player
    _notify();
  }

  /// Tells the UI when the lowMoney gap / half-price cooldown of [kind] is over (the status flips to ready).
  void _armLimitTimer(RewardedKind kind) {
    final left = _policy.limits.cooldownLeft(kind);
    if (left <= Duration.zero || _disposed) return;
    _limitTimers[kind]?.cancel();
    _limitTimers[kind] = Timer(left + const Duration(milliseconds: 250), _notify);
  }

  @override
  bool get fullScreenAdActive => _coord.fullScreenActive;

  @override
  void onAppPaused() => _coord.appPaused();

  @override
  void onAppResumed() => _coord.appResumed();

  @override
  bool absenceWasAd(DateTime since) => _coord.absenceWasAd(since);

  // ---------------------------------------------------------------- formats

  @override
  Future<bool> showRewarded(RewardedKind kind) async {
    if (rewardedStatusFor(kind) != RewardedStatus.ready) return false; // includes "another ad in progress"
    final slot = _slotFor(kind);
    final ad = slot.take();
    if (ad == null) return false;
    try {
      final out = await _coord.present(
        AdKind.rewarded,
        tag: kind.name,
        show: (run) {
          ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
            onAdShowedFullScreenContent: (_) => run.shown(),
            onAdDismissedFullScreenContent: (_) {
              run.dismissed();
              // a full-screen ad takes the system bars back: hide them again (G10 immersive)
              Immersive.reapplyLater(const Duration(milliseconds: 300));
            },
            onAdFailedToShowFullScreenContent: (_, error) => run.failedToShow('$error'),
          );
          return ad.show(onUserEarnedReward: (_, _) => run.earned());
        },
      );
      _policy.limits.recordEnded(kind, shown: out.shown, earned: out.earned);
      _armLimitTimer(kind);
      return out.earned;
    } catch (_) {
      return false;
    } finally {
      _disposeAd(ad);
      slot.load();
      _notify();
    }
  }

  // ---------------------------------------------------------------- forced ads

  @override
  void onTap() {
    if (!_disposed) _director.onTap();
  }

  @override
  void setDialogOpen(bool open) {
    if (!_disposed) _director.setDialogOpen(open);
  }

  @override
  void onActivePlaySeconds(double dt) {
    if (!_disposed) _director.onActivePlaySeconds(dt);
  }

  @override
  void onPlayTick(double dt, {required double secondsSinceLastTap, required bool dialogOpen}) {
    if (!_disposed) _director.onPlayTick(dt, secondsSinceLastTap: secondsSinceLastTap, dialogOpen: dialogOpen);
  }

  @override
  Future<void> onResultLeave({required double secondsSinceLastTap, required bool dialogOpen}) async {
    if (_disposed) return;
    await _director.onResultLeave(secondsSinceLastTap: secondsSinceLastTap, dialogOpen: dialogOpen);
  }

  @override
  void onNaturalMoment(AdMoment moment) {
    if (_disposed) return;
    _director.onMoment(moment);
  }

  @override
  bool get adFlowBusy => _coord.busy || _director.working;

  bool _hasForcedAd(ForcedKind kind) =>
      _adsReady && (kind == ForcedKind.interstitial ? _interstitial.ready : _rewardedInterstitial.ready);

  /// Takes the preloaded ad and shows it through the coordinator (always ends); reloads the next one.
  Future<AdOutcome> _presentForced(ForcedKind kind) async {
    if (kind == ForcedKind.interstitial) {
      final ad = _interstitial.take();
      if (ad == null) return const AdOutcome.none(AdKind.interstitial);
      try {
        return await _coord.present(
          AdKind.interstitial,
          tag: 'milestone',
          show: (run) {
            ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
              onAdShowedFullScreenContent: (_) => run.shown(),
              onAdDismissedFullScreenContent: (_) {
              run.dismissed();
              // a full-screen ad takes the system bars back: hide them again (G10 immersive)
              Immersive.reapplyLater(const Duration(milliseconds: 300));
            },
              onAdFailedToShowFullScreenContent: (_, error) => run.failedToShow('$error'),
            );
            return ad.show();
          },
        );
      } catch (_) {
        return const AdOutcome.none(AdKind.interstitial);
      } finally {
        _disposeAd(ad);
        _interstitial.load();
      }
    }
    final ad = _rewardedInterstitial.take();
    if (ad == null) return const AdOutcome.none(AdKind.rewardedInterstitial);
    try {
      return await _coord.present(
        AdKind.rewardedInterstitial,
        tag: 'offer',
        show: (run) {
          ad.fullScreenContentCallback = FullScreenContentCallback<RewardedInterstitialAd>(
            onAdShowedFullScreenContent: (_) => run.shown(),
            onAdDismissedFullScreenContent: (_) {
              run.dismissed();
              // a full-screen ad takes the system bars back: hide them again (G10 immersive)
              Immersive.reapplyLater(const Duration(milliseconds: 300));
            },
            onAdFailedToShowFullScreenContent: (_, error) => run.failedToShow('$error'),
          );
          return ad.show(onUserEarnedReward: (_, _) => run.earned());
        },
      );
    } catch (_) {
      return const AdOutcome.none(AdKind.rewardedInterstitial);
    } finally {
      _disposeAd(ad);
      _rewardedInterstitial.load();
    }
  }

  // ---------------------------------------------------------------- privacy options

  @override
  bool get privacyOptionsRequired => _privacyRequired;

  @override
  Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((FormError? error) {});
    } catch (_) {}
    try {
      await _refreshConsentState();
      if (_canRequestAds) await _startSdk();
    } catch (_) {}
  }

  // ---------------------------------------------------------------- helpers

  void _notify() {
    if (_disposed) return;
    try {
      notifyListeners();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _graceTimer?.cancel();
    for (final t in _limitTimers.values) {
      t.cancel();
    }
    _limitTimers.clear();
    for (final h in _banners.values) {
      h.retry?.cancel();
      h.ad?.dispose();
    }
    _banners.clear();
    _coord.close();
    _rewarded.close();
    _freeCoins.close();
    _interstitial.close();
    _rewardedInterstitial.close();
    super.dispose();
  }
}

void _disposeAd(Ad ad) {
  try {
    ad.dispose().catchError((Object _) {});
  } catch (_) {}
}

/// One preloaded full-screen ad with retry/backoff, a load watchdog and expiry.
class _AdSlot<T extends Ad> {
  _AdSlot({required this.request, required this.canLoad, required this.onChanged, this.onLoading});

  /// Starts one SDK load; must call exactly one of the two callbacks (the watchdog covers silence).
  final Future<void> Function(void Function(T ad) onLoaded, void Function() onFailed) request;
  final bool Function() canLoad;
  final void Function() onChanged;

  /// Reports "a load is running" to the ad kind's state machine (phase loading), when it has one.
  final void Function(bool loading)? onLoading;

  T? _ad;
  bool _loading = false;
  bool _closed = false;
  int _failures = 0;
  int _seq = 0;
  Timer? _retry;
  Timer? _watchdog;
  Timer? _expiry;

  bool get ready => _ad != null;

  void _setLoading(bool value) {
    if (_loading == value) return;
    _loading = value;
    onLoading?.call(value);
  }

  /// Hands the loaded ad to the caller (who now owns and disposes it).
  T? take() {
    final ad = _ad;
    _ad = null;
    _expiry?.cancel();
    if (ad != null) onChanged();
    return ad;
  }

  void load() {
    if (_closed || _loading || _ad != null || !canLoad()) return;
    _setLoading(true);
    final seq = ++_seq;
    _retry?.cancel();
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: AdsConfig.loadWatchdogSec), () => _fail(seq));
    unawaited(_start(seq));
  }

  Future<void> _start(int seq) async {
    try {
      await request((ad) => _loaded(seq, ad), () => _fail(seq));
    } catch (_) {
      _fail(seq);
    }
  }

  void _loaded(int seq, T ad) {
    if (seq == _seq) {
      _watchdog?.cancel();
      _setLoading(false);
    }
    if (_closed || _ad != null || !canLoad()) {
      _disposeAd(ad);
      return;
    }
    _failures = 0;
    _ad = ad;
    _expiry?.cancel();
    _expiry = Timer(const Duration(minutes: AdsConfig.adExpiryMinutes), _expire);
    onChanged();
  }

  void _fail(int seq) {
    if (seq != _seq || !_loading) return;
    _watchdog?.cancel();
    _setLoading(false);
    _failures++;
    if (_closed) return;
    final secs = math.min(
      AdsConfig.retryMaxSec,
      AdsConfig.retryBaseSec * (1 << math.min(_failures - 1, 10)),
    );
    _retry?.cancel();
    _retry = Timer(Duration(seconds: secs), load);
  }

  void _expire() {
    final ad = _ad;
    _ad = null;
    if (ad != null) _disposeAd(ad);
    onChanged();
    load();
  }

  /// Drops the loaded ad and cancels everything in flight (consent withdrawn).
  void clear() {
    _seq++; // late callbacks of the old request are ignored
    _setLoading(false);
    _failures = 0;
    _retry?.cancel();
    _watchdog?.cancel();
    _expiry?.cancel();
    final ad = _ad;
    _ad = null;
    if (ad != null) _disposeAd(ad);
  }

  void close() {
    _closed = true;
    clear();
  }
}

/// One banner request of a given width, owned by the service (G14). [owner] is the slot that draws it now: an [AdWidget] may be in
/// the tree only once, so a second slot of the same width waits for the first to let go.
class _BannerHolder {
  _BannerHolder(this.width);
  final int width;
  BannerAd? ad;
  AdSize? size;
  bool loaded = false;
  Timer? retry;
  Object? owner;
}

/// The banner slot's view (G11i, G11l, G14): asks the service for the banner of its width as soon as it has a real size (width and
/// height above 0) and draws the loaded ad while [visible]. The ad and its request belong to the service, so building and
/// disposing this widget (a rebuilt screen, a window opening over it) never cancels or restarts anything.
class _AdMobBanner extends StatefulWidget {
  const _AdMobBanner({
    required this.service,
    required this.visible,
    required this.width,
    required this.height,
  });
  final AdMobAdService service;
  final bool visible;
  final double? width;
  final double? height;

  @override
  State<_AdMobBanner> createState() => _AdMobBannerState();
}

class _AdMobBannerState extends State<_AdMobBanner> {
  _BannerHolder? _held; // the holder this slot draws now (it claimed it)
  bool _kickScheduled = false;
  bool _rebuild = false;

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_onService);
  }

  /// The banner's width: 468 (full banner) when the slot is that wide, else 320 (the standard banner); it is also the holder's key.
  int get _adWidth => (widget.width ?? AppSizes.bannerWidth) >= AdSize.fullBanner.width
      ? AdSize.fullBanner.width
      : AdSize.banner.width;

  bool get _hasRoom =>
      (widget.height ?? AppSizes.bannerRowHeight) > 0 &&
      (widget.width ?? AppSizes.bannerWidth) > 0;

  /// The service changed (the SDK became ready, an ad loaded or failed, a retry is due, a slot let go): ask again and redraw.
  void _onService() => _later(rebuild: true);

  /// Asking never happens inside a build: it goes to the end of the frame (and is a no-op when the request already exists). Only a
  /// change of the service redraws, so a build never causes another build.
  void _later({bool rebuild = false}) {
    if (!mounted) return;
    if (rebuild) _rebuild = true;
    if (_kickScheduled) return;
    _kickScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _kickScheduled = false;
      if (!mounted) return;
      if (_hasRoom) {
        widget.service._ensureBanner(_adWidth);
      } else {
        widget.service._bannerNotRequested(
          'slot height or width is 0',
        ); // l10n-ok: diagnostic, test builds only
      }
      if (_rebuild) {
        _rebuild = false;
        setState(() {});
      }
    });
    // an idle screen produces no frame by itself: ask for one so the request is made now, not at the next touch
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void didUpdateWidget(covariant _AdMobBanner old) {
    super.didUpdateWidget(old);
    _later();
  }

  void _release() {
    final h = _held;
    if (h == null) return;
    _held = null;
    if (h.owner == this) {
      h.owner = null;
      // a waiting slot of the same width draws it now
      scheduleMicrotask(widget.service._notify);
    }
  }

  @override
  void dispose() {
    widget.service.removeListener(_onService);
    final h = _held;
    if (h != null && h.owner == this) {
      h.owner = null;
      scheduleMicrotask(widget.service._notify);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _later(); // asks (once) as soon as the slot is built with a real size
    final h = widget.service._banners[_adWidth];
    final ad = h?.ad;
    // hidden, not loaded yet, or no room: nothing is drawn, the slot keeps its size (no text)
    if (!widget.visible || !_hasRoom || h == null || !h.loaded || ad == null) {
      _release();
      return const SizedBox.shrink();
    }
    if (h.owner != null && h.owner != this) {
      return const SizedBox.shrink(); // the other slot of this width draws it
    }
    h.owner = this;
    _held = h;
    final size = h.size ?? ad.size;
    return ClipRect(
      child: SizedBox(
        width: size.width.toDouble(),
        height: math.min(size.height.toDouble(), AppSizes.bannerRowHeight),
        child: widget.service.bannerViewBuilder?.call(ad) ?? AdWidget(ad: ad),
      ),
    );
  }
}
