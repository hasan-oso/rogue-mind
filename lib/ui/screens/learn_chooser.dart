import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/new_game_config.dart';
import '../lesson/lesson.dart';
import '../lesson/lesson_plans.dart';
import '../widgets/setup_widgets.dart';
import 'match_screen.dart';

/// The route of a lesson (G12a): an interactive spotlight lesson played in a short real match with a fixed seed - no energy, never
/// saved, no ad, nothing counts toward progress, and starting the rescuer's lesson does not open the role. The match begins on the
/// map where the player chooses the start country (no welcome window): the lesson's first step points at it.
Route<void> learnLessonRoute(BuildContext context, LearnLesson lesson) {
  final seed = LessonPlans.seedOf(lesson);
  final NewGameConfig config;
  if (lesson == LearnLesson.rescuer) {
    config = NewGameConfig(
      role: 'rescuer',
      difficulty: 'normal',
      aiName: AppLocalizations.of(context).setupAgencyName,
    );
  } else {
    final parts = (GameRepository.instance.aiTypesRaw['nameParts'] as Map).cast<String, dynamic>();
    config = NewGameConfig(
      role: 'rogue_ai',
      aiTypeId: 'chat',
      difficulty: 'normal',
      aiName: AiNames.random(parts, seed),
    );
  }
  return MaterialPageRoute<void>(
    builder: (_) => MatchScreen(
      scenarioId: config.scenarioId,
      difficulty: 'normal',
      seed: seed,
      setup: config,
      learn: true,
      learnLesson: lesson,
      startSequence: false,
      askStartRegion: true,
    ),
  );
}

/// What "Learn" opens: two big equal glass cards, the AI's lesson and the rescuer's. The rescuer's lesson is free to everyone, even
/// before the role is open.
class LearnChooserScreen extends StatelessWidget {
  const LearnChooserScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SetupBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.space16,
              AppSizes.space8,
              AppSizes.space16,
              AppSizes.space16,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      key: const Key('learn_back'),
                      icon: const Icon(Icons.arrow_back, color: AppColors.text),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Text(
                      l.menuLearn,
                      style: const TextStyle(
                        fontSize: AppSizes.fontTitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(width: AppSizes.space16),
                    Expanded(
                      child: Text(
                        l.learnChooserHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppSizes.fontBodySmall,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.space8),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight: 260,
                      ), // like the setup cards: not a tall empty slab
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: SetupCard(
                              key: const Key('learn_card_ai'),
                              iconId: 'tab_ai',
                              title: l.learnCardAiTitle,
                              body: l.learnCardAiBody,
                              selected: false,
                              accent: AppColors.secondary,
                              onTap: () =>
                                  Navigator.of(context).pushReplacement(
                                    learnLessonRoute(context, LearnLesson.ai),
                                  ),
                            ),
                          ),
                          const SizedBox(width: AppSizes.space16),
                          Expanded(
                            child: SetupCard(
                              key: const Key('learn_card_rescuer'),
                              iconId: 'tab_control',
                              title: l.learnCardRescuerTitle,
                              body: l.learnCardRescuerBody,
                              selected: false,
                              onTap: () =>
                                  Navigator.of(context).pushReplacement(
                                    learnLessonRoute(
                                      context,
                                      LearnLesson.rescuer,
                                    ),
                                  ),
                            ),
                          ),
                        ],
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
}
