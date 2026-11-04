import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engine/engine.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_map.dart';

/// Renders the final world map in Arabic to docs/ref/world_map_ar.png so names and borders can be checked by eye.
/// Labels use a system Arabic-capable font (Tahoma/Segoe UI) under a test-only family: flutter_test would otherwise draw boxes.
void main() {
  testWidgets('Render the Arabic world map to docs/ref/world_map_ar.png', (tester) async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf', '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf']
        .map(File.new)
        .firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) {
      markTestSkipped('no Arabic-capable system font found');
      return;
    }
    final loader = FontLoader('MapTestArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())));
    await loader.load();

    final world = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
    final regions = (world['regions'] as List).map((r) => RegionState.fromJson(r as Map<String, dynamic>)).toList();
    for (var i = 0; i < regions.length; i++) {
      regions[i]
        ..isRevealed = i % 7 != 3
        ..aiPresence = ((i * 11) % 80).toDouble()
        ..oversight = ((i * 17) % 70).toDouble();
    }

    tester.view.physicalSize = WorldGeometry.size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: WorldGeometry.size.width,
              height: WorldGeometry.size.height,
              child: WorldMapWidget(
                regions: regions,
                worldData: world,
                role: 'rescuer',
                bubbles: [Bubble(id: 'b1', regionId: regions[0].id, isAlert: false, value: 5, remainingDays: 4)],
                selectedRegionId: regions[2].id,
                labelFontFamily: 'MapTestArabic',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.6);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/world_map_ar.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File('docs/ref/world_map_ar.png').existsSync(), isTrue);
  });
}
