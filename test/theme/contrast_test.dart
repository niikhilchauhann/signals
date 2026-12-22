import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signals/config/theme/app_palette.dart';

/// WCAG 2.x relative luminance.
double luminance(Color c) {
  double ch(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = luminance(a);
  final lb = luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// [top] (possibly translucent) composited over opaque [bottom].
Color over(Color top, Color bottom) => Color.alphaBlend(top, bottom);

void main() {
  const aa = 4.5;

  for (final (name, p) in [
    ('dark', AppPalette.dark),
    ('light', AppPalette.light),
  ]) {
    group('$name palette meets WCAG AA', () {
      final backgrounds = {
        'bg': p.bg,
        'surface': p.surface,
        'surfaceHi': p.surfaceHi,
      };
      final foregrounds = {
        'text': p.text,
        'textDim': p.textDim,
        'primaryText': p.primaryText,
        'accent': p.accent,
        'gain': p.gain,
        'loss': p.loss,
        'warn': p.warn,
      };

      for (final fg in foregrounds.entries) {
        for (final bg in backgrounds.entries) {
          test('${fg.key} on ${bg.key}', () {
            final ratio = contrast(fg.value, bg.value);
            expect(
              ratio,
              greaterThanOrEqualTo(aa),
              reason: '${fg.key} on ${bg.key} is ${ratio.toStringAsFixed(2)}:1',
            );
          });
        }
      }

      test('onPrimary on primary and on both button gradient stops', () {
        for (final fill in [p.primary, ...p.buttonGradient.colors]) {
          expect(contrast(p.onPrimary, fill), greaterThanOrEqualTo(aa));
        }
      });

      test('semantic colors on their own tinted chips', () {
        for (final c in [p.gain, p.loss, p.warn, p.primaryText, p.accent]) {
          final chip = over(p.tint(c), p.surface);
          final ratio = contrast(c, chip);
          expect(
            ratio,
            greaterThanOrEqualTo(aa),
            reason: '$c on its tint is ${ratio.toStringAsFixed(2)}:1',
          );
        }
      });
    });
  }
}
