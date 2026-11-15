import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/audio_service.dart';
import '../../services/match_save.dart';
import '../map/world_image.dart';

/// The twelve loading tips of the current language (G11b).
List<String> loadingTips(AppLocalizations l) => [
      l.loadingTip1, l.loadingTip2, l.loadingTip3, l.loadingTip4, l.loadingTip5, l.loadingTip6,
      l.loadingTip7, l.loadingTip8, l.loadingTip9, l.loadingTip10, l.loadingTip11, l.loadingTip12,
    ];

/// Title, a progress bar and one tip. Shown while the Earth picture, the icons and the audio settings load.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key, required this.tipIndex});
  final int tipIndex;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tips = loadingTips(l);
    return Scaffold(
      backgroundColor: AppColors.sea,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.space24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/icons/logo.png', width: 72, height: 72, filterQuality: FilterQuality.medium),
                  const SizedBox(height: AppSizes.space16),
                  Text(
                    l.homeTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, letterSpacing: 2),
                  ),
                  const SizedBox(height: AppSizes.space24),
                  SizedBox(
                    width: 220,
                    child: LinearProgressIndicator(color: AppColors.primary, backgroundColor: AppColors.surface),
                  ),
                  const SizedBox(height: AppSizes.space8),
                  Text(l.loadingTitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontCaption)),
                  const SizedBox(height: AppSizes.space24),
                  Container(
                    key: const ValueKey('loading_tip'),
                    padding: const EdgeInsets.all(AppSizes.space16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        const SvgIcon('intel', size: 28, color: AppColors.bubble),
                        const SizedBox(width: AppSizes.space12),
                        Expanded(
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(text: '${l.loadingTipLabel}: ', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble)),
                              TextSpan(text: tips[tipIndex % tips.length]),
                            ]),
                            style: const TextStyle(fontSize: AppSizes.fontBody, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows [LoadingScreen] until the start-up assets are ready (and at least [minShow], so the tip can be read), then
/// [next]. Loading never fails the start: an asset that cannot load only leaves its feature in the plain fallback.
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    required this.next,
    this.minShow = const Duration(milliseconds: 1600),
    this.tipSeed,
    this.loader,
  });
  final Widget next;

  /// What is loaded behind the loading screen (default: [defaultLoad]); tests inject their own.
  final Future<void> Function()? loader;

  /// The Earth picture, every icon and the audio settings.
  static Future<void> defaultLoad() async {
    final ids = (jsonDecode(await rootBundle.loadString('assets/icons/CREDITS.json')) as Map<String, dynamic>).keys;
    await Future.wait<Object?>([
      SvgIcons.preload(ids),
      WorldImage.load(),
      AudioService.instance.load(),
      MatchSaveStore.load(),
    ]);
  }
  final Duration minShow;

  /// Test hook: fixes the tip that is shown (default: by the clock).
  final int? tipSeed;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  bool _ready = false;
  late final int _tip = widget.tipSeed ?? DateTime.now().millisecondsSinceEpoch ~/ 1000 % 12;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final started = DateTime.now();
    try {
      await (widget.loader ?? StartupGate.defaultLoad)();
    } catch (e) {
      debugPrint('Startup load note: $e');
    }
    final wait = widget.minShow - DateTime.now().difference(started);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _ready ? widget.next : LoadingScreen(key: const ValueKey('loading'), tipIndex: _tip),
    );
  }
}
