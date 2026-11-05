import 'dart:convert';
import 'dart:io';
import 'package:engine/engine.dart';
import 'package:test/test.dart';

void main() {
  group('DataValidator Real Data', () {
    test('all current real data files pass validation with 0 errors', () {
      final dataDir = Directory('../../data');
      final scenariosFile = File('../../data/scenarios.json');
      expect(scenariosFile.existsSync(), isTrue);

      final scenariosRaw = scenariosFile.readAsStringSync();
      final validator = DataValidator.fromDirectorySync(dataDir);
      final result = validator.validateAll(scenariosRawContent: scenariosRaw);

      if (!result.isValid) {
        for (final e in result.errors) {
          // ignore: avoid_print
          print('VALIDATION ERROR: $e');
        }
      }
      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
    });
  });

  group('DataValidator Failure Cases', () {
    late Map<String, dynamic> validBaseData;

    setUp(() {
      final dataDir = Directory('../../data');
      final validator = DataValidator.fromDirectorySync(dataDir);
      // Deep copy base data
      validBaseData = jsonDecode(jsonEncode(validator.data)) as Map<String, dynamic>;
    });

    test('fails when scenarios.json hash does not match', () {
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll(scenariosRawContent: 'corrupted content');
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('hash mismatch')), isTrue);
    });

    test('fails when ability name exceeds limit (24)', () {
      final abilities = validBaseData['abilities_rescuer']['abilities'] as List;
      abilities[0]['name']['en'] = 'This Ability Name Is Way Too Long For The Field';
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('exceeds length limit 24')), isTrue);
    });

    test('fails when ability description exceeds limit (80)', () {
      final abilities = validBaseData['abilities_rogue']['abilities'] as List;
      abilities[0]['description']['tr'] = 'Bu açıklama seksen karakter sınırını fazlasıyla aşıyor çünkü çok uzun yazıldı ve test için buraya kondu.';
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('exceeds length limit 80')), isTrue);
    });

    test('fails when translation is empty', () {
      final abilities = validBaseData['abilities_rescuer']['abilities'] as List;
      abilities[0]['name']['ar'] = '';
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('missing non-empty "ar" text')), isTrue);
    });

    test('fails on asymmetric conflict', () {
      final abilities = validBaseData['abilities_rescuer']['abilities'] as List;
      final ab0 = abilities[0] as Map<String, dynamic>;
      final ab1 = abilities[1] as Map<String, dynamic>;
      ab0['conflicts'] = [ab1['id']];
      ab1['conflicts'] = []; // Not mutual!
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('Asymmetric conflict')), isTrue);
    });

    test('fails when rateCaps sum exceeded', () {
      final abilities = validBaseData['abilities_rescuer']['abilities'] as List;
      for (final ab in abilities) {
        final rates = ab['rates'] as Map<String, dynamic>? ?? {};
        rates['containment_progress'] = 50.0;
        ab['rates'] = rates;
      }
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('RateKey sum exceeded')), isTrue);
    });

    test('fails when lab power cap exceeded', () {
      final features = validBaseData['lab_features']['features'] as List;
      for (final f in features) {
        f['powerPct'] = 10.0;
      }
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('powerPct for rescuer exceeded cap')), isTrue);
    });

    test('fails when region coordinate is duplicated', () {
      final regions = validBaseData['regions']['regions'] as List;
      regions[1]['col'] = regions[0]['col'];
      regions[1]['row'] = regions[0]['row'];
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('Duplicate coordinate')), isTrue);
    });

    test('fails when a region has no polygon (A14)', () {
      final regions = validBaseData['regions']['regions'] as List;
      regions[0].remove('polygon');
      final result = DataValidator(validBaseData).validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('has no polygon')), isTrue);
    });

    test('fails when a polygon ring is not closed or out of range (A14)', () {
      final regions = validBaseData['regions']['regions'] as List;
      final ring = (regions[0]['polygon'] as List).first as List;
      ring.removeLast();
      var result = DataValidator(validBaseData).validateAll();
      expect(result.errors.any((e) => e.contains('not closed')), isTrue);

      ring.add(ring.first);
      ring[1] = [999.0, 0.0];
      result = DataValidator(validBaseData).validateAll();
      expect(result.errors.any((e) => e.contains('out of range')), isTrue);
    });

    test('fails when a region needs a centroid or a seaRoutes entry is unknown (A14)', () {
      final regions = validBaseData['regions']['regions'] as List;
      regions[0]['centroid'] = [1.0];
      (validBaseData['regions']['seaRoutes'] as List).add({'a': 'veldra', 'b': 'nowhere'});
      final result = DataValidator(validBaseData).validateAll();
      expect(result.errors.any((e) => e.contains('needs centroid')), isTrue);
      expect(result.errors.any((e) => e.contains('seaRoutes entry')), isTrue);
    });

    test('fails when a short name is empty in one language (g9e)', () {
      final regions = validBaseData['regions']['regions'] as List;
      regions[0]['shortName'] = {'ar': 'x', 'tr': '', 'en': 'x'};
      final result = DataValidator(validBaseData).validateAll();
      expect(result.isValid, isFalse);
    });

    test('fails when a region name exceeds 28 characters (D71)', () {
      final regions = validBaseData['regions']['regions'] as List;
      regions[0]['name']['en'] = 'x' * 29;
      final result = DataValidator(validBaseData).validateAll();
      expect(result.isValid, isFalse);
    });

    test('fails when region tag count < 3', () {
      final regions = validBaseData['regions']['regions'] as List;
      // remove 'island_network' from all but 1 region
      var count = 0;
      for (final r in regions) {
        final tags = (r['tags'] as List).cast<String>();
        if (tags.contains('island_network')) {
          count++;
          if (count > 1) {
            tags.remove('island_network');
            tags.add('dense_megacity');
          }
        }
      }
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('minimum 3 required')), isTrue);
    });

    test('G11e economy: win/lose rewards, the old files currency, the removed sections and the energy block are checked', () {
      validBaseData['economy']['matchRewards']['win'] = 5;
      var result = DataValidator(validBaseData).validateAll();
      expect(result.errors.any((e) => e.contains('matchRewards.win must be 3')), isTrue);
      validBaseData['economy']['matchRewards']['win'] = 3;

      validBaseData['economy']['scenarioUnlock'] = {'s2_open_weights': 8};
      result = DataValidator(validBaseData).validateAll();
      expect(result.errors.any((e) => e.contains('removed section scenarioUnlock')), isTrue);
      validBaseData['economy'].remove('scenarioUnlock');

      validBaseData['ads_config']['energy']['max'] = 5;
      result = DataValidator(validBaseData).validateAll();
      expect(result.errors.any((e) => e.contains('energy must be max 3')), isTrue);
    });

    test('fails when forbidden live ad unit exists', () {
      validBaseData['ads_config']['caps']['testNotice'] = 'ca-app-pub-9999888877776666/1234567890';
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('Live ad unit found in data')), isTrue);
    });

    test('network.json: unknown region, duplicate fibre, bad landing point and missing cables are refused', () {
      final net = validBaseData['network'] as Map<String, dynamic>;
      (net['fibre'] as List).add(['nowhere', 'amavi']);
      (net['fibre'] as List).add(List.of((net['fibre'] as List).first as List));
      ((net['cables'] as List).first as Map)['landA'] = [500, 10];
      ((net['cables'] as List)[1] as Map)['b'] = ((net['cables'] as List)[1] as Map)['a'];
      final result = DataValidator(validBaseData).validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('unknown region: nowhere')), isTrue);
      expect(result.errors.any((e) => e.contains('duplicate fibre link')), isTrue);
      expect(result.errors.any((e) => e.contains('lies outside the map')), isTrue);
      expect(result.errors.any((e) => e.contains('joins a region to itself')), isTrue);

      final bare = jsonDecode(jsonEncode(validBaseData)) as Map<String, dynamic>;
      (bare['network'] as Map)['cables'] = [];
      (bare['network'] as Map)['satellite'] = {'count': 0, 'periodSec': 0, 'amplitudeDeg': 99};
      final r2 = DataValidator(bare).validateAll();
      expect(r2.errors.any((e) => e.contains('has no cables')), isTrue);
      expect(r2.errors.any((e) => e.contains('satellite.count')), isTrue);
      expect(r2.errors.any((e) => e.contains('satellite.amplitudeDeg')), isTrue);
    });

    test('network.json: every region has at least one fibre link or cable', () {
      final net = validBaseData['network'] as Map<String, dynamic>;
      final regions = [for (final r in (validBaseData['regions']['regions'] as List)) (r as Map)['id'] as String];
      final linked = <String>{
        for (final f in net['fibre'] as List) ...(f as List).cast<String>(),
        for (final c in net['cables'] as List) ...[(c as Map)['a'] as String, c['b'] as String],
      };
      expect(regions.where((r) => !linked.contains(r)), isEmpty, reason: 'a region without any channel could never be reached');
    });

    test('ai_types.json and free_play.json: wrong order, missing parameter, long text and missing overrides are refused', () {
      final types = (validBaseData['ai_types']['types'] as List);
      (types[3]['params'] as Map).remove('campaignMult'); // military
      (types[1]['rule']['description'] as Map)['en'] = 'x' * 200; // finance
      types.insert(0, types.removeLast());
      (validBaseData['balance']['scenarioOverrides'] as Map).remove('free_rogue');
      final result = DataValidator(validBaseData).validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('exactly the types')), isTrue);
      expect(result.errors.any((e) => e.contains('params.campaignMult')), isTrue);
      expect(result.errors.any((e) => e.contains('rule.description')), isTrue);
      expect(result.errors.any((e) => e.contains('missing free scenario free_rogue')), isTrue);
    });

    test('fails when balance.json is missing mandatory constant', () {
      (validBaseData['balance']['constants'] as Map).remove('spreadBase');
      final validator = DataValidator(validBaseData);
      final result = validator.validateAll();
      expect(result.isValid, isFalse);
      expect(result.errors.any((e) => e.contains('missing mandatory constant: spreadBase')), isTrue);
    });
  });
}
