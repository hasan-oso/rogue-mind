import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/map/world_map.dart';

/// G11b: renders the new world map in Arabic to docs/ref/g11_map_ar.png - Earth picture, hidden regions darkened, tint by
/// AI presence and oversight, faint borders, fibre, sea cables with landing points and pulses, three satellites, short
/// names (zoomed out) and bubbles pinned on the centres of breached regions only.
/// Labels use a system Arabic-capable font under a test-only family (flutter_test would otherwise draw boxes).
void main() {
  testWidgets('Render the G11b map in Arabic to docs/ref/g11_map_ar.png', (tester) async {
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
    final network = jsonDecode(File('data/network.json').readAsStringSync()) as Map<String, dynamic>;
    final regions = (world['regions'] as List).map((r) => RegionState.fromJson(r as Map<String, dynamic>)).toList();

    // a mid-match picture: the AI is strong in a few regions (breached), oversight is high elsewhere, a few regions are still hidden
    const presence = {'amavi': 72.0, 'mitlan': 66.0, 'haldis': 58.0, 'baskoy': 44.0, 'yelvane': 31.0, 'marrabel': 22.0, 'zorane': 18.0};
    const breachedIds = ['amavi', 'mitlan', 'haldis'];
    for (var i = 0; i < regions.length; i++) {
      final r = regions[i];
      r
        ..isRevealed = i % 6 != 5 || presence.containsKey(r.id)
        ..aiPresence = presence[r.id] ?? 0
        ..oversight = presence.containsKey(r.id) ? 12.0 : ((i * 17) % 60).toDouble();
    }

    tester.view.physicalSize = WorldGeometry.size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // the Earth picture and the satellite glyph decode / read for real, outside fake async
    await tester.runAsync(() async {
      await WorldImage.load();
      await SvgIcons.load('satellite');
    });
    expect(WorldImage.image, isNotNull, reason: 'assets/map/blue_marble.jpg must decode');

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
                networkData: network,
                role: 'rescuer',
                bubbles: [
                  for (final id in breachedIds) Bubble(id: 'breach_$id', regionId: id, isAlert: false, value: 1, remainingDays: 6),
                ],
                labelFontFamily: 'MapTestArabic',
              ),
            ),
          ),
        ),
      ),
    );
    // let the label prebake finish, the animation advance a little (pulses, satellites) and the picture settle
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.6);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/g11_map_ar.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File('docs/ref/g11_map_ar.png').lengthSync(), greaterThan(100000));
  });
}
