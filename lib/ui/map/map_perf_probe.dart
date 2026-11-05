import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../../services/new_game_config.dart';
import '../screens/match_screen.dart';
import 'world_map.dart';

/// Developer probe (G10e): plays a scripted session of real pointer events (pinch out, pan, pinch in, pan back) on the
/// world map and prints the frame timings the engine reports (build / raster per frame) as one JSON line:
///   PERF_PROBE_RESULT {...}
/// Started only with --dart-define=PERF_PROBE=true (tool/perf_phone.ps1), never reachable from the game.
/// Variant of one probe run, chosen at launch by the route `/perf?sim=1&full=0&backdrop=1` (adb `am start --es route`).
class PerfOptions {
  const PerfOptions({this.sim = true, this.full = false, this.backdrop = true, this.layers = 'tmd', this.shadow = true, this.image = true, this.net = true, this.free = false});

  /// The daily simulation keeps running (x4) during the gestures.
  final bool sim;

  /// The real match screen around the map instead of the bare map.
  final bool full;

  /// The cached terrain bitmap while the camera moves.
  final bool backdrop;

  /// Layers drawn: t(errain) m(arkers) d(ynamic).
  final String layers;

  /// Region labels with their blurred shadows.
  final bool shadow;

  /// The Earth picture under the regions (G11b).
  final bool image;

  /// Fibre, cables and satellites (G11b).
  final bool net;

  /// A free-play match of the AI role (G11c: the new bottom bar and map) instead of scenario s1.
  final bool free;

  factory PerfOptions.fromRoute(String route) {
    final q = Uri.tryParse(route)?.queryParameters ?? const {};
    return PerfOptions(
      sim: q['sim'] != '0',
      full: q['full'] == '1',
      backdrop: q['backdrop'] != '0',
      layers: q['layers'] ?? 'tmd',
      shadow: q['shadow'] != '0',
      image: q['image'] != '0',
      net: q['net'] != '0',
      free: q['free'] == '1',
    );
  }

  String get label => 'sim=${sim ? 1 : 0} full=${full ? 1 : 0} backdrop=${backdrop ? 1 : 0} layers=$layers shadow=${shadow ? 1 : 0} image=${image ? 1 : 0} net=${net ? 1 : 0} free=${free ? 1 : 0}';
}

class MapPerfProbe extends StatefulWidget {
  const MapPerfProbe({super.key, this.options = const PerfOptions()});

  final PerfOptions options;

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
  int? _startMicros;

  // scripted gesture: 6 s cycle = pinch out 1.5 s, pan 1.5 s, pinch in 1.5 s, pan back 1.5 s
  static const double _segment = 1.5;
  int _segmentIndex = -1;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.options.free
        ? (MatchController(
            scenarioId: 'free_rogue',
            difficulty: 'normal',
            seed: 1,
            config: NewGameConfig(aiTypeId: 'chat', aiName: 'Perf-1'), // l10n-ok: probe data
          )
          ..init()
          ..chooseStartRegion('amavi'))
        : (MatchController(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 1)..init());
    // the simulation runs during the probe (x4), so the terrain/markers repaint like in a match; PERF_PAUSE_SIM stops it
    _controller.state.unlockedSpeeds.addAll([2, 4]); // the probe measures x4: the ad locks are not part of it
    _controller.setSpeed(widget.options.sim ? 4 : 0);
    _controller.addListener(_answerDecisions);
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _ticker = createTicker(_onTick);
    // the scripted gesture starts after the first frames (hit testing needs a laid-out view) and a short warm-up,
    // whose frames are part of the report as "startup" so first-use stalls stay visible
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) _ticker.start();
      });
    });
  }

  void _onTimings(List<FrameTiming> t) => _timings.addAll(t);

  /// A decision window would swallow the scripted pointer events: answer it (first choice) and close the window.
  void _answerDecisions() {
    final ev = _controller.pendingEvent;
    if (ev == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _controller.pendingEvent == null) return;
      final nav = Navigator.of(context);
      if (nav.canPop()) nav.pop();
      _controller.chooseEventChoice(ev['id'] as String, 0);
    });
  }

  void _pointer(PointerEvent e) => GestureBinding.instance.handlePointerEvent(e);

  void _onTick(Duration elapsed) {
    _startMicros ??= developer.Timeline.now; // same monotonic clock as FrameTiming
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

  static double _r(double v) => double.parse(v.toStringAsFixed(2));

  /// Summary of a group of frames: worst frame, how many exceed one 60 Hz frame (16.7 ms) in total / in the UI thread
  /// (build) / in the raster thread, and the averages of the two threads.
  Map<String, num> _summary(Iterable<FrameTiming> frames) {
    final list = frames.toList();
    double ms(Duration d) => d.inMicroseconds / 1000.0;
    final total = [for (final t in list) ms(t.totalSpan)]..sort();
    final build = [for (final t in list) ms(t.buildDuration)]..sort();
    final raster = [for (final t in list) ms(t.rasterDuration)]..sort();
    double avg(List<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
    int over(List<double> v) => v.where((x) => x > 16.7).length;
    return {
      'frames': list.length,
      'worst_total_ms': _r(total.isEmpty ? 0 : total.last),
      'worst_ui_ms': _r(build.isEmpty ? 0 : build.last),
      'worst_raster_ms': _r(raster.isEmpty ? 0 : raster.last),
      'over_16_7_total': over(total),
      'over_16_7_ui': over(build),
      'over_16_7_raster': over(raster),
      'ui_ms_avg': _r(avg(build)),
      'raster_ms_avg': _r(avg(raster)),
      'total_ms_p90': _r(_pct(total, 0.90)),
      'total_ms_p99': _r(_pct(total, 0.99)),
    };
  }

  void _report() {
    if (_reported) return;
    _reported = true;
    // frame start relative to the probe start -> gesture segment (1.5 s each; a 6 s cycle = out, pan, in, pan back)
    int segmentOf(FrameTiming t) {
      final us = t.timestampInMicroseconds(ui.FramePhase.buildStart) - (_startMicros ?? 0);
      return us < 0 ? -1 : (us / 1e6 / _segment).floor();
    }

    final names = ['pinch_out', 'pan', 'pinch_in', 'pan_back'];
    final result = <String, Object>{
      'variant': widget.options.label,
      'all': _summary(_timings),
      'first_cycle': _summary(_timings.where((t) => segmentOf(t) >= 0 && segmentOf(t) < 4)),
      'later_cycles': _summary(_timings.where((t) => segmentOf(t) >= 4)),
      'first_1_5s': _summary(_timings.where((t) => segmentOf(t) == 0)),
      for (var k = 0; k < 4; k++) names[k]: _summary(_timings.where((t) => segmentOf(t) >= 0 && segmentOf(t) % 4 == k)),
    };
    // one short line per section (logcat cuts long lines)
    for (final e in result.entries) {
      if (e.key == 'variant') continue;
      debugPrint('PERF_PROBE_RESULT ${jsonEncode({'variant': widget.options.label, 'section': e.key, 'data': e.value})}');
    }
    debugPrint('PERF_PROBE_DONE');
  }

  @override
  void dispose() {
    _controller.removeListener(_answerDecisions);
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        // PERF_FULL_MATCH: the real match screen (top bar, bottom bar, news bar...) around the map, as in a match
        if (widget.options.full) {
          return MatchScreen(scenarioId: _controller.scenarioId, difficulty: 'normal', controller: _controller, startSequence: false);
        }
        return Scaffold(
          body: WorldMapWidget(
            regions: _controller.state.regions.values.toList(),
            worldData: GameRepository.instance.regionsRaw,
            networkData: GameRepository.instance.networkRaw,
            role: _controller.state.role,
            bubbles: _controller.state.bubbles,
          ),
        );
      },
    );
  }
}
