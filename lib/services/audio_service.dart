import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One audio channel as the service uses it (G11j): the real one wraps `audioplayers`, a test records what it is told.
abstract class AudioChannel {
  /// Plays [asset] (under assets/) once at [volume], from the start.
  Future<void> playOnce(String asset, double volume);

  /// Plays [asset] in a loop at [volume].
  Future<void> playLoop(String asset, double volume);
  Future<void> setVolume(double volume);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
}

/// Why the music was silent (G11j): on Android every `AudioPlayer` asks for audio focus by default, and the focus goes to the
/// last one that asked - so the tense loop (volume 0 at the start) took it from the calm loop and the first effect took it
/// from both. A game that mixes its own channels asks for no focus at all: no player ever pauses another.
final AudioContext mixingContext = AudioContext(
  android: const AudioContextAndroid(
    audioFocus: AndroidAudioFocus.none,
    contentType: AndroidContentType.music,
    usageType: AndroidUsageType.game,
    isSpeakerphoneOn: false,
    stayAwake: false,
  ),
  iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
);

class _RealChannel implements AudioChannel {
  _RealChannel() {
    unawaited(_player.setAudioContext(mixingContext).catchError((Object _) {}));
  }

  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> playOnce(String asset, double volume) async {
    await _player.stop();
    await _player.setReleaseMode(ReleaseMode.release);
    await _player.play(AssetSource(asset), volume: volume);
  }

  @override
  Future<void> playLoop(String asset, double volume) async {
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource(asset), volume: volume);
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> resume() => _player.resume();
  @override
  Future<void> stop() => _player.stop();
}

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

  /// Makes the channels (a test replaces it with a recorder).
  @visibleForTesting
  static AudioChannel Function() channelFactory = _RealChannel.new;

  AudioChannel? _player;
  AudioChannel get _audioPlayer => _player ??= channelFactory();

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
      await _audioPlayer.playOnce('audio/$assetName', sfxVolume);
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

  AudioChannel? _calm;
  AudioChannel? _tense;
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

  /// How many match screens want the music now: a replay opens the new match before the old one closes, and the old one's
  /// stop must not silence the new one (G11j).
  int _users = 0;

  Future<void> startMusic() async {
    _users++;
    if (_musicOn || musicVolume <= 0) return;
    if (_inTest && !allowMusicInTests) return;
    try {
      final (calmGain, tenseGain) = layerGains(_danger);
      _calm ??= channelFactory();
      _tense ??= channelFactory();
      // the calm layer is audible from the first second: a failure of the tense one must not take it away
      await _calm!.playLoop('music/calm.ogg', musicVolume * calmGain);
      _musicOn = true;
      _musicPlaying = true;
      await _tense!.playLoop('music/tense.ogg', musicVolume * tenseGain);
      WidgetsBinding.instance.addObserver(this);
      _ensureRamp();
    } catch (e) {
      debugPrint('AudioService music start note: $e');
    }
  }

  Future<void> stopMusic() async {
    if (_users > 0) _users--;
    if (_users > 0) return; // another match screen still plays it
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

  /// Test hook: forgets the channels and the state of an earlier test.
  @visibleForTesting
  void resetForTests() {
    _ramp?.cancel();
    _ramp = null;
    _calm = null;
    _tense = null;
    _player = null;
    _musicOn = false;
    _musicPlaying = false;
    _users = 0;
    _danger = 0;
    _dangerTarget = 0;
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
