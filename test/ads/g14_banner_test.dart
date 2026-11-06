import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/admob_ad_service.dart';
import 'package:zerooversight/ads/banner_slot.dart';
import 'package:zerooversight/ads/ads_hub.dart';

/// G14: the banner is asked for as soon as its screen shows (the 4-minute first-session wait never applies to it), only after
/// the SDK is initialised, only when its slot has a real size, and its answer belongs to the service: rebuilding or replacing a
/// screen never cancels it. No SDK runs here: the service creates a fake banner and draws a plain box for a loaded one.
class _FakeBanner extends BannerAd {
  _FakeBanner(AdSize size, BannerAdListener listener) : super(adUnitId: 'test', size: size, listener: listener, request: const AdRequest());

  bool disposed = false;

  @override
  Future<void> load() async {}

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  late AdMobAdService service;
  late List<_FakeBanner> created;

  setUp(() {
    created = [];
    service = AdMobAdService();
    service.bannerFactory = (size, listener) {
      final b = _FakeBanner(size, listener);
      created.add(b);
      return b;
    };
    service.bannerViewBuilder = (ad) => Container(key: const Key('fake_banner_view'), color: const Color(0xFF26364F));
    AdsHub.service = service;
  });

  tearDown(() {
    AdsHub.service = FakeAdService();
    service.dispose();
  });

  Widget host(Widget child) => Directionality(textDirection: TextDirection.ltr, child: MediaQuery(data: const MediaQueryData(), child: child));

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  void sdkReady() => service.debugSetSdk(initFinished: true, canRequestAds: true, sdkReady: true);

  testWidgets('nothing is asked before the SDK is initialised; the request follows as soon as it is ready', (tester) async {
    await tester.pumpWidget(host(const BannerSlot()));
    await settle(tester);
    expect(created, isEmpty);
    expect(service.bannerStatus.state, BannerState.notRequested);
    expect(service.bannerStatus.reason, contains('SDK starting'));

    sdkReady();
    await settle(tester);
    expect(created, hasLength(1), reason: 'asked at once when the SDK is ready');
    expect(service.bannerStatus.state, BannerState.loading);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no consent: not requested, with the reason', (tester) async {
    service.debugSetSdk(initFinished: true, canRequestAds: false, sdkReady: false);
    await tester.pumpWidget(host(const BannerSlot()));
    await settle(tester);
    expect(created, isEmpty);
    expect(service.bannerStatus.state, BannerState.notRequested);
    expect(service.bannerStatus.reason, 'no consent');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the first-session grace window (4 minutes) does not hold the banner back', (tester) async {
    service.onSessionStart(firstLaunchMs: DateTime.now().millisecondsSinceEpoch, firstSession: true);
    sdkReady();
    await tester.pumpWidget(host(const BannerSlot()));
    await settle(tester);
    expect(created, hasLength(1), reason: 'in the grace window the banner is still asked for at once');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5)); // the service's own grace timer goes by
  });

  testWidgets('a slot with no height is not asked; with a real height it is', (tester) async {
    sdkReady();
    await tester.pumpWidget(host(Center(child: SizedBox(width: 400, height: 0, child: Builder(builder: (c) => service.buildBanner(c, height: 0, width: 400))))));
    await settle(tester);
    expect(created, isEmpty);
    expect(service.bannerStatus.state, BannerState.notRequested);
    expect(service.bannerStatus.reason, contains('0'));

    await tester.pumpWidget(host(Center(child: SizedBox(width: 400, height: 60, child: Builder(builder: (c) => service.buildBanner(c, height: 60, width: 400))))));
    await settle(tester);
    expect(created, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('loaded: drawn; "loaded" is the status; a rebuilt screen does not cancel or repeat the request', (tester) async {
    sdkReady();
    await tester.pumpWidget(host(const BannerSlot()));
    await settle(tester);
    expect(created, hasLength(1));

    // the screen is rebuilt (a different widget tree with its own slot) while the answer is still on its way
    await tester.pumpWidget(host(const Padding(padding: EdgeInsets.all(1), child: BannerSlot(compact: true))));
    await settle(tester);
    await tester.pumpWidget(host(const Column(children: [SizedBox(height: 10), BannerSlot()])));
    await settle(tester);
    expect(created, hasLength(1), reason: 'no second request: the service owns it');
    expect(created.single.disposed, isFalse, reason: 'the answer is not cancelled by a rebuilt screen');

    // the answer arrives after the old slot is gone
    created.single.listener.onAdLoaded!(created.single);
    await settle(tester);
    expect(service.bannerStatus.state, BannerState.loaded);
    expect(find.byKey(const Key('fake_banner_view')), findsOneWidget, reason: 'the new slot draws it');
    expect(created, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a hidden slot draws nothing and a window closing shows it again without a new request', (tester) async {
    sdkReady();
    await tester.pumpWidget(host(const BannerSlot()));
    await settle(tester);
    created.single.listener.onAdLoaded!(created.single);
    await settle(tester);
    expect(find.byKey(const Key('fake_banner_view')), findsOneWidget);

    await tester.pumpWidget(host(const BannerSlot(hidden: true)));
    await settle(tester);
    expect(find.byKey(const Key('fake_banner_view')), findsNothing);
    await tester.pumpWidget(host(const BannerSlot()));
    await settle(tester);
    expect(find.byKey(const Key('fake_banner_view')), findsOneWidget);
    expect(created, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two slots of the same width: only one draws the ad (an AdWidget may be in the tree once)', (tester) async {
    sdkReady();
    await tester.pumpWidget(host(const Column(children: [BannerSlot(), BannerSlot()])));
    await settle(tester);
    created.single.listener.onAdLoaded!(created.single);
    await settle(tester);
    expect(find.byKey(const Key('fake_banner_view')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a failed load: the status carries the reason, and it is asked again after the wait', (tester) async {
    sdkReady();
    await tester.pumpWidget(host(const BannerSlot()));
    await settle(tester);
    expect(created, hasLength(1));
    created.single.listener.onAdFailedToLoad!(created.single, LoadAdError(3, 'com.google.android.gms.ads', 'No fill', null));
    await settle(tester);
    expect(service.bannerStatus.state, BannerState.failed);
    expect(service.bannerStatus.reason, contains('No fill'));
    expect(created, hasLength(1), reason: 'not at once');

    await tester.pump(const Duration(seconds: 61));
    await settle(tester);
    expect(created, hasLength(2), reason: 'asked again after the failure wait');
    await tester.pumpWidget(const SizedBox());
  });
}
