/// Design-system spacing scale derived from the v6 Figma mockups.
///
/// Values are `double` so they can be used directly with `SizedBox`,
/// `EdgeInsets`, `gap:`, etc.
abstract final class AppSpacing {
  /// 4 dp -- extra-small spacing (tight inner padding).
  static const double xs = 4;

  /// 8 dp -- small spacing (list item gaps, compact padding).
  static const double sm = 8;

  /// 12 dp -- between small and medium.
  static const double smd = 12;

  /// 16 dp -- medium / default spacing (content padding, tile gaps).
  static const double md = 16;

  /// 20 dp -- between medium and large.
  static const double mlg = 20;

  /// 24 dp -- large spacing (section gaps, sheet padding).
  static const double lg = 24;

  /// 28 dp -- between large and extra-large.
  static const double xlg = 28;

  /// 32 dp -- extra-large spacing.
  static const double xl = 32;

  /// 48 dp -- double extra-large (bottom-sheet bottom inset).
  static const double xxl = 48;
}
