import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/ui/widgets/abilities_sheet.dart';

void main() {
  testWidgets('AbilitiesSheet renders without error', (tester) async {
    final abilitiesJson = jsonDecode(File('data/abilities_rescuer.json').readAsStringSync()) as Map<String, dynamic>;
    final abilitiesList = (abilitiesJson['abilities'] as List).cast<Map<String, dynamic>>();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: AbilitiesSheet(
            role: 'rescuer',
            abilities: abilitiesList,
            ownedAbilities: {'res_01'},
            points: 25.0,
            onBuyAbility: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AbilitiesSheet), findsOneWidget);
  });
}

