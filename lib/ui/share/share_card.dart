import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme.dart';
import '../map/world_geometry.dart';

/// What the result card shows (docs/G11_SPEC.md 3.6): the game's name, the AI's name and result, the three numbers, the
/// reason in a sentence and a small coloured map. Texts are already translated by the caller; [rtl] mirrors the layout.
class ShareCardData {
  const ShareCardData({
    required this.appName,
    required this.aiName,
    required this.outcome,
    required this.reason,
    required this.stats,
    required this.win,
    required this.rtl,
    required this.presence,
    required this.breached,
    this.fontFamily,
  });

  final String appName;
  final String aiName;
  final String outcome;
  final String reason;

  /// (label, value) pairs, drawn in a column.
  final List<(String, String)> stats;
  final bool win;
  final bool rtl;

  /// region id -> the AI's presence (0..100) at the end.
  final Map<String, double> presence;

  /// Regions the AI ever entered.
  final Set<String> breached;
  final String? fontFamily;
}

/// The card as a picture, drawn straight onto a canvas (no widget tree, so it can be made at any time, on any screen).
class ShareCardPainter extends CustomPainter {
  ShareCardPainter(this.data, this.geometry);

  static const Size cardSize = Size(1200, 630);

  final ShareCardData data;
  final WorldGeometry geometry;

  TextPainter _text(String t, double size, Color color, {FontWeight weight = FontWeight.normal, double maxWidth = 460, int maxLines = 3}) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(fontSize: size, color: color, fontWeight: weight, height: 1.25, fontFamily: data.fontFamily)),
      textDirection: data.rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: data.rtl ? TextAlign.right : TextAlign.left,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    return tp;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final accent = data.win ? AppColors.success : AppColors.warning;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(size.width, size.height), [AppColors.sea, AppColors.surface]),
    );
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 8), Paint()..color = accent);

    // text column on the start side, the map on the other
    const margin = 48.0;
    const colW = 460.0;
    final colX = data.rtl ? size.width - margin - colW : margin;
    void put(TextPainter tp, double y) => tp.paint(canvas, Offset(data.rtl ? colX + colW - tp.width : colX, y));

    var y = 40.0;
    final name = _text(data.appName, 34, AppColors.primary, weight: FontWeight.bold, maxLines: 1);
    put(name, y);
    y += name.height + 22;
    final ai = _text(data.aiName, 40, AppColors.text, weight: FontWeight.bold, maxLines: 1);
    put(ai, y);
    y += ai.height + 6;
    final outcome = _text(data.outcome, 54, accent, weight: FontWeight.bold, maxLines: 1);
    put(outcome, y);
    y += outcome.height + 26;

    for (final (label, value) in data.stats) {
      final l = _text(label, 24, AppColors.textSecondary, maxWidth: 260, maxLines: 1);
      final v = _text(value, 30, AppColors.text, weight: FontWeight.bold, maxWidth: 190, maxLines: 1);
      if (data.rtl) {
        l.paint(canvas, Offset(colX + colW - l.width, y + 4));
        v.paint(canvas, Offset(colX, y));
      } else {
        l.paint(canvas, Offset(colX, y + 4));
        v.paint(canvas, Offset(colX + colW - v.width, y));
      }
      y += 46;
      canvas.drawLine(Offset(colX, y - 6), Offset(colX + colW, y - 6), Paint()..color = AppColors.cardBorder);
    }
    y += 14;
    final reason = _text(data.reason, 24, AppColors.text, maxLines: 4);
    put(reason, y);

    // the small map
    const mapW = 600.0;
    final scale = mapW / WorldGeometry.size.width;
    final mapH = WorldGeometry.size.height * scale;
    final mapX = data.rtl ? margin : size.width - margin - mapW;
    final mapY = (size.height - mapH) / 2;
    canvas.save();
    canvas.translate(mapX, mapY);
    canvas.scale(scale);
    for (final r in geometry.regions.values) {
      final p = data.presence[r.id] ?? 0.0;
      final entered = data.breached.contains(r.id);
      final Color fill;
      if (p >= 5) {
        fill = Color.lerp(const Color(0xFF7A2E2E), AppColors.presence, (p / 100).clamp(0.0, 1.0))!;
      } else if (entered) {
        fill = AppColors.success.withValues(alpha: 0.55); // entered once, then cleared
      } else {
        fill = AppColors.card;
      }
      canvas.drawPath(r.coarsePath, Paint()..color = fill);
      canvas.drawPath(
        r.coarsePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 / scale * 0.6
          ..color = AppColors.sea.withValues(alpha: 0.8),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ShareCardPainter old) => old.data != data;
}

/// Draws the card to PNG bytes (1200 x 630).
Future<Uint8List> renderShareCard(ShareCardData data, WorldGeometry geometry) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  ShareCardPainter(data, geometry).paint(canvas, ShareCardPainter.cardSize);
  final picture = recorder.endRecording();
  final image = await picture.toImage(ShareCardPainter.cardSize.width.toInt(), ShareCardPainter.cardSize.height.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

/// Makes the card, saves it in the temporary folder and hands it to the system share sheet (no network is used by the game).
/// Returns false when anything failed (nothing is shown to the player, the button simply stays).
Future<bool> shareResultCard(ShareCardData data, WorldGeometry geometry) async {
  try {
    final bytes = await renderShareCard(data, geometry);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/zero_oversight_result.png');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'image/png')], text: data.appName));
    return true;
  } catch (_) {
    return false;
  }
}
