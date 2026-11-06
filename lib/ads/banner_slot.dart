import 'package:flutter/widgets.dart';

import '../core/sizes.dart';
import 'ads_hub.dart';

/// G11i: the banner strip. A band of fixed height (50 dp of banner plus [AppSizes.bannerGap] above and below, so no button is
/// ever closer than 8 dp) that every screen reserves at its bottom, so nothing jumps when the ad arrives. The ad view is drawn
/// only while this screen is the one the player sees (`TickerMode`: a screen under another one is paused) and the screen has
/// not asked to hide it (a window, the pause menu or the guided tour is open): one ad view on screen at a time.
///
/// G11l: the ad view itself stays mounted (and keeps its loaded ad) while it is hidden, so opening a window no longer throws the
/// ad away; the empty slot is the same size as the loaded one and carries no text. In the match ([compact]) the slot sits in the
/// bottom row between the two big buttons: the room it is given is its width, and its height is [AppSizes.bannerRowHeight].
class BannerSlot extends StatelessWidget {
  const BannerSlot({super.key, this.hidden = false, this.compact = false});

  /// A window, the pause menu or the "Learn" tour is open over the screen.
  final bool hidden;

  /// The match's bottom row: no vertical gaps (the row's height is the slot's), the width is whatever the row leaves.
  final bool compact;

  /// The height the full-width strip always takes.
  static const double height = AppSizes.bannerHeight + 2 * AppSizes.bannerGap;

  @override
  Widget build(BuildContext context) {
    // not current = a window, a sheet, the pause menu or another screen is open over this one: the ad is hidden
    final show = !hidden && TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
    return SizedBox(
      key: const Key('banner_slot'),
      height: compact ? AppSizes.bannerRowHeight : height,
      child: LayoutBuilder(
        builder: (context, box) => Center(child: AdsHub.service.buildBanner(context, visible: show, width: box.hasBoundedWidth ? box.maxWidth : null, height: box.hasBoundedHeight ? box.maxHeight : null)),
      ),
    );
  }
}
