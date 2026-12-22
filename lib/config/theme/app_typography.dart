import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_palette.dart';

/// Text styles for the app. Space Grotesk for display and big numbers, Inter
/// for UI text. Number styles use tabular figures so prices don't jitter as
/// digits change.
///
/// Read it with `context.type`. Colors default to the palette's text color;
/// override with `.copyWith(color: ...)` or the [dim] helper.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  final TextStyle display; // 32 hero headings
  final TextStyle headline; // 24 screen titles
  final TextStyle title; // 18 section titles
  final TextStyle titleSmall; // 16 card titles
  final TextStyle body; // 15 body text
  final TextStyle bodySmall; // 13 secondary text
  final TextStyle label; // 12 chips, buttons, labels
  final TextStyle caption; // 11 fine print
  final TextStyle numLarge; // 28 hero numbers
  final TextStyle num; // 16 prices in lists
  final TextStyle numSmall; // 13 secondary numbers

  /// Secondary text color used by [dim].
  final Color dimColor;

  const AppTypography._({
    required this.display,
    required this.headline,
    required this.title,
    required this.titleSmall,
    required this.body,
    required this.bodySmall,
    required this.label,
    required this.caption,
    required this.numLarge,
    required this.num,
    required this.numSmall,
    required this.dimColor,
  });

  static const _tabular = [FontFeature.tabularFigures()];

  factory AppTypography.from(AppPalette p) {
    TextStyle grotesk(
      double size,
      FontWeight w, {
      double? height,
      double ls = 0,
    }) => GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: w,
      height: height,
      letterSpacing: ls,
      color: p.text,
    );
    TextStyle inter(
      double size,
      FontWeight w, {
      double? height,
      double ls = 0,
    }) => GoogleFonts.inter(
      fontSize: size,
      fontWeight: w,
      height: height,
      letterSpacing: ls,
      color: p.text,
    );

    return AppTypography._(
      display: grotesk(32, FontWeight.w700, height: 1.1, ls: -0.5),
      headline: grotesk(24, FontWeight.w700, height: 1.2, ls: -0.3),
      title: inter(18, FontWeight.w700, height: 1.3, ls: -0.2),
      titleSmall: inter(16, FontWeight.w600, height: 1.3),
      body: inter(15, FontWeight.w400, height: 1.5),
      bodySmall: inter(13, FontWeight.w400, height: 1.45),
      label: inter(12, FontWeight.w600, height: 1.3, ls: 0.1),
      caption: inter(11, FontWeight.w500, height: 1.3, ls: 0.2),
      // Inter, not Space Grotesk: its "1" has a slab foot that blurs prices.
      numLarge: inter(
        28,
        FontWeight.w700,
        height: 1.1,
        ls: -0.6,
      ).copyWith(fontFeatures: _tabular),
      num: inter(16, FontWeight.w700).copyWith(fontFeatures: _tabular),
      numSmall: inter(13, FontWeight.w600).copyWith(fontFeatures: _tabular),
      dimColor: p.textDim,
    );
  }

  /// [style] in the secondary text color.
  TextStyle dim(TextStyle style) => style.copyWith(color: dimColor);

  /// Material [TextTheme] mapped onto these styles, for built-in widgets.
  TextTheme toTextTheme() => TextTheme(
    displayLarge: display,
    displayMedium: display,
    displaySmall: headline,
    headlineLarge: headline,
    headlineMedium: headline,
    headlineSmall: title,
    titleLarge: title,
    titleMedium: titleSmall,
    titleSmall: label,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: bodySmall,
    labelLarge: label.copyWith(fontSize: 14),
    labelMedium: label,
    labelSmall: caption,
  );

  @override
  AppTypography copyWith() => this;

  @override
  AppTypography lerp(ThemeExtension<AppTypography>? other, double t) {
    if (other is! AppTypography) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypography._(
      display: l(display, other.display),
      headline: l(headline, other.headline),
      title: l(title, other.title),
      titleSmall: l(titleSmall, other.titleSmall),
      body: l(body, other.body),
      bodySmall: l(bodySmall, other.bodySmall),
      label: l(label, other.label),
      caption: l(caption, other.caption),
      numLarge: l(numLarge, other.numLarge),
      num: l(num, other.num),
      numSmall: l(numSmall, other.numSmall),
      dimColor: Color.lerp(dimColor, other.dimColor, t)!,
    );
  }
}
