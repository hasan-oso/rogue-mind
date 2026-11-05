import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:engine/engine.dart';
import 'package:zerooversight/ui/widgets/abilities_sheet.dart';
import 'package:zerooversight/ui/widgets/region_sheet.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => GameRepository.instance.loadAll());

  testWidgets('Render all key screens to PNG', (tester) async {
    final abilitiesJson = jsonDecode(File('data/abilities_rescuer.json').readAsStringSync()) as Map<String, dynamic>;
    final abilitiesList = (abilitiesJson['abilities'] as List).cast<Map<String, dynamic>>();

    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // 1. Abilities Sheet
    final keyAbilities = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ar'),
        home: Scaffold(
          body: RepaintBoundary(
            key: keyAbilities,
            child: SizedBox(
              width: 1280,
              height: 720,
              child: AbilitiesSheet(
                role: 'rescuer',
                abilities: abilitiesList,
                ownedAbilities: const {'r_res_1'},
                points: 35.0,
                onBuyAbility: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final boundary = keyAbilities.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/snap_06_abilities_matrix.png').writeAsBytesSync(byteData!.buffer.asUint8List());
    });

    // 2. Match Result Screen (Victory)
    final keyResult = GlobalKey();
    final matchState = MatchState(
      scenarioId: 's1_first_signal',
      difficulty: 'normal',
      role: 'rescuer',
      seed: 42,
      rng: Rng(42),
      globalVars: GlobalVars(),
      regions: {},
      labEffects: LabEffects(),
      day: 78,
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ar'),
        home: Scaffold(
          body: RepaintBoundary(
            key: keyResult,
            child: SizedBox(
              width: 1280,
              height: 720,
              child: MatchResultScreen(
                scenarioId: 's1_first_signal',
                difficulty: 'normal',
                endingId: 'win',
                finalState: matchState,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final boundary = keyResult.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/snap_10_match_result.png').writeAsBytesSync(byteData!.buffer.asUint8List());
    });

    // 3. Region Detail Sheet
    final keyRegion = GlobalKey();
    final region = RegionState(
      id: 'oskary',
      name: 'أوسكاري',
      continent: 'africa',
      tags: ['research_cluster'],
      compute: 72,
      connectivity: 82,
      pop: 4,
      col: 1,
      row: 0,
      isRevealed: true,
      aiPresence: 35.0,
      oversight: 65.0,
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ar'),
        home: Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: Stack(
            children: [
              Positioned(
                bottom: 20,
                left: 20,
                child: RepaintBoundary(
                  key: keyRegion,
                  child: SizedBox(
                    width: 1120,
                    height: 360,
                    child: RegionSheet(
                      region: region,
                      role: 'rescuer',
                      status: 'alert',
                      actions: const [],
                      neighbors: [
                        RegionState(id: 'veldra', name: 'فيلدرا', continent: 'africa', tags: ['compute_hub'], compute: 92, connectivity: 88, pop: 5, col: 0, row: 0, isRevealed: true),
                      ],
                      airClosed: false,
                      seaClosed: true,
                      borderClosed: false,
                      onClose: () {},
                      onPerform: (_) {},
                      onSelectNeighbor: (_) {},
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final boundary = keyRegion.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/snap_04_region_sheet.png').writeAsBytesSync(byteData!.buffer.asUint8List());
    });
  });
}
