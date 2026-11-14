import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';

/// G17: Arabic golden pictures of the setup steps on the SHORTEST phone (800 x 450): the two role cards (the rescuer locked, nothing
/// cut), the type chips with the details of a locked type, the three difficulty cards, and the name step with the keyboard up, in docs/ref/.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  Future<bool> loadFonts() async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) return false;
    await (FontLoader('G17Arabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    return true;
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String file) async {
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File(file).lengthSync(), greaterThan(15000), reason: file);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('golden: role cards, type chips + details, difficulty cards (800 x 450) and the name step with the keyboard (1140 x 540)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
    ProgressService.instance.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    await tester.runAsync(() => SvgIcons.preload([
          'tab_ai', 'tab_control', 'research', 'fast_forward', 'energy', 'lock', 'bubble',
          for (final t in GameRepository.instance.aiTypes) 'type_${t['id']}',
        ]));
    void view(double w, double h, {double keyboard = 0}) {
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    }

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });
    view(800, 450);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'G17Arabic')),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const NewGameScreen(seed: 5),
      ),
    ));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g17_role_cards_450_ar.png');
    await tester.tap(find.byKey(const Key('setup_next')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('type_finance')));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g17_type_details_450_ar.png');
    await tester.tap(find.byKey(const Key('setup_next')));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g17_difficulty_cards_450_ar.png');
    view(1140, 540);
    await tester.tap(find.byKey(const Key('setup_next')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('name_field')));
    view(1140, 540, keyboard: 300);
    await settle(tester);
    await capture(tester, key, 'docs/ref/g17_name_keyboard_ar.png');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
