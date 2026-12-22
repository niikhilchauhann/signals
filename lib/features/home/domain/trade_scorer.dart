import '/core/indicators/indicators.dart';
import '../../algorithm_engine/data/models/uni_stock_model.dart';
import '../data/models/trade_setup_model.dart';

/// Turns price history into a scored [TradeSetup]. Pure, so it is unit-testable.
abstract final class TradeScorer {
  /// Minimum candles before a technical score is attempted.
  static const minCandles = 50;

  static const _lookback = 20;

  /// Scores a stock from its candle closes and volumes (oldest first).
  ///
  /// Scoring: base 50, +20 if RSI(14) < 30 (oversold), +15 if price is within
  /// 5% above 20-candle support, +15 on a volume spike (> 1.3x the 20-candle
  /// average).
  static TradeSetup scoreTechnical({
    required String name,
    required String symbol,
    required List<double> closes,
    required List<int> volumes,
  }) {
    final displaySymbol = symbol.replaceAll('.NS', '').replaceAll('.BO', '');

    if (closes.length < minCandles || volumes.length < minCandles) {
      return TradeSetup(
        name: name,
        symbol: displaySymbol,
        score: 40,
        horizon: 'N/A',
        signals: 'Insufficient data',
        verdict: TradeVerdict.avoid,
      );
    }

    final rsi = Indicators.rsi(closes)!;
    final last = closes.last;
    final recent = closes.sublist(closes.length - _lookback);
    final support = recent.reduce((a, b) => a < b ? a : b);
    final high20 = recent.reduce((a, b) => a > b ? a : b);

    final recentVolumes = volumes.sublist(volumes.length - _lookback);
    final avgVol = recentVolumes.reduce((a, b) => a + b) / _lookback;
    final volSpike = volumes.last > avgVol * 1.3;

    var score = 50;
    if (rsi < 30) score += 20;
    if (last <= support * 1.05) score += 15;
    if (volSpike) score += 15;

    return TradeSetup(
      name: name,
      symbol: displaySymbol,
      score: score,
      horizon: '1–2 Weeks',
      signals:
          'RSI ${rsi.toStringAsFixed(1)}, Support ${support.toStringAsFixed(0)}, '
          'Volume ${volSpike ? 'High' : 'Normal'}',
      verdict: verdictFor(score, buyAt: 75),
      entry: last,
      target: last + (high20 - support) * 0.6,
      stopLoss: support * 0.98,
    );
  }

  /// Fallback score from IndianAPI snapshot fields when no candles are
  /// available.
  static TradeSetup scoreFromSnapshot(StockModel s) {
    double parse(String v) => double.tryParse(v.replaceAll('%', '')) ?? 0;

    final price = parse(s.price);
    final high = parse(s.high);
    final low = parse(s.low);
    final open = parse(s.open);
    final change = parse(s.netChange);

    var score = 50;
    final signals = <String>[];

    if (change > 0) {
      score += 10;
      signals.add('Positive momentum');
    } else {
      score -= 5;
      signals.add('Negative momentum');
    }
    if (price > open) {
      score += 10;
      signals.add('Above open');
    }
    if (low > 0 && price <= low * 1.02) {
      score += 10;
      signals.add('Near day low');
    }
    if (high > 0 && price >= high * 0.98) {
      score += 10;
      signals.add('Near day high');
    }
    if (s.shortTermTrends.toLowerCase().contains('bullish')) {
      score += 10;
      signals.add('Bullish short-term trend');
    }
    if (s.longTermTrends.toLowerCase().contains('bullish')) {
      score += 5;
      signals.add('Bullish long-term trend');
    }

    final clamped = score.clamp(0, 100);
    return TradeSetup(
      name: s.companyName,
      symbol: s.tickerId,
      score: clamped,
      horizon: 'Intraday–Swing',
      verdict: verdictFor(clamped, buyAt: 70),
      signals: signals.join(', '),
      source: TradeSource.fallback,
      entry: price > 0 ? price : null,
      target: price > 0 && high > 0 ? price + (high - low) * 0.5 : null,
      stopLoss: low > 0 ? low * 0.98 : null,
    );
  }

  static TradeVerdict verdictFor(int score, {required int buyAt}) {
    if (score >= buyAt) return TradeVerdict.buy;
    if (score >= 55) return TradeVerdict.watch;
    return TradeVerdict.avoid;
  }

  /// Maps an NSE ticker (e.g. `RELIANCE`, `M&M`, `BAJAJ-AUTO`) to its Yahoo
  /// symbol, or `null` for IDs Yahoo can't resolve (IndianAPI's internal
  /// `S000…` codes).
  static String? toYahooSymbol(String raw) {
    final s = raw.trim().toUpperCase();
    if (s.isEmpty || s.startsWith('S000')) return null;
    if (s.endsWith('.NS') || s.endsWith('.BO')) return s;
    if (RegExp(r'^[A-Z][A-Z0-9&-]{0,19}$').hasMatch(s)) return '$s.NS';
    return null;
  }
}
