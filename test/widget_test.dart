import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/main.dart';

void main() {
  testWidgets('app starts and shows the TEST ADS ribbon in test mode', (tester) async {
    await tester.pumpWidget(const ZeroOversightApp());
    expect(find.text('Zero Oversight'), findsOneWidget);
    expect(find.byType(Banner), findsOneWidget);
    expect(TestAdsBanner.visible, isTrue);
  });
}
