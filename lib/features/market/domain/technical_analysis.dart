import 'dart:math' as math;

import '/core/indicators/indicators.dart';
import 'market_models.dart';

enum Bias { bullish, neutral, bearish }

/// One plain-language observation about a chart.
class Insight {
  final String text;
  final Bias bias;

  /// How much this observation moves the overall read (1 = normal).
  final double weight;

  const Insight(this.text, this.bias, {this.weight = 1});
}

/// Full indicator series for one stock, computed once and reused by the
/// snapshot, the scans and the backtests.
class TechSeries {
  final SymbolInfo info;
  final List<Candle> candles;
  final List<double> closes;
  final List<double?> rsi;
  final List<double?> ema20;
  final List<double?> ema50;
  final List<double?> ema200;
  final List<double?> macd;
  final List<double?> macdSignal;
  final List<double?> bbUpper;
  final List<double?> bbLower;
  final List<double?> avgVolume20;

  TechSeries._(
    this.info,
    this.candles,
    this.closes,
    this.rsi,
    this.ema20,
    this.ema50,
    this.ema200,
    this.macd,
    this.macdSignal,
    this.bbUpper,
    this.bbLower,
    this.avgVolume20,
  );

  factory TechSeries.of(SymbolInfo info, List<Candle> candles) {
    final closes = [for (final c in candles) c.close];
    final m = Indicators.macd(closes);
    final bb = Indicators.bollinger(closes);
    return TechSeries._(
      info,
      candles,
      closes,
      Indicators.rsiSeries(closes),
      Indicators.emaSeries(closes, 20),
      Indicators.emaSeries(closes, 50),
      Indicators.emaSeries(closes, 200),
      m.macd,
      m.signal,
      bb.upper,
      bb.lower,
      Indicators.smaSeries([for (final c in candles) c.volume.toDouble()], 20),
    );
  }

  int get length => closes.length;
  int get last => length - 1;

  double? atr([int period = 14]) => length < period + 1
      ? null
      : Indicators.atr(
          [for (final c in candles) c.high],
          [for (final c in candles) c.low],
          closes,
          period: period,
        );

  /// Highest high / lowest low over the last [n] candles ending at [i].
  double high(int i, int n) => candles
      .sublist(math.max(0, i - n + 1), i + 1)
      .map((c) => c.high)
      .reduce(math.max);
  double low(int i, int n) => candles
      .sublist(math.max(0, i - n + 1), i + 1)
      .map((c) => c.low)
      .reduce(math.min);

  /// True if [a] crossed above [b] at some point in the [within] candles up to [i].
  bool crossedAbove(List<double?> a, List<double?> b, int i, int within) {
    for (var j = i; j > math.max(0, i - within); j--) {
      final a0 = a[j - 1], b0 = b[j - 1], a1 = a[j], b1 = b[j];
      if (a0 != null &&
          b0 != null &&
          a1 != null &&
          b1 != null &&
          a0 <= b0 &&
          a1 > b1) {
        return true;
      }
    }
    return false;
  }

  bool crossedBelow(List<double?> a, List<double?> b, int i, int within) =>
      crossedAbove(b, a, i, within);

  double? changePercent(int i) => i < 1 || closes[i - 1] == 0
      ? null
      : (closes[i] - closes[i - 1]) / closes[i - 1] * 100;
}

/// Overall technical read of the latest candle, with reasons and levels.
class TechnicalSummary {
  final TechSeries series;
  final List<Insight> insights;

  /// -1 (strongly bearish) to 1 (strongly bullish).
  final double score;
  final double? entry;
  final double? stop;
  final double? target;

  const TechnicalSummary._(
    this.series,
    this.insights,
    this.score,
    this.entry,
    this.stop,
    this.target,
  );

  Bias get bias =>
      score > 0.2 ? Bias.bullish : (score < -0.2 ? Bias.bearish : Bias.neutral);

  double? get rewardRisk {
    if (entry == null || stop == null || target == null) return null;
    final risk = (entry! - stop!).abs();
    return risk == 0 ? null : (target! - entry!).abs() / risk;
  }

  /// 0–100 strength for display.
  int get strength => ((score + 1) * 50).round().clamp(0, 100);

  factory TechnicalSummary.of(TechSeries s) {
    final i = s.last;
    final out = <Insight>[];
    final price = s.closes[i];
    String f(double v) => v.toStringAsFixed(v >= 100 ? 0 : 1);

    final rsi = s.rsi[i];
    if (rsi != null) {
      if (rsi < 30) {
        out.add(
          Insight(
            'RSI is ${f(rsi)}: oversold. Sellers may be exhausted, so a bounce is more likely.',
            Bias.bullish,
          ),
        );
      } else if (rsi > 70) {
        out.add(
          Insight(
            'RSI is ${f(rsi)}: overbought. The rally is stretched and may pause.',
            Bias.bearish,
          ),
        );
      } else {
        out.add(
          Insight(
            'RSI is ${f(rsi)}: neither overbought nor oversold.',
            Bias.neutral,
            weight: 0,
          ),
        );
      }
    }

    final e50 = s.ema50[i], e200 = s.ema200[i];
    if (e50 != null) {
      out.add(
        price > e50
            ? const Insight(
                'Price is above its 50-day average: the medium-term trend is up.',
                Bias.bullish,
              )
            : const Insight(
                'Price is below its 50-day average: the medium-term trend is down.',
                Bias.bearish,
              ),
      );
    }
    if (e200 != null) {
      out.add(
        price > e200
            ? const Insight(
                'Price is above its 200-day average: the long-term trend is up.',
                Bias.bullish,
                weight: 1.2,
              )
            : const Insight(
                'Price is below its 200-day average: the long-term trend is down.',
                Bias.bearish,
                weight: 1.2,
              ),
      );
    }
    if (s.crossedAbove(s.ema50, s.ema200, i, 15)) {
      out.add(
        const Insight(
          'Golden cross: the 50-day average crossed above the 200-day recently.',
          Bias.bullish,
          weight: 1.5,
        ),
      );
    } else if (s.crossedBelow(s.ema50, s.ema200, i, 15)) {
      out.add(
        const Insight(
          'Death cross: the 50-day average crossed below the 200-day recently.',
          Bias.bearish,
          weight: 1.5,
        ),
      );
    }

    if (s.crossedAbove(s.macd, s.macdSignal, i, 3)) {
      out.add(
        const Insight(
          'MACD just crossed above its signal line: momentum is turning up.',
          Bias.bullish,
        ),
      );
    } else if (s.crossedBelow(s.macd, s.macdSignal, i, 3)) {
      out.add(
        const Insight(
          'MACD just crossed below its signal line: momentum is turning down.',
          Bias.bearish,
        ),
      );
    } else if (s.macd[i] != null && s.macdSignal[i] != null) {
      out.add(
        s.macd[i]! > s.macdSignal[i]!
            ? const Insight(
                'MACD is above its signal line: momentum is positive.',
                Bias.bullish,
                weight: 0.5,
              )
            : const Insight(
                'MACD is below its signal line: momentum is negative.',
                Bias.bearish,
                weight: 0.5,
              ),
      );
    }

    final up = s.bbUpper[i], lo = s.bbLower[i];
    if (up != null && price > up) {
      out.add(
        const Insight(
          'Price closed above the upper Bollinger Band: a strong but stretched move.',
          Bias.bearish,
          weight: 0.6,
        ),
      );
    } else if (lo != null && price < lo) {
      out.add(
        const Insight(
          'Price closed below the lower Bollinger Band: stretched to the downside.',
          Bias.bullish,
          weight: 0.6,
        ),
      );
    }

    final dayMove = s.changePercent(i);
    if (dayMove != null && dayMove.abs() >= 2) {
      out.add(
        Insight(
          dayMove > 0
              ? 'Rose ${dayMove.toStringAsFixed(1)}% today: strong buying.'
              : 'Fell ${dayMove.abs().toStringAsFixed(1)}% today: strong selling.',
          dayMove > 0 ? Bias.bullish : Bias.bearish,
          weight: (dayMove.abs() / 2).clamp(0.5, 2.0),
        ),
      );
    }

    final avgVol = s.avgVolume20[i];
    if (avgVol != null && avgVol > 0 && s.candles[i].volume > avgVol * 1.5) {
      final up = s.candles[i].isUp;
      out.add(
        Insight(
          'Volume is ${(s.candles[i].volume / avgVol).toStringAsFixed(1)}× its 20-day average, '
          'confirming today\'s ${up ? 'rise' : 'fall'}.',
          up ? Bias.bullish : Bias.bearish,
        ),
      );
    }

    if (s.length >= 50) {
      final hi = s.high(i, math.min(250, s.length));
      final lw = s.low(i, math.min(250, s.length));
      if (price >= hi * 0.97) {
        out.add(
          const Insight(
            'Trading within 3% of its 52-week high: strong momentum.',
            Bias.bullish,
            weight: 0.8,
          ),
        );
      } else if (price <= lw * 1.03) {
        out.add(
          const Insight(
            'Trading within 3% of its 52-week low: weak momentum.',
            Bias.bearish,
            weight: 0.8,
          ),
        );
      }
    }

    var bull = 0.0, bear = 0.0;
    for (final x in out) {
      if (x.bias == Bias.bullish) bull += x.weight;
      if (x.bias == Bias.bearish) bear += x.weight;
    }
    // Divide by at least 4 so a couple of weak signals cannot pin the read
    // at an extreme; a full set of agreeing signals is needed for that.
    final score = ((bull - bear) / math.max(bull + bear, 4)).clamp(-1.0, 1.0);

    final atr = s.atr();
    double? stop, target;
    if (atr != null && atr > 0) {
      final long = score >= 0;
      stop = long ? price - 1.5 * atr : price + 1.5 * atr;
      target = long ? price + 3 * atr : price - 3 * atr;
    }
    return TechnicalSummary._(s, out, score, price, stop, target);
  }
}

/// A preset screen with a historical check of how it has performed.
class Scan {
  final String id;
  final String title;
  final String description;
  final Bias bias;
  final bool Function(TechSeries s, int i) test;

  const Scan(this.id, this.title, this.description, this.bias, this.test);

  bool matchesNow(TechSeries s) => s.length > 1 && test(s, s.last);
}

/// Built-in scans. Conditions are evaluated on daily candles.
final presetScans = <Scan>[
  Scan(
    'rsi_oversold',
    'RSI oversold',
    'RSI(14) below 30: possible bounce',
    Bias.bullish,
    (s, i) => (s.rsi[i] ?? 50) < 30,
  ),
  Scan(
    'rsi_overbought',
    'RSI overbought',
    'RSI(14) above 70: possible pullback',
    Bias.bearish,
    (s, i) => (s.rsi[i] ?? 50) > 70,
  ),
  Scan(
    'golden_cross',
    'Golden cross',
    '50-day average crossed above the 200-day in the last 15 days',
    Bias.bullish,
    (s, i) => s.crossedAbove(s.ema50, s.ema200, i, 15),
  ),
  Scan(
    'death_cross',
    'Death cross',
    '50-day average crossed below the 200-day in the last 15 days',
    Bias.bearish,
    (s, i) => s.crossedBelow(s.ema50, s.ema200, i, 15),
  ),
  Scan(
    'macd_bull',
    'MACD bullish cross',
    'MACD crossed above its signal line in the last 3 days',
    Bias.bullish,
    (s, i) => s.crossedAbove(s.macd, s.macdSignal, i, 3),
  ),
  Scan(
    'near_high',
    'Near 52-week high',
    'Within 3% of the 52-week high: momentum leaders',
    Bias.bullish,
    (s, i) => i >= 50 && s.closes[i] >= s.high(i, 250) * 0.97,
  ),
  Scan(
    'near_low',
    'Near 52-week low',
    'Within 3% of the 52-week low: weak stocks',
    Bias.bearish,
    (s, i) => i >= 50 && s.closes[i] <= s.low(i, 250) * 1.03,
  ),
  Scan(
    'volume_spike',
    'Volume spike',
    'Volume above 2× its 20-day average',
    Bias.neutral,
    (s, i) =>
        (s.avgVolume20[i] ?? double.infinity) > 0 &&
        s.candles[i].volume > 2 * (s.avgVolume20[i] ?? double.infinity),
  ),
  Scan(
    'strong_trend',
    'Strong uptrend',
    'Price above the 20, 50 and 200-day averages, stacked in order',
    Bias.bullish,
    (s, i) {
      final p = s.closes[i], a = s.ema20[i], b = s.ema50[i], c = s.ema200[i];
      return a != null && b != null && c != null && p > a && a > b && b > c;
    },
  ),
];

/// How a scan's signals played out historically.
class BacktestResult {
  final int signals;
  final int wins;
  final double averageReturnPercent;
  final int horizonDays;

  const BacktestResult(
    this.signals,
    this.wins,
    this.averageReturnPercent,
    this.horizonDays,
  );

  double? get hitRate => signals == 0 ? null : wins / signals;
}

/// For every day a scan first turned true, checks whether the price was
/// higher (for bullish and neutral scans) or lower (for bearish scans)
/// [horizon] candles later. Days needing indicators that aren't ready yet
/// are skipped.
BacktestResult backtest(
  Scan scan,
  Iterable<TechSeries> universe, {
  int horizon = 10,
}) {
  var n = 0, wins = 0;
  var totalReturn = 0.0;
  for (final s in universe) {
    for (var i = 51; i < s.length - horizon; i++) {
      if (!scan.test(s, i) || scan.test(s, i - 1)) continue;
      final ret = (s.closes[i + horizon] - s.closes[i]) / s.closes[i] * 100;
      n++;
      totalReturn += ret;
      final won = scan.bias == Bias.bearish ? ret < 0 : ret > 0;
      if (won) wins++;
    }
  }
  return BacktestResult(n, wins, n == 0 ? 0 : totalReturn / n, horizon);
}

/// User-built filter for the custom screener.
class CustomFilter {
  final double rsiMin;
  final double rsiMax;
  final bool aboveEma50;
  final bool aboveEma200;
  final double minVolumeMultiple;
  final double minChangePercent;
  final double maxChangePercent;

  const CustomFilter({
    this.rsiMin = 0,
    this.rsiMax = 100,
    this.aboveEma50 = false,
    this.aboveEma200 = false,
    this.minVolumeMultiple = 0,
    this.minChangePercent = -20,
    this.maxChangePercent = 20,
  });

  CustomFilter copyWith({
    double? rsiMin,
    double? rsiMax,
    bool? aboveEma50,
    bool? aboveEma200,
    double? minVolumeMultiple,
    double? minChangePercent,
    double? maxChangePercent,
  }) => CustomFilter(
    rsiMin: rsiMin ?? this.rsiMin,
    rsiMax: rsiMax ?? this.rsiMax,
    aboveEma50: aboveEma50 ?? this.aboveEma50,
    aboveEma200: aboveEma200 ?? this.aboveEma200,
    minVolumeMultiple: minVolumeMultiple ?? this.minVolumeMultiple,
    minChangePercent: minChangePercent ?? this.minChangePercent,
    maxChangePercent: maxChangePercent ?? this.maxChangePercent,
  );

  bool matches(TechSeries s) {
    final i = s.last;
    final rsi = s.rsi[i];
    if (rsi == null || rsi < rsiMin || rsi > rsiMax) return false;
    if (aboveEma50 && !(s.ema50[i] != null && s.closes[i] > s.ema50[i]!)) {
      return false;
    }
    if (aboveEma200 && !(s.ema200[i] != null && s.closes[i] > s.ema200[i]!)) {
      return false;
    }
    final avg = s.avgVolume20[i];
    if (minVolumeMultiple > 0 &&
        (avg == null ||
            avg == 0 ||
            s.candles[i].volume < avg * minVolumeMultiple)) {
      return false;
    }
    final ch = s.changePercent(i) ?? 0;
    return ch >= minChangePercent && ch <= maxChangePercent;
  }
}
