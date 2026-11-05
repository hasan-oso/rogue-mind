import 'package:flutter/widgets.dart';

import '../core/sizes.dart';
import 'ads_hub.dart';

/// G11i: the banner strip. A band of fixed height (50 dp of banner plus [AppSizes.bannerGap] above and below, so no button is
/// ever closer than 8 dp) that every screen reserves at its bottom, so nothing jumps when the ad arrives. The ad itself is only
/// built while this screen is the one the player sees (`TickerMode`: a screen under another one is paused) and the screen has
/// not asked to hide it (a window, the pause menu or the guided tour is open): one ad view per screen at most.
class BannerSlot extends StatelessWidget {
  const BannerSlot({super.key, this.hidden = false});

  /// A window, the pause menu or the "Learn" tour is open over the screen.
  final bool hidden;

  /// The height the slot always takes.
  static const double height = AppSizes.bannerHeight + 2 * AppSizes.bannerGap;

  @override
  Widget build(BuildContext context) {
    // not current = a window, a sheet, the pause menu or another screen is open over this one: the ad is hidden
    final show = !hidden && TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
    return SizedBox(
      key: const Key('banner_slot'),
      height: height,
      child: Center(child: show ? AdsHub.service.buildBanner(context) : const SizedBox.shrink()),
    );
  }
}
