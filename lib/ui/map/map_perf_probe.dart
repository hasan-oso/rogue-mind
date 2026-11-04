import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import 'world_map.dart';

/// Developer probe (G10e): plays a scripted session of real pointer events (pinch out, pan, pinch in, pan back) on the
/// world map and prints the frame timings the engine reports (build / raster per frame) as one JSON line:
///   PERF_PROBE_RESULT {...}
/// Started only with --dart-define=PERF_PROBE=true (tool/perf_phone.ps1), never reachable from the game.
class MapPerfProbe extends StatefulWidget {
  const MapPerfProbe({super.key});

  /// Length of the scripted session.
  static const Duration length = Duration(seconds: 24);

  @override
  State<MapPerfProbe> createState() => _MapPerfProbeState();
}

class _MapPerfProbeState extends State<MapPerfProbe> with SingleTickerProviderStateMixin {
  late final MatchController _controller;
  late final Ticker _ticker;
  final List<FrameTiming> _timings = [];
  bool _reported = false;

  // scripted gesture: 6 s cycle = pinch out 1.5 s, pan 1.5 s, pinch in 1.5 s, pan back 1.5 s
  static const double _segment = 1.5;
  int _segmentIndex = -1;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    _controller = MatchController(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 1)..init();
    _controller.setSpeed(4); // the simulation runs during the probe, so the terrain/markers repaint like in a match
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _ticker = createTicker(_onTick)..start();
  }

  void _onTimings(List<FrameTiming> t) => _timings.addAll(t);

  void _pointer(PointerEvent e) => GestureBinding.instance.handlePointerEvent(e);

  void _onTick(Duration elapsed) {
    if (elapsed >= MapPerfProbe.length) {
      _release();
      _ticker.stop();
      _report();
      return;
    }
    final seconds = elapsed.inMicroseconds / 1e6;
    final seg = (seconds / _segment).floor();
    final local = (seconds - seg * _segment) / _segment; // 0..1 inside the segment
    final kind = seg % 4; // 0 pinch out, 1 pan, 2 pinch in, 3 pan back
    final size = View.of(context).physicalSize / View.of(context).devicePixelRatio;
    final c = Offset(size.width / 2, size.height / 2);

    if (seg != _segmentIndex) {
      _release();
      _segmentIndex = seg;
      _press(kind, c);
    }
    switch (kind) {
      case 0:
      case 2:
        final spread = kind == 0 ? ui.lerpDouble(40, size.width * 0.38, local)! : ui.lerpDouble(size.width * 0.38, 40, local)!;
        _pointer(PointerMoveEvent(pointer: 1, device: 1, position: c + Offset(-spread, 0)));
        _pointer(PointerMoveEvent(pointer: 2, device: 2, position: c + Offset(spread, 0)));
      default:
        final dx = (kind == 1 ? -1 : 1) * math.sin(local * math.pi / 2) * size.width * 0.3;
        _pointer(PointerMoveEvent(pointer: 1, device: 1, position: c + Offset(kind == 1 ? size.width * 0.15 + dx : -size.width * 0.15 + dx, 0)));
    }
  }

  void _press(int kind, Offset c) {
    final size = View.of(context).physicalSize / View.of(context).devicePixelRatio;
    _pointer(const PointerAddedEvent(pointer: 1, device: 1));
    if (kind == 0 || kind == 2) {
      final spread = kind == 0 ? 40.0 : size.width * 0.38;
      _pointer(const PointerAddedEvent(pointer: 2, device: 2));
      _pointer(PointerDownEvent(pointer: 1, device: 1, position: c + Offset(-spread, 0)));
      _pointer(PointerDownEvent(pointer: 2, device: 2, position: c + Offset(spread, 0)));
    } else {
      _pointer(PointerDownEvent(pointer: 1, device: 1, position: c + Offset(kind == 1 ? size.width * 0.15 : -size.width * 0.15, 0)));
    }
    _down = true;
  }

  void _release() {
    if (!_down) return;
    for (final id in [1, 2]) {
      _pointer(PointerUpEvent(pointer: id, device: id, position: Offset.zero));
      _pointer(PointerRemovedEvent(pointer: id, device: id));
    }
    _down = false;
  }

  static double _pct(List<double> sorted, double p) => sorted.isEmpty ? 0 : sorted[((sorted.length - 1) * p).round()];

  void _report() {
    if (_reported) return;
    _reported = true;
    double ms(Duration d) => d.inMicroseconds / 1000.0;
    final raster = _timings.map((t) => ms(t.rasterDuration)).toList()..sort();
    final build = _timings.map((t) => ms(t.buildDuration)).toList()..sort();
    final total = _timings.map((t) => ms(t.totalSpan)).toList()..sort();
    double avg(List<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
    final jank = total.where((v) => v > 16.7).length;
    final result = {
      'frames': _timings.length,
      'build_ms_avg': double.parse(avg(build).toStringAsFixed(2)),
      'build_ms_p99': double.parse(_pct(build, 0.99).toStringAsFixed(2)),
      'raster_ms_avg': double.parse(avg(raster).toStringAsFixed(2)),
      'raster_ms_p90': double.parse(_pct(raster, 0.90).toStringAsFixed(2)),
      'raster_ms_p99': double.parse(_pct(raster, 0.99).toStringAsFixed(2)),
      'total_ms_p90': double.parse(_pct(total, 0.90).toStringAsFixed(2)),
      'total_ms_p99': double.parse(_pct(total, 0.99).toStringAsFixed(2)),
      'jank_over_16_7ms_pct': total.isEmpty ? 0 : double.parse((jank * 100 / total.length).toStringAsFixed(1)),
    };
    debugPrint('PERF_PROBE_RESULT ${jsonEncode(result)}');
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Scaffold(
        body: WorldMapWidget(
          regions: _controller.state.regions.values.toList(),
          worldData: GameRepository.instance.regionsRaw,
          role: _controller.state.role,
          bubbles: _controller.state.bubbles,
        ),
      ),
    );
  }
}
