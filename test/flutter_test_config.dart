import 'dart:async';

import 'package:zerooversight/ui/lesson/lesson.dart';

/// G18: the settle time of a lesson step's button (450 ms against a stray tap) is off in the tests, which tap at once; test/ui/g18_test.dart
/// turns it on to test it.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LessonController.settleMs = 0;
  await testMain();
}
