import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/svg_icon.dart';

void main() {
  group('parseSvgPath', () {
    test('lines, relative moves and close give the expected bounds', () {
      final p = parseSvgPath('M10 10 h20 v20 h-20 z');
      expect(p.getBounds(), const Rect.fromLTRB(10, 10, 30, 30));
    });

    test('implicit repeated pairs after M are line-to, numbers may be glued', () {
      final p = parseSvgPath('M0 0 10 0 10 10 0 10z');
      expect(p.getBounds(), const Rect.fromLTRB(0, 0, 10, 10));
      final q = parseSvgPath('m1.5.5 2.5-.5');
      expect(q.getBounds(), const Rect.fromLTRB(1.5, 0, 4, 0.5)); // (1.5,.5) then a relative line by (2.5,-.5)
    });

    test('cubic, smooth cubic and arc commands work (arc flags without separators)', () {
      expect(parseSvgPath('M0 0 C0 10 10 10 10 0 S20 -10 20 0').getBounds().right, closeTo(20, 0.01));
      final circle = parseSvgPath('M0 10 a10 10 0 1 0 20 0 a10 10 0 1 0 -20 0z');
      expect(circle.getBounds().width, closeTo(20, 0.5));
      expect(circle.getBounds().height, closeTo(20, 0.5));
      final glued = parseSvgPath('M0 10 a10 10 0 1020 0');
      expect(glued.getBounds().width, closeTo(20, 0.5));
    });

    test('bad data is refused', () {
      expect(() => parseSvgPath('10 10'), throwsFormatException);
      expect(() => parseSvgPath('M10'), throwsFormatException);
    });
  });

  test('every shipped icon parses, fills most of its box and has no background square', () {
    final dir = Directory('assets/icons');
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.svg')).toList();
    expect(files.length, greaterThanOrEqualTo(79));
    for (final f in files) {
      final path = SvgIcons.pathFromSvg(f.readAsStringSync());
      final b = path.getBounds();
      expect(b.isEmpty, isFalse, reason: f.path);
      expect(b.width, lessThanOrEqualTo(1.05), reason: '${f.path}: a glyph may overshoot its box by a hair, no more');
      expect(path.contains(const Offset(0.004, 0.004)), isFalse, reason: '${f.path} must not include the 512 background square');
      expect(b.width > 0.4 || b.height > 0.4, isTrue, reason: f.path);
    }
  });

  test('credits cover every icon file', () {
    final credits = File('assets/icons/CREDITS.json').readAsStringSync();
    for (final f in Directory('assets/icons').listSync().whereType<File>().where((f) => f.path.endsWith('.svg'))) {
      final id = f.uri.pathSegments.last.replaceAll('.svg', '');
      expect(credits.contains('"$id"'), isTrue, reason: id);
    }
  });
}
