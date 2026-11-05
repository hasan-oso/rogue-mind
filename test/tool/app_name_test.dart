import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// G11c: the game's name has one source, tool/app_name.json; everything else is generated from it.
void main() {
  final source = jsonDecode(File('tool/app_name.json').readAsStringSync()) as Map<String, dynamic>;
  final names = {for (final l in ['ar', 'tr', 'en']) l: source[l] as String};

  test('the three names are present and short', () {
    for (final l in ['ar', 'tr', 'en']) {
      expect(names[l], isNotNull);
      expect(names[l]!.length, inInclusiveRange(3, 24));
    }
  });

  test('the final name is Rogue Mind / عقل متمرد / Asi Zihin (G11h)', () {
    expect(names, {'ar': 'عقل متمرد', 'tr': 'Asi Zihin', 'en': 'Rogue Mind'});
  });

  test('the store title fits 30 characters and the short description 80, in all three languages (G11h)', () {
    final title = source['storeTitle'] as Map<String, dynamic>;
    final short = source['shortDescription'] as Map<String, dynamic>;
    for (final l in ['ar', 'tr', 'en']) {
      expect((title[l] as String).length, lessThanOrEqualTo(30), reason: 'title $l');
      expect((title[l] as String).startsWith(names[l]!), isTrue, reason: 'the title starts with the name ($l)');
      expect((short[l] as String).length, lessThanOrEqualTo(80), reason: 'short description $l');
    }
    expect(short['ar'], 'كن ذكاءً خرج عن السيطرة واستولِ على العالم، أو احتوِه قبل أن يستقل.');
    expect(title['en'], 'Rogue Mind: AI Strategy');
    expect(title['ar'], 'عقل متمرد: استراتيجية ذكاء');
  });

  test('the Android package is com.zirave.roguemind (gradle and MainActivity)', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "com.zirave.roguemind"'));
    expect(gradle, contains('namespace = "com.zirave.roguemind"'));
    expect(gradle, isNot(contains('com.zirave.zerooversight')));
    expect(File('android/app/src/main/kotlin/com/zirave/roguemind/MainActivity.kt').readAsStringSync(), contains('package com.zirave.roguemind'));
    expect(Directory('android/app/src/main/kotlin/com/zirave/zerooversight').existsSync(), isFalse);
  });

  test('the ARB appName and the launcher names (strings.xml) equal the source', () {
    for (final l in ['ar', 'tr', 'en']) {
      final arb = jsonDecode(File('lib/l10n/app_$l.arb').readAsStringSync()) as Map<String, dynamic>;
      expect(arb['appName'], names[l], reason: 'ARB $l');
    }
    const dirs = {'values': 'en', 'values-ar': 'ar', 'values-tr': 'tr'};
    for (final e in dirs.entries) {
      final xml = File('android/app/src/main/res/${e.key}/strings.xml').readAsStringSync();
      expect(xml, contains('<string name="app_name">${names[e.value]}</string>'));
    }
  });

  test('the menu title is the upper-cased name (Turkish i becomes İ)', () {
    final tr = jsonDecode(File('lib/l10n/app_tr.arb').readAsStringSync()) as Map<String, dynamic>;
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    expect(en['homeTitle'], names['en']!.toUpperCase());
    expect(tr['homeTitle'], names['tr']!.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase());
  });

  test('no Dart file in lib/ spells the name', () {
    final lower = names.values.map((e) => e.toLowerCase()).toList();
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      if (f.path.replaceAll(r'\', '/').contains('/l10n/gen/')) continue;
      final text = f.readAsStringSync().toLowerCase();
      for (final n in lower) {
        expect(text.contains(n), isFalse, reason: '${f.path} spells "$n"');
      }
    }
  });
}
