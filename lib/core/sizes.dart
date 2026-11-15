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

  // Banner strip (G11i): a reserved band of the standard 320x50 banner, and the gap kept from any button.
  /// G17: a news headline stays on the bar at least this long (real seconds) before the next one replaces it.
  static const int newsMinShowSec = 6;

  /// G17: how long the floating numbers of a decision stay on screen (ms).
  static const int effectPopMs = 2800;

  /// G18: the real time between the closing of a window and the opening of the next one.
  static const int windowGapMs = 2000;
  static const double bannerHeight = 50.0;
  static const double bannerWidth = 320.0;
  static const double bannerGap = 8.0;

  /// G11l: in the match the banner shares the bottom row with the two big buttons; the row is as tall as the banner area.
  static const double bannerRowHeight = 60.0;
  static const double bannerMaxWidth = 728.0;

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

  // Map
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

  // AI screen (G11c): hexagonal ability nodes, details panel and ghost bars
  static const double aiNodeRadius = 50.0;
  static const double aiNodeGapX = 118.0;
  static const double aiNodeGapY = 108.0;
  static const double aiBranchGap = 36.0;
  static const double aiDetailsWidth = 190.0;
  static const double aiBarHeight = 10.0;

  // Start sequence (G11c)
  static const double setupCardWidth = 168.0;

  // The interactive lessons (G12a): the dim layer, the cut-out around the lit element, the halo, the arrow and the bubble
  static const double lessonDimAlpha = 0.75;
  static const double lessonHolePad = 6.0;
  static const double lessonHoleRadius = 10.0;
  static const double lessonMinHoleRadius = 30.0;
  static const double lessonHaloWidth = 3.0;
  static const double lessonArrowSize = 22.0;
  static const double lessonBubbleMaxWidth = 340.0;
  static const double lessonBubbleGap = 30.0;
  static const double lessonMargin = 12.0;
}

