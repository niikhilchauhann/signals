import 'dart:math' as math;

/// Pure technical-indicator maths. No Flutter, no I/O, so it is unit-testable.
///
/// Every function takes values oldest-first, the order Yahoo and IndianAPI
/// return candles in.
abstract final class Indicators {
  /// Simple moving average of the last [period] values.
  ///
  /// Returns `null` when there are fewer than [period] values.
  static double? sma(List<double> values, int period) {
    _checkPeriod(period);
    if (values.length < period) return null;
    var sum = 0.0;
    for (var i = values.length - period; i < values.length; i++) {
      sum += values[i];
    }
    return sum / period;
  }

  /// Exponential moving average series, aligned with [values].
  ///
  /// The first `period - 1` entries are `null`. The EMA is seeded with the SMA
  /// of the first [period] values, which is the standard convention.
  static List<double?> emaSeries(List<double> values, int period) {
    _checkPeriod(period);
    final out = List<double?>.filled(values.length, null);
    if (values.length < period) return out;

    var seed = 0.0;
    for (var i = 0; i < period; i++) {
      seed += values[i];
    }
    var ema = seed / period;
    out[period - 1] = ema;

    final k = 2 / (period + 1);
    for (var i = period; i < values.length; i++) {
      ema = values[i] * k + ema * (1 - k);
      out[i] = ema;
    }
    return out;
  }

  /// Latest exponential moving average, or `null` if there is not enough data.
  static double? ema(List<double> values, int period) {
    final series = emaSeries(values, period);
    return series.isEmpty ? null : series.last;
  }

  /// Relative Strength Index with Wilder's smoothing (the standard RSI that
  /// charting platforms show).
  ///
  /// Needs at least `period + 1` closes. Edge cases:
  /// * only gains: 100 (maximally overbought, NOT 0)
  /// * only losses: 0
  /// * flat prices: 50
  static double? rsi(List<double> closes, {int period = 14}) {
    _checkPeriod(period);
    if (closes.length < period + 1) return null;

    var avgGain = 0.0;
    var avgLoss = 0.0;
    for (var i = 1; i <= period; i++) {
      final change = closes[i] - closes[i - 1];
      if (change > 0) {
        avgGain += change;
      } else {
        avgLoss -= change;
      }
    }
    avgGain /= period;
    avgLoss /= period;

    for (var i = period + 1; i < closes.length; i++) {
      final change = closes[i] - closes[i - 1];
      final gain = change > 0 ? change : 0.0;
      final loss = change < 0 ? -change : 0.0;
      avgGain = (avgGain * (period - 1) + gain) / period;
      avgLoss = (avgLoss * (period - 1) + loss) / period;
    }

    if (avgGain == 0 && avgLoss == 0) return 50;
    if (avgLoss == 0) return 100;
    final rs = avgGain / avgLoss;
    return 100 - (100 / (1 + rs));
  }

  /// Average True Range with Wilder's smoothing.
  ///
  /// [highs], [lows] and [closes] must have the same length, at least
  /// `period + 1`.
  static double? atr(
    List<double> highs,
    List<double> lows,
    List<double> closes, {
    int period = 14,
  }) {
    _checkPeriod(period);
    _checkSameLength([highs, lows, closes]);
    if (closes.length < period + 1) return null;

    double trueRange(int i) {
      final prevClose = closes[i - 1];
      return [
        highs[i] - lows[i],
        (highs[i] - prevClose).abs(),
        (lows[i] - prevClose).abs(),
      ].reduce(math.max);
    }

    var atr = 0.0;
    for (var i = 1; i <= period; i++) {
      atr += trueRange(i);
    }
    atr /= period;

    for (var i = period + 1; i < closes.length; i++) {
      atr = (atr * (period - 1) + trueRange(i)) / period;
    }
    return atr;
  }

  /// Volume-weighted average price over all candles given (pass one session's
  /// candles for intraday VWAP). Uses the typical price (H + L + C) / 3.
  ///
  /// Returns `null` when total volume is zero.
  static double? vwap(
    List<double> highs,
    List<double> lows,
    List<double> closes,
    List<num> volumes,
  ) {
    _checkSameLength([highs, lows, closes, volumes]);
    var pv = 0.0;
    var vol = 0.0;
    for (var i = 0; i < closes.length; i++) {
      final typical = (highs[i] + lows[i] + closes[i]) / 3;
      pv += typical * volumes[i];
      vol += volumes[i];
    }
    return vol == 0 ? null : pv / vol;
  }

  // ── Series (aligned with the input; leading entries are null) ──────────

  /// Simple moving average series.
  static List<double?> smaSeries(List<double> values, int period) {
    _checkPeriod(period);
    final out = List<double?>.filled(values.length, null);
    var sum = 0.0;
    for (var i = 0; i < values.length; i++) {
      sum += values[i];
      if (i >= period) sum -= values[i - period];
      if (i >= period - 1) out[i] = sum / period;
    }
    return out;
  }

  /// Wilder RSI at every candle.
  static List<double?> rsiSeries(List<double> closes, {int period = 14}) {
    _checkPeriod(period);
    final out = List<double?>.filled(closes.length, null);
    if (closes.length < period + 1) return out;
    var avgGain = 0.0, avgLoss = 0.0;
    for (var i = 1; i <= period; i++) {
      final ch = closes[i] - closes[i - 1];
      if (ch > 0) {
        avgGain += ch;
      } else {
        avgLoss -= ch;
      }
    }
    avgGain /= period;
    avgLoss /= period;
    double value() {
      if (avgGain == 0 && avgLoss == 0) return 50;
      if (avgLoss == 0) return 100;
      return 100 - 100 / (1 + avgGain / avgLoss);
    }

    out[period] = value();
    for (var i = period + 1; i < closes.length; i++) {
      final ch = closes[i] - closes[i - 1];
      avgGain = (avgGain * (period - 1) + (ch > 0 ? ch : 0)) / period;
      avgLoss = (avgLoss * (period - 1) + (ch < 0 ? -ch : 0)) / period;
      out[i] = value();
    }
    return out;
  }

  /// MACD line (fast EMA − slow EMA), its signal EMA and the histogram.
  static ({List<double?> macd, List<double?> signal, List<double?> histogram})
  macd(
    List<double> closes, {
    int fast = 12,
    int slow = 26,
    int signalPeriod = 9,
  }) {
    final f = emaSeries(closes, fast);
    final s = emaSeries(closes, slow);
    final line = [
      for (var i = 0; i < closes.length; i++)
        f[i] != null && s[i] != null ? f[i]! - s[i]! : null,
    ];
    final start = line.indexWhere((v) => v != null);
    final signal = List<double?>.filled(closes.length, null);
    if (start >= 0) {
      final tail = line.sublist(start).cast<double>();
      final sig = emaSeries(tail, signalPeriod);
      for (var i = 0; i < sig.length; i++) {
        signal[start + i] = sig[i];
      }
    }
    final hist = [
      for (var i = 0; i < closes.length; i++)
        line[i] != null && signal[i] != null ? line[i]! - signal[i]! : null,
    ];
    return (macd: line, signal: signal, histogram: hist);
  }

  /// Bollinger Bands: middle SMA and upper/lower at [k] standard deviations.
  static ({List<double?> upper, List<double?> middle, List<double?> lower})
  bollinger(List<double> closes, {int period = 20, double k = 2}) {
    final mid = smaSeries(closes, period);
    final up = List<double?>.filled(closes.length, null);
    final lo = List<double?>.filled(closes.length, null);
    for (var i = period - 1; i < closes.length; i++) {
      final m = mid[i]!;
      var variance = 0.0;
      for (var j = i - period + 1; j <= i; j++) {
        variance += (closes[j] - m) * (closes[j] - m);
      }
      final sd = math.sqrt(variance / period);
      up[i] = m + k * sd;
      lo[i] = m - k * sd;
    }
    return (upper: up, middle: mid, lower: lo);
  }

  /// Running VWAP that restarts whenever [sessionOf] changes (pass the
  /// trading date, so each day starts fresh).
  static List<double?> vwapSeries(
    List<double> highs,
    List<double> lows,
    List<double> closes,
    List<num> volumes, {
    required Object Function(int index) sessionOf,
  }) {
    _checkSameLength([highs, lows, closes, volumes]);
    final out = List<double?>.filled(closes.length, null);
    var pv = 0.0, vol = 0.0;
    Object? session;
    for (var i = 0; i < closes.length; i++) {
      final s = sessionOf(i);
      if (s != session) {
        session = s;
        pv = 0;
        vol = 0;
      }
      pv += (highs[i] + lows[i] + closes[i]) / 3 * volumes[i];
      vol += volumes[i];
      out[i] = vol == 0 ? null : pv / vol;
    }
    return out;
  }

  static void _checkPeriod(int period) {
    if (period <= 0) {
      throw ArgumentError.value(period, 'period', 'must be positive');
    }
  }

  static void _checkSameLength(List<List<Object>> series) {
    final n = series.first.length;
    if (series.any((s) => s.length != n)) {
      throw ArgumentError('All series must have the same length');
    }
  }
}
