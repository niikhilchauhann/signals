import 'package:flutter_test/flutter_test.dart';
import 'package:signals/core/indicators/indicators.dart';

void main() {
  group('Indicators.rsi', () {
    test('is 100 when prices only rise (regression: used to return 0)', () {
      final closes = List<double>.generate(30, (i) => 100.0 + i);
      expect(Indicators.rsi(closes), 100);
    });

    test('is 0 when prices only fall', () {
      final closes = List<double>.generate(30, (i) => 200.0 - i);
      expect(Indicators.rsi(closes), 0);
    });

    test('is 50 when prices are flat', () {
      expect(Indicators.rsi(List<double>.filled(30, 100)), 50);
    });

    test('is null with fewer than period + 1 closes', () {
      expect(Indicators.rsi(List<double>.filled(14, 100)), isNull);
      expect(Indicators.rsi(List<double>.filled(15, 100)), isNotNull);
    });

    test('matches the classic Wilder worked example', () {
      // Closes from Wilder's original RSI example (period 14).
      const closes = <double>[
        44.34,
        44.09,
        44.15,
        43.61,
        44.33,
        44.83,
        45.10,
        45.42,
        45.84,
        46.08,
        45.89,
        46.03,
        45.61,
        46.28,
        46.28,
        46.00,
        46.03,
        46.41,
        46.22,
        45.64,
      ];
      // First RSI (after 15 closes) is ~70.46 in the published example.
      expect(Indicators.rsi(closes.sublist(0, 15)), closeTo(70.46, 0.05));
      // Wilder smoothing continues; the last value is ~57.92 (rounded inputs
      // shift it slightly, so allow a small tolerance).
      expect(Indicators.rsi(closes), closeTo(57.9, 0.3));
    });

    test('stays within 0..100 for noisy data', () {
      final closes = <double>[];
      var p = 100.0;
      for (var i = 0; i < 200; i++) {
        p += (i * 37 % 11) - 5;
        closes.add(p);
      }
      final rsi = Indicators.rsi(closes)!;
      expect(rsi, inInclusiveRange(0, 100));
    });

    test('rejects a non-positive period', () {
      expect(() => Indicators.rsi([1, 2, 3], period: 0), throwsArgumentError);
    });
  });

  group('Indicators.sma / ema', () {
    test('sma averages the last N values', () {
      expect(Indicators.sma([1, 2, 3, 4, 5], 3), 4);
      expect(Indicators.sma([1, 2], 3), isNull);
    });

    test('ema is seeded with the sma and then smoothed', () {
      final series = Indicators.emaSeries([1, 2, 3, 4, 5], 3);
      expect(series.take(2), [null, null]);
      expect(series[2], 2); // seed = sma(1,2,3)
      // k = 2 / (3 + 1) = 0.5
      expect(series[3], 3); // 4*0.5 + 2*0.5
      expect(series[4], 4); // 5*0.5 + 3*0.5
      expect(Indicators.ema([1, 2, 3, 4, 5], 3), 4);
    });

    test('ema of a constant series is that constant', () {
      expect(Indicators.ema(List<double>.filled(50, 7), 10), closeTo(7, 1e-9));
    });
  });

  group('Indicators.atr', () {
    test('equals the constant range when every candle has the same range', () {
      final highs = List<double>.filled(30, 12);
      final lows = List<double>.filled(30, 10);
      final closes = List<double>.filled(30, 11);
      expect(Indicators.atr(highs, lows, closes), closeTo(2, 1e-9));
    });

    test('accounts for gaps through the previous close', () {
      // Candle 1 gaps up: true range = high - prevClose = 20 - 10 = 10.
      final highs = <double>[10, 20];
      final lows = <double>[9, 19];
      final closes = <double>[10, 19.5];
      expect(Indicators.atr(highs, lows, closes, period: 1), 10);
    });

    test('rejects series of different lengths', () {
      expect(
        () => Indicators.atr([1, 2], [1], [1, 2], period: 1),
        throwsArgumentError,
      );
    });
  });

  group('Indicators.vwap', () {
    test('weights typical price by volume', () {
      // Typical prices 10 and 20; volume 1 and 3 => (10 + 60) / 4 = 17.5
      final v = Indicators.vwap([10, 20], [10, 20], [10, 20], [1, 3]);
      expect(v, 17.5);
    });

    test('is null when there is no volume', () {
      expect(Indicators.vwap([10], [10], [10], [0]), isNull);
    });
  });
}
