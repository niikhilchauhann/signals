import 'package:flutter/material.dart';

/// "Midnight Neon" color tokens, dark-first with a matching light palette.
///
/// Read it with `context.palette` (see `theme_context.dart`) so colors follow
/// the active theme. Every text/background pair used here meets WCAG AA (4.5:1);
/// `test/theme/contrast_test.dart` checks this.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Brightness brightness;

  // Surfaces
  final Color bg;
  final Color surface;
  final Color surfaceHi;
  final Color border;
  final Color scrim;

  // Text
  final Color text;
  final Color textDim;

  // Brand
  /// Fill color for buttons and selected states (white text on it passes AA).
  final Color primary;

  /// Primary used as text or icon on [bg]/[surface] (passes AA).
  final Color primaryText;
  final Color onPrimary;
  final Color accent;

  // Market semantics
  final Color gain;
  final Color loss;
  final Color warn;

  /// Gradient for buttons and the centre nav button (white text passes AA).
  final LinearGradient buttonGradient;

  /// Decorative violet-to-cyan gradient for hero cards, borders and glows.
  final LinearGradient brandGradient;

  /// Page background, subtle top glow over [bg].
  final LinearGradient backgroundGradient;

  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceHi,
    required this.border,
    required this.scrim,
    required this.text,
    required this.textDim,
    required this.primary,
    required this.primaryText,
    required this.onPrimary,
    required this.accent,
    required this.gain,
    required this.loss,
    required this.warn,
    required this.buttonGradient,
    required this.brandGradient,
    required this.backgroundGradient,
  });

  bool get isDark => brightness == Brightness.dark;

  /// Translucent tint of [color] for chip and badge backgrounds.
  Color tint(Color color) => color.withValues(alpha: isDark ? 0.16 : 0.10);

  /// Color for a price change: gain, loss or neutral.
  Color changeColor(num? change) {
    if (change == null || change == 0) return textDim;
    return change > 0 ? gain : loss;
  }

  /// Soft colored glow for highlighted cards. Subtle in light mode.
  List<BoxShadow> glow(Color color, {double strength = 1}) => [
    BoxShadow(
      color: color.withValues(alpha: (isDark ? 0.28 : 0.14) * strength),
      blurRadius: 24,
      spreadRadius: -4,
      offset: const Offset(0, 8),
    ),
  ];

  /// Neutral card elevation.
  List<BoxShadow> get cardShadow => isDark
      ? const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 18,
            spreadRadius: -6,
            offset: Offset(0, 10),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x140F1222),
            blurRadius: 18,
            spreadRadius: -6,
            offset: Offset(0, 8),
          ),
        ];

  static const _violet = Color(0xFF6D4BFF);
  static const _buttonGradient = LinearGradient(
    colors: [Color(0xFF5B3DF0), Color(0xFF7C3AED)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const _brandGradient = LinearGradient(
    colors: [Color(0xFF7C5CFF), Color(0xFF22D3EE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0A0E1A),
    surface: Color(0xFF121829),
    surfaceHi: Color(0xFF1B2338),
    border: Color(0xFF263049),
    scrim: Color(0xB3050814),
    text: Color(0xFFF2F4FA),
    textDim: Color(0xFF8A93AD),
    primary: _violet,
    primaryText: Color(0xFFA594FF),
    onPrimary: Colors.white,
    accent: Color(0xFF22D3EE),
    gain: Color(0xFF00E19B),
    loss: Color(0xFFFF4D6D),
    warn: Color(0xFFFFB547),
    buttonGradient: _buttonGradient,
    brandGradient: _brandGradient,
    backgroundGradient: LinearGradient(
      colors: [Color(0xFF141A33), Color(0xFF0A0E1A)],
      begin: Alignment.topCenter,
      end: Alignment(0, -0.2),
    ),
  );

  static const light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF5F6FA),
    surface: Color(0xFFFFFFFF),
    surfaceHi: Color(0xFFEEF1F8),
    border: Color(0xFFE2E6F0),
    scrim: Color(0x660F1222),
    text: Color(0xFF0F1222),
    textDim: Color(0xFF5B6478),
    primary: _violet,
    primaryText: Color(0xFF5B3DF0),
    onPrimary: Colors.white,
    accent: Color(0xFF0E7490),
    gain: Color(0xFF047857),
    loss: Color(0xFFBE123C),
    warn: Color(0xFF92400E),
    buttonGradient: _buttonGradient,
    brandGradient: _brandGradient,
    backgroundGradient: LinearGradient(
      colors: [Color(0xFFEDEBFF), Color(0xFFF5F6FA)],
      begin: Alignment.topCenter,
      end: Alignment(0, -0.2),
    ),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      surfaceHi: c(surfaceHi, other.surfaceHi),
      border: c(border, other.border),
      scrim: c(scrim, other.scrim),
      text: c(text, other.text),
      textDim: c(textDim, other.textDim),
      primary: c(primary, other.primary),
      primaryText: c(primaryText, other.primaryText),
      onPrimary: c(onPrimary, other.onPrimary),
      accent: c(accent, other.accent),
      gain: c(gain, other.gain),
      loss: c(loss, other.loss),
      warn: c(warn, other.warn),
      buttonGradient: LinearGradient.lerp(
        buttonGradient,
        other.buttonGradient,
        t,
      )!,
      brandGradient: LinearGradient.lerp(
        brandGradient,
        other.brandGradient,
        t,
      )!,
      backgroundGradient: LinearGradient.lerp(
        backgroundGradient,
        other.backgroundGradient,
        t,
      )!,
    );
  }
}
