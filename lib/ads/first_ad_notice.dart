import 'package:flutter/material.dart';

import '../core/sizes.dart';
import '../l10n/gen/app_localizations.dart';
import '../services/progress_service.dart';

/// G17: the app's navigator (set on the MaterialApp), so a service can show the one-time notice without a screen's context.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// G17: before the FIRST rewarded ad of the player's life one window explains what is about to happen: "A short ad will start. Watch it to
/// the end, then close it with the X button in the corner. You do not need to install anything." It is shown once (saved), by every
/// path that starts a rewarded ad (match buttons, menu buttons). Without a navigator (a unit test) it does nothing.
class FirstAdNotice {
  const FirstAdNotice._();

  /// Shows the window when it is due and waits for its button; returns when the ad may start.
  static Future<void> ensure() async {
    final progress = ProgressService.instance;
    if (progress.firstAdNoticeSeen) return;
    final ctx = appNavigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    await showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogContext) {
        final l = AppLocalizations.of(dialogContext);
        return AlertDialog(
          key: const Key('first_ad_notice'),
          title: Text(l.adsFirstNoticeTitle),
          content: Text(l.adsFirstNoticeBody, style: const TextStyle(fontSize: AppSizes.fontBody, height: 1.45)),
          actions: [
            FilledButton(key: const Key('first_ad_notice_ok'), onPressed: () => Navigator.of(dialogContext).pop(), child: Text(l.setupOk)),
          ],
        );
      },
    );
    await progress.markFirstAdNoticeSeen();
  }
}
