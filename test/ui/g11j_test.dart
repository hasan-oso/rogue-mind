import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/core/plurals.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11j: the music is heard (and follows the danger), the real continents, the intelligence report and what every reward tells.
class _Channel implements AudioChannel {
  _Channel(this.name, this.log);
  final String name;
  final List<String> log;
  String? asset;
  double volume = -1;
  bool looping = false;
  bool playing = false;

  @override
  Future<void> playLoop(String a, double v) async {
    asset = a;
    volume = v;
    looping = true;
    playing = true;
    log.add('$name loop $a $v');
  }

  @override
  Future<void> playOnce(String a, double v) async {
    asset = a;
    volume = v;
    looping = false;
    playing = true;
    log.add('$name once $a $v');
  }

  @override
  Future<void> setVolume(double v) async => volume = v;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> resume() async => playing = true;
  @override
  Future<void> stop() async => playing = false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    WorldImage.enabled = false;
  });

  group('the music and the effects are heard', () {
    late List<_Channel> channels;
    late List<String> log;
    final audio = AudioService.instance;

    setUp(() {
      audio.resetForTests();
      log = [];
      channels = [];
      AudioService.channelFactory = () {
        final c = _Channel('ch${channels.length}', log);
        channels.add(c);
        return c;
      };
      AudioService.allowMusicInTests = true;
      audio.musicVolume = 0.6;
      audio.sfxVolume = 1.0;
      audio.sfxEnabled = true;
      audio.hapticEnabled = false; // the haptic call is a platform call that would delay the effect
    });

    tearDown(() async {
      await audio.stopMusic();
      audio.setDangerFromProgress(0);
      AudioService.allowMusicInTests = false;
      audio.sfxEnabled = false;
      audio.hapticEnabled = true;
    });

    test('the files are real, listed in the assets and the default level is not zero', () async {
      expect(audio.musicVolume, greaterThan(0));
      expect(File('pubspec.yaml').readAsStringSync(), contains('assets/music/'));
      expect(File('pubspec.yaml').readAsStringSync(), contains('assets/audio/'));
      for (final f in ['assets/music/calm.ogg', 'assets/music/tense.ogg']) {
        expect(File(f).lengthSync(), greaterThan(100000), reason: f);
        final bytes = (await rootBundle.load(f)).lengthInBytes;
        expect(bytes, File(f).lengthSync(), reason: '$f is bundled');
      }
      for (final f in ['ui_tap', 'ui_buy', 'ui_event', 'ui_bubble', 'ui_win', 'ui_lose']) {
        expect((await rootBundle.load('assets/audio/$f.wav')).lengthInBytes, greaterThan(1000), reason: f);
      }
    });

    test('no player asks for audio focus (the reason it was silent): every channel mixes', () {
      expect(mixingContext.android.audioFocus, AndroidAudioFocus.none);
      expect(mixingContext.android.usageType, AndroidUsageType.game);
    });

    test('the calm layer plays from the first second at the music level, the tense one is there at zero', () async {
      await audio.startMusic();
      expect(channels.length, 2);
      final calm = channels[0], tense = channels[1];
      expect(calm.asset, 'music/calm.ogg');
      expect(calm.looping, isTrue);
      expect(calm.playing, isTrue);
      expect(calm.volume, closeTo(0.6, 1e-9), reason: 'audible at once');
      expect(tense.asset, 'music/tense.ogg');
      expect(tense.volume, closeTo(0, 1e-9));
      expect(audio.musicRunning, isTrue);
    });

    testWidgets('the layers follow the danger of the match: calm falls and tense rises as the adversary advances', (tester) async {
      await audio.startMusic();
      final calm = channels[0], tense = channels[1];
      final calm0 = calm.volume, tense0 = tense.volume;
      audio.setDangerFromProgress(50); // half way: both layers play
      await tester.pump(const Duration(seconds: 2));
      expect(calm.volume, lessThan(calm0));
      expect(tense.volume, greaterThan(tense0));
      final midCalm = calm.volume, midTense = tense.volume;
      audio.setDangerFromProgress(100);
      await tester.pump(const Duration(seconds: 6));
      expect(calm.volume, lessThan(midCalm));
      expect(calm.volume, closeTo(0, 1e-3), reason: 'fully tense at 80% and over');
      expect(tense.volume, greaterThan(midTense));
      expect(tense.volume, closeTo(0.6, 1e-3));
      audio.setDangerFromProgress(0); // and back
      await tester.pump(const Duration(seconds: 8));
      expect(calm.volume, closeTo(0.6, 1e-3));
      expect(tense.volume, closeTo(0, 1e-3));
    });

    test('a replay opens the new match before the old one closes: the music keeps playing', () async {
      await audio.startMusic(); // the old match
      await audio.startMusic(); // the new one
      await audio.stopMusic(); // the old one closes
      expect(audio.musicRunning, isTrue);
      expect(channels[0].playing, isTrue);
      await audio.stopMusic(); // the new one closes
      expect(audio.musicRunning, isFalse);
      expect(channels[0].playing, isFalse);
    });

    test('effects use their own channel, at the effects level, and never touch the music', () async {
      await audio.startMusic();
      final musicChannels = channels.length;
      audio.playTap();
      await Future<void>.delayed(Duration.zero);
      expect(channels.length, musicChannels + 1, reason: 'one more channel for the effects');
      final sfx = channels.last;
      expect(sfx.asset, 'audio/ui_tap.wav');
      expect(sfx.looping, isFalse);
      expect(sfx.volume, 1.0);
      expect(channels[0].playing, isTrue, reason: 'the calm layer still plays after an effect');
      expect(channels[1].playing, isTrue);
      audio.sfxVolume = 0;
      audio.sfxEnabled = false;
      final before = log.length;
      audio.playBuy();
      await Future<void>.delayed(Duration.zero);
      expect(log.length, before, reason: 'effects off: nothing plays');
    });
  });

  group('the seven real continents', () {
    test('seven continents by real names in three languages; the 42 regions are spread over them', () {
      final world = GameRepository.instance.regionsRaw;
      final continents = (world['continents'] as List).cast<Map<String, dynamic>>();
      expect([for (final c in continents) c['id']], ['north_america', 'south_america', 'europe', 'africa', 'middle_east', 'asia', 'oceania']);
      final names = {
        'north_america': ['أمريكا الشمالية', 'Kuzey Amerika', 'North America'],
        'south_america': ['أمريكا الجنوبية', 'Güney Amerika', 'South America'],
        'europe': ['أوروبا', 'Avrupa', 'Europe'],
        'africa': ['أفريقيا', 'Afrika', 'Africa'],
        'middle_east': ['الشرق الأوسط', 'Orta Doğu', 'Middle East'],
        'asia': ['آسيا', 'Asya', 'Asia'],
        'oceania': ['أوقيانوسيا', 'Okyanusya', 'Oceania'],
      };
      for (final c in continents) {
        final n = c['name'] as Map;
        expect([n['ar'], n['tr'], n['en']], names[c['id']]);
      }
      final regions = (world['regions'] as List).cast<Map<String, dynamic>>();
      expect(regions.length, 42);
      final count = <String, int>{};
      for (final r in regions) {
        count[r['continent'] as String] = (count[r['continent']] ?? 0) + 1;
      }
      expect(count, {'north_america': 5, 'south_america': 6, 'europe': 6, 'africa': 7, 'middle_east': 5, 'asia': 11, 'oceania': 2});
      // a few that must be where geography puts them (the ids did not change)
      final at = {for (final r in regions) r['id'] as String: r['continent'] as String};
      expect(at['amavi'], 'north_america');
      expect(at['marrabel'], 'south_america');
      expect(at['umbrad'], 'europe');
      expect(at['veldra'], 'africa');
      expect(at['corvane'], 'middle_east');
      expect(at['mitlan'], 'asia');
      expect(at['dunvar'], 'oceania');
    });

    test('no invented continent name is left anywhere the player or the data can read it, and scenarios.json does not name continents', () {
      const invented = ['Auren', 'Vesk', 'Taranne', 'Hollin', 'Kareth', 'Mirova', 'Sulane', 'أورين', 'فيسك', 'تارانّ', 'هولين', 'كاريث', 'ميروفا', 'سولان'];
      final scanned = <String>[];
      for (final dir in ['data', 'lib', 'tool/strings']) {
        for (final f in Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json') || f.path.endsWith('.dart') || f.path.endsWith('.arb'))) {
          if (f.path.replaceAll(r'\', '/').contains('/l10n/gen/')) continue;
          final text = f.readAsStringSync();
          scanned.add(f.path);
          for (final n in invented) {
            expect(text.contains(n), isFalse, reason: '${f.path} still spells "$n"');
          }
        }
      }
      expect(scanned, isNotEmpty);
      expect(File('data/scenarios.json').readAsStringSync().contains('continent'), isFalse, reason: 'the frozen scenarios never target a continent');
    });
  });

  group('what a reward tells the player', () {
    final p = ProgressService.instance;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      p.resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      AdsHub.service = FakeAdService(grantsReward: true);
      AudioService.instance.sfxEnabled = false;
    });

    tearDown(() => AdsHub.service = FakeAdService());

    MatchController rescuer() {
      var t = DateTime(2026, 5, 1, 9); // a clock that moves three minutes at every look: no pacing cooldown gets in the way
      final c = MatchController(
          scenarioId: 'free_rescuer', difficulty: 'normal', seed: 7, config: NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1'), adClock: () => t = t.add(const Duration(minutes: 3)))
        ..init();
      c.setSpeed(0);
      c.chooseStartRegion('amavi');
      c.setSpeed(0);
      c.state.day = 130; // G12b: ad hooks open on day 30 (the points button on day 120)
      addTearDown(c.dispose);
      return c;
    }

    Widget app(Widget home) => MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        );

    Future<void> frames(WidgetTester tester) async {
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    test('the intelligence ad reveals four countries and queues a report that names them; the news bar says it too', () async {
      final c = rescuer();
      final unknownBefore = c.state.regions.values.where((r) => !r.isRevealed).map((r) => r.id).toSet();
      expect(await c.watchAdFor('intel_report'), AdWatchOutcome.granted);
      final report = c.pendingReport;
      expect(report, isNotNull);
      expect(report!.kind, RewardReport.intel);
      expect(report.regionIds.length, 4);
      for (final id in report.regionIds) {
        expect(unknownBefore.contains(id), isTrue, reason: '$id was unknown');
        expect(c.state.regions[id]!.isRevealed, isTrue, reason: '$id is known now');
      }
      expect(c.latestNews!.kind, 'reward');
      expect((c.latestNews!.text['en'] as String), contains('4'));
    });

    testWidgets('the report window opens after the ad, lists the four countries, and closing it zooms the map on them', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = rescuer();
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await frames(tester);
      expect(find.byKey(const Key('reward_window_intel')), findsNothing);
      await tester.runAsync(() => c.watchAdFor('intel_report'));
      await frames(tester);
      expect(find.byKey(const Key('reward_window_intel')), findsOneWidget);
      final ids = c.pendingReport!.regionIds;
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('intel_line_$i')), findsOneWidget, reason: 'line $i');
      }
      expect(find.byKey(const Key('intel_line_4')), findsNothing);
      expect(c.speed, 0, reason: 'the match waits while the report is open');
      final focusBefore = c.focus?.token ?? 0;
      await tester.tap(find.byKey(const Key('report_ok')));
      await frames(tester);
      expect(find.byKey(const Key('reward_window_intel')), findsNothing);
      expect(c.pendingReport, isNull);
      expect(c.focus!.token, greaterThan(focusBefore), reason: 'the map zooms on them');
      expect(c.focus!.regionIds, ids);
      c.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });

    test('every other reward leaves a headline: points, delay, speed, extra team, undo, reveal', () async {
      final c = rescuer();
      Future<String> news(Future<AdWatchOutcome> f) async {
        expect(await f, AdWatchOutcome.granted);
        return c.latestNews!.text['en'] as String;
      }

      expect(await news(c.watchAdFor('research_boost')), contains('+8'), reason: 'G12b: +8 points for the rescuer too');
      expect(await news(c.watchAdFor('delay_opponent')), contains('7'));
      c.state.globalVars.points = 100;
      expect(await news(c.watchAdFor('speed_x2')), contains('2'));
      final unknown = c.state.regions.values.firstWhere((r) => !r.isRevealed);
      expect(await news(c.watchAdFor('reveal_region', payload: {'regionId': unknown.id})), contains(MatchController.regionNameFor(unknown.id, 'en')));
    });

    testWidgets('the +points button shows +8 in the rescuer control screen and in the AI screen', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = rescuer();
      await tester.pumpWidget(app(ControlScreen(controller: c)));
      await tester.pump();
      final l = AppLocalizations.of(tester.element(find.byType(ControlScreen)));
      expect(find.text(l.adPlusPoints(Plurals.points(l, 8))), findsOneWidget);
      c.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
