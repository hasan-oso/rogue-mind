import 'dart:async';
import 'package:flutter/material.dart';
import '../../ads/banner_slot.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/menu_ads.dart';
import '../../services/new_game_config.dart';
import '../../services/progress_service.dart';
import '../widgets/energy_bar.dart';
import '../widgets/glass_panel.dart';
import '../widgets/lab_board.dart';
import '../widgets/setup_widgets.dart';
import '../lesson/lesson.dart';
import '../widgets/unlock_row.dart';
import 'learn_chooser.dart';
import 'match_screen.dart';

/// The start sequence before a free-play match (docs/G11_SPEC.md section 2): role, type (AI role only), difficulty, the AI's
/// name, and the mandatory lab step. The empty map, the welcome window and the country choice follow inside the match.
/// G11i: glass panels drawn in code - big equal cards that fill the width, a big name field, and the lab as a drawing.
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

  bool _introOpen = false; // the "The rescuer is open" window is on screen

  GameRepository get repo => GameRepository.instance;
  ProgressService get progress => ProgressService.instance;

  @override
  void initState() {
    super.initState();
    progress.addListener(_checkRescuerIntro);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkRescuerIntro());
  }

  /// G11n: the first time the rescuer is open and the role card is on screen, one window advises the short lesson. It is marked as
  /// shown (and saved) the moment it opens, so it never comes back, even after a restart.
  void _checkRescuerIntro() {
    if (!mounted || _introOpen || _step != _Step.role || !progress.rescuerIntroDue) return;
    _introOpen = true;
    unawaited(progress.markRescuerIntroShown());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const _RescuerIntroCard(),
      ).then((learn) {
        _introOpen = false;
        if (learn == true && mounted) Navigator.of(context).pushReplacement(learnLessonRoute(context, LearnLesson.rescuer));
      });
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  List<_Step> get _steps => [
        _Step.role,
        if (!_config.isRescuer) _Step.type,
        _Step.difficulty,
        _Step.name,
        _Step.lab,
      ];

  @override
  void dispose() {
    progress.removeListener(_checkRescuerIntro);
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
    // G17: with the keyboard up (the name step) the screen gives the field all the room: no banner, and the field and the random button
    // share one row, so the field is always above the keyboard
    final keyboard = _step == _Step.name && MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SetupBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: progress,
            builder: (context, _) => Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.space16, AppSizes.space8, AppSizes.space16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(key: const Key('setup_back_icon'), icon: const Icon(Icons.arrow_back, color: AppColors.text), onPressed: () => _go(-1)),
                      Text(l.setupTitle, style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, color: AppColors.text)),
                      const SizedBox(width: AppSizes.space16),
                      for (var i = 0; i < steps.length; i++) ...[
                        Expanded(
                          child: GestureDetector(
                            // G18: the pills answer the first touch (a step is reached by touching its name)
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              final target = steps[i];
                              if (target != _step) setState(() => _step = target);
                            },
                            child: Container(
                            key: Key('step_${steps[i].name}'),
                            constraints: const BoxConstraints(minHeight: 40),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: steps[i] == _step ? AppColors.primary : Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                              border: Border.all(color: steps[i] == _step ? AppColors.primary : Colors.white.withValues(alpha: 0.15)),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown, // G17: the step name is never cut: it shrinks to the pill
                              child: Text(
                                labels[steps[i]]!,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: steps[i] == _step ? AppColors.sea : AppColors.textSecondary),
                              ),
                            ),
                          ),
                          ),
                        ),
                        if (i < steps.length - 1) const SizedBox(width: AppSizes.space4),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSizes.space8),
                  Expanded(child: _content(context, l, keyboard)),
                  if (!last || _step != _Step.lab) const SizedBox(height: AppSizes.space8),
                  if (_step != _Step.lab)
                    Row(
                      children: [
                        OutlinedButton(key: const Key('setup_back'), onPressed: () => _go(-1), child: Text(l.setupBack)),
                        const Spacer(),
                        FilledButton(key: const Key('setup_next'), onPressed: () => _go(1), child: Text(l.setupNext)),
                      ],
                    )
                  else
                    Align(alignment: AlignmentDirectional.centerStart, child: OutlinedButton(key: const Key('setup_back'), onPressed: () => _go(-1), child: Text(l.setupBack))),
                  if (!keyboard) const BannerSlot(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Equal cards that fill the width (a row), as tall as the screen allows up to [maxHeight].
  Widget _row(List<Widget> cards, {double maxHeight = 360}) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSizes.space12),
                Expanded(child: cards[i]),
              ],
            ],
          ),
        ),
      );

  /// G17: the type whose details the type step shows (the chosen one unless the player looks at a locked one).
  String? _viewType;

  Widget _content(BuildContext context, AppLocalizations l, [bool keyboard = false]) {
    final lang = Localizations.localeOf(context).languageCode;
    switch (_step) {
      case _Step.role:
        return _row([
          SetupCard(
            key: const Key('role_rogue'),
            iconId: 'tab_ai',
            title: l.setupRoleRogue,
            body: l.setupRoleRogueDesc,
            lines: [l.setupRoleRogueL1, l.setupRoleRogueL2, l.setupRoleRogueL3],
            selected: !_config.isRescuer,
            accent: AppColors.secondary,
            onTap: () => setState(() => _config.role = 'rogue_ai'),
          ),
          SetupCard(
            key: const Key('role_rescuer'),
            iconId: 'tab_control',
            title: l.setupRoleRescuer,
            body: l.setupRoleRescuerDesc,
            lines: [l.setupRoleRescuerL1, l.setupRoleRescuerL2, l.setupRoleRescuerL3],
            selected: _config.isRescuer,
            lockText: progress.rescuerUnlocked ? null : l.setupLockedRole,
            footer: progress.rescuerUnlocked ? null : const AdUnlockStrip(unlockKey: 'role:rescuer'),
            onTap: () => setState(() => _config.role = 'rescuer'),
          ),
        ]);
      case _Step.type:
        final types = repo.aiTypes;
        bool lockedType(String id) => !(progress.isAiTypeUnlocked(id) || _config.trialTypeId == id);
        // G17: a row of six small chips (icon + name) and, under it, the details of the viewed type with the whole width for its text
        final viewId = _viewType ?? _config.aiTypeId;
        final view = types.firstWhere((t) => t['id'] == viewId, orElse: () => types.first);
        final vid = view['id'] as String;
        final vLocked = lockedType(vid);
        final rule = view['rule'] as Map<String, dynamic>?;
        return Column(
          children: [
            SizedBox(
              height: 92,
              child: Row(children: [
                for (var i = 0; i < types.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSizes.space8),
                  Expanded(
                    child: TypeChip(
                      key: Key('type_${types[i]['id']}'),
                      iconId: 'type_${types[i]['id']}',
                      title: _t(types[i]['name'], lang),
                      selected: _config.aiTypeId == types[i]['id'],
                      viewed: vid == types[i]['id'],
                      locked: lockedType(types[i]['id'] as String),
                      onTap: () => setState(() {
                        _viewType = types[i]['id'] as String;
                        if (!lockedType(types[i]['id'] as String)) _config.aiTypeId = types[i]['id'] as String;
                      }),
                    ),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: AppSizes.space8),
            Expanded(
              child: GlassPanel(
                key: const Key('type_detail'),
                selected: _config.aiTypeId == vid,
                dim: vLocked,
                accent: AppColors.primary,
                padding: const EdgeInsets.all(AppSizes.space12),
                child: LayoutBuilder(
                  builder: (context, box) => FittedBox(
                    key: const Key('type_detail_fit'),
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.topStart,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_t(view['name'], lang), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontTitle, color: AppColors.text)),
                                const SizedBox(height: AppSizes.space4),
                                Text(_t(view['tagline'], lang), style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.textSecondary, height: 1.35)),
                                if (rule != null) ...[
                                  const SizedBox(height: AppSizes.space8),
                                  Text(_t(rule['name'], lang), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall, color: AppColors.bubble)),
                                  Text(_t(rule['description'], lang), style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.text, height: 1.35)),
                                ],
                                if (vLocked) ...[
                                  const SizedBox(height: AppSizes.space8),
                                  Text(l.setupLockedType, style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.warning, fontWeight: FontWeight.bold)),
                                ],
                                if (_config.trialTypeId == vid && !progress.isAiTypeUnlocked(vid)) ...[
                                  const SizedBox(height: AppSizes.space4),
                                  Text(l.setupTrialOn, key: const Key('trial_on'), style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.bubble, fontWeight: FontWeight.bold)),
                                ],
                              ],
                            ),
                          ),
                          if (vLocked) ...[
                            const SizedBox(width: AppSizes.space12),
                            Expanded(flex: 2, child: _typeFooter(vid)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      case _Step.difficulty:
        final diffs = [
          ('normal', l.setupDiffNormal, l.setupDiffNormalDesc, [l.setupDiffNormalL1, l.setupDiffNormalL2, l.setupDiffNormalL3], 'research'),
          ('hard', l.setupDiffHard, l.setupDiffHardDesc, [l.setupDiffHardL1, l.setupDiffHardL2, l.setupDiffHardL3], 'fast_forward'),
          ('expert', l.setupDiffExpert, l.setupDiffExpertDesc, [l.setupDiffExpertL1, l.setupDiffExpertL2, l.setupDiffExpertL3], 'energy'),
        ];
        return _row([
          for (final d in diffs)
            SetupCard(
              key: Key('diff_${d.$1}'),
              iconId: d.$5,
              title: d.$2,
              body: d.$3,
              lines: d.$4,
              selected: _config.difficulty == d.$1,
              accent: d.$1 == 'normal' ? AppColors.success : (d.$1 == 'hard' ? AppColors.bubble : AppColors.warning),
              onTap: () => setState(() => _config.difficulty = d.$1),
            ),
        ]);
      case _Step.name:
        if (_config.isRescuer) {
          return Center(
            child: GlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space32, vertical: AppSizes.space24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.setupAgencyName, key: const Key('agency_name'), style: const TextStyle(fontSize: AppSizes.fontDisplay, fontWeight: FontWeight.bold, color: AppColors.text)),
                  const SizedBox(height: AppSizes.space8),
                  Text(l.setupAgencyNote, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            ),
          );
        }
        final nameField = TextField(
          key: const Key('name_field'),
          controller: _name,
          maxLength: AiNames.maxLength,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: keyboard ? 24 : 30, fontWeight: FontWeight.bold, color: AppColors.text),
          decoration: InputDecoration(
            hintText: l.setupNameHint,
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: keyboard ? 20 : 24),
            filled: true,
            fillColor: Colors.black.withValues(alpha: 0.25),
            counterText: '',
            isDense: keyboard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium), borderSide: const BorderSide(color: AppColors.primary)),
          ),
          onChanged: (v) {
            final s = AiNames.sanitize(v);
            if (s != v) {
              _name.value = TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
            }
          },
        );
        final randomButton = OutlinedButton.icon(
          key: const Key('name_random'),
          onPressed: _randomName,
          icon: const SvgIcon('bubble', size: 20, color: AppColors.bubble),
          label: Text(l.setupNameRandom),
          style: OutlinedButton.styleFrom(minimumSize: Size(keyboard ? 160 : 220, 48), foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
        );
        return Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: GlassPanel(
                padding: EdgeInsets.symmetric(horizontal: AppSizes.space24, vertical: keyboard ? AppSizes.space8 : AppSizes.space16),
                child: keyboard
                    ? Row(children: [Expanded(child: nameField), const SizedBox(width: AppSizes.space12), randomButton])
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l.setupNameLabel, style: const TextStyle(fontSize: AppSizes.fontBody, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                          const SizedBox(height: AppSizes.space8),
                          nameField,
                          const SizedBox(height: AppSizes.space12),
                          randomButton,
                        ],
                      ),
              ),
            ),
          ),
        );
      case _Step.lab:
        return _lab(context, l, lang);
    }
  }

  /// The footer of a locked type card: unlock by ads, or a trial by one ad.
  Widget _typeFooter(String typeId) {
    final l = AppLocalizations.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      AdUnlockStrip(unlockKey: 'type:$typeId'),
      Padding(
        padding: const EdgeInsets.only(top: AppSizes.space4),
        child: OutlinedButton(
          key: Key('trial_$typeId'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble), visualDensity: VisualDensity.compact),
          onPressed: _adBusy || !MenuAds.available ? null : () => _trialAd(typeId),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.setupTrial, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold))),
        ),
      ),
    ]);
  }

  Widget _lab(BuildContext context, AppLocalizations l, String lang) {
    final all = [for (final s in repo.labSlots) ...(s['options'] as List).cast<Map<String, dynamic>>()];
    final owned = all.where((o) => progress.isLabOptionOwned(o['id'] as String)).length;
    final canStart = progress.energy.canStart(DateTime.now());
    return LabBoard(
      slots: repo.labSlots,
      lang: lang,
      role: _config.role,
      picks: _config.labPicks,
      isOwned: progress.isLabOptionOwned,
      costOf: repo.labOptionCost,
      borrowArmed: _borrowArmed,
      discovered: all.isEmpty ? 0 : 100.0 * owned / all.length,
      onPick: _pickOption,
      borrowStrip: Row(key: const Key('lab_borrow'), children: [
        const SvgIcon('bubble', size: 18, color: AppColors.bubble),
        const SizedBox(width: 6),
        if (_config.borrowedOptionId == null && !_borrowArmed)
          Expanded(
            child: OutlinedButton(
              key: const Key('lab_borrow_ad'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
              onPressed: _adBusy || !MenuAds.available ? null : _borrowAd,
              child: Text(l.setupLabBorrow, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
            ),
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
      startButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!canStart)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.space4),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Text(l.setupEnergyNeeded, key: const Key('setup_no_energy'), style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold, fontSize: AppSizes.fontCaption))),
                const SizedBox(width: AppSizes.space8),
                const EnergyBar(compact: true),
              ]),
            ),
          FilledButton(
            key: const Key('setup_start'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), textStyle: (Theme.of(context).textTheme.labelLarge ?? const TextStyle()).copyWith(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold)), // G11k: keeps the theme's font
            onPressed: canStart ? () => _go(1) : null,
            child: Text(l.setupStart),
          ),
        ],
      ),
    );
  }

  /// A tap on an option in a slot: pick it, give it back, or borrow it (a feature the player does not own, after the ad).
  void _pickOption(String slotId, Map<String, dynamic> o) {
    final id = o['id'] as String;
    final owned = progress.isLabOptionOwned(id);
    final picked = _config.labPicks[slotId] == id;
    setState(() {
      if (picked) {
        _config.labPicks.remove(slotId);
        if (_config.borrowedOptionId == id) {
          _config.borrowedOptionId = null; // giving the borrowed feature back keeps the watched ad usable
          _borrowArmed = true;
        }
      } else {
        final before = _config.labPicks[slotId];
        if (before != null && before == _config.borrowedOptionId) {
          _config.borrowedOptionId = null; // the borrowed one was replaced: the ad is usable again
          _borrowArmed = true;
        }
        _config.labPicks[slotId] = id;
        if (!owned) {
          _config.borrowedOptionId = id;
          _borrowArmed = false;
        }
      }
    });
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
}

/// "The rescuer is open" (G11n): shown once; Learn starts the rescuer's lesson, Play directly closes the window.
class _RescuerIntroCard extends StatelessWidget {
  const _RescuerIntroCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Material(
        key: const Key('rescuer_intro'),
        color: AppColors.surfaceElevated,
        elevation: 10,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          constraints: const BoxConstraints(maxWidth: AppSizes.eventDialogMaxWidth),
          padding: const EdgeInsets.all(AppSizes.space16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.primary.withValues(alpha: 0.7))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.learnOpenTitle, style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, color: AppColors.text)),
              const SizedBox(height: AppSizes.space8),
              Text(l.learnOpenBody, style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.textSecondary, height: 1.45)),
              const SizedBox(height: AppSizes.space12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSizes.space8,
                runSpacing: AppSizes.space8,
                children: [
                  OutlinedButton(key: const Key('rescuer_intro_play'), onPressed: () => Navigator.of(context).pop(false), child: Text(l.learnOpenPlay)),
                  FilledButton(key: const Key('rescuer_intro_learn'), onPressed: () => Navigator.of(context).pop(true), child: Text(l.learnOpenLearn)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
