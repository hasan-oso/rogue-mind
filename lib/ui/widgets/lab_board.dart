import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/num_format.dart';
import '../../core/points_scale.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'glass_panel.dart';

/// The mandatory lab step as a drawing (G11i, like the reference): a figure in the middle (a chip with a small neural network,
/// drawn in code) with five hexagonal slots around it joined by lines. A slot with "+" is empty; a tap opens its three options
/// with their descriptions; a filled slot shows the icon of its feature and the number of the option. On the right: a short
/// description, how much of the lab the player has discovered, and the big start button.
class LabBoard extends StatefulWidget {
  const LabBoard({
    super.key,
    required this.slots,
    required this.lang,
    required this.picks,
    required this.isOwned,
    required this.costOf,
    required this.borrowArmed,
    required this.onPick,
    required this.discovered,
    required this.borrowStrip,
    required this.startButton,
    this.role = 'rogue_ai',
  });

  /// The role being set up: the amounts of points in the option texts are read on its scale (G11k).
  final String role;

  /// data/lab_slots.json `slots`.
  final List<Map<String, dynamic>> slots;
  final String lang;

  /// slot id -> picked option id.
  final Map<String, String> picks;
  final bool Function(String optionId) isOwned;
  final int Function(Map<String, dynamic> option) costOf;

  /// The borrow ad was watched: a feature the player does not own may be picked once.
  final bool borrowArmed;

  /// The player tapped an option of [slotId] (the parent decides: pick, give back, borrow).
  final void Function(String slotId, Map<String, dynamic> option) onPick;

  /// 0..100: the share of the 15 options the player has unlocked.
  final double discovered;
  final Widget borrowStrip;
  final Widget startButton;

  @override
  State<LabBoard> createState() => _LabBoardState();
}

class _LabBoardState extends State<LabBoard> {
  String? _open; // the slot whose options are shown
  String? _focus; // the option described on the right

  static String _t(dynamic m, String lang) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';

  String _desc(Map<String, dynamic> o) => PointsScale.fillLab(_t(o['description'], widget.lang), o, widget.role);

  Map<String, dynamic>? _option(String? id) {
    if (id == null) return null;
    for (final s in widget.slots) {
      for (final o in (s['options'] as List).cast<Map<String, dynamic>>()) {
        if (o['id'] == id) return o;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final focus = _option(_focus);
    return Row(
      key: const Key('lab_board'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 6, child: LayoutBuilder(builder: (context, box) => _board(context, box, l))),
        const SizedBox(width: AppSizes.space12),
        Expanded(
          flex: 4,
          // G11o: the panel takes the room the screen leaves it (between the top row and the banner). What it says scrolls when the room
          // is short; the two buttons (borrow by an ad, Start) are pinned at its bottom, always inside the visible area.
          child: GlassPanel(
            blur: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    key: const Key('lab_panel_scroll'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l.setupStepLab, style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, color: AppColors.text)),
                        const SizedBox(height: AppSizes.space4),
                        Text(l.setupLabPicked('${widget.picks.length}'), key: const Key('lab_picked'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble)),
                        const SizedBox(height: AppSizes.space8),
                        if (focus == null)
                          Text(l.setupLabHint, key: const Key('lab_hint'), style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary, height: 1.4))
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_t(focus['name'], widget.lang), key: const Key('lab_focus_name'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge, color: AppColors.primary)),
                              const SizedBox(height: AppSizes.space4),
                              Text(_desc(focus), key: const Key('lab_focus_text'), style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary, height: 1.4)),
                            ],
                          ),
                        const SizedBox(height: AppSizes.space8),
                        Row(children: [
                          Expanded(child: Text(l.labDiscovered, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                          Text(nf.pct(widget.discovered), key: const Key('lab_discovered'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.text)),
                        ]),
                        const SizedBox(height: AppSizes.space4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                          child: LinearProgressIndicator(value: widget.discovered / 100.0, minHeight: 8, backgroundColor: Colors.white12, valueColor: const AlwaysStoppedAnimation(AppColors.primary)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.space8),
                widget.borrowStrip,
                const SizedBox(height: AppSizes.space8),
                widget.startButton,
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _board(BuildContext context, BoxConstraints box, AppLocalizations l) {
    final size = Size(box.maxWidth, box.maxHeight);
    final hex = (math.min(size.width, size.height) * 0.2).clamp(52.0, 96.0);
    final radius = math.min(size.width / 2 - hex, size.height / 2 - hex * 0.9).clamp(40.0, 400.0);
    final center = size.center(Offset.zero);
    final n = widget.slots.length;
    Offset at(int i) {
      final a = -math.pi / 2 + i * 2 * math.pi / n;
      return center + Offset(math.cos(a) * radius * 1.25, math.sin(a) * radius);
    }

    final base = <Widget>[
      Positioned.fill(child: CustomPaint(painter: _BoardPainter([for (var i = 0; i < n; i++) at(i)], [for (final s in widget.slots) widget.picks.containsKey(s['id'])], radius * 0.55))),
    ];
    final aboveScrim = <Widget>[]; // the slot whose options are open stays lit above the dimmed board
    int? openIndex;
    for (var i = 0; i < n; i++) {
      final slot = widget.slots[i];
      final id = slot['id'] as String;
      final picked = widget.picks[id];
      final pos = at(i);
      final optionIndex = picked == null ? null : ((slot['options'] as List).cast<Map<String, dynamic>>().indexWhere((o) => o['id'] == picked) + 1);
      final parts = <Widget>[
        Positioned(
          left: pos.dx - hex / 2,
          top: pos.dy - hex / 2,
          width: hex,
          height: hex,
          child: GestureDetector(
            key: Key('lab_slot_$id'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              _open = _open == id ? null : id;
              _focus = picked;
            }),
            child: Stack(alignment: Alignment.center, children: [
              CustomPaint(size: Size(hex, hex), painter: _SlotPainter(filled: picked != null, open: _open == id)),
              if (picked == null) Icon(Icons.add, size: hex * 0.42, color: AppColors.primary) else SvgIcon(slot['icon'] as String, size: hex * 0.44, color: AppColors.sea),
              if (optionIndex != null)
                PositionedDirectional(
                  end: hex * 0.06,
                  bottom: hex * 0.06,
                  child: Container(
                    width: 18,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.bubble, shape: BoxShape.circle),
                    child: Text('$optionIndex', key: Key('lab_slot_mark_$id'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.sea)), // l10n-ok: option number
                  ),
                ),
            ]),
          ),
        ),
        // the name sits on a dark backing so that the line to the chip does not run through it (G11k)
        Positioned(
          left: pos.dx - hex,
          top: pos.dy + hex / 2 + 2,
          width: hex * 2,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(color: AppColors.sea.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(6)),
              child: Text(_t(slot['name'], widget.lang), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            ),
          ),
        ),
      ];
      if (id == _open) {
        openIndex = i;
        aboveScrim.addAll(parts);
      } else {
        base.addAll(parts);
      }
    }
    final children = <Widget>[...base];
    if (openIndex != null) {
      final openSlot = widget.slots[openIndex];
      children.add(Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => setState(() => _open = null), child: const ColoredBox(color: Color(0x66070E1A)))));
      children.addAll(aboveScrim);
      children.add(_optionsPanel(l, openSlot, at(openIndex), hex, size));
    }
    return Stack(clipBehavior: Clip.hardEdge, children: children);
  }

  /// The three options of an open slot, next to the slot (on the side with more room) or, on a narrow board, below or above it:
  /// never over the slot itself (G11k).
  Widget _optionsPanel(AppLocalizations l, Map<String, dynamic> slot, Offset pos, double hex, Size size) {
    const gap = 10.0;
    const margin = 4.0;
    final freeRight = size.width - (pos.dx + hex / 2) - gap - margin;
    final freeLeft = pos.dx - hex / 2 - gap - margin;
    final panel = GlassPanel(
      key: Key('lab_options_${slot['id']}'),
      blur: true,
      padding: const EdgeInsets.all(AppSizes.space8),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final o in (slot['options'] as List).cast<Map<String, dynamic>>()) _option_(l, slot['id'] as String, o),
          ],
        ),
      ),
    );
    final free = math.max(freeRight, freeLeft);
    if (free >= 220) {
      final width = math.min(free, 380.0).toDouble();
      final toRight = freeRight >= freeLeft;
      final yFrac = (pos.dy / size.height * 2 - 1).clamp(-1.0, 1.0);
      return Positioned(
        left: toRight ? pos.dx + hex / 2 + gap : pos.dx - hex / 2 - gap - width,
        width: width,
        top: margin,
        bottom: margin,
        child: Align(alignment: Alignment(0, yFrac), child: panel),
      );
    }
    // narrow board: below the slot's name, or above the slot when there is more room there
    final width = math.min(size.width - 2 * margin - 8, 380.0);
    final left = (pos.dx - width / 2).clamp(margin, math.max(margin, size.width - width - margin)).toDouble();
    final below = size.height - (pos.dy + hex / 2 + 24) - margin;
    final above = pos.dy - hex / 2 - gap - margin;
    if (below >= above) {
      return Positioned(left: left, width: width, top: pos.dy + hex / 2 + 24, bottom: margin, child: Align(alignment: Alignment.topCenter, child: panel));
    }
    return Positioned(left: left, width: width, top: margin, bottom: size.height - (pos.dy - hex / 2 - gap), child: Align(alignment: Alignment.bottomCenter, child: panel));
  }

  Widget _option_(AppLocalizations l, String slotId, Map<String, dynamic> o) {
    final id = o['id'] as String;
    final owned = widget.isOwned(id);
    final picked = widget.picks[slotId] == id;
    final usable = owned || widget.borrowArmed || picked;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: InkWell(
        key: Key('lab_opt_$id'),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        onTap: usable
            ? () {
                widget.onPick(slotId, o);
                setState(() {
                  _focus = widget.picks.containsKey(slotId) ? widget.picks[slotId] : null;
                  _open = null;
                });
              }
            : () => setState(() => _focus = id),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.space8),
          decoration: BoxDecoration(
            color: picked ? AppColors.primary.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            border: Border.all(color: picked ? AppColors.primary : AppColors.cardBorder, width: picked ? 2 : 1),
          ),
          child: Opacity(
            opacity: usable ? 1 : 0.55,
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_t(o['name'], widget.lang), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody, color: AppColors.text)),
                    Text(_desc(o), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.3)),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.space8),
              if (picked)
                const Icon(Icons.check_circle, size: 20, color: AppColors.success)
              else if (!owned)
                Column(mainAxisSize: MainAxisSize.min, children: [
                  const SvgIcon('lock', size: 16, color: AppColors.warning),
                  Text(l.setupLabCost('${widget.costOf(o)}'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.bubble)),
                ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A hexagonal slot: dark with a "+" when empty, filled with the colour of the game when it holds a feature.
class _SlotPainter extends CustomPainter {
  _SlotPainter({required this.filled, required this.open});
  final bool filled;
  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 2;
    final c = size.center(Offset.zero);
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 180 * (60.0 * i - 90.0);
      final p = c + Offset(r * math.cos(a), r * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = filled ? AppColors.primary : const Color(0xFF14233B));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = open ? 3 : 2
          ..color = open ? Colors.white : AppColors.primary.withValues(alpha: filled ? 1 : 0.7));
  }

  @override
  bool shouldRepaint(covariant _SlotPainter old) => old.filled != filled || old.open != open;
}

/// The figure in the middle (a chip with a small neural network on it) and the lines from it to the slots.
class _BoardPainter extends CustomPainter {
  _BoardPainter(this.slots, this.filled, this.figureRadius);
  final List<Offset> slots;
  final List<bool> filled;
  final double figureRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < slots.length; i++) {
      canvas.drawLine(
          c,
          slots[i],
          Paint()
            ..strokeWidth = filled[i] ? 3 : 1.6
            ..color = AppColors.primary.withValues(alpha: filled[i] ? 0.9 : 0.35));
    }
    // glow and rings
    canvas.drawCircle(c, figureRadius * 1.5, Paint()..shader = RadialGradient(colors: [AppColors.primary.withValues(alpha: 0.35), AppColors.primary.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: figureRadius * 1.5)));
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = AppColors.primary.withValues(alpha: 0.5);
    canvas.drawCircle(c, figureRadius, ring);
    canvas.drawCircle(c, figureRadius * 0.78, ring..color = AppColors.primary.withValues(alpha: 0.3));
    // the chip: a rounded square with pins
    final half = figureRadius * 0.52;
    final chip = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: half * 2, height: half * 2), Radius.circular(half * 0.18));
    canvas.drawRRect(chip, Paint()..color = const Color(0xFF10223D));
    canvas.drawRRect(
        chip,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.primary);
    final pin = Paint()
      ..strokeWidth = 2
      ..color = AppColors.primary.withValues(alpha: 0.8);
    for (var k = -2; k <= 2; k++) {
      final o = k * half * 0.36;
      canvas.drawLine(c + Offset(o, -half), c + Offset(o, -half - 8), pin);
      canvas.drawLine(c + Offset(o, half), c + Offset(o, half + 8), pin);
      canvas.drawLine(c + Offset(-half, o), c + Offset(-half - 8, o), pin);
      canvas.drawLine(c + Offset(half, o), c + Offset(half + 8, o), pin);
    }
    // the neural network on the chip: three layers of nodes joined by thin lines
    const layers = [3, 4, 3];
    final nodes = <List<Offset>>[];
    for (var li = 0; li < layers.length; li++) {
      final x = (li - 1) * half * 0.55;
      nodes.add([for (var ni = 0; ni < layers[li]; ni++) c + Offset(x, (ni - (layers[li] - 1) / 2) * half * 0.38)]);
    }
    final link = Paint()
      ..strokeWidth = 0.9
      ..color = AppColors.primary.withValues(alpha: 0.45);
    for (var li = 0; li < nodes.length - 1; li++) {
      for (final a in nodes[li]) {
        for (final b in nodes[li + 1]) {
          canvas.drawLine(a, b, link);
        }
      }
    }
    final dot = Paint()..color = AppColors.bubble;
    for (final layer in nodes) {
      for (final p in layer) {
        canvas.drawCircle(p, math.max(2.5, half * 0.07), dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPainter old) => old.slots != slots || old.filled.toString() != filled.toString() || old.figureRadius != figureRadius;
}
