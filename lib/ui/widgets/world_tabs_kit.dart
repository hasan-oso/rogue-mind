import 'package:engine/engine.dart' show RegionState;
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import '../../ads/match_ad_gate.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/containment_notes.dart';
import '../../services/game_repository.dart';
import 'ad_reason.dart';
import '../../services/match_controller.dart';
import '../map/world_geometry.dart';
import 'glass_panel.dart';
import 'hook_ad_button.dart';
import '../../core/plurals.dart';

/// G11m: the pieces the two World screens share (the AI's [WorldSheet] and the rescuer's RescuerWorldScreen): the tab button, the
/// mini map, the presence-over-days chart, the two "what speeds it up / slows it down" lines and the "delay the opponent" button.

/// One tab of the tab bar at the top of the World screens.
class WorldTabButton extends StatelessWidget {
  const WorldTabButton({super.key, required this.iconId, required this.label, required this.selected, required this.onTap});
  final String iconId;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.sea : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: selected ? AppColors.primary : AppColors.cardBorder),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SvgIcon(iconId, size: 20, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: color)),
          ]),
        ),
      ),
    );
  }
}

/// The top row of a World screen: the close button, then the tabs (keys `<prefix>_tab_<i>`).
class WorldTabBar extends StatelessWidget {
  const WorldTabBar({super.key, required this.prefix, required this.closeKey, required this.tabs, required this.selected, required this.onSelect, required this.onClose});
  final String prefix;
  final Key closeKey;

  /// (icon id, label) per tab.
  final List<(String, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        IconButton(key: closeKey, tooltip: l.aiClose, onPressed: onClose, icon: const Icon(Icons.close, color: AppColors.text)),
        const SizedBox(width: AppSizes.space4),
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                Expanded(child: WorldTabButton(key: Key('${prefix}_tab_$i'), iconId: tabs[i].$1, label: tabs[i].$2, selected: i == selected, onTap: () => onSelect(i))),
                if (i < tabs.length - 1) const SizedBox(width: AppSizes.space4),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The name of a continent (data/regions.json) in [lang].
String continentNameFor(String id, String lang) {
  for (final d in GameRepository.instance.continentsData) {
    if (d['id'] == id) {
      final name = d['name'];
      if (name is Map) return (name[lang] ?? name['en'] ?? id).toString();
    }
  }
  return id;
}

/// Non-interactive world map in a frame: [painter] draws the countries (use [WorldGeometry] for the outlines).
class MiniWorldMap extends StatelessWidget {
  const MiniWorldMap({super.key, required this.painter, this.mapKey});
  final CustomPainter painter;
  final Key? mapKey;

  static WorldGeometry get geometry => WorldGeometry.fromJson(GameRepository.instance.regionsRaw);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: AppColors.sea, borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.cardBorder)),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: WorldGeometry.size.width,
          height: WorldGeometry.size.height,
          child: IgnorePointer(child: CustomPaint(key: mapKey, painter: painter)),
        ),
      ),
    );
  }
}

/// The countries that work against the AI, in two tones (see [contributionOf] for the rule).
class ContributionMapPainter extends CustomPainter {
  ContributionMapPainter({required this.geometry, required this.contributions});
  final WorldGeometry geometry;
  final Map<String, Contribution> contributions;

  static const Color quiet = AppColors.card;
  static const Color oversight = Color(0xFF3E78A0);
  static const Color campaign = AppColors.primary;

  static Color colorOf(Contribution c) => switch (c) {
        Contribution.campaign => campaign,
        Contribution.oversight => oversight,
        Contribution.none => quiet,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0x55A5B8D8);
    for (final wr in geometry.regions.values) {
      canvas.drawPath(wr.coarsePath, fill..color = colorOf(contributions[wr.id] ?? Contribution.none));
      canvas.drawPath(wr.coarsePath, border);
    }
  }

  @override
  bool shouldRepaint(covariant ContributionMapPainter old) => !mapEquals(old.contributions, contributions);
}

/// A colour swatch with its label (map legends).
class LegendSwatch extends StatelessWidget {
  const LegendSwatch({super.key, required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 14, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary))),
      ]);
}

/// A line chart of the presence over the days, drawn with a CustomPaint (no chart package). [points] are (day, percent).
class PresenceChart extends StatelessWidget {
  const PresenceChart({super.key, required this.points, required this.totalDays, required this.color});
  final List<(int, double)> points;
  final int totalDays;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tw = (GameRepository.instance.freePlayRaw['worldTabs'] as Map).cast<String, dynamic>();
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ChartPainter(
              points: points,
              totalDays: totalDays,
              yStep: (tw['chartMinMax'] as num).toDouble(),
              xTicks: (tw['chartDayTicks'] as num).toInt(),
              color: color,
              base: DefaultTextStyle.of(context).style,
            ),
          ),
        ),
        if (points.length < 2) Center(child: Text(l.worldtabsChartEmpty, style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textMuted))),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({required this.points, required this.totalDays, required this.yStep, required this.xTicks, required this.color, required this.base});
  final TextStyle base;
  final List<(int, double)> points;
  final int totalDays;
  final double yStep;
  final int xTicks;
  final Color color;

  void _label(Canvas canvas, String text, Offset at, {bool rightAligned = false, bool centered = false}) {
    final tp = TextPainter(text: TextSpan(text: text, style: base.copyWith(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.normal)), textDirection: TextDirection.ltr)..layout();
    final dx = rightAligned ? at.dx - tp.width : (centered ? at.dx - tp.width / 2 : at.dx);
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, right = 10.0, top = 8.0, bottom = 20.0;
    final plot = Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    if (plot.width <= 0 || plot.height <= 0) return;
    var peak = 0.0;
    for (final p in points) {
      if (p.$2 > peak) peak = p.$2;
    }
    final maxY = (peak / yStep).ceil().clamp(1, 100) * yStep;
    final days = totalDays <= 0 ? 1 : totalDays;
    double x(num day) => plot.left + plot.width * (day / days).clamp(0.0, 1.0);
    double y(double v) => plot.bottom - plot.height * (v / maxY).clamp(0.0, 1.0);

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final v = maxY * i / 2;
      canvas.drawLine(Offset(plot.left, y(v)), Offset(plot.right, y(v)), grid);
      _label(canvas, '${v.round()}%', Offset(plot.left - 4, y(v)), rightAligned: true); // l10n-ok: number
    }
    for (var i = 0; i <= xTicks; i++) {
      final d = (days * i / xTicks).round();
      canvas.drawLine(Offset(x(d), plot.top), Offset(x(d), plot.bottom), grid);
      _label(canvas, '$d', Offset(x(d), plot.bottom + 10), centered: true); // l10n-ok: number
    }
    if (points.length < 2) return;
    final line = Path()..moveTo(x(points.first.$1), y(points.first.$2));
    for (final p in points.skip(1)) {
      line.lineTo(x(p.$1), y(p.$2));
    }
    final area = Path.from(line)
      ..lineTo(x(points.last.$1), plot.bottom)
      ..lineTo(x(points.first.$1), plot.bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.18));
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    canvas.drawCircle(Offset(x(points.last.$1), y(points.last.$2)), 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.points.length != points.length || old.color != color || old.totalDays != totalDays || (points.isNotEmpty && old.points.isNotEmpty && old.points.last != points.last);
}

/// A titled panel with the chart inside (the right half of the Data tabs).
class ChartPanel extends StatelessWidget {
  const ChartPanel({super.key, required this.title, required this.points, required this.totalDays, required this.color, required this.chartKey});
  final String title;
  final List<(int, double)> points;
  final int totalDays;
  final Color color;
  final Key chartKey;

  @override
  Widget build(BuildContext context) {
    final nf = NumFmt.of(context);
    return GlassPanel(
      padding: const EdgeInsets.all(AppSizes.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.text))),
            if (points.isNotEmpty) Text(nf.pct(points.last.$2), style: TextStyle(fontWeight: FontWeight.bold, color: color)),
          ]),
          const SizedBox(height: AppSizes.space8),
          Expanded(child: PresenceChart(key: chartKey, points: points, totalDays: totalDays, color: color)),
        ],
      ),
    );
  }
}

/// Two lines under each other: what speeds the containment up and what slows it down. [upGood] says which colour the first one
/// has (green for the rescuer, red for the AI).
class NotesCard extends StatelessWidget {
  const NotesCard({super.key, required this.upTitle, required this.upText, required this.downTitle, required this.downText, required this.upGood});
  final String upTitle;
  final String upText;
  final String downTitle;
  final String downText;
  final bool upGood;

  @override
  Widget build(BuildContext context) {
    Widget row(Key key, String title, String text, Color color) => Row(
          key: key,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 4, height: 34, margin: const EdgeInsetsDirectional.only(end: AppSizes.space8), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppSizes.fontBodySmall, color: color, fontWeight: FontWeight.bold)),
              ]),
            ),
          ],
        );
    return GlassPanel(
      key: const Key('world_notes'),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(const Key('world_speeds_up'), upTitle, upText, upGood ? AppColors.success : AppColors.warning),
          const SizedBox(height: AppSizes.space8),
          row(const Key('world_slows_down'), downTitle, downText, upGood ? AppColors.warning : AppColors.success),
        ],
      ),
    );
  }
}

/// The ARB text of a [ContainmentNotes] pair.
({String up, String down}) noteTexts(AppLocalizations l, ContainmentNotes n, {required bool rescuer}) {
  return (
    up: switch (n.up) {
      SpeedUp.attentionHigh => l.worldtabsUpAttention,
      SpeedUp.manyBreaches => l.worldtabsUpBreaches,
      SpeedUp.oversightHigh => l.worldtabsUpOversight,
      SpeedUp.measuresActive => l.worldtabsUpMeasures,
      SpeedUp.nothing => l.worldtabsUpNothing,
    },
    down: switch (n.down) {
      SlowDown.delayActive => l.worldtabsDownDelay(Plurals.days(l, n.delayDays)),
      SlowDown.stealthHigh => rescuer ? l.worldtabsDownStealthRescuer : l.worldtabsDownStealthAi,
      SlowDown.worldCalm => l.worldtabsDownCalm,
      SlowDown.manyUnknown => l.worldtabsDownUnknown,
      SlowDown.oversightLow => l.worldtabsDownOversightLow,
      SlowDown.nothing => l.worldtabsDownNothing,
    },
  );
}

/// The "delay the opponent" button of the Containment / AI tabs: the same ad hook as the adversary sheet (`delay_opponent`,
/// offered from [MatchController.opponentDelayOffered], paced by [MatchController.adBlock], paid through
/// [MatchController.watchAdFor]); disabled with its reason when it cannot be used now.
class DelayOpponentSection extends StatelessWidget {
  const DelayOpponentSection({super.key, required this.controller});
  final MatchController controller;

  static const String hookId = 'delay_opponent'; // l10n-ok: ad hook id

  /// Why the button is off now, or null when it can be pressed.
  static String? reasonOf(AppLocalizations l, MatchController c) {
    if (!c.opponentDelayOffered) return l.worldtabsDelayNotOffered;
    final block = c.adBlock(hookId);
    if (block == null) return c.adBusy ? l.worldtabsDelayWait : null;
    return switch (block) {
      MatchAdBlock.tooEarly => l.worldtabsDelayTooEarly,
      MatchAdBlock.disabled || MatchAdBlock.matchCap || MatchAdBlock.dayCap || MatchAdBlock.hookCap || MatchAdBlock.onceOnly => l.worldtabsDelayLimit,
      MatchAdBlock.hookCooldown || MatchAdBlock.globalCooldown => adReasonText(l, c, hookId) ?? l.worldtabsDelayWait, // G14: the seconds left
      MatchAdBlock.busy => l.worldtabsDelayWait,
      MatchAdBlock.adUnavailable => l.worldtabsDelayNoAd,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reason = reasonOf(l, controller);
    return GlassPanel(
      key: const Key('world_delay'),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space8),
      child: Row(
        children: [
          HookAdButton(controller: controller, hookId: hookId, label: l.adHookDelayOpponent, enabled: controller.opponentDelayOffered, showReason: false),
          const SizedBox(width: AppSizes.space12),
          Expanded(
            child: Text(
              reason ?? l.worldtabsDelayHint,
              key: const Key('world_delay_reason'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: AppSizes.fontCaption, color: reason == null ? AppColors.textSecondary : AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// A header cell and a data cell of the country tables.
Widget tableCell(String t, {int flex = 1, TextStyle? style, TextAlign align = TextAlign.center}) =>
    Expanded(flex: flex, child: Text(t, textAlign: align, maxLines: 1, overflow: TextOverflow.ellipsis, style: style ?? const TextStyle(fontSize: AppSizes.fontBodySmall)));

const TextStyle tableHeaderStyle = TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: AppColors.textSecondary);

/// The countries by AI presence, strongest first (ties by id, so the order is stable).
List<RegionState> byPresence(Iterable<RegionState> regions) => regions.toList()
  ..sort((a, b) {
    final c = b.aiPresence.compareTo(a.aiPresence);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
