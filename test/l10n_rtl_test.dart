import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/num_format.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/widgets/effect_summary.dart';

/// A16 / D68: Arabic is fully RTL (direction, digits) and every language resolves the same keys.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => GameRepository.instance.loadAll());

  Widget app(String lang, Widget child) => MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      );

  testWidgets('Arabic locale: RTL direction and Latin digits (owner decision)', (tester) async {
    late TextDirection dir;
    late String digits;
    await tester.pumpWidget(app('ar', Builder(builder: (context) {
      dir = Directionality.of(context);
      digits = NumFmt.of(context).n(1234);
      return const SizedBox();
    })));
    expect(dir, TextDirection.rtl);
    expect(digits, '1,234');
    expect(RegExp('[٠-٩۰-۹]').hasMatch(digits), isFalse);
  });

  testWidgets('Turkish and English stay LTR with Latin digits', (tester) async {
    for (final lang in ['tr', 'en']) {
      late TextDirection dir;
      late String digits;
      await tester.pumpWidget(app(lang, Builder(builder: (context) {
        dir = Directionality.of(context);
        digits = NumFmt.of(context).signed(-3);
        return const SizedBox();
      })));
      expect(dir, TextDirection.ltr, reason: lang);
      expect(digits, '−3', reason: lang);
    }
  });

  testWidgets('effect summary is localized in all three languages', (tester) async {
    final fx = [
      {'target': 'global', 'var': 'public_trust', 'op': 'add', 'value': -3},
    ];
    final out = <String, String>{};
    for (final lang in ['ar', 'tr', 'en']) {
      await tester.pumpWidget(app(lang, Builder(builder: (context) {
        out[lang] = summarizeEffects(AppLocalizations.of(context), fx);
        return const SizedBox();
      })));
    }
    expect(out['en'], '−3 Public Trust');
    expect(out['tr'], contains('Güven'));
    expect(out['ar'], contains('الثقة'));
    expect({out['ar'], out['tr'], out['en']}.length, 3);
  });

  testWidgets('home screen renders RTL with the translated tagline', (tester) async {
    await tester.pumpWidget(app('ar', const HomeScreen()));
    await tester.pump();
    final l10n = AppLocalizations.of(tester.element(find.byType(HomeScreen)));
    expect(find.textContaining(l10n.homeTagline), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(HomeScreen))), TextDirection.rtl);
  });
}
