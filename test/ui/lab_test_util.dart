import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/services/game_repository.dart';

/// G11i: the lab step is a drawing; an option is only on screen once its slot is open. This opens the slot of [optionId] (closing
/// another slot's options first) and taps the option.
///
/// G11k: the options open beside their slot, so another slot's panel is closed by tapping that slot again (it stays lit above the
/// dimmed board) rather than by a tap on a corner of the board that the panel might cover.
Future<void> tapLabOption(WidgetTester tester, String optionId) async {
  final repo = GameRepository.instance;
  final slot = repo.labSlots.firstWhere((s) => (s['options'] as List).any((o) => o['id'] == optionId));
  final slotId = slot['id'] as String;
  if (find.byKey(Key('lab_opt_$optionId')).evaluate().isEmpty) {
    for (final s in repo.labSlots) {
      if (find.byKey(Key('lab_options_${s['id']}')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(Key('lab_slot_${s['id']}')));
        await tester.pump();
      }
    }
    await tester.tap(find.byKey(Key('lab_slot_$slotId')));
    await tester.pump();
  }
  await tester.tap(find.byKey(Key('lab_opt_$optionId')));
  await tester.pump();
}
