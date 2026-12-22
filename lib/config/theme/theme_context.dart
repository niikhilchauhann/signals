import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';
import 'app_typography.dart';

extension ThemeContext on BuildContext {
  /// Colors for the active theme.
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;

  /// Text styles for the active theme.
  AppTypography get type =>
      Theme.of(this).extension<AppTypography>() ?? AppTypography.from(palette);

  /// True when the user turned off animations in system settings.
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
}

/// Shared animation timings. Keep motion short: 150 to 400 ms.
abstract final class Motion {
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);

  /// Delay between items in a staggered list entrance.
  static const stagger = Duration(milliseconds: 40);

  static const emphasized = Curves.easeOutCubic;
  static const spring = Curves.easeOutBack;

  /// [d], or zero when the user asked for reduced motion.
  static Duration of(BuildContext context, Duration d) =>
      context.reduceMotion ? Duration.zero : d;
}

/// Light haptic feedback for taps and toggles.
abstract final class Haptics {
  static void tap() => HapticFeedback.selectionClick();
  static void success() => HapticFeedback.lightImpact();
  static void heavy() => HapticFeedback.mediumImpact();
}
