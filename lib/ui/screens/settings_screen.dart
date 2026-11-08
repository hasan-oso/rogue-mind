import 'package:flutter/material.dart';
import '../../config/ads_config.dart';
import '../../config/dev_flags.dart';
import '../../ads/ad_service.dart' show BannerState;
import '../../ads/ads_hub.dart';
import '../../ads/banner_slot.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../l10n/gen/app_localizations.dart';
import 'economy_log_screen.dart';

import '../../services/audio_service.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BannerSlot()), // G11i: the banner strip
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.all(AppSizes.space16),
              children: [
                // Language Section
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.space16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.language, color: AppColors.primary),
                            const SizedBox(width: AppSizes.space12),
                            Text(
                              l10n.settingsLanguageHeader,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSizes.space12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildLangChoice('en', 'English'),
                            _buildLangChoice('ar', 'العربية'),
                            _buildLangChoice('tr', 'Türkçe'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppSizes.space16),

                // Audio Section
                Card(
                  child: Column(
                    children: [
                      _volumeTile(
                        icon: Icons.music_note,
                        title: l10n.settingsMusic,
                        value: AudioService.instance.musicVolume,
                        onChanged: (v) => setState(() => AudioService.instance.setMusicVolume(v)),
                      ),
                      const Divider(height: 1),
                      _volumeTile(
                        icon: Icons.volume_up,
                        title: l10n.settingsSound,
                        value: AudioService.instance.sfxVolume,
                        onChanged: (v) => setState(() => AudioService.instance.setSfxVolume(v)),
                        onChangeEnd: (_) => AudioService.instance.playTap(),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.vibration, color: AppColors.primary),
                        title: Text(l10n.settingsVibration),
                        value: AudioService.instance.hapticEnabled,
                        onChanged: (val) {
                          setState(() => AudioService.instance.hapticEnabled = val);
                          AudioService.instance.save();
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSizes.space16),

                // General & Legal Section
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip, color: AppColors.primary),
                        title: Text(l10n.settingsPrivacypolicyBtn),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () => _showPrivacyPolicy(context),
                      ),
                      const Divider(height: 1),
                      // G15: the consent form's privacy options (UMP), only for players the consent rules cover (EEA / UK)
                      ListenableBuilder(
                        listenable: AdsHub.service,
                        builder: (context, _) => AdsHub.service.privacyOptionsRequired
                            ? Column(children: [
                                ListTile(
                                  key: const Key('settings_privacy_options'),
                                  leading: const Icon(Icons.tune, color: AppColors.primary),
                                  title: Text(l10n.settingsPrivacyoptionsBtn),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                  onTap: () => AdsHub.service.showPrivacyOptions(),
                                ),
                                const Divider(height: 1),
                              ])
                            : const SizedBox.shrink(),
                      ),
                      ListTile(
                        leading: const Icon(Icons.info, color: AppColors.primary),
                        title: Text(l10n.settingsCreditsBtn),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () => _showCredits(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSizes.space16),

                // Test Diagnostics (Only on test builds)
                if (!AdsConfig.live) ...[
                  // G14: where the banner stands (loaded / failed with the reason / not requested)
                  ListenableBuilder(
                    listenable: AdsHub.service,
                    builder: (context, _) {
                      final b = AdsHub.service.bannerStatus;
                      final why = b.reason ?? '';
                      final text = switch (b.state) {
                        BannerState.loaded => l10n.settingsBannerLoaded,
                        BannerState.loading => l10n.settingsBannerLoading,
                        BannerState.failed => l10n.settingsBannerFailed(why),
                        BannerState.notRequested => l10n.settingsBannerIdle(why),
                      };
                      return Card(
                        color: AppColors.surfaceElevated,
                        child: ListTile(
                          key: const Key('settings_banner_status'),
                          leading: const Icon(Icons.view_carousel, color: AppColors.bubble),
                          title: Text(text, key: const Key('settings_banner_status_text')),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSizes.space16),
                  // G15: "unlock everything" exists only in a development build (--dart-define=DEV_TOOLS=true), never in the testers' package
                  if (kDevTools) ...[
                  Card(
                    color: AppColors.surfaceElevated,
                    child: ListTile(
                      key: const Key('settings_unlock_all'),
                      leading: const Icon(Icons.lock_open, color: AppColors.bubble),
                      title: Text(l10n.settingsUnlockAll),
                      subtitle: Text(l10n.settingsUnlockAllSub),
                      onTap: () async {
                        final repo = GameRepository.instance;
                        final messenger = ScaffoldMessenger.of(context);
                        final done = l10n.settingsUnlockAllDone;
                        await ProgressService.instance.unlockEverythingForTests(
                          [for (final t in repo.aiTypes) t['id'] as String],
                          [for (final o in repo.labOptions) o['id'] as String],
                        );
                        messenger.showSnackBar(SnackBar(content: Text(done)));
                      },
                    ),
                  ),
                    const SizedBox(height: AppSizes.space16),
                    Card(
                      color: AppColors.surfaceElevated,
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long, color: AppColors.bubble),
                        title: Text(l10n.settingsEconomyAudit),
                        subtitle: Text(l10n.settingsEconomyAuditSub),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const EconomyLogScreen()),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSizes.space16),
                  ],
                ],

                // Version Footer
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.space16),
                    child: Text(
                      l10n.settingsFooterTest,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: AppSizes.fontCaption,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLangChoice(String code, String name) {
    final current = ProgressService.instance.languageCode ??
        Localizations.localeOf(context).languageCode;
    final isSelected = current == code;

    return ChoiceChip(
      label: Text(name),
      selected: isSelected,
      selectedColor: AppColors.primary.withAlpha(80),
      onSelected: (_) {
        ProgressService.instance.setLanguageCode(code);
        setState(() {});
      },
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    _showTextDialog(context, AppLocalizations.of(context).settingsPrivacypolicyBtn,
        AppLocalizations.of(context).settingsPrivacyBody);
  }

  Widget _volumeTile({
    required IconData icon,
    required String title,
    required double value,
    required ValueChanged<double> onChanged,
    ValueChanged<double>? onChangeEnd,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: AppSizes.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                Slider(
                  value: value,
                  onChanged: onChanged,
                  onChangeEnd: (v) {
                    AudioService.instance.save();
                    onChangeEnd?.call(v);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCredits(BuildContext context) {
    _showTextDialog(context, AppLocalizations.of(context).settingsCreditsBtn,
        AppLocalizations.of(context).settingsCreditsBody);
  }

  void _showTextDialog(BuildContext context, String title, String body) {
    final okLabel = AppLocalizations.of(context).commonOkBtn;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(
            body,
            style: const TextStyle(fontSize: AppSizes.fontBody, height: 1.4),
          ),
        ),
        actions: [
          ElevatedButton(
            child: Text(okLabel),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }
}
