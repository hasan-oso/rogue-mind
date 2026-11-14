import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import 'glass_panel.dart';

/// G11i: the look of the setup screens, drawn in code (no Material cards): a deep blue ground with soft rings and a glow in the
/// middle, like the reference screens.
class SetupBackdrop extends StatelessWidget {
  const SetupBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _BackdropPainter(), child: child);
}

class _BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0B1A33), Color(0xFF0F1B2D)]).createShader(rect));
    final c = size.center(Offset.zero);
    final r = size.shortestSide;
    canvas.drawCircle(c, r * 0.75, Paint()..shader = RadialGradient(colors: [AppColors.primary.withValues(alpha: 0.22), AppColors.primary.withValues(alpha: 0.0)]).createShader(Rect.fromCircle(center: c, radius: r * 0.75)));
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.primary.withValues(alpha: 0.12);
    for (final k in const [0.42, 0.58, 0.74]) {
      canvas.drawCircle(c, r * k, ring);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// One big setup card (a role, an AI type or a difficulty): a large icon, a title, a description of two lines, an optional list
/// of light lines, a lock when it is locked. All the cards of a step are equal and fill the width of the screen.
class SetupCard extends StatelessWidget {
  const SetupCard({
    super.key,
    required this.iconId,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
    this.lockText,
    this.info,
    this.lines = const [],
    this.footer,
    this.accent,
    this.compact = false,
  });

  final String iconId;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback? onTap;
  final String? lockText;
  final String? info;

  /// Three light lines (the difficulty cards).
  final List<String> lines;

  /// Below the card text: the unlock-by-ad strip of a locked card.
  final Widget? footer;
  final Color? accent;

  /// Narrow cards (six per row): smaller icon and text.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final locked = lockText != null;
    final color = accent ?? AppColors.primary;
    // G17: no text of a card is cut: nothing has an ellipsis or a line limit, and the whole content (footer included) is scaled down to
    // the card when the screen is short (a test at 450 / 540 / 720 dp in the three languages refuses a cut text or a scale under 0.7)
    Widget contentFor(double iconBox) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          height: iconBox,
          width: iconBox,
          child: Stack(alignment: Alignment.center, children: [
            CustomPaint(size: Size(iconBox, iconBox), painter: _HexPainter(color, selected)),
            SvgIcon(iconId, size: iconBox * 0.5, color: selected ? color : AppColors.text),
            if (locked) PositionedDirectional(end: 0, top: 0, child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: AppColors.sea, shape: BoxShape.circle), child: const SvgIcon('lock', size: 14, color: AppColors.warning))),
          ]),
        ),
        SizedBox(height: compact ? AppSizes.space4 : AppSizes.space8),
        Text(title, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: compact ? AppSizes.fontBody : AppSizes.fontTitle, color: AppColors.text)),
        const SizedBox(height: AppSizes.space4),
        Text(body, textAlign: TextAlign.center, style: TextStyle(fontSize: compact ? AppSizes.fontCaption : AppSizes.fontBodySmall, color: AppColors.textSecondary, height: 1.35)),
        if (lines.isNotEmpty) ...[
          const SizedBox(height: AppSizes.space8),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(line, textAlign: TextAlign.center, style: TextStyle(fontSize: AppSizes.fontCaption, color: selected ? AppColors.text : AppColors.textSecondary)), // G11k: readable on the lit card
            ),
        ],
        if (locked) ...[
          const SizedBox(height: AppSizes.space4),
          Text(lockText!, textAlign: TextAlign.center, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.warning, fontWeight: FontWeight.bold)),
        ],
        if (info != null) ...[
          const SizedBox(height: AppSizes.space4),
          Text(info!, key: const Key('trial_on'), textAlign: TextAlign.center, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.bubble, fontWeight: FontWeight.bold)),
        ],
        if (footer != null) ...[const SizedBox(height: AppSizes.space8), footer!],
      ],
    );
    return GlassPanel(
      selected: selected,
      dim: locked,
      accent: color,
      padding: EdgeInsets.all(compact ? AppSizes.space8 : AppSizes.space12),
      child: LayoutBuilder(
        builder: (context, box) => InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          onTap: locked ? null : onTap,
          child: Opacity(
            opacity: locked ? 0.65 : 1,
            child: FittedBox(
              key: const Key('setup_card_fit'),
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              // G17: on a short card the icon is smaller, so the text keeps its size
              child: SizedBox(width: box.maxWidth, child: contentFor(compact ? 52.0 : (box.maxHeight < 330 ? 44.0 : 72.0))),
            ),
          ),
        ),
      ),
    );
  }
}

/// G17: one small chip of the AI-type row (icon and name only, a lock badge when locked): six fit in one row at any phone size; the
/// selected type's text lives in the details panel under the row, where it has the whole width and is never cut.
class TypeChip extends StatelessWidget {
  const TypeChip({super.key, required this.iconId, required this.title, required this.selected, required this.viewed, required this.locked, required this.onTap});
  final String iconId;
  final String title;
  final bool selected;
  final bool viewed;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.primary;
    return GlassPanel(
      selected: selected || viewed,
      dim: locked && !viewed,
      accent: color,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 44,
              width: 44,
              child: Stack(alignment: Alignment.center, children: [
                CustomPaint(size: const Size(44, 44), painter: _HexPainter(color, selected)),
                SvgIcon(iconId, size: 22, color: selected ? color : AppColors.text),
                if (locked) PositionedDirectional(end: 0, top: 0, child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: AppColors.sea, shape: BoxShape.circle), child: const SvgIcon('lock', size: 12, color: AppColors.warning))),
              ]),
            ),
            const SizedBox(height: 2),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall, color: selected ? AppColors.text : AppColors.textSecondary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The hexagon behind a card's icon.
class _HexPainter extends CustomPainter {
  _HexPainter(this.color, this.selected);
  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 1;
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 180 * (60.0 * i - 90.0);
      final p = size.center(Offset.zero) + Offset(r * math.cos(a), r * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: selected ? 0.28 : 0.12));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 2.4 : 1.4
          ..color = color.withValues(alpha: selected ? 1 : 0.55));
  }

  @override
  bool shouldRepaint(covariant _HexPainter old) => old.color != color || old.selected != selected;
}
