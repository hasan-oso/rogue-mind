import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:engine/engine.dart' show RegionState;
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';

/// Full-screen "World" sheet (A13 item 6): a line chart of both sides' progress over the days + a table of the regions.
class WorldSheet extends StatefulWidget {
  const WorldSheet({super.key, required this.controller});

  final MatchController controller;

  @override
  State<WorldSheet> createState() => _WorldSheetState();
}

class _WorldSheetState extends State<WorldSheet> {
  int _tab = 0; // 0 = progress chart, 1 = regions table

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space8),
              child: Row(
                children: [
                  const Icon(Icons.public, color: AppColors.primary, size: 20),
                  const SizedBox(width: AppSizes.space8),
                  Text(
                    l10n.worldSheetTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody, color: AppColors.text),
                  ),
                  const Spacer(),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment<int>(
                        value: 0,
                        icon: const Icon(Icons.show_chart, size: 16),
                        label: Text(l10n.worldTabProgress),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        icon: const Icon(Icons.table_chart, size: 16),
                        label: Text(l10n.worldTabRegions),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (set) => setState(() => _tab = set.first),
                  ),
                  const SizedBox(width: AppSizes.space12),
                  IconButton(
                    tooltip: l10n.commonCloseBtn,
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) => _tab == 0
                    ? _ProgressView(controller: widget.controller)
                    : _RegionsView(controller: widget.controller),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- progress chart

class _ProgressView extends StatelessWidget {
  const _ProgressView({required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final rescuer = controller.isRescuer;
    final history = controller.progressHistory;

    final ownColor = rescuer ? AppColors.oversight : AppColors.presence;
    final oppColor = rescuer ? AppColors.presence : AppColors.oversight;
    final ownLabel = rescuer ? l10n.statContainmentProgress : l10n.statAutonomyProgress;
    final oppLabel = rescuer ? l10n.worldLineAiAutonomy : l10n.worldLineHumanCountermeasures;
    final limit = controller.opponentLimit;

    return Padding(
      padding: const EdgeInsetsDirectional.all(AppSizes.space16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space8),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _LegendItem(color: ownColor, label: ownLabel, value: nf.pct(controller.ownProgress)),
                _LegendItem(color: oppColor, label: oppLabel, value: nf.pct(controller.opponentProgress)),
                _LegendItem(color: AppColors.warning, label: l10n.worldLimitLabel(nf.pct(limit)), value: null, dashed: true),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.space12),
          Expanded(
            child: Container(
              padding: const EdgeInsetsDirectional.all(AppSizes.space12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: history.isEmpty
                  ? Center(
                      child: Text(
                        l10n.worldWaiting,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontBody),
                      ),
                    )
                  : CustomPaint(
                      size: Size.infinite,
                      painter: _ProgressPainter(
                        history: history,
                        limit: limit,
                        ownColor: ownColor,
                        oppColor: oppColor,
                        textDirection: Directionality.of(context),
                        nf: nf,
                        axisTitle: l10n.worldAxisDays,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label, required this.value, this.dashed = false});

  final Color color;
  final String label;
  final String? value;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: dashed ? 0 : 4,
          decoration: BoxDecoration(
            color: dashed ? null : color,
            border: dashed ? Border(top: BorderSide(color: color, width: 2)) : null,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSizes.space8),
        if (value != null) ...[
          Text(value!, style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge, color: color)),
          const SizedBox(width: AppSizes.space8),
        ],
        Text(label, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter({
    required this.history,
    required this.limit,
    required this.ownColor,
    required this.oppColor,
    required this.textDirection,
    required this.nf,
    required this.axisTitle,
  });

  final List<ProgressPoint> history;
  final double limit;
  final Color ownColor;
  final Color oppColor;

  /// Time starts at the start side of the reading direction (right in RTL).
  final TextDirection textDirection;
  final NumFmt nf;
  final String axisTitle;

  static const double _yAxisWidth = 40.0;
  static const double _edgePad = 8.0;
  static const double _topPad = 8.0;
  static const double _bottomPad = 34.0;

  TextPainter _text(String s, Color c, {double size = AppSizes.fontCaption, bool bold = false}) {
    return TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: c, fontSize: size, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      textDirection: textDirection,
      maxLines: 1,
    )..layout();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (history.isEmpty) return;
    final rtl = textDirection == TextDirection.rtl;

    final plotLeft = rtl ? _edgePad : _yAxisWidth;
    final plotRight = size.width - (rtl ? _yAxisWidth : _edgePad);
    final plotTop = _topPad;
    final plotBottom = size.height - _bottomPad;
    final pw = plotRight - plotLeft;
    final ph = plotBottom - plotTop;
    if (pw <= 0 || ph <= 0) return;

    final maxDay = math.max(240, history.last.day).toDouble();

    double xOf(num day) {
      final f = (day / maxDay).clamp(0.0, 1.0);
      return rtl ? plotRight - f * pw : plotLeft + f * pw;
    }

    double yOf(num v) => plotBottom - (v.clamp(0, 100) / 100.0) * ph;

    // Grid lines (0 / 25 / 50 / 75 / 100) and Y labels on the start side.
    final gridPaint = Paint()
      ..color = AppColors.cardBorder.withValues(alpha: 0.5)
      ..strokeWidth = 1.0;
    for (final v in const [0, 25, 50, 75, 100]) {
      final y = yOf(v);
      canvas.drawLine(Offset(plotLeft, y), Offset(plotRight, y), gridPaint);
      final tp = _text(nf.n(v), AppColors.textMuted);
      final dx = rtl ? plotRight + 4 : plotLeft - 4 - tp.width;
      tp.paint(canvas, Offset(dx, y - tp.height / 2));
    }

    // X ticks: 0, 1/4, 1/2, 3/4, 1 of the span.
    for (var i = 0; i <= 4; i++) {
      final day = maxDay * i / 4.0;
      final x = xOf(day);
      canvas.drawLine(Offset(x, plotBottom), Offset(x, plotBottom + 3), gridPaint);
      final tp = _text(nf.n(day), AppColors.textMuted);
      final dx = (x - tp.width / 2).clamp(0.0, math.max(0.0, size.width - tp.width)).toDouble();
      tp.paint(canvas, Offset(dx, plotBottom + 4));
    }
    final title = _text(axisTitle, AppColors.textSecondary);
    title.paint(canvas, Offset((plotLeft + plotRight - title.width) / 2, plotBottom + 4 + 14));

    // Loss threshold marker (dashed) on the adversary scale.
    final limitY = yOf(limit);
    final dashPaint = Paint()
      ..color = AppColors.warning
      ..strokeWidth = 1.5;
    const dash = 8.0;
    const gap = 5.0;
    for (var x = 0.0; x < pw; x += dash + gap) {
      final x0 = plotLeft + x;
      final x1 = math.min(x0 + dash, plotRight);
      canvas.drawLine(Offset(x0, limitY), Offset(x1, limitY), dashPaint);
    }
    final limitText = _text(nf.pct(limit), AppColors.warning, bold: true);
    final limitDy = limitY < plotTop + limitText.height + 2 ? limitY + 2 : limitY - limitText.height - 2;
    limitText.paint(canvas, Offset(rtl ? plotLeft + 2 : plotRight - limitText.width - 2, limitDy));

    // Lines.
    Path pathOf(double Function(ProgressPoint) pick) {
      final p = Path();
      for (var i = 0; i < history.length; i++) {
        final pt = history[i];
        final x = xOf(pt.day);
        final y = yOf(pick(pt));
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      return p;
    }

    Paint linePaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(plotLeft - 2, plotTop - 2, plotRight + 2, plotBottom + 2));
    canvas.drawPath(pathOf((p) => p.opponent), linePaint(oppColor));
    canvas.drawPath(pathOf((p) => p.own), linePaint(ownColor));
    canvas.restore();

    // Current-value dots.
    final last = history.last;
    canvas.drawCircle(Offset(xOf(last.day), yOf(last.opponent)), 3.5, Paint()..color = oppColor);
    canvas.drawCircle(Offset(xOf(last.day), yOf(last.own)), 3.5, Paint()..color = ownColor);
  }

  @override
  bool shouldRepaint(covariant _ProgressPainter old) =>
      old.history.length != history.length ||
      (history.isNotEmpty && old.history.isNotEmpty && old.history.last.day != history.last.day) ||
      old.limit != limit ||
      old.textDirection != textDirection ||
      old.ownColor != ownColor ||
      old.axisTitle != axisTitle;
}

// ---------------------------------------------------------------- regions table

class _RegionsView extends StatelessWidget {
  const _RegionsView({required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final lang = Localizations.localeOf(context).languageCode;

    final names = <String, String>{};
    for (final r in GameRepository.instance.regionsData) {
      final n = r['name'];
      if (n is Map) {
        final v = n[lang] ?? n['en'];
        if (v is String) names[r['id'] as String] = v;
      }
    }

    final regions = controller.state.regions.values.toList()
      ..sort((a, b) {
        // Unrevealed regions last (their numbers are hidden), then by AI presence descending.
        if (a.isRevealed != b.isRevealed) return a.isRevealed ? -1 : 1;
        return b.aiPresence.compareTo(a.aiPresence);
      });

    const headStyle = TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontCaption, color: AppColors.textSecondary);

    return Padding(
      padding: const EdgeInsetsDirectional.all(AppSizes.space16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: AppColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              color: AppColors.surfaceElevated,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space10),
              child: Row(
                children: [
                  Expanded(flex: 3, child: Text(l10n.worldColRegionName, style: headStyle)),
                  Expanded(flex: 2, child: Text(l10n.regionAiPresence, style: headStyle.copyWith(color: AppColors.presence))),
                  Expanded(flex: 2, child: Text(l10n.regionOversight, style: headStyle.copyWith(color: AppColors.oversight))),
                  Expanded(flex: 2, child: Text(l10n.regionTrust, style: headStyle.copyWith(color: AppColors.publicTrust))),
                  Expanded(flex: 4, child: Text(l10n.worldColPortsStatus, style: headStyle)),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.cardBorder),
            Expanded(
              child: ListView.separated(
                itemCount: regions.length,
                separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.cardBorder),
                itemBuilder: (context, i) => _RegionRow(
                  region: regions[i],
                  name: names[regions[i].id] ?? regions[i].name,
                  controller: controller,
                  nf: nf,
                  l10n: l10n,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegionRow extends StatelessWidget {
  const _RegionRow({
    required this.region,
    required this.name,
    required this.controller,
    required this.nf,
    required this.l10n,
  });

  final RegionState region;
  final String name;
  final MatchController controller;
  final NumFmt nf;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final r = region;
    final revealed = r.isRevealed;

    Widget cell(int flex, String text, Color color) => Expanded(
          flex: flex,
          child: Text(
            revealed ? text : l10n.worldUnknown,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: revealed ? FontWeight.bold : FontWeight.normal,
              fontSize: AppSizes.fontBodySmall,
              color: revealed ? color : AppColors.textMuted,
            ),
          ),
        );

    Widget port(IconData icon, String label, bool closed) => Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSizes.space8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: closed ? AppColors.warning : AppColors.success),
              const SizedBox(width: 2),
              Text(
                closed ? l10n.regionPortClosed(label) : l10n.regionPortOpen(label),
                style: TextStyle(fontSize: 9, color: closed ? AppColors.warning : AppColors.success),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall, color: AppColors.text),
            ),
          ),
          cell(2, nf.pct(r.aiPresence), AppColors.presence),
          cell(2, nf.pct(r.oversight), AppColors.oversight),
          cell(2, nf.pct(r.trust), AppColors.publicTrust),
          Expanded(
            flex: 4,
            child: revealed
                ? Wrap(
                    children: [
                      port(Icons.flight, l10n.regionPortAir, controller.isAirportClosed(r)),
                      port(Icons.directions_boat, l10n.regionPortSea, controller.isSeaportClosed(r)),
                      port(Icons.terrain, l10n.regionPortLand, controller.isBorderClosed(r)),
                    ],
                  )
                : Text(
                    l10n.worldUnknown,
                    style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textMuted),
                  ),
          ),
        ],
      ),
    );
  }
}
