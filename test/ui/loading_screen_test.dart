import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/loading_screen.dart';

Widget _app(Widget home, String lang) => MaterialApp(
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

void main() {
  setUp(() {
    WorldImage.enabled = false; // no image decoding under fake async
    SharedPreferences.setMockInitialValues({});
    SvgIcons.reset();
  });
  tearDown(() => WorldImage.enabled = true);

  test('twelve distinct tips in every language, none empty', () async {
    for (final lang in ['ar', 'tr', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final tips = loadingTips(l);
      expect(tips.length, 12);
      expect(tips.every((t) => t.trim().length > 10), isTrue, reason: lang);
      expect(tips.toSet().length, 12, reason: lang);
    }
  });

  testWidgets('the loading screen shows the chosen tip in Arabic (RTL)', (tester) async {
    await tester.pumpWidget(_app(const LoadingScreen(tipIndex: 2), 'ar'));
    // the icons read their asset files for real: let those reads finish, or the bundle keeps a never-completing future
    // for the next test (real I/O started inside fake async)
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
    final l = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(find.textContaining(loadingTips(l)[2], findRichText: true), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(LoadingScreen))), TextDirection.rtl);
  });

  testWidgets('the gate shows the loading screen, then the next screen after the minimum time', (tester) async {
    await tester.pumpWidget(_app(
      StartupGate(next: const Text('HOME_READY'), minShow: const Duration(milliseconds: 400), tipSeed: 5, loader: () async {}),
      'en',
    ));
    await tester.pump();
    expect(find.byType(LoadingScreen), findsOneWidget);
    expect(find.text('HOME_READY'), findsNothing);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500))); // the icons of the loading screen
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('HOME_READY'), findsOneWidget);
    expect(find.byType(LoadingScreen), findsNothing);
  });

  testWidgets('a loader that fails never blocks the start', (tester) async {
    await tester.pumpWidget(_app(
      StartupGate(next: const Text('HOME_READY'), minShow: const Duration(milliseconds: 100), loader: () async => throw StateError('boom')),
      'en',
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('HOME_READY'), findsOneWidget);
  });
}
