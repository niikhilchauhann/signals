import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '/core/ui/phosphor_icons.dart';

import '/config/theme/app_palette.dart';
import '/config/theme/theme_context.dart';

/// Animated illustrations, bundled from LottieFiles free animations (Lottie
/// Simple License: free for commercial use, no attribution required).
enum Art {
  trader('trader'),
  candles('candles'),
  growth('growth'),
  books('books'),
  graduation('graduation'),
  emptyBox('empty_box'),
  searchEmpty('search_empty'),
  bell('bell'),
  offline('offline'),
  news('news'),
  robot('robot'),
  trophy('trophy'),
  confetti('confetti'),
  wallet('wallet'),
  piggy('piggy'),
  rocket('rocket'),
  investor('investor'),
  success('success');

  final String file;
  const Art(this.file);

  String get path => 'assets/lottie/$file.json';
}

/// Plays an [Art] illustration. Decorative, so hidden from screen readers.
///
/// With reduced motion on it shows one still frame instead of animating.
/// Runs at 30 fps to stay light on low-end phones.
class AppLottie extends StatelessWidget {
  final Art art;
  final double size;
  final bool repeat;

  const AppLottie(this.art, {super.key, this.size = 120, this.repeat = true});

  @override
  Widget build(BuildContext context) {
    final still = context.reduceMotion;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: Lottie.asset(
            art.path,
            repeat: repeat,
            controller: still ? const AlwaysStoppedAnimation(0.6) : null,
            frameRate: const FrameRate(30),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Bright accent colors for icons and tiles, tuned per theme so an accent
/// icon on its own tint stays readable.
extension AccentColors on AppPalette {
  Color get violet =>
      isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9);
  Color get blue => isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
  Color get teal => isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
  Color get green => isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
  Color get amber => isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
  Color get orange =>
      isDark ? const Color(0xFFFB923C) : const Color(0xFFC2410C);
  Color get pink => isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D);
  Color get red => isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
  Color get indigo =>
      isDark ? const Color(0xFF818CF8) : const Color(0xFF4338CA);
  Color get cyan => isDark ? const Color(0xFF22D3EE) : const Color(0xFF0E7490);

  List<Color> get accents => [
    violet,
    blue,
    teal,
    orange,
    pink,
    green,
    indigo,
    amber,
    cyan,
    red,
  ];

  /// A stable accent for [key], so the same stock always gets one color.
  Color accentFor(String key) {
    var h = 0;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return accents[h % accents.length];
  }
}

/// Logo-style badge for a stock: initials on a color picked from the symbol.
class StockLogo extends StatelessWidget {
  final String symbol;
  final double size;

  const StockLogo(this.symbol, {super.key, this.size = 40});

  static String initials(String symbol) {
    final s = symbol
        .toUpperCase()
        .replaceAll(RegExp(r'\.(NS|BO)$'), '')
        .replaceAll(RegExp(r'^\^'), '')
        .replaceAll(RegExp(r'[^A-Z0-9&]'), '');
    if (s.isEmpty) return '?';
    if (s.startsWith('M&M')) return 'M&M';
    return s.length <= 2 ? s : s.substring(0, 2);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final base = p.accentFor(symbol.toUpperCase());
    final text = initials(symbol);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.32),
          color: p.tint(base),
          border: Border.all(color: base.withValues(alpha: 0.25)),
        ),
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            fontFamily: context.type.title.fontFamily,
            fontWeight: FontWeight.w800,
            fontSize: size * (text.length > 2 ? 0.26 : 0.36),
            color: base,
            letterSpacing: -0.3,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Icon and color for an NSE sector name such as "IT" or "PSU Bank".
({IconData icon, Color color}) sectorVisual(AppPalette p, String name) {
  final n = name.toLowerCase();
  if (n.contains('psu'))
    return (icon: PhosphorIconsDuotone.bank, color: p.indigo);
  if (n.contains('bank'))
    return (icon: PhosphorIconsDuotone.bank, color: p.blue);
  if (n == 'it' || n.contains('tech')) {
    return (icon: PhosphorIconsDuotone.cpu, color: p.cyan);
  }
  if (n.contains('pharma') || n.contains('health')) {
    return (icon: PhosphorIconsDuotone.pill, color: p.pink);
  }
  if (n.contains('auto'))
    return (icon: PhosphorIconsDuotone.car, color: p.orange);
  if (n.contains('fmcg') || n.contains('consum')) {
    return (icon: PhosphorIconsDuotone.shoppingCart, color: p.green);
  }
  if (n.contains('metal'))
    return (icon: PhosphorIconsDuotone.cube, color: p.amber);
  if (n.contains('energy') || n.contains('power') || n.contains('oil')) {
    return (icon: PhosphorIconsDuotone.lightning, color: p.amber);
  }
  if (n.contains('realty') || n.contains('real')) {
    return (icon: PhosphorIconsDuotone.buildings, color: p.violet);
  }
  if (n.contains('infra'))
    return (icon: PhosphorIconsDuotone.crane, color: p.teal);
  if (n.contains('media'))
    return (icon: PhosphorIconsDuotone.filmSlate, color: p.red);
  if (n.contains('financ')) {
    return (icon: PhosphorIconsDuotone.handCoins, color: p.teal);
  }
  return (icon: PhosphorIconsDuotone.chartBar, color: p.accentFor(name));
}

/// Leading visual for an index or global market: a country flag, or an icon
/// for commodities and currencies.
({String? flag, IconData? icon, Color color}) marketVisual(
  AppPalette p,
  String name,
) {
  final n = name.toLowerCase();
  if (n.contains('gold')) {
    return (flag: null, icon: PhosphorIconsDuotone.coins, color: p.amber);
  }
  if (n.contains('silver')) {
    return (flag: null, icon: PhosphorIconsDuotone.coins, color: p.textDim);
  }
  if (n.contains('crude') || n.contains('oil') || n.contains('brent')) {
    return (flag: null, icon: PhosphorIconsDuotone.drop, color: p.orange);
  }
  if (n.contains('usd') || n.contains('inr') || n.contains('dollar')) {
    return (flag: null, icon: PhosphorIconsDuotone.currencyInr, color: p.green);
  }
  if (n.contains('vix')) {
    return (flag: null, icon: PhosphorIconsDuotone.pulse, color: p.pink);
  }
  const flags = {
    's&p': '🇺🇸',
    'nasdaq': '🇺🇸',
    'dow': '🇺🇸',
    'nikkei': '🇯🇵',
    'hang seng': '🇭🇰',
    'ftse': '🇬🇧',
    'dax': '🇩🇪',
    'cac': '🇫🇷',
    'shanghai': '🇨🇳',
    'kospi': '🇰🇷',
    'nifty': '🇮🇳',
    'sensex': '🇮🇳',
  };
  for (final e in flags.entries) {
    if (n.contains(e.key)) return (flag: e.value, icon: null, color: p.blue);
  }
  return (flag: null, icon: PhosphorIconsDuotone.globe, color: p.blue);
}

/// Small round leading badge built from [marketVisual].
class MarketBadge extends StatelessWidget {
  final String name;
  final double size;

  const MarketBadge(this.name, {super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final v = marketVisual(p, name);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.tint(v.color),
          shape: BoxShape.circle,
        ),
        child: v.flag != null
            ? Text(v.flag!, style: TextStyle(fontSize: size * 0.55, height: 1))
            : PhosphorIcon(v.icon!, size: size * 0.58, color: v.color),
      ),
    );
  }
}

/// A named accent, usable in const widgets; resolve with [of].
enum Accent {
  violet,
  blue,
  teal,
  green,
  amber,
  orange,
  pink,
  red,
  indigo,
  cyan;

  Color of(AppPalette p) => switch (this) {
    Accent.violet => p.violet,
    Accent.blue => p.blue,
    Accent.teal => p.teal,
    Accent.green => p.green,
    Accent.amber => p.amber,
    Accent.orange => p.orange,
    Accent.pink => p.pink,
    Accent.red => p.red,
    Accent.indigo => p.indigo,
    Accent.cyan => p.cyan,
  };
}
