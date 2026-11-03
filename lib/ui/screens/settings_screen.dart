import 'package:flutter/material.dart';
import '../../config/ads_config.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../l10n/gen/app_localizations.dart';
import 'economy_log_screen.dart';

import '../../services/audio_service.dart';
import '../../services/progress_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _sfxEnabled = AudioService.instance.sfxEnabled;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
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
                        const Row(
                          children: [
                            Icon(Icons.language, color: AppColors.primary),
                            SizedBox(width: AppSizes.space12),
                            Text(
                              'Language / اللغة / Dil',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge),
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
                      SwitchListTile(
                        secondary: const Icon(Icons.volume_up, color: AppColors.primary),
                        title: const Text('Sound Effects (SFX)'),
                        subtitle: const Text('Kenney interface audio'),
                        value: _sfxEnabled,
                        onChanged: (val) {
                          setState(() {
                            _sfxEnabled = val;
                            AudioService.instance.sfxEnabled = val;
                          });
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        key: const Key('settings_info_events_switch'),
                        secondary: const Icon(Icons.newspaper, color: AppColors.primary),
                        title: Text(AppLocalizations.of(context).settingsInfoEventsTitle),
                        subtitle: Text(AppLocalizations.of(context).settingsInfoEventsSub),
                        value: ProgressService.instance.showInfoEvents,
                        onChanged: (val) {
                          ProgressService.instance.setShowInfoEvents(val);
                          setState(() {});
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
                        title: const Text('Privacy Policy'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () => _showPrivacyPolicy(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.info, color: AppColors.primary),
                        title: const Text('Credits & Licences'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () => _showCredits(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSizes.space16),

                // Test Diagnostics (Only on test builds)
                if (!AdsConfig.live) ...[
                  Card(
                    color: AppColors.surfaceElevated,
                    child: ListTile(
                      leading: const Icon(Icons.receipt_long, color: AppColors.bubble),
                      title: const Text('Economy Audit Log'),
                      subtitle: const Text('Diagnostics for rewards, spend, and ad doubles'),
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

                // Version Footer
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSizes.space16),
                    child: Text(
                      'Zero Oversight v0.0.1 (Build 4)\nTest Ads Mode Active',
                      textAlign: TextAlign.center,
                      style: TextStyle(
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
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'Zero Oversight is designed to be played entirely offline.\n\n'
            'The game makes no network requests directly from game code. '
            'AdMob and Google UMP SDKs may collect approximate location, app interactions, '
            'diagnostics, and device identifiers strictly for advertising, diagnostics, '
            'and fraud prevention in accordance with Google Play Data Safety policies.',
            style: TextStyle(fontSize: AppSizes.fontBody, height: 1.4),
          ),
        ),
        actions: [
          ElevatedButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  void _showCredits(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Credits & Licences'),
        content: const SingleChildScrollView(
          child: Text(
            'Zero Oversight\n\n'
            'Audio:\n'
            '• Kenney Interface Sounds (CC0 1.0)\n'
            '• Kenney UI Audio (CC0 1.0)\n\n'
            'Fonts:\n'
            '• Noto Sans Arabic (SIL Open Font License 1.1)\n'
            '• Noto Sans (SIL Open Font License 1.1)\n\n'
            'Icons:\n'
            '• Material Design Icons (Apache 2.0)\n\n'
            'Game Engine:\n'
            '• Zero Oversight Pure Dart Engine (Deterministic PRNG)',
            style: TextStyle(fontSize: AppSizes.fontBody, height: 1.4),
          ),
        ),
        actions: [
          ElevatedButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }
}

