import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The Earth picture under the map (G11b): NASA Blue Marble, cropped to the map's latitude band (84 N to 57 S, see
/// docs/ASSETS.md section 7). 3600x1410 pixels = exactly two pixels per map pixel, so region polygons and the picture
/// line up. Decoded once and shared; until it is ready the terrain is drawn in flat colours.
class WorldImage {
  WorldImage._();

  static const String asset = 'assets/map/blue_marble.jpg';

  static ui.Image? _image;
  static Future<ui.Image?>? _loading;

  /// The decoded picture, or null while it is loading (or when it could not be loaded).
  static ui.Image? get image => _image;

  /// Test switch: false keeps the flat-colour terrain (widget tests that do not need the picture).
  static bool enabled = true;

  static Future<ui.Image?> load({AssetBundle? bundle}) {
    if (!enabled) return Future.value(null);
    final hit = _image;
    if (hit != null) return SynchronousFuture(hit);
    return _loading ??= () async {
      try {
        final data = await (bundle ?? rootBundle).load(asset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        _image = frame.image;
        return _image;
      } catch (e) {
        debugPrint('WorldImage: $asset could not be loaded: $e');
        _loading = null;
        return null;
      }
    }();
  }

  @visibleForTesting
  static void reset() {
    _image?.dispose();
    _image = null;
    _loading = null;
  }
}
