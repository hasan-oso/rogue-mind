import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:engine/engine.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_painter.dart';

/// G11a mock screens (docs/G11_SPEC.md): the layout of the match screen of each role in Arabic, drawn with throw-away
/// widgets that live only in this test (no game code). The map is the current world painter, standing in for the satellite
/// image. Writes docs/ref/g11_mock_rogue_ar.png and docs/ref/g11_mock_rescuer_ar.png (2280x1080).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await GameRepository.instance.loadAll();
  });

  Future<bool> loadFont() async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf']
        .map(File.new)
        .firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) return false;
    final loader = FontLoader('G11MockArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())));
    await loader.load();
    // flutter_test draws icons as boxes: load the SDK's icon font so the mock shows real icons
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      final il = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
      await il.load();
    }
    return true;
  }

  Widget glass(Widget child, {EdgeInsets padding = const EdgeInsets.all(8), double radius = 10, Color? border}) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xCC0B1626),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: border ?? const Color(0x5538BDF8)),
        ),
        child: child,
      );

  Widget label(String t, {double size = 12, Color color = AppColors.text, FontWeight w = FontWeight.w600, bool ltr = false}) =>
      Text(t, textDirection: ltr ? TextDirection.ltr : null, style: TextStyle(fontSize: size, color: color, fontWeight: w, height: 1.25));

  /// The map: current world painter, scaled to cover the screen.
  Widget map(List<RegionState> regions, String selected) {
    final geo = WorldGeometry.fromJson(GameRepository.instance.regionsRaw);
    final labels = WorldLabelCache(fontFamily: 'G11MockArabic');
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: WorldGeometry.size.width,
        height: WorldGeometry.size.height,
        child: CustomPaint(
          painter: WorldStaticPainter(
            geometry: geo,
            regions: regions,
            selectedRegionId: selected,
            lang: 'ar',
            textDirection: TextDirection.rtl,
            labels: labels,
            zoomedIn: false,
          ),
        ),
      ),
    );
  }

  Widget bubble(double x, double y, String t, {Color color = AppColors.bubble}) => Positioned(
        left: x,
        top: y,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 10, spreadRadius: 3)],
          ),
          child: Text(t, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.sea)),
        ),
      );

  Widget bigButton(String t, IconData icon, Color c) => Expanded(
        child: Container(
          height: 50,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xE60B1626),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c, width: 1.6),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [Icon(icon, color: c, size: 22), const SizedBox(width: 8), label(t, size: 17, color: c, w: FontWeight.bold)],
          ),
        ),
      );

  Widget speedBar(bool x2Locked) => glass(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.pause, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            label('×1', color: AppColors.primary, ltr: true),
            const SizedBox(width: 8),
            Icon(Icons.lock, size: 12, color: AppColors.textMuted),
            label('×2', color: AppColors.textMuted, ltr: true),
            const SizedBox(width: 8),
            Icon(Icons.lock, size: 12, color: AppColors.textMuted),
            label('×4', color: AppColors.textMuted, ltr: true),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(color: AppColors.bubble, borderRadius: BorderRadius.circular(3)),
              child: const Text('إعلان', style: TextStyle(fontSize: 9, color: AppColors.sea, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      );

  Widget infoBar(List<(String, String, Color)> cells) => glass(
        Row(
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              if (i > 0) Container(width: 1, height: 34, color: const Color(0x3338BDF8)),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [label(cells[i].$1, size: 10, color: AppColors.textSecondary), label(cells[i].$2, size: 15, color: cells[i].$3, w: FontWeight.bold, ltr: RegExp(r'^[0-9 /]+$').hasMatch(cells[i].$2))],
                ),
              ),
            ],
          ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      );

  Widget banner() => Container(
        height: 30,
        margin: const EdgeInsets.symmetric(horizontal: 90, vertical: 8), // reserved strip: >= 8 dp from every tappable element (D90)
        alignment: Alignment.center,
        decoration: BoxDecoration(color: const Color(0xFF263238), borderRadius: BorderRadius.circular(4), border: Border.all(color: const Color(0xFF546E7A))),
        child: label('بانر إعلاني (تجريبي)', size: 11, color: AppColors.textMuted),
      );

  Widget ticker(String text) => Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        color: const Color(0xE6070F1A),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: const Color(0xFFD32F2F), borderRadius: BorderRadius.circular(3)),
              child: label('عاجل', size: 10, color: Colors.white, w: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            Expanded(child: label(text, size: 12)),
          ],
        ),
      );

  Future<void> shoot(WidgetTester tester, {required String file, required Widget screen}) async {
    tester.view.physicalSize = const Size(2280, 1080);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'G11MockArabic')),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(key: key, child: Scaffold(backgroundColor: AppColors.sea, body: screen)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    await tester.pumpWidget(const SizedBox());
  }

  String arName(String id) {
    for (final d in GameRepository.instance.regionsData) {
      if (d['id'] == id) return (d['name'] as Map)['ar'] as String;
    }
    return id;
  }

  List<RegionState> regionsFor({required bool rogue}) {
    final raw = (GameRepository.instance.regionsRaw['regions'] as List).cast<Map<String, dynamic>>();
    final regions = [for (final r in raw) RegionState.fromJson(r)];
    for (var i = 0; i < regions.length; i++) {
      regions[i].isRevealed = rogue || i % 3 != 0;
      if (rogue && (i % 4 == 0)) regions[i].aiPresence = 20.0 + (i * 7) % 60;
      if (!rogue && (i % 6 == 0)) regions[i].aiPresence = 15.0 + (i * 5) % 45;
      regions[i].oversight = rogue ? 20.0 + (i * 3) % 40 : 35.0 + (i * 3) % 50;
    }
    return regions;
  }

  testWidgets('G11 mock: the AI role match screen (Arabic)', (tester) async {
    if (!await loadFont()) {
      markTestSkipped('no Arabic-capable system font found');
      return;
    }
    final regions = regionsFor(rogue: true);
    final selected = regions[4].id;
    await shoot(
      tester,
      file: 'docs/ref/g11_mock_rogue_ar.png',
      screen: Stack(
        children: [
          Positioned.fill(child: map(regions, selected)),
          bubble(300, 150, '+3'),
          bubble(620, 210, '+2', color: AppColors.presence),
          bubble(430, 300, '+4'),
          Positioned(top: 0, left: 0, right: 0, child: ticker('اخترقتَ للتوّ منطقة جديدة. الجميع يتصل بك الآن، ولا أحد يتساءل لماذا.')),
          Positioned(top: 34, left: 12, right: 12, child: Row(children: [glass(label('اليوم 37 من 240', size: 13, color: AppColors.primary)), const Spacer(), speedBar(true)])),
          Positioned(
            left: 12,
            right: 12,
            bottom: 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                infoBar([
                  ('مخترَق', '11 / 42', AppColors.presence),
                  ('المنطقة المحددة: ${arName(selected)}', 'حضور 18% — ميزتها: بنية قوية · عيبها: رقابة عالية', AppColors.text),
                  ('محتوى', '2', AppColors.oversight),
                ]),
                banner(),
                Row(children: [bigButton('الذكاء', Icons.hub, AppColors.presence), bigButton('العالم', Icons.public, AppColors.primary)]),
              ],
            ),
          ),
        ],
      ),
    );
  });

  testWidgets('G11 mock: the rescuer role match screen (Arabic)', (tester) async {
    if (!await loadFont()) {
      markTestSkipped('no Arabic-capable system font found');
      return;
    }
    final regions = regionsFor(rogue: false);
    final selected = regions[3].id;
    await shoot(
      tester,
      file: 'docs/ref/g11_mock_rescuer_ar.png',
      screen: Stack(
        children: [
          Positioned.fill(child: map(regions, selected)),
          bubble(340, 170, '+3'),
          bubble(700, 240, '+2'),
          Positioned(top: 0, left: 0, right: 0, child: ticker('الهيئة تعلن «حالة تأهب رقمية». أحدهم يقول إن الإنترنت «يتصرف بغرابة»، وهذا وصف لطيف لما يحدث.')),
          Positioned(
            top: 34,
            left: 12,
            right: 12,
            child: Row(
              children: [
                glass(Row(children: [label('السلطة', size: 11, color: AppColors.textSecondary), const SizedBox(width: 8), label('108', size: 26, color: AppColors.primary, w: FontWeight.bold)])),
                const SizedBox(width: 8),
                glass(Row(children: [const Icon(Icons.bolt, size: 16, color: AppColors.bubble), const SizedBox(width: 4), label('42 نقطة', size: 14, color: AppColors.bubble)])),
                const Spacer(),
                glass(label('اليوم 37 من 240', size: 13, color: AppColors.primary)),
                const SizedBox(width: 8),
                speedBar(true),
              ],
            ),
          ),
          Positioned(
            top: 92,
            right: 12,
            width: 210,
            child: glass(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final b in [('النقاط', 0.42, AppColors.bubble), ('معدل الانتشار', 0.30, AppColors.presence), ('الخطورة', 0.55, AppColors.warning), ('خطر العصيان', 0.20, AppColors.oversight)]) ...[
                    label(b.$1, size: 10, color: AppColors.textSecondary),
                    const SizedBox(height: 2),
                    ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: b.$2, minHeight: 6, backgroundColor: AppColors.card, valueColor: AlwaysStoppedAnimation(b.$3))),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                infoBar([
                  ('مناطق مكتشفة', '9 / 42', AppColors.primary),
                  ('المنطقة المحددة', '؟؟؟ — يلزم تحقيق', AppColors.warning),
                  ('فرق متاحة', '1 / 2', AppColors.oversight),
                ]),
                banner(),
                Row(children: [bigButton('التحكم', Icons.tune, AppColors.primary), bigButton('العالم', Icons.public, AppColors.oversight)]),
              ],
            ),
          ),
        ],
      ),
    );
  });
}
