import 'package:flutter/material.dart';
import '../../ads/banner_slot.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';
import '../widgets/energy_bar.dart';
import '../widgets/unlock_row.dart';
import 'match_screen.dart';

/// The six scenarios as an extra mode (docs/G11_SPEC.md 1.2): their own rules, win and loss from scenarios.json. They open in
/// order - by winning the previous one or by 3 ads (progress saved) - the first is always open. Starting one costs one energy.
class ScenarioSelectScreen extends StatefulWidget {
  const ScenarioSelectScreen({super.key, this.openMatch});

  /// Tests replace the navigation to the match with a callback receiving (scenario id, difficulty).
  final void Function(String scenarioId, String difficulty)? openMatch;

  @override
  State<ScenarioSelectScreen> createState() => _ScenarioSelectScreenState();
}

class _ScenarioSelectScreenState extends State<ScenarioSelectScreen> {
  final Map<String, String> _difficulty = {};

  static const _roleIcons = {'rescuer': 'tab_control', 'rogue_ai': 'tab_ai'};
  String _roleIcon(String role) => _roleIcons[role] ?? 'tab_ai';

  String _t(dynamic m, String lang) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';

  void _play(String id) {
    final diff = _difficulty[id] ?? 'normal';
    if (!ProgressService.instance.consumeEnergy()) return;
    final cb = widget.openMatch;
    if (cb != null) {
      cb(id, diff);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MatchScreen(scenarioId: id, difficulty: diff)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final repo = GameRepository.instance;
    final p = ProgressService.instance;
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BannerSlot()), // G11i: the banner strip
      appBar: AppBar(
        title: Text(l.scenTitle),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
        actions: const [Center(child: Padding(padding: EdgeInsetsDirectional.only(end: AppSizes.space12), child: EnergyBar(compact: true)))],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth + 160),
            child: ListenableBuilder(
              listenable: p,
              builder: (context, _) {
                final canStart = p.energy.canStart(DateTime.now());
                return ListView(
                  key: const Key('scenario_list'),
                  padding: const EdgeInsets.all(AppSizes.space12),
                  children: [
                    Text(l.scenIntro, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
                    if (!canStart)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSizes.space4),
                        child: Text(l.setupEnergyNeeded, key: const Key('scenario_no_energy'), style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold)),
                      ),
                    const SizedBox(height: AppSizes.space8),
                    for (final s in repo.scenarios) ...[
                      _row(context, l, lang, s, p, canStart),
                      const SizedBox(height: AppSizes.space8),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AppLocalizations l, String lang, Map<String, dynamic> s, ProgressService p, bool canStart) {
    final id = s['id'] as String;
    final open = p.isScenarioUnlocked(id);
    final diff = _difficulty[id] ?? 'normal';
    final roleText = s['role'] == 'rescuer' ? l.scenRoleRescuer : l.scenRoleRogue;
    return UnlockRow(
      key: Key('scenario_$id'),
      iconId: _roleIcon(s['role'] as String), // l10n-ok: icon ids
      title: '${_t(s['name'], lang)} · $roleText', // l10n-ok: data name + ARB text
      subtitle: _t(s['tagline'], lang),
      unlockKey: 'scenario:$id',
      unlocked: open,
      howText: l.progressHowScenario,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final d in const ['normal', 'hard', 'expert'])
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ChoiceChip(
                key: Key('scenario_${id}_$d'),
                label: Text(switch (d) { 'normal' => l.setupDiffNormal, 'hard' => l.setupDiffHard, _ => l.setupDiffExpert }, style: const TextStyle(fontSize: AppSizes.fontCaption)), // l10n-ok: difficulty ids
                selected: diff == d,
                onSelected: (_) => setState(() => _difficulty[id] = d),
              ),
            ),
          FilledButton(key: Key('play_$id'), onPressed: canStart ? () => _play(id) : null, child: Text(l.scenPlay)),
        ],
      ),
    );
  }
}
