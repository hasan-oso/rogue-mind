// Synthesises short UI sound effects as 16-bit mono WAV files (DATA_SPEC §assets_manifest).
// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int _sampleRate = 44100;

List<int> _buildWav(List<double> samples) {
  final numSamples = samples.length;
  final subChunk2Size = numSamples * 2; // 16-bit = 2 bytes per sample
  final chunkSize = 36 + subChunk2Size;

  final bytes = ByteData(44 + subChunk2Size);
  // RIFF header
  bytes.setUint8(0, 0x52); // 'R'
  bytes.setUint8(1, 0x49); // 'I'
  bytes.setUint8(2, 0x46); // 'F'
  bytes.setUint8(3, 0x46); // 'F'
  bytes.setUint32(4, chunkSize, Endian.little);
  bytes.setUint8(8, 0x57); // 'W'
  bytes.setUint8(9, 0x41); // 'A'
  bytes.setUint8(10, 0x56); // 'V'
  bytes.setUint8(11, 0x45); // 'E'

  // fmt chunk
  bytes.setUint8(12, 0x66); // 'f'
  bytes.setUint8(13, 0x6D); // 'm'
  bytes.setUint8(14, 0x74); // 't'
  bytes.setUint8(15, 0x20); // ' '
  bytes.setUint32(16, 16, Endian.little); // Subchunk1Size (16 for PCM)
  bytes.setUint16(20, 1, Endian.little); // AudioFormat (1 for PCM)
  bytes.setUint16(22, 1, Endian.little); // NumChannels (1 mono)
  bytes.setUint32(24, _sampleRate, Endian.little); // SampleRate
  bytes.setUint32(28, _sampleRate * 2, Endian.little); // ByteRate
  bytes.setUint16(32, 2, Endian.little); // BlockAlign
  bytes.setUint16(34, 16, Endian.little); // BitsPerSample

  // data chunk
  bytes.setUint8(36, 0x64); // 'd'
  bytes.setUint8(37, 0x61); // 'a'
  bytes.setUint8(38, 0x74); // 't'
  bytes.setUint8(39, 0x61); // 'a'
  bytes.setUint32(40, subChunk2Size, Endian.little);

  for (var i = 0; i < numSamples; i++) {
    final s = samples[i].clamp(-1.0, 1.0);
    final val = (s * 32767.0).round();
    bytes.setInt16(44 + i * 2, val, Endian.little);
  }

  return bytes.buffer.asUint8List();
}

List<double> _synthTone({
  required double durationSec,
  required double startFreq,
  double? endFreq,
  double peak = 0.5,
}) {
  final numSamples = (_sampleRate * durationSec).round();
  final out = List<double>.filled(numSamples, 0.0);
  final endF = endFreq ?? startFreq;

  for (var i = 0; i < numSamples; i++) {
    final t = i / _sampleRate;
    final progress = t / durationSec;
    final curFreq = startFreq + (endF - startFreq) * progress;

    // Envelope: quick attack, exponential decay
    final env = progress < 0.1 ? progress / 0.1 : exp(-3.0 * (progress - 0.1));
    final sample = sin(2 * pi * curFreq * t) * peak * env;
    out[i] = sample;
  }
  return out;
}

List<double> _synthChord({
  required double durationSec,
  required List<double> freqs,
  double peak = 0.5,
}) {
  final numSamples = (_sampleRate * durationSec).round();
  final out = List<double>.filled(numSamples, 0.0);

  for (var i = 0; i < numSamples; i++) {
    final t = i / _sampleRate;
    final progress = t / durationSec;
    final env = progress < 0.05 ? progress / 0.05 : exp(-2.5 * progress);

    var sum = 0.0;
    for (final f in freqs) {
      sum += sin(2 * pi * f * t);
    }
    out[i] = (sum / freqs.length) * peak * env;
  }
  return out;
}

void main() {
  final outDir = Directory('assets/audio');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  final sounds = <String, List<double>>{
    // 1. ui_tap: crisp 45ms blip
    'ui_tap.wav': _synthTone(durationSec: 0.045, startFreq: 880, endFreq: 440, peak: 0.35),

    // 2. ui_buy: bright affirmative 150ms ascending chirp
    'ui_buy.wav': _synthTone(durationSec: 0.15, startFreq: 523.25, endFreq: 1046.5, peak: 0.4),

    // 3. ui_event: dual alert chime
    'ui_event.wav': _synthChord(durationSec: 0.25, freqs: [659.25, 987.77], peak: 0.4),

    // 4. ui_bubble: cheerful pop sound
    'ui_bubble.wav': _synthTone(durationSec: 0.1, startFreq: 400, endFreq: 1200, peak: 0.45),

    // 5. ui_win: major victory chord (C major: C5, E5, G5, C6)
    'ui_win.wav': _synthChord(durationSec: 0.6, freqs: [523.25, 659.25, 783.99, 1046.5], peak: 0.5),

    // 6. ui_lose: descending minor chord
    'ui_lose.wav': _synthTone(durationSec: 0.5, startFreq: 330, endFreq: 165, peak: 0.4),
  };

  for (final entry in sounds.entries) {
    final wavBytes = _buildWav(entry.value);
    final file = File('${outDir.path}/${entry.key}');
    file.writeAsBytesSync(wavBytes);
    print('Generated ${file.path} (${wavBytes.length} bytes)');
  }

  print('All 6 UI sound effects synthesized successfully.');
}

