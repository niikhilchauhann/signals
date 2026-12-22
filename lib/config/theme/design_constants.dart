// Spacing and corner-radius tokens. Colors live in app_palette.dart.

/// Centralized design tokens for the Signals app.
/// All screens must use these constants for visual consistency.
abstract class AppRadius {
  static const double card = 16.0;
  static const double cardLarge = 18.0;
  static const double chip = 12.0;
  static const double button = 12.0;
  static const double input = 14.0;
  static const double pill = 10.0;
}

abstract class AppSpacing {
  static const double screenPadding = 16.0;
  static const double cardPadding = 16.0;
  static const double sectionGap = 20.0;
  static const double itemGap = 12.0;
  static const double chipGap = 10.0;
  static const double innerGap = 8.0;
  static const double tinyGap = 4.0;

  /// Bottom padding so content clears the floating navigation bar.
  static const double navClearance = 110.0;
}
