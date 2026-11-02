import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  bool sfxEnabled = true;

  AudioPlayer? _player;

  AudioPlayer get _audioPlayer => _player ??= AudioPlayer();

  Future<void> _playSound(String assetName, {bool haptic = false}) async {
    if (haptic) {
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
    }

    if (!sfxEnabled) return;

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('audio/$assetName'));
    } catch (e) {
      debugPrint('AudioService play error ($assetName): $e');
    }
  }

  void playTap() => _playSound('ui_tap.wav', haptic: true);
  void playBuy() => _playSound('ui_buy.wav', haptic: true);
  void playEvent() => _playSound('ui_event.wav', haptic: true);
  void playBubble() => _playSound('ui_bubble.wav', haptic: true);
  void playWin() => _playSound('ui_win.wav');
  void playLose() => _playSound('ui_lose.wav');
}
