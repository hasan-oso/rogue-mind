import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/menu_ads.dart';
import '../../services/new_game_config.dart';
import '../../services/progress_service.dart';
import '../widgets/energy_bar.dart';
import '../widgets/unlock_row.dart';
import 'match_screen.dart';

/// The start sequence before a free-play match (docs/G11_SPEC.md section 2): role, type (AI role only), difficulty, the AI's
/// name, and the mandatory lab step. The empty map, the welcome window and the country choice follow inside the match.
class NewGameScreen extends StatefulWidget {
  const NewGameScreen({super.key, this.seed, this.openMatch});

  /// Match seed (tests); default: the clock.
  final int? seed;

  /// Tests replace the navigation to the match with a callback receiving the finished configuration.
  final void Function(NewGameConfig config)? openMatch;

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

enum _Step { role, type, difficulty, name, lab }

class _NewGameScreenState extends State<NewGameScreen> {
  final NewGameConfig _config = NewGameConfig();
  final TextEditingController _name = TextEditingController();
  _Step _step = _Step.role;
  late final int _seed = widget.seed ?? DateTime.now().millisecondsSinceEpoch;
  int _nameDraws = 0;
  bool _borrowArmed = false; // the borrow ad was watched: the next tap on a feature the player does not own borrows it
  bool _adBusy = false;

  GameRepository get repo => GameRepository.instance;
  ProgressService get progress => ProgressService.instance;

  List<_Step> get _steps => [
        _Step.role,
        if (!_config.isRescuer) _Step.type,
        _Step.difficulty,
        _Step.name,
        _Step.lab,
      ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _t(dynamic m, String lang) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';

  void _go(int delta) {
    final steps = _steps;
    final i = steps.indexOf(_step) + delta;
    if (i < 0) {
      Navigator.of(context).maybePop();
      return;
    }
    if (i >= steps.length) {
      _finish();
      return;
    }
    setState(() => _step = steps[i]);
  }

  void _randomName() {
    final parts = (repo.aiTypesRaw['nameParts'] as Map).cast<String, dynamic>();
    setState(() => _name.text = AiNames.random(parts, _seed + _nameDraws++));
  }

  void _finish() {
    if (!progress.consumeEnergy()) {
      setState(() {}); // the message and the energy bar show why
      return;
    }
    final parts = (repo.aiTypesRaw['nameParts'] as Map).cast<String, dynamic>();
    var name = AiNames.sanitize(_name.text);
    if (name.isEmpty) name = AiNames.random(parts, _seed);
    _config.aiName = _config.isRescuer ? AppLocalizations.of(context).setupAgencyName : name;
    final cb = widget.openMatch;
    if (cb != null) {
      cb(_config);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MatchScreen(scenarioId: _config.scenarioId, difficulty: _config.difficulty, seed: _seed, setup: _config),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final steps = _steps;
    final labels = {
      _Step.role: l.setupStepRole,
      _Step.type: l.setupStepType,
      _Step.difficulty: l.setupStepDifficulty,
      _Step.name: l.setupStepName,
      _Step.lab: l.setupStepLab,
    };
    final last = _step == steps.last;
    return Scaffold(
      appBar: AppBar(title: Text(l.setupTitle), leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => _go(-1), key: const Key('setup_back_icon'))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: progress,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.all(AppSizes.space12),
            child: Column(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      Expanded(
                        child: Container(
                          key: Key('step_${steps[i].name}'),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: steps[i] == _step ? AppColors.primary : AppColors.surface,
                            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                          ),
                          child: Text(
                            labels[steps[i]]!,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: steps[i] == _step ? AppColors.sea : AppColors.textSecondary),
                          ),
                        ),
                      ),
                      if (i < steps.length - 1) const SizedBox(width: AppSizes.space4),
                    ],
                  ],
                ),
                const SizedBox(height: AppSizes.space12),
                Expanded(child: SingleChildScrollView(child: Center(child: _content(context, l)))),
                const SizedBox(height: AppSizes.space8),
                if (last && !progress.energy.canStart(DateTime.now()))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.space4),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(l.setupEnergyNeeded, key: const Key('setup_no_energy'), style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold)),
                      const SizedBox(width: AppSizes.space8),
                      const EnergyBar(compact: true),
                    ]),
                  ),
                Row(
                  children: [
                    OutlinedButton(key: const Key('setup_back'), onPressed: () => _go(-1), child: Text(l.setupBack)),
                    const Spacer(),
                    FilledButton(key: Key(last ? 'setup_start' : 'setup_next'), onPressed: last && !progress.energy.canStart(DateTime.now()) ? null : () => _go(1), child: Text(last ? l.setupStart : l.setupNext)), // l10n-ok: test keys
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, AppLocalizations l) {
    final lang = Localizations.localeOf(context).languageCode;
    switch (_step) {
      case _Step.role:
        return Wrap(
          spacing: AppSizes.space12,
          runSpacing: AppSizes.space12,
          alignment: WrapAlignment.center,
          children: [
            _card(
              key: const Key('role_rogue'),
              iconId: 'tab_ai',
              title: l.setupRoleRogue,
              body: l.setupRoleRogueDesc,
              selected: !_config.isRescuer,
              onTap: () => setState(() => _config.role = 'rogue_ai'),
            ),
            _card(
              key: const Key('role_rescuer'),
              iconId: 'tab_control',
              title: l.setupRoleRescuer,
              body: l.setupRoleRescuerDesc,
              selected: _config.isRescuer,
              lockText: progress.rescuerUnlocked ? null : l.setupLockedRole,
              unlockKey: 'role:rescuer',
              onTap: () => setState(() => _config.role = 'rescuer'),
            ),
          ],
        );
      case _Step.type:
        final types = repo.aiTypes;
        return Wrap(
          spacing: AppSizes.space8,
          runSpacing: AppSizes.space8,
          alignment: WrapAlignment.center,
          children: [
            for (final t in types)
              _card(
                key: Key('type_${t['id']}'),
                iconId: 'type_${t['id']}',
                title: _t(t['name'], lang),
                body: '${_t(t['tagline'], lang)}\n${_t((t['rule'] as Map)['name'], lang)}: ${_t((t['rule'] as Map)['description'], lang)}', // l10n-ok: data text
                selected: _config.aiTypeId == t['id'],
                lockText: progress.isAiTypeUnlocked(t['id'] as String) || _config.trialTypeId == t['id'] ? null : l.setupLockedType,
                info: _config.trialTypeId == t['id'] && !progress.isAiTypeUnlocked(t['id'] as String) ? l.setupTrialOn : null,
                unlockKey: 'type:${t['id']}',
                trialTypeId: t['id'] as String,
                onTap: () => setState(() => _config.aiTypeId = t['id'] as String),
              ),
          ],
        );
      case _Step.difficulty:
        return Wrap(
          spacing: AppSizes.space12,
          runSpacing: AppSizes.space12,
          alignment: WrapAlignment.center,
          children: [
            for (final d in [
              ('normal', l.setupDiffNormal, l.setupDiffNormalDesc),
              ('hard', l.setupDiffHard, l.setupDiffHardDesc),
              ('expert', l.setupDiffExpert, l.setupDiffExpertDesc),
            ])
              _card(
                key: Key('diff_${d.$1}'),
                iconId: d.$1 == 'normal' ? 'research' : (d.$1 == 'hard' ? 'fast_forward' : 'energy'), // l10n-ok: icon ids
                title: d.$2,
                body: d.$3,
                selected: _config.difficulty == d.$1,
                onTap: () => setState(() => _config.difficulty = d.$1),
              ),
          ],
        );
      case _Step.name:
        if (_config.isRescuer) {
          return Column(
            children: [
              Text(l.setupAgencyName, key: const Key('agency_name'), style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSizes.space8),
              Text(l.setupAgencyNote, style: const TextStyle(color: AppColors.textSecondary)),
            ],
          );
        }
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('name_field'),
                  controller: _name,
                  maxLength: AiNames.maxLength,
                  decoration: InputDecoration(labelText: l.setupNameLabel, hintText: l.setupNameHint, border: const OutlineInputBorder()),
                  onChanged: (v) {
                    final s = AiNames.sanitize(v);
                    if (s != v) {
                      _name.value = TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
                    }
                  },
                ),
              ),
              const SizedBox(width: AppSizes.space8),
              OutlinedButton.icon(key: const Key('name_random'), onPressed: _randomName, icon: const SvgIcon('bubble', size: 18, color: AppColors.primary), label: Text(l.setupNameRandom)),
            ],
          ),
        );
      case _Step.lab:
        return _lab(context, l, lang);
    }
  }

  Widget _lab(BuildContext context, AppLocalizations l, String lang) {
    final nf = '${_config.labPicks.length}';
    return Column(
      children: [
        Text(l.setupLabHint, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: AppSizes.space4),
        Text(l.setupLabPicked(nf), key: const Key('lab_picked'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble)),
        const SizedBox(height: AppSizes.space8),
        for (final slot in repo.labSlots)
          Padding(
            key: Key('lab_slot_${slot['id']}'),
            padding: const EdgeInsets.only(bottom: AppSizes.space8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 88,
                  child: Row(children: [
                    SvgIcon(slot['icon'] as String, size: 18, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Expanded(child: Text(_t(slot['name'], lang), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall))),
                  ]),
                ),
                for (final o in (slot['options'] as List).cast<Map<String, dynamic>>())
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: _labOption(l, lang, slot['id'] as String, o))),
              ],
            ),
          ),
        Row(key: const Key('lab_borrow'), children: [
          const SvgIcon('bubble', size: 18, color: AppColors.bubble),
          const SizedBox(width: 6),
          if (_config.borrowedOptionId == null && !_borrowArmed)
            OutlinedButton(
              key: const Key('lab_borrow_ad'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
              onPressed: _adBusy || !MenuAds.available ? null : _borrowAd,
              child: Text(l.setupLabBorrow, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
            )
          else
            Expanded(
              child: Text(
                _config.borrowedOptionId != null ? l.setupBorrowUsed : l.setupBorrowPick,
                key: const Key('lab_borrow_state'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall, color: AppColors.bubble),
              ),
            ),
        ]),
      ],
    );
  }

  Widget _labOption(AppLocalizations l, String lang, String slotId, Map<String, dynamic> o) {
    final id = o['id'] as String;
    final owned = progress.isLabOptionOwned(id);
    final picked = _config.labPicks[slotId] == id;
    return InkWell(
      key: Key('lab_opt_$id'),
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      onTap: (!owned && !_borrowArmed && !picked)
          ? null
          : () => setState(() {
                if (picked) {
                  _config.labPicks.remove(slotId);
                  if (_config.borrowedOptionId == id) {
                    _config.borrowedOptionId = null; // giving the borrowed feature back keeps the watched ad usable
                    _borrowArmed = true;
                  }
                } else {
                  _config.labPicks[slotId] = id;
                  if (!owned) {
                    _config.borrowedOptionId = id;
                    _borrowArmed = false;
                  }
                }
              }),
      child: Container(
        padding: const EdgeInsets.all(AppSizes.space8),
        decoration: BoxDecoration(
          color: picked ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: picked ? AppColors.primary : AppColors.cardBorder, width: picked ? 2 : 1),
        ),
        child: Opacity(
          opacity: owned || _borrowArmed || picked ? 1 : 0.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_t(o['name'], lang), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall)),
              Text(_t(o['description'], lang), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(owned ? (picked ? '✓' : '') : '${l.setupLabLocked} · ${l.setupLabCost('${repo.labOptionCost(o)}')}', // l10n-ok: mark and ARB texts
                  style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.bubble)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _trialAd(String typeId) async {
    if (_adBusy) return;
    setState(() => _adBusy = true);
    final r = await MenuAds.run();
    if (!mounted) return;
    setState(() {
      _adBusy = false;
      if (r == MenuAdResult.granted) {
        _config.trialTypeId = typeId; // one trial per match: a new one replaces the previous
        _config.aiTypeId = typeId;
      }
    });
  }

  Future<void> _borrowAd() async {
    if (_adBusy) return;
    setState(() => _adBusy = true);
    final r = await MenuAds.run();
    if (!mounted) return;
    setState(() {
      _adBusy = false;
      if (r == MenuAdResult.granted) _borrowArmed = true;
    });
  }

  Widget _card({
    required Key key,
    required String iconId,
    required String title,
    required String body,
    required bool selected,
    required VoidCallback onTap,
    String? lockText,
    String? info,
    String? unlockKey,
    String? trialTypeId,
  }) {
    final l = AppLocalizations.of(context);
    final locked = lockText != null;
    return SizedBox(
      width: AppSizes.setupCardWidth,
      child: Container(
        padding: const EdgeInsets.all(AppSizes.space12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.18) : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: selected ? AppColors.primary : AppColors.cardBorder, width: selected ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              key: key,
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              onTap: locked ? null : onTap,
              child: Opacity(
                opacity: locked ? 0.6 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      SvgIcon(iconId, size: 30, color: selected ? AppColors.primary : AppColors.text),
                      const SizedBox(width: AppSizes.space8),
                      Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody))),
                      if (locked) const SvgIcon('lock', size: 18, color: AppColors.textMuted),
                    ]),
                    const SizedBox(height: AppSizes.space8),
                    Text(body, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.35)),
                    if (locked) ...[
                      const SizedBox(height: AppSizes.space8),
                      Text(lockText, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.warning, fontWeight: FontWeight.bold)),
                    ],
                    if (info != null) ...[
                      const SizedBox(height: AppSizes.space8),
                      Text(info, key: const Key('trial_on'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.bubble, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ),
            ),
            if (locked && unlockKey != null) ...[
              const SizedBox(height: AppSizes.space8),
              AdUnlockStrip(unlockKey: unlockKey),
              if (trialTypeId != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSizes.space4),
                  child: OutlinedButton(
                    key: Key('trial_$trialTypeId'),
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
                    onPressed: _adBusy || !MenuAds.available ? null : () => _trialAd(trialTypeId),
                    child: Text(l.setupTrial, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
