import 'package:flutter/material.dart';
import '../../core/num_format.dart';
import '../../ads/banner_slot.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';
import '../widgets/unlock_row.dart';

/// The progress screen (docs/G11_SPEC.md 1.6): everything that can be unlocked - the AI types, the rescuer, the scenarios,
/// the lab features - with its state, how it opens, and for each locked thing the "unlock with 3 ads" button and its saved bar.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  static const _roleIcons = {'rescuer': 'tab_control', 'rogue_ai': 'tab_ai'};
  String _roleIcon(String role) => _roleIcons[role] ?? 'tab_ai';

  String _t(dynamic m, String lang) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final repo = GameRepository.instance;
    final p = ProgressService.instance;

    Widget header(String t) => Padding(
          padding: const EdgeInsets.only(top: AppSizes.space12, bottom: AppSizes.space4),
          child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
        );

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BannerSlot()), // G11i: the banner strip
      appBar: AppBar(
        title: Text(l.progressTitle),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth + 160),
            child: ListenableBuilder(
              listenable: p,
              builder: (context, _) => ListView(
                key: const Key('progress_list'),
                padding: const EdgeInsets.all(AppSizes.space12),
                children: [
                  Text(l.progressWins(nf.n(p.totalWins)), key: const Key('progress_wins'), style: const TextStyle(color: AppColors.textMuted)),
                  header(l.progressCatRole),
                  UnlockRow(
                    key: const Key('row_role_rescuer'),
                    iconId: 'tab_control',
                    title: l.setupRoleRescuer,
                    subtitle: l.setupRoleRescuerDesc,
                    unlockKey: 'role:rescuer',
                    unlocked: p.rescuerUnlocked,
                    howText: l.setupLockedRole,
                  ),
                  header(l.progressCatType),
                  for (final t in repo.aiTypes) ...[
                    UnlockRow(
                      key: Key('row_type_${t['id']}'),
                      iconId: 'type_${t['id']}',
                      title: _t(t['name'], lang),
                      subtitle: _t(t['tagline'], lang),
                      unlockKey: 'type:${t['id']}',
                      unlocked: p.isAiTypeUnlocked(t['id'] as String),
                      howText: l.setupLockedType,
                    ),
                    const SizedBox(height: AppSizes.space4),
                  ],
                  header(l.progressCatScenario),
                  for (final s in repo.scenarios) ...[
                    UnlockRow(
                      key: Key('row_scenario_${s['id']}'),
                      iconId: _roleIcon(s['role'] as String), // l10n-ok: icon ids
                      title: _t(s['name'], lang),
                      subtitle: _t(s['tagline'], lang),
                      unlockKey: 'scenario:${s['id']}',
                      unlocked: p.isScenarioUnlocked(s['id'] as String),
                      howText: l.progressHowScenario,
                    ),
                    const SizedBox(height: AppSizes.space4),
                  ],
                  header(l.progressCatLab),
                  Text(l.labOwnedCount(nf.n(p.ownedLabOptions.length), nf.n(repo.labOptions.length)), key: const Key('progress_lab'), style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
