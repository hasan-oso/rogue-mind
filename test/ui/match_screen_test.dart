import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/widgets/abilities_sheet.dart';
import 'package:zerooversight/ui/widgets/adversary_sheet.dart';
import 'package:zerooversight/ui/widgets/news_log_sheet.dart';
import 'package:zerooversight/ui/widgets/news_ticker_bar.dart';
import 'package:zerooversight/ui/widgets/region_sheet.dart';
import 'package:zerooversight/ui/widgets/world_sheet.dart';

/// A13 item 3: the match is one screen (map + top bar + ticker + three bottom buttons) and the sheets open from it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // G10c: these tests are about the screen itself, not the guided first match
    await ProgressService.instance.setTutorialDone();
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  Future<void> pumpMatch(WidgetTester tester, {String lang = 'en'}) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const MatchScreen(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 7, askStartRegion: false, introZoom: false),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> closeTopRoute(WidgetTester tester) async {
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
  }

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: three bottom buttons open abilities, world and adversary sheets', (tester) async {
      await pumpMatch(tester, lang: lang);

      expect(find.byKey(const Key('btn_abilities')), findsOneWidget);
      expect(find.byKey(const Key('btn_world')), findsOneWidget);
      expect(find.byKey(const Key('btn_adversary')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_abilities')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AbilitiesSheet), findsOneWidget);
      await closeTopRoute(tester);

      await tester.tap(find.byKey(const Key('btn_world')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(WorldSheet), findsOneWidget);
      await closeTopRoute(tester);

      await tester.tap(find.byKey(const Key('btn_adversary')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AdversarySheet), findsOneWidget);
      await closeTopRoute(tester);

      await leave(tester);
    });
  }

  matchScreenshot();

  testWidgets('tapping the ticker opens the news log', (tester) async {
    await pumpMatch(tester);
    await tester.tap(find.byType(NewsTickerBar));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NewsLogSheet), findsOneWidget);
    await closeTopRoute(tester);
    await leave(tester);
  });

  testWidgets('tapping a region on the map opens the region bottom sheet with its tags and neighbours', (tester) async {
    await pumpMatch(tester);

    final world = GameRepository.instance.regionsRaw;
    final geo = WorldGeometry.fromJson(world);
    // The map is fitted to its viewport (the whole screen) and centred: tap the label anchor of the first region.
    final first = (world['regions'] as List).first as Map<String, dynamic>;
    final anchor = geo.regions[first['id'] as String]!.centroid;
    final fit = (1280 / WorldGeometry.size.width) < (720 / WorldGeometry.size.height)
        ? 1280 / WorldGeometry.size.width
        : 720 / WorldGeometry.size.height;
    final dx = (1280 - WorldGeometry.size.width * fit) / 2;
    final dy = (720 - WorldGeometry.size.height * fit) / 2;
    // SafeArea in tests is zero; the map fills the stack from (0,0).
    await tester.tapAt(Offset(dx + anchor.dx * fit, dy + anchor.dy * fit));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(RegionSheet), findsOneWidget);

    await tester.tapAt(const Offset(640, 20)); // barrier tap closes the bottom sheet
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(RegionSheet), findsNothing);
    await leave(tester);
  });
}

/// Writes docs/ref/snap_match_screen_ar.png (layout check of the single match screen in Arabic).
void matchScreenshot() {
  testWidgets('Render the Arabic match screen to docs/ref/snap_match_screen_ar.png', (tester) async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf']
        .map(File.new)
        .firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) {
      markTestSkipped('no Arabic-capable system font found');
      return;
    }
    final loader = FontLoader('MatchTestArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())));
    await loader.load();
    WorldMapWidget.defaultLabelFontFamily = 'MatchTestArabic';
    addTearDown(() => WorldMapWidget.defaultLabelFontFamily = null);

    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'MatchTestArabic')),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RepaintBoundary(
          key: key,
          child: const MatchScreen(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 7, askStartRegion: false, introZoom: false),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/snap_match_screen_ar.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    await tester.pumpWidget(const SizedBox());
  });
}
