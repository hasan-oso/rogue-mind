// Adapted from game-classic/test/ads/ad_security_test.dart for Rogue Mind (D31, D34, D43).
// The live publisher id is NEVER written here: it is read from tool/ads_guard.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/config/ads_config.dart';

/// Files allowed to contain the live publisher id (D31).
const _allowedLiveIdFiles = {'tool/verify_apk_ads.py', 'tool/ads_guard.json'};

/// Directories never scanned (build output, tool caches, VCS).
const _skipDirs = {'.git', '.dart_tool', 'build', '.gradle', '.idea', '.kotlin', '.claude'}; // .claude: agent worktrees (full copies of the project, checked on their own branches)

const _textExt = {
  '.dart', '.json', '.md', '.yaml', '.yml', '.xml', '.kts', '.gradle', '.properties', '.py', '.ps1', '.txt', '.html',
  '.arb', '.kt', '.java', '.pro', '.cfg',
};

String _livePubId() {
  final guard = jsonDecode(File('tool/ads_guard.json').readAsStringSync()) as Map<String, dynamic>;
  final id = guard['livePublisherId'] as String;
  expect(RegExp(r'^\d{16}$').hasMatch(id), isTrue, reason: 'ads_guard.json must hold a 16-digit publisher id');
  return id;
}

Iterable<File> _projectFiles(Directory root) sync* {
  for (final e in root.listSync(followLinks: false)) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (e is Directory) {
      if (_skipDirs.contains(name)) continue;
      yield* _projectFiles(e);
    } else if (e is File) {
      final dot = name.lastIndexOf('.');
      if (dot >= 0 && _textExt.contains(name.substring(dot).toLowerCase())) yield e;
    }
  }
}

String _rel(File f) => f.path.replaceAll(r'\', '/').replaceFirst(RegExp(r'^\./'), '');

void main() {
  group('Ad Security & Test Isolation Tests', () {
    test('AdsConfig defaults to strictly non-live test mode without live flags', () {
      expect(AdsConfig.live, isFalse, reason: 'AdsConfig.live MUST be false by default');
      expect(AdsConfig.adsMode, isNot('live'), reason: 'ADS_MODE must not be live by default');
      expect(AdsConfig.allowLive, isNot('YES'), reason: 'ALLOW_LIVE must not be YES by default');
    });

    test('live is refused unless BOTH flags are given', () {
      expect(AdsConfig.liveAllowed('test', 'NO'), isFalse);
      expect(AdsConfig.liveAllowed('live', 'NO'), isFalse);
      expect(AdsConfig.liveAllowed('test', 'YES'), isFalse);
      expect(AdsConfig.liveAllowed('live', 'yes'), isFalse);
      expect(AdsConfig.liveAllowed('LIVE', 'YES'), isFalse);
      expect(AdsConfig.liveAllowed('live', 'YES'), isTrue);
    });

    test('All ad unit IDs strictly resolve to Google official test units by default', () {
      const googleTestPrefix = 'ca-app-pub-3940256099942544/';
      final forbidden = 'ca-app-pub-${_livePubId()}';
      final allUnits = <String, String>{
        'rewardedId': AdsConfig.rewardedId,
        'freeCoinsId': AdsConfig.freeCoinsId,
        'rewardedInterstitialId': AdsConfig.rewardedInterstitialId,
        'interstitialId': AdsConfig.interstitialId,
        'bannerId': AdsConfig.bannerId,
      };
      for (final entry in allUnits.entries) {
        expect(entry.value.startsWith(googleTestPrefix), isTrue,
            reason: '${entry.key} (${entry.value}) MUST start with Google test prefix');
        expect(entry.value.contains(forbidden), isFalse, reason: '${entry.key} MUST NOT be a live unit');
      }
      expect(AdsConfig.androidAppId, 'ca-app-pub-3940256099942544~3347511713');
    });

    test('AndroidManifest uses ONLY the Google test app id unless a live build passes the placeholder', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(RegExp(r'ca-app-pub-\d{16}~\d{10}').hasMatch(manifest), isFalse, reason: 'no literal id in the manifest');
      expect(manifest.contains(r'${admobAppId}'), isTrue);
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      final ids = RegExp(r'ca-app-pub-\d{16}~\d{10}').allMatches(gradle).map((m) => m.group(0)).toList();
      expect(ids, ['ca-app-pub-3940256099942544~3347511713'], reason: 'the placeholder defaults to the Google test id');
    });

    test('live publisher id appears ONLY in tool/verify_apk_ads.py and tool/ads_guard.json (whole project)', () {
      final pub = _livePubId();
      final violations = <String>[];
      for (final f in _projectFiles(Directory('.'))) {
        final rel = _rel(f);
        if (_allowedLiveIdFiles.contains(rel)) continue;
        String content;
        try {
          content = f.readAsStringSync();
        } on FileSystemException {
          continue; // binary / non-UTF8 file: covered by verify_apk_ads.py on the built artifact
        }
        if (content.contains(pub)) violations.add(rel);
      }
      expect(violations, isEmpty, reason: 'Live publisher id found in: $violations');
    });

    test('no data file contains a full ad unit id other than Google test units', () {
      final unit = RegExp(r'ca-app-pub-(\d{16})/\d{10}');
      for (final f in Directory('data').listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
        for (final m in unit.allMatches(f.readAsStringSync())) {
          expect(m.group(1), '3940256099942544', reason: '${_rel(f)} holds a non-test unit');
        }
      }
    });
  });

  group('No network from game code (D34)', () {
    final forbidden = <RegExp>[
      RegExp(r'''package:http/'''),
      RegExp(r'''package:dio/'''),
      RegExp(r'\bHttpClient\b'),
      RegExp(r'\bWebSocket\b'),
      RegExp(r'\bSocket\.connect\b'),
      RegExp(r'\bRawSocket\b'),
      RegExp(r'''package:web_socket'''),
    ];

    test('lib/ and packages/ contain no HTTP client or socket usage', () {
      final violations = <String>[];
      for (final dir in ['lib', 'packages', 'tool']) {
        final d = Directory(dir);
        if (!d.existsSync()) continue;
        for (final f in _projectFiles(d).where((f) => f.path.endsWith('.dart'))) {
          final c = f.readAsStringSync();
          for (final r in forbidden) {
            if (r.hasMatch(c)) violations.add('${_rel(f)}: ${r.pattern}');
          }
        }
      }
      expect(violations, isEmpty);
    });

    test('pubspec has no network package', () {
      final pub = File('pubspec.yaml').readAsStringSync();
      for (final p in ['http:', 'dio:', 'web_socket_channel:', 'firebase', 'analytics']) {
        expect(RegExp('^\\s+$p', multiLine: true).hasMatch(pub), isFalse, reason: 'pubspec must not depend on $p');
      }
    });
  });
}
