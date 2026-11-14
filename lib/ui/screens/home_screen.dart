import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../ads/ad_director.dart';
import '../../ads/ads_hub.dart';
import '../../core/num_format.dart';
import '../../ads/banner_slot.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_save.dart';
import '../../services/progress_service.dart';
import '../map/world_image.dart';
import '../../services/menu_ads.dart';
import '../widgets/energy_bar.dart';
import 'lab_screen.dart';
import 'learn_chooser.dart';
import 'match_screen.dart';
import 'new_game_screen.dart';
import 'progress_screen.dart';
import 'scenario_select_screen.dart';
import 'settings_screen.dart';

const kVersionLabel = 'v1.0.0';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// "Learn" (G11n): the chooser of the two lessons (the AI and the rescuer); both are guided matches that cost no energy, are
  /// never saved and pay nothing.
  void _startLearn(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LearnChooserScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final progress = ProgressService.instance;
    final l = AppLocalizations.of(context);
    final title = l.homeTitle;
    final subtitle = l.homeSubtitle;

    return _ForcedAdHost(child: Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BannerSlot()), // G11i: the banner strip
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _EarthBackdrop(),
          SafeArea(
        child: ListenableBuilder(
          listenable: progress,
          builder: (context, _) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space24, vertical: AppSizes.space12),
              child: Row(
                children: [
                  // Left Side: Branding, Visual Emblem, Currencies & Quick Language
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Bar: Currencies & Quick Language Switcher
                        _CurrencyHints(
                          progress: progress,
                          pills: [
                            _CurrencyPill(
                              icon: AppIcons.currencyResearch,
                              amount: progress.research,
                              label: l.commonResearch,
                              color: AppColors.secondary,
                            ),
                            const EnergyBar(),
                            _QuickLangSwitcher(progress: progress),
                          ],
                        ),
                        const SizedBox(height: AppSizes.space8),
                        const _GiftButton(),

                        const Spacer(),

                        // High-tech Cyber Hexagon Emblem & Titles
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppSizes.space16),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surfaceElevated,
                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.15),
                                    blurRadius: 18,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                AppIcons.roleRescuer,
                                size: 52,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSizes.space16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: AppSizes.fontDisplay,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: AppSizes.space4),
                                  Text(
                                    subtitle,
                                    style: const TextStyle(
                                      fontSize: AppSizes.fontBodySmall,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const Spacer(),

                        // Bottom Footer Status
                        Row(
                          children: [
                            const Icon(Icons.wifi_off, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${l.homeTagline} • $kVersionLabel',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: AppSizes.space24),
                  Container(width: 1, color: AppColors.surfaceElevated),
                  const SizedBox(width: AppSizes.space24),

                  // Right Side: Command Menu Actions
                  Expanded(
                    flex: 4,
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // G11c: six buttons in the order of docs/G11_SPEC.md 1.1 (Play first and wide, the other five in a grid)
                            ValueListenableBuilder<bool>(
                              valueListenable: MatchSaveStore.hasSave,
                              builder: (context, has, _) => !has
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(bottom: AppSizes.space8),
                                      child: SizedBox(
                                        height: 46,
                                        child: OutlinedButton.icon(
                                          key: const Key('menu_continue'),
                                          onPressed: () async {
                                            final nav = Navigator.of(context);
                                            final save = await MatchSaveStore.load();
                                            if (save == null) return;
                                            nav.push(MaterialPageRoute<void>(
                                              builder: (_) => MatchScreen(scenarioId: save.scenarioId, difficulty: save.difficulty, resume: save),
                                            ));
                                          },
                                          icon: const Icon(AppIcons.play, size: AppSizes.iconSmall),
                                          label: Text(l.menuContinue),
                                        ),
                                      ),
                                    ),
                            ),
                            SizedBox(
                              height: 54,
                              child: ElevatedButton.icon(
                                key: const Key('menu_play'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.sea,
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
                                ),
                                icon: const Icon(AppIcons.play, size: AppSizes.iconMedium),
                                label: Text(l.menuPlay, style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold)),
                                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NewGameScreen())),
                              ),
                            ),
                            const SizedBox(height: AppSizes.space12),
                            Wrap(
                              spacing: AppSizes.space8,
                              runSpacing: AppSizes.space8,
                              children: [
                                _MenuButton(
                                  key: const Key('menu_learn'),
                                  icon: Icons.school,
                                  label: l.menuLearn,
                                  onTap: () => _startLearn(context),
                                ),
                                _MenuButton(
                                  key: const Key('menu_scenarios'),
                                  icon: Icons.flag,
                                  label: l.menuScenarios,
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ScenarioSelectScreen())),
                                ),
                                _MenuButton(
                                  key: const Key('menu_lab'),
                                  icon: AppIcons.upgrade,
                                  label: l.menuLab,
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LabScreen())),
                                ),
                                _MenuButton(
                                  key: const Key('menu_progress'),
                                  icon: Icons.emoji_events,
                                  label: l.menuProgress,
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProgressScreen())),
                                ),
                                _MenuButton(
                                  key: const Key('menu_settings'),
                                  icon: AppIcons.settings,
                                  label: l.menuSettings,
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
        ],
      ),
    ));
  }
}

/// Supplies the pre-screen and the reward of the rewarded interstitial to the ad service while the menu exists (D33): reward
/// text, a clear "No thanks", no timer. The reward (research) comes from data/ads_config.json.
class _ForcedAdHost extends StatefulWidget {
  const _ForcedAdHost({required this.child});
  final Widget child;

  @override
  State<_ForcedAdHost> createState() => _ForcedAdHostState();
}

class _ForcedAdHostState extends State<_ForcedAdHost> {
  late final AdForcedHooks _hooks;

  int get _reward => (((GameRepository.instance.adsConfig['interstitial'] as Map)['rewardedInterstitialReward'] as Map)['value'] as num).toInt();

  @override
  void initState() {
    super.initState();
    _hooks = AdForcedHooks(prompt: _prompt, onRewarded: () => ProgressService.instance.grantResearch(_reward, reason: 'Rewarded interstitial')); // l10n-ok: log text
    AdsHub.service.forcedHooks = _hooks;
  }

  @override
  void dispose() {
    if (identical(AdsHub.service.forcedHooks, _hooks)) AdsHub.service.forcedHooks = null;
    super.dispose();
  }

  Future<bool> _prompt() async {
    if (!mounted) return false;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // no timer and no auto-dismiss: only the two buttons answer
      builder: (ctx) => AlertDialog(
        key: const Key('ri_prompt'),
        title: Text(l.adRiTitle),
        content: Text(l.adRiBody(nf.n(_reward))),
        actions: [
          TextButton(key: const Key('ri_no'), onPressed: () => Navigator.of(ctx).pop(false), child: Text(l.adRiNo)),
          FilledButton(key: const Key('ri_watch'), onPressed: () => Navigator.of(ctx).pop(true), child: Text(l.adRiWatch)),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _QuickLangSwitcher extends StatelessWidget {
  const _QuickLangSwitcher({required this.progress});
  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    final current = progress.languageCode ?? Localizations.localeOf(context).languageCode;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildItem(context, 'en', 'EN', current == 'en'),
          _buildItem(context, 'ar', 'عربي', current == 'ar'),
          _buildItem(context, 'tr', 'TR', current == 'tr'),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, String code, String label, bool isSelected) {
    return GestureDetector(
      onTap: () => progress.setLanguageCode(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.sea : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// G17: the currencies of the home screen with a one-line explanation under them the first time (Research: what it buys; Energy: what a
/// match costs and how it refills; Next in: when the next one comes). A small i button brings the lines back whenever the player wants.
class _CurrencyHints extends StatefulWidget {
  const _CurrencyHints({required this.progress, required this.pills});
  final ProgressService progress;
  final List<Widget> pills;

  @override
  State<_CurrencyHints> createState() => _CurrencyHintsState();
}

class _CurrencyHintsState extends State<_CurrencyHints> {
  late bool _show = !widget.progress.homeHintsSeen;

  @override
  void initState() {
    super.initState();
    // the first showing counts as seen: the next visit starts without the lines (the i button shows them again)
    if (_show) WidgetsBinding.instance.addPostFrameCallback((_) => widget.progress.markHomeHintsSeen());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget line(Key key, String text) => Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(text, key: key, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.3)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSizes.space8,
          runSpacing: AppSizes.space8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...widget.pills,
            IconButton(
              key: const Key('home_hint_button'),
              tooltip: l.homeHintButton,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: AppSizes.minTouch, minHeight: AppSizes.minTouch),
              icon: Icon(Icons.info_outline, size: 20, color: _show ? AppColors.primary : AppColors.textSecondary),
              onPressed: () => setState(() => _show = !_show),
            ),
          ],
        ),
        if (_show) ...[
          line(const Key('home_hint_research'), l.homeHintResearch),
          line(const Key('home_hint_energy'), l.homeHintEnergy),
          line(const Key('home_hint_next'), l.homeHintNext),
        ],
      ],
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  const _CurrencyPill({
    required this.icon,
    required this.amount,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final int amount;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space4),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconSmall, color: color),
          const SizedBox(width: AppSizes.space4),
          Text(
            NumFmt.of(context).n(amount),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: AppSizes.fontBody,
              color: color,
            ),
          ),
          const SizedBox(width: AppSizes.space4),
          Text(
            label,
            style: const TextStyle(
              fontSize: AppSizes.fontCaption,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the five secondary menu buttons.
class _MenuButton extends StatelessWidget {
  const _MenuButton({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 46,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          side: BorderSide(color: AppColors.primary.withValues(alpha: onTap == null ? 0.25 : 0.6)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        icon: Icon(icon, size: AppSizes.iconSmall),
        label: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall)),
          ],
        ),
        onPressed: onTap,
      ),
    );
  }
}

/// The menu's background: the Earth picture of the map drifting very slowly, dimmed so that the buttons read well.
/// Without the picture (not loaded yet, tests) only the dark ground is drawn.
class _EarthBackdrop extends StatefulWidget {
  const _EarthBackdrop();

  @override
  State<_EarthBackdrop> createState() => _EarthBackdropState();
}

class _EarthBackdropState extends State<_EarthBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _drift;

  @override
  void initState() {
    super.initState();
    _drift = AnimationController(vsync: this, duration: const Duration(seconds: 120));
    if (WorldImage.image != null) _drift.repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = WorldImage.image;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.sea),
        if (image != null)
          AnimatedBuilder(
            animation: _drift,
            builder: (context, _) => RawImage(
              image: image,
              fit: BoxFit.cover,
              alignment: Alignment(math.sin(_drift.value * 2 * math.pi), 0),
              filterQuality: FilterQuality.medium,
            ),
          ),
        ColoredBox(color: AppColors.sea.withValues(alpha: image == null ? 0 : 0.72)),
      ],
    );
  }
}

/// The daily gift (placement 12): research once a day after a rewarded ad, counted in the 16 daily ads.
class _GiftButton extends StatefulWidget {
  const _GiftButton();

  @override
  State<_GiftButton> createState() => _GiftButtonState();
}

class _GiftButtonState extends State<_GiftButton> {
  bool _busy = false;

  Future<void> _claim() async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await MenuAds.run();
    if (r == MenuAdResult.granted) ProgressService.instance.claimGift();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = ProgressService.instance;
    final nf = NumFmt.of(context);
    final avail = p.giftAvailable();
    final noAds = p.dailyAdsLeft() <= 0;
    final text = !avail ? l.menuGiftClaimed : (noAds ? l.menuGiftLimit : l.menuGift(nf.n(p.giftResearch)));
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        height: 34,
        child: OutlinedButton.icon(
          key: const Key('menu_gift'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.bubble, side: BorderSide(color: AppColors.bubble.withValues(alpha: avail ? 0.8 : 0.25))),
          icon: const Icon(Icons.card_giftcard, size: AppSizes.iconSmall),
          label: Text(text, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
          onPressed: avail && !noAds && !_busy && MenuAds.available ? _claim : null,
        ),
      ),
    );
  }
}
