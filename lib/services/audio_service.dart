import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sound effects and the two-layer music (G11b): a calm loop and a tense loop play together and cross-fade by the
/// danger of the match (0 calm .. 1 tense). Music and effects have separate volumes; haptics can be switched off.
class AudioService with WidgetsBindingObserver {
  AudioService._();
  static final AudioService instance = AudioService._();

  static const _prefsKey = 'zero_oversight_audio_v1';

  /// Effects on/off (also false when the effects volume is 0). Tests switch it off.
  bool sfxEnabled = true;

  /// 0..1 each.
  double sfxVolume = 1.0;
  double musicVolume = 0.6;
  bool hapticEnabled = true;

  /// Widget tests have no audio plugin: music is only started outside tests unless a test asks for it.
  @visibleForTesting
  static bool allowMusicInTests = false;
  static bool get _inTest => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  AudioPlayer? _player;
  AudioPlayer get _audioPlayer => _player ??= AudioPlayer();

  // ----- settings -----

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      sfxVolume = ((map['sfx'] as num?) ?? 1.0).toDouble().clamp(0.0, 1.0);
      musicVolume = ((map['music'] as num?) ?? 0.6).toDouble().clamp(0.0, 1.0);
      hapticEnabled = (map['haptic'] as bool?) ?? true;
      sfxEnabled = sfxVolume > 0;
    } catch (e) {
      debugPrint('AudioService load note: $e');
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode({'sfx': sfxVolume, 'music': musicVolume, 'haptic': hapticEnabled}));
    } catch (e) {
      debugPrint('AudioService save note: $e');
    }
  }

  void setSfxVolume(double v) {
    sfxVolume = v.clamp(0.0, 1.0);
    sfxEnabled = sfxVolume > 0;
  }

  void setMusicVolume(double v) {
    musicVolume = v.clamp(0.0, 1.0);
    _applyVolumes();
    if (musicVolume <= 0) {
      unawaited(_pauseMusic());
    } else if (_musicOn && !_musicPlaying) {
      unawaited(_resumeMusic());
    }
  }

  // ----- effects -----

  Future<void> _playSound(String assetName, {bool haptic = false, bool strong = false}) async {
    if (haptic && hapticEnabled) {
      try {
        await (strong ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact());
      } catch (_) {}
    }

    if (!sfxEnabled) return;

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('audio/$assetName'), volume: sfxVolume);
    } catch (e) {
      debugPrint('AudioService play error ($assetName): $e');
    }
  }

  void playTap() => _playSound('ui_tap.wav', haptic: true);
  void playBuy() => _playSound('ui_buy.wav', haptic: true);
  void playEvent() => _playSound('ui_event.wav', haptic: true);

  /// Popping a bubble: the effect and a firmer tap on the hand.
  void playBubble() => _playSound('ui_bubble.wav', haptic: true, strong: true);
  void playWin() => _playSound('ui_win.wav');
  void playLose() => _playSound('ui_lose.wav');

  // ----- music -----

  AudioPlayer? _calm;
  AudioPlayer? _tense;
  bool _musicOn = false;
  bool _musicPlaying = false;
  double _danger = 0.0;
  double _dangerTarget = 0.0;
  Timer? _ramp;

  /// How fast the cross-fade moves, danger units per second (a full swing takes about four seconds).
  static const double fadePerSecond = 0.25;

  /// Danger 0..1 from the adversary's progress (0..100): calm up to 20%, fully tense from 80%.
  static double dangerFromProgress(double progress) => ((progress - 20.0) / 60.0).clamp(0.0, 1.0);

  /// Volumes of the two layers for a danger level (equal-power cross-fade), before the music volume.
  static (double calm, double tense) layerGains(double danger) {
    final d = danger.clamp(0.0, 1.0);
    return (math.cos(d * math.pi / 2), math.sin(d * math.pi / 2));
  }

  double get danger => _danger;
  bool get musicRunning => _musicOn;

  Future<void> startMusic() async {
    if (_musicOn || musicVolume <= 0) return;
    if (_inTest && !allowMusicInTests) return;
    try {
      final (calmGain, tenseGain) = layerGains(_danger);
      _calm ??= AudioPlayer();
      _tense ??= AudioPlayer();
      await _calm!.setReleaseMode(ReleaseMode.loop);
      await _tense!.setReleaseMode(ReleaseMode.loop);
      await _calm!.play(AssetSource('music/calm.ogg'), volume: musicVolume * calmGain);
      await _tense!.play(AssetSource('music/tense.ogg'), volume: musicVolume * tenseGain);
      _musicOn = true;
      _musicPlaying = true;
      WidgetsBinding.instance.addObserver(this);
      _ensureRamp();
    } catch (e) {
      debugPrint('AudioService music start note: $e');
    }
  }

  Future<void> stopMusic() async {
    final wasOn = _musicOn;
    _musicOn = false;
    _musicPlaying = false;
    _ramp?.cancel();
    _ramp = null;
    if (wasOn) WidgetsBinding.instance.removeObserver(this);
    try {
      await _calm?.stop();
      await _tense?.stop();
    } catch (_) {}
  }

  /// The match's danger as adversary progress 0..100; the layers glide to it.
  void setDangerFromProgress(double progress) {
    _dangerTarget = dangerFromProgress(progress);
    _ensureRamp();
  }

  void _ensureRamp() {
    if (!_musicOn || _ramp != null || _danger == _dangerTarget) return;
    const tick = Duration(milliseconds: 120);
    _ramp = Timer.periodic(tick, (_) {
      final step = fadePerSecond * tick.inMilliseconds / 1000.0;
      final delta = (_dangerTarget - _danger).clamp(-step, step);
      _danger += delta;
      if ((_dangerTarget - _danger).abs() < 1e-6) {
        _danger = _dangerTarget;
        _ramp?.cancel();
        _ramp = null;
      }
      _applyVolumes();
    });
  }

  void _applyVolumes() {
    if (!_musicOn) return;
    final (calmGain, tenseGain) = layerGains(_danger);
    try {
      unawaited(_calm?.setVolume(musicVolume * calmGain).catchError((Object _) {}) ?? Future<void>.value());
      unawaited(_tense?.setVolume(musicVolume * tenseGain).catchError((Object _) {}) ?? Future<void>.value());
    } catch (_) {}
  }

  Future<void> _pauseMusic() async {
    _musicPlaying = false;
    try {
      await _calm?.pause();
      await _tense?.pause();
    } catch (_) {}
  }

  Future<void> _resumeMusic() async {
    if (!_musicOn || musicVolume <= 0) return;
    try {
      await _calm?.resume();
      await _tense?.resume();
      _musicPlaying = true;
      _applyVolumes();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_resumeMusic());
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      unawaited(_pauseMusic());
    }
  }
}
