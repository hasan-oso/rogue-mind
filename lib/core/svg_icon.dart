import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Parses the `d` attribute of an SVG path into a Flutter [Path] (G11b). Supports M L H V C S Q T A Z in absolute and
/// relative form - everything the game-icons.net files use - without any package (no flutter_svg: the package list is
/// fixed by CLAUDE.md rule 5).
Path parseSvgPath(String d) {
  final s = _Scanner(d);
  final path = Path();
  var x = 0.0, y = 0.0; // current point
  var sx = 0.0, sy = 0.0; // start of the sub-path
  double? cx, cy; // last cubic control point (for S)
  double? qx, qy; // last quadratic control point (for T)
  String cmd = '';
  while (true) {
    s.skipSeparators();
    if (s.done) break;
    if (s.atCommand) {
      cmd = s.takeCommand();
      if (cmd == 'z' || cmd == 'Z') {
        path.close();
        x = sx;
        y = sy;
        cx = cy = qx = qy = null;
        continue;
      }
    } else if (cmd.isEmpty) {
      throw FormatException('path data must start with a command', d);
    }
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        final nx = s.number() + (rel ? x : 0), ny = s.number() + (rel ? y : 0);
        path.moveTo(nx, ny);
        x = sx = nx;
        y = sy = ny;
        cmd = rel ? 'l' : 'L'; // l10n-ok: SVG path command letters, further pairs are implicit line-to
        cx = cy = qx = qy = null;
      case 'L':
        final nx = s.number() + (rel ? x : 0), ny = s.number() + (rel ? y : 0);
        path.lineTo(nx, ny);
        x = nx;
        y = ny;
        cx = cy = qx = qy = null;
      case 'H':
        final nx = s.number() + (rel ? x : 0);
        path.lineTo(nx, y);
        x = nx;
        cx = cy = qx = qy = null;
      case 'V':
        final ny = s.number() + (rel ? y : 0);
        path.lineTo(x, ny);
        y = ny;
        cx = cy = qx = qy = null;
      case 'C':
        final x1 = s.number() + (rel ? x : 0), y1 = s.number() + (rel ? y : 0);
        final x2 = s.number() + (rel ? x : 0), y2 = s.number() + (rel ? y : 0);
        final nx = s.number() + (rel ? x : 0), ny = s.number() + (rel ? y : 0);
        path.cubicTo(x1, y1, x2, y2, nx, ny);
        cx = x2;
        cy = y2;
        qx = qy = null;
        x = nx;
        y = ny;
      case 'S':
        final x1 = cx == null ? x : 2 * x - cx, y1 = cy == null ? y : 2 * y - cy;
        final x2 = s.number() + (rel ? x : 0), y2 = s.number() + (rel ? y : 0);
        final nx = s.number() + (rel ? x : 0), ny = s.number() + (rel ? y : 0);
        path.cubicTo(x1, y1, x2, y2, nx, ny);
        cx = x2;
        cy = y2;
        qx = qy = null;
        x = nx;
        y = ny;
      case 'Q':
        final x1 = s.number() + (rel ? x : 0), y1 = s.number() + (rel ? y : 0);
        final nx = s.number() + (rel ? x : 0), ny = s.number() + (rel ? y : 0);
        path.quadraticBezierTo(x1, y1, nx, ny);
        qx = x1;
        qy = y1;
        cx = cy = null;
        x = nx;
        y = ny;
      case 'T':
        final x1 = qx == null ? x : 2 * x - qx, y1 = qy == null ? y : 2 * y - qy;
        final nx = s.number() + (rel ? x : 0), ny = s.number() + (rel ? y : 0);
        path.quadraticBezierTo(x1, y1, nx, ny);
        qx = x1;
        qy = y1;
        cx = cy = null;
        x = nx;
        y = ny;
      case 'A':
        final rx = s.number(), ry = s.number(), rot = s.number();
        final large = s.flag(), sweep = s.flag();
        final nx = s.number() + (rel ? x : 0), ny = s.number() + (rel ? y : 0);
        if (rx == 0 || ry == 0) {
          path.lineTo(nx, ny);
        } else {
          path.arcToPoint(
            Offset(nx, ny),
            radius: Radius.elliptical(rx.abs(), ry.abs()),
            rotation: rot,
            largeArc: large,
            clockwise: sweep,
          );
        }
        x = nx;
        y = ny;
        cx = cy = qx = qy = null;
      default:
        throw FormatException('unsupported path command $cmd', d);
    }
  }
  return path;
}

class _Scanner {
  _Scanner(this.d);
  final String d;
  int i = 0;
  static final _num = RegExp(r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');

  bool get done => i >= d.length;

  void skipSeparators() {
    while (i < d.length && (d[i] == ' ' || d[i] == ',' || d[i] == '\n' || d[i] == '\t' || d[i] == '\r')) {
      i++;
    }
  }

  bool get atCommand => i < d.length && RegExp(r'[A-Za-z]').hasMatch(d[i]);

  String takeCommand() => d[i++];

  double number() {
    skipSeparators();
    final m = _num.matchAsPrefix(d, i);
    if (m == null) throw FormatException('number expected at $i', d);
    i = m.end;
    return double.parse(m.group(0)!);
  }

  /// An arc flag is a single 0 or 1 and may be written without separators ("a1 1 0 011 1").
  bool flag() {
    skipSeparators();
    if (i >= d.length || (d[i] != '0' && d[i] != '1')) throw FormatException('flag expected at $i', d);
    return d[i++] == '1';
  }
}

/// A game-icons.net icon: the glyph path of `assets/icons/<id>.svg` (the black 512x512 background square is dropped)
/// scaled to a 1x1 box. Loaded once; [SvgIcons.preload] at start-up keeps every icon synchronous afterwards.
class SvgIcons {
  SvgIcons._();

  static final Map<String, Path> _paths = {};
  static final Map<String, Future<Path?>> _loading = {};

  static const _background = 'M0 0h512v512H0z';
  static final _dAttr = RegExp(r'<path\b[^>]*?\sd="([^"]+)"');

  /// The glyph path (unit box 0..1) of an SVG document: every `<path>` except the background square.
  static Path pathFromSvg(String svg) {
    final out = Path();
    for (final m in _dAttr.allMatches(svg)) {
      final d = m.group(1)!;
      if (d == _background) continue;
      out.addPath(parseSvgPath(d), Offset.zero);
    }
    return out.transform(Matrix4.diagonal3Values(1 / 512, 1 / 512, 1).storage);
  }

  /// The icon's path when it is already loaded, else null.
  static Path? cached(String id) => _paths[id];

  static Future<Path?> load(String id, {AssetBundle? bundle}) {
    final hit = _paths[id];
    if (hit != null) return SynchronousFuture(hit);
    return _loading.putIfAbsent(id, () async {
      try {
        final svg = await (bundle ?? rootBundle).loadString('assets/icons/$id.svg');
        final p = pathFromSvg(svg);
        _paths[id] = p;
        return p;
      } catch (e) {
        debugPrint('SvgIcons: $id could not be loaded: $e');
        return null;
      }
    });
  }

  static Future<void> preload(Iterable<String> ids, {AssetBundle? bundle}) async {
    await Future.wait([for (final id in ids) load(id, bundle: bundle)]);
  }

  /// For tests: forget everything that was loaded.
  @visibleForTesting
  static void reset() {
    _paths.clear();
    _loading.clear();
  }
}

/// Draws an icon from [SvgIcons] in one colour. Draws nothing (and reserves its size) until the icon is loaded.
class SvgIcon extends StatefulWidget {
  const SvgIcon(this.id, {super.key, this.size = 24, this.color, this.semanticLabel});
  final String id;
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  State<SvgIcon> createState() => _SvgIconState();
}

class _SvgIconState extends State<SvgIcon> {
  Path? _path;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant SvgIcon old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _resolve();
  }

  void _resolve() {
    final hit = SvgIcons.cached(widget.id);
    if (hit != null) {
      _path = hit;
      return;
    }
    _path = null;
    final id = widget.id;
    SvgIcons.load(id).then((p) {
      if (mounted && widget.id == id && p != null) setState(() => _path = p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? IconTheme.of(context).color ?? Colors.white;
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: _path == null ? null : CustomPaint(painter: _SvgIconPainter(_path!, color)),
      ),
    );
  }
}

class _SvgIconPainter extends CustomPainter {
  _SvgIconPainter(this.path, this.color);
  final Path path;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width, size.height);
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SvgIconPainter old) => old.path != path || old.color != color;
}
