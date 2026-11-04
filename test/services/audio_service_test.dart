import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/services/audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('danger follows the adversary progress: calm to 20%, fully tense from 80%', () {
    expect(AudioService.dangerFromProgress(0), 0);
    expect(AudioService.dangerFromProgress(20), 0);
    expect(AudioService.dangerFromProgress(50), closeTo(0.5, 1e-9));
    expect(AudioService.dangerFromProgress(80), 1);
    expect(AudioService.dangerFromProgress(100), 1);
  });

  test('the two layers cross-fade with equal power: calm falls, tense rises, never both silent', () {
    var lastCalm = 2.0, lastTense = -1.0;
    for (var d = 0.0; d <= 1.0001; d += 0.05) {
      final (calm, tense) = AudioService.layerGains(d);
      expect(calm, lessThanOrEqualTo(lastCalm));
      expect(tense, greaterThanOrEqualTo(lastTense));
      expect(calm * calm + tense * tense, closeTo(1.0, 1e-9));
      lastCalm = calm;
      lastTense = tense;
    }
    expect(AudioService.layerGains(0).$1, 1);
    expect(AudioService.layerGains(1).$2, closeTo(1, 1e-9));
    expect(AudioService.layerGains(0.5).$1, closeTo(math.sqrt(0.5), 1e-9));
  });

  test('music and effects volumes are separate, clamped, and effects at zero switch effects off', () {
    final a = AudioService.instance;
    a.setMusicVolume(2.0);
    expect(a.musicVolume, 1.0);
    a.setSfxVolume(0.4);
    expect(a.sfxVolume, 0.4);
    expect(a.sfxEnabled, isTrue);
    expect(a.musicVolume, 1.0, reason: 'the other volume is untouched');
    a.setSfxVolume(0);
    expect(a.sfxEnabled, isFalse);
    a.setSfxVolume(1);
    a.setMusicVolume(0.6);
  });

  test('settings survive a restart (shared preferences)', () async {
    SharedPreferences.setMockInitialValues({});
    final a = AudioService.instance;
    a.setMusicVolume(0.25);
    a.setSfxVolume(0.5);
    a.hapticEnabled = false;
    await a.save();
    a.setMusicVolume(0.9);
    a.setSfxVolume(1);
    a.hapticEnabled = true;
    await a.load();
    expect(a.musicVolume, 0.25);
    expect(a.sfxVolume, 0.5);
    expect(a.hapticEnabled, isFalse);
    a.setMusicVolume(0.6);
    a.setSfxVolume(1);
    a.hapticEnabled = true;
  });

  test('music never starts inside widget tests (no audio plugin there)', () async {
    await AudioService.instance.startMusic();
    expect(AudioService.instance.musicRunning, isFalse);
  });
}
