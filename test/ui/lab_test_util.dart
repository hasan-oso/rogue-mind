import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/services/game_repository.dart';

/// G11i: the lab step is a drawing; an option is only on screen once its slot is open. This opens the slot of [optionId] (closing
/// another slot's options first) and taps the option.
Future<void> tapLabOption(WidgetTester tester, String optionId) async {
  final slot = GameRepository.instance.labSlots.firstWhere((s) => (s['options'] as List).any((o) => o['id'] == optionId));
  final slotId = slot['id'] as String;
  if (find.byKey(Key('lab_opt_$optionId')).evaluate().isEmpty) {
    final open = find.byWidgetPredicate((w) => w.key.toString().contains('lab_options_'));
    if (open.evaluate().isNotEmpty) {
      await tester.tapAt(tester.getTopLeft(find.byKey(const Key('lab_board'))) + const Offset(6, 6)); // the scrim closes it
      await tester.pump();
    }
    await tester.tap(find.byKey(Key('lab_slot_$slotId')));
    await tester.pump();
  }
  await tester.tap(find.byKey(Key('lab_opt_$optionId')));
  await tester.pump();
}
