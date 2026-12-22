import 'package:flutter_test/flutter_test.dart';
import 'package:signals/features/algorithm_engine/data/models/uni_stock_model.dart';
import 'package:signals/features/home/data/models/trade_setup_model.dart';
import 'package:signals/features/home/domain/trade_scorer.dart';

StockModel stock({
  String ticker = 'ABC',
  String price = '100',
  String open = '98',
  String high = '105',
  String low = '95',
  String netChange = '2',
  String shortTrend = '',
  String longTrend = '',
}) => StockModel(
  tickerId: ticker,
  companyName: 'ABC Ltd',
  price: price,
  percentChange: '2%',
  netChange: netChange,
  bid: '',
  ask: '',
  high: high,
  low: low,
  open: open,
  lowCircuitLimit: '',
  upCircuitLimit: '',
  volume: '',
  close: '',
  overallRating: '',
  shortTermTrends: shortTrend,
  longTermTrends: longTrend,
  yearLow: '',
  yearHigh: '',
);

void main() {
  group('TradeScorer.scoreTechnical', () {
    test('a steady uptrend is NOT scored as oversold (RSI bug regression)', () {
      // Prices only rise. The old code computed RSI = 0 here and added +20.
      final closes = List<double>.generate(60, (i) => 100.0 + i);
      final volumes = List<int>.filled(60, 1000);

      final setup = TradeScorer.scoreTechnical(
        name: 'Up Ltd',
        symbol: 'UP.NS',
        closes: closes,
        volumes: volumes,
      );

      expect(setup.signals, contains('RSI 100.0'));
      expect(setup.score, 50); // no oversold, not near support, no spike
      expect(setup.verdict, TradeVerdict.avoid);
      expect(setup.symbol, 'UP');
    });

    test('oversold near support with a volume spike scores a Buy', () {
      final closes = List<double>.generate(60, (i) => 200.0 - i);
      final volumes = [...List<int>.filled(59, 1000), 5000];

      final setup = TradeScorer.scoreTechnical(
        name: 'Down Ltd',
        symbol: 'DOWN.NS',
        closes: closes,
        volumes: volumes,
      );

      expect(setup.score, 100); // 50 + 20 + 15 + 15
      expect(setup.verdict, TradeVerdict.buy);
      expect(setup.stopLoss, lessThan(setup.entry!));
    });

    test('returns an Avoid placeholder when data is insufficient', () {
      final setup = TradeScorer.scoreTechnical(
        name: 'New Ltd',
        symbol: 'NEW.NS',
        closes: List<double>.filled(10, 100),
        volumes: List<int>.filled(10, 100),
      );
      expect(setup.score, 40);
      expect(setup.signals, 'Insufficient data');
      expect(setup.verdict, TradeVerdict.avoid);
    });
  });

  group('TradeScorer.scoreFromSnapshot', () {
    test('adds momentum and trend points and marks the source as fallback', () {
      final setup = TradeScorer.scoreFromSnapshot(
        stock(shortTrend: 'Bullish', longTrend: 'Bullish'),
      );
      // 50 + 10 (momentum) + 10 (above open) + 10 + 5 (trends)
      expect(setup.score, 85);
      expect(setup.verdict, TradeVerdict.buy);
      expect(setup.source, TradeSource.fallback);
    });

    test('negative momentum lowers the score', () {
      final setup = TradeScorer.scoreFromSnapshot(
        stock(netChange: '-3', price: '97', open: '100'),
      );
      expect(setup.score, 45);
      expect(setup.verdict, TradeVerdict.avoid);
    });

    test('tolerates unparseable numbers', () {
      final setup = TradeScorer.scoreFromSnapshot(
        stock(price: 'n/a', high: '', low: '', open: ''),
      );
      expect(setup.entry, isNull);
      expect(setup.target, isNull);
      expect(setup.stopLoss, isNull);
    });
  });

  group('TradeScorer.toYahooSymbol', () {
    test('maps NSE tickers, including & and -', () {
      expect(TradeScorer.toYahooSymbol('RELIANCE'), 'RELIANCE.NS');
      expect(TradeScorer.toYahooSymbol('m&m'), 'M&M.NS');
      expect(TradeScorer.toYahooSymbol('BAJAJ-AUTO'), 'BAJAJ-AUTO.NS');
      expect(TradeScorer.toYahooSymbol('TCS.BO'), 'TCS.BO');
    });

    test('rejects empty and internal IndianAPI ids', () {
      expect(TradeScorer.toYahooSymbol(''), isNull);
      expect(TradeScorer.toYahooSymbol('S0003040'), isNull);
      expect(TradeScorer.toYahooSymbol('not a ticker'), isNull);
    });
  });
}
