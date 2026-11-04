import 'dart:convert';
import 'dart:io';
import 'package:engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_painter.dart';

/// G11c owner notes on the map: bars only for the selected country and countries with AI presence; the label of
/// mainland South-East Asia is left out while zoomed out.
void main() {
  final world = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
  final geo = WorldGeometry.fromJson(world);
  RegionState region(String id, {bool revealed = true, double presence = 0}) {
    final r = (world['regions'] as List).cast<Map<String, dynamic>>().firstWhere((x) => x['id'] == id);
    return RegionState.fromJson(r)
      ..isRevealed = revealed
      ..aiPresence = presence;
  }

  test('bars: hidden for a calm unselected country, shown for the selected one and for AI presence', () {
    expect(regionShowsBars('amavi', region('amavi'), null), isFalse);
    expect(regionShowsBars('amavi', region('amavi'), 'haldis'), isFalse);
    expect(regionShowsBars('amavi', region('amavi'), 'amavi'), isTrue);
    expect(regionShowsBars('amavi', region('amavi', presence: 3), null), isTrue);
    expect(regionShowsBars('amavi', region('amavi', revealed: false, presence: 50), 'amavi'), isFalse, reason: 'an unrevealed country shows nothing');
    expect(regionShowsBars('amavi', null, 'amavi'), isFalse);
  });

  test('only mainland South-East Asia loses its label when zoomed out, all labels come back zoomed in', () {
    final hidden = geo.regions.values.where((r) => regionLabelHidden(r, false)).map((r) => r.id).toList();
    expect(hidden, ['ithmar']);
    expect(geo.regions.values.where((r) => regionLabelHidden(r, true)), isEmpty);
  });
}
