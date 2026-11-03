/// Single file for all dimensions, spacings, and layout sizes (GAME_DESIGN §14).
abstract final class AppSizes {
  // Spacing & Padding
  static const double space2 = 2.0;
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space10 = 10.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;

  // Ad Separation (D33: >= 16dp from navigation buttons)
  static const double adButtonSeparation = 16.0;
  static const double minTouch = 48.0;

  // Icon Sizes (GAME_DESIGN §14: 20dp, 24dp, 32dp only)
  static const double iconSmall = 20.0;
  static const double iconMedium = 24.0;
  static const double iconLarge = 32.0;

  // Border Radii
  static const double radiusSmall = 6.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 18.0;
  static const double radiusPill = 999.0;

  // Typography Sizes
  static const double fontCaption = 11.0;
  static const double fontBodySmall = 12.0;
  static const double fontBody = 14.0;
  static const double fontBodyLarge = 16.0;
  static const double fontTitle = 18.0;
  static const double fontHeadline = 22.0;
  static const double fontDisplay = 28.0;

  // Hex Map Dimensions
  static const double hexRadius = 42.0;
  static const double hexWidth = 72.746; // sqrt(3) * hexRadius
  static const double hexHeight = 84.0; // 2 * hexRadius
  static const double hexStrokeWidth = 2.0;
  static const double hexSelectedStrokeWidth = 3.5;
  static const double linkStrokeWidth = 1.5;

  // Map Controls & Floating Elements
  static const double bubbleDiameter = 36.0;
  static const double statBarHeight = 52.0;
  static const double topBarHeight = 56.0;
  static const double bottomActionHeight = 64.0;

  // Card & Sheet Heights
  static const double regionCardHeight = 220.0;
  static const double abilityCardHeight = 90.0;
  static const double eventDialogMaxWidth = 420.0;
  static const double maxContentWidth = 600.0;
}

