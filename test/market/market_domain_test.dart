import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:signals/core/indicators/indicators.dart';
import 'package:signals/features/market/domain/market_hours.dart';
import 'package:signals/features/market/domain/market_models.dart';
import 'package:signals/features/market/domain/technical_analysis.dart';

const _info = SymbolInfo(symbol: 'TEST.NS', name: 'Test Ltd');

/// Daily candles following [closes], with flat volume unless [volumes] given.
List<Candle> candles(List<double> closes, {List<int>? volumes}) => [
  for (var i = 0; i < closes.length; i++)
    Candle(
      time: DateTime.utc(2025, 1, 1).add(Duration(days: i)),
      open: i == 0 ? closes[0] : closes[i - 1],
      high: closes[i] * 1.01,
      low: closes[i] * 0.99,
      close: closes[i],
      volume: volumes?[i] ?? 1000,
    ),
];

void main() {
  group('Indicator series', () {
    test('smaSeries matches sma at every point', () {
      final v = [for (var i = 1; i <= 30; i++) i.toDouble()];
      final s = Indicators.smaSeries(v, 5);
      expect(s.take(4), everyElement(isNull));
      expect(s[4], 3);
      expect(s.last, Indicators.sma(v, 5));
    });

    test('rsiSeries ends at the same value as rsi()', () {
      final v = [for (var i = 0; i < 80; i++) 100 + 10 * math.sin(i / 5)];
      expect(Indicators.rsiSeries(v).last, closeTo(Indicators.rsi(v)!, 1e-9));
    });

    test('MACD and its histogram are zero for a flat series', () {
      final m = Indicators.macd(List<double>.filled(60, 50));
      expect(m.macd.last, closeTo(0, 1e-9));
      expect(m.signal.last, closeTo(0, 1e-9));
      expect(m.histogram.last, closeTo(0, 1e-9));
      expect(m.macd[24], isNull); // slow EMA (26) not ready yet
    });

    test('Bollinger bands collapse onto the middle for a flat series', () {
      final b = Indicators.bollinger(List<double>.filled(30, 10));
      expect(b.upper.last, 10);
      expect(b.lower.last, 10);
      expect(b.middle.last, 10);
    });

    test('vwapSeries restarts each session', () {
      final v = Indicators.vwapSeries(
        [10, 20, 30],
        [10, 20, 30],
        [10, 20, 30],
        [1, 1, 1],
        sessionOf: (i) => i < 2 ? 'day1' : 'day2',
      );
      expect(v, [10, 15, 30]);
    });
  });

  group('MarketHours (IST)', () {
    // 2026-12-23 is a Wednesday. IST = UTC + 5:30.
    DateTime ist(int h, int m, {int day = 23}) => DateTime.utc(
      2026,
      12,
      day,
      h,
      m,
    ).subtract(const Duration(hours: 5, minutes: 30));

    test('open between 9:15 and 15:30 on weekdays', () {
      expect(MarketHours.isOpen(ist(9, 14)), isFalse);
      expect(MarketHours.isOpen(ist(9, 15)), isTrue);
      expect(MarketHours.isOpen(ist(15, 29)), isTrue);
      expect(MarketHours.isOpen(ist(15, 30)), isFalse);
    });

    test('closed at weekends', () {
      expect(MarketHours.isOpen(ist(11, 0, day: 26)), isFalse); // Saturday
    });

    test('status wording', () {
      expect(MarketHours.status(ist(0, 30)), 'Market closed · opens 9:15 am');
      expect(MarketHours.status(ist(9, 5)), 'Pre-open · opens 9:15 am');
      expect(MarketHours.status(ist(11, 0)), 'Market open · closes 3:30 pm');
      expect(
        MarketHours.status(ist(16, 0)),
        'Market closed · opens tomorrow 9:15 am',
      );
      expect(
        MarketHours.status(ist(16, 0, day: 25)),
        'Market closed · opens Monday 9:15 am',
      );
    });
  });

  group('TechnicalSummary', () {
    test(
      'a steady uptrend reads bullish with levels below and above price',
      () {
        final up = [
          for (var i = 0; i < 260; i++) 100 + i * 0.5 + 2 * math.sin(i / 3),
        ];
        final s = TechnicalSummary.of(TechSeries.of(_info, candles(up)));
        expect(s.bias, Bias.bullish);
        expect(s.stop, lessThan(s.entry!));
        expect(s.target, greaterThan(s.entry!));
        expect(s.rewardRisk, closeTo(2, 1e-9));
        expect(
          s.insights.map((i) => i.text),
          contains(contains('200-day average: the long-term trend is up')),
        );
      },
    );

    test('a steady downtrend reads bearish with short-side levels', () {
      final down = [
        for (var i = 0; i < 260; i++) 300 - i * 0.5 + 2 * math.sin(i / 3),
      ];
      final s = TechnicalSummary.of(TechSeries.of(_info, candles(down)));
      expect(s.bias, Bias.bearish);
      expect(s.stop, greaterThan(s.entry!));
      expect(s.target, lessThan(s.entry!));
    });

    test('a big daily drop adds a bearish insight', () {
      final closes = [
        for (var i = 0; i < 100; i++) 100 + i * 0.3,
        100 + 99 * 0.3 - 5,
      ];
      final s = TechnicalSummary.of(TechSeries.of(_info, candles(closes)));
      expect(
        s.insights.any(
          (i) => i.text.startsWith('Fell') && i.bias == Bias.bearish,
        ),
        isTrue,
      );
    });

    test('strength stays inside 0..100', () {
      final flat = List<double>.filled(120, 50);
      final s = TechnicalSummary.of(TechSeries.of(_info, candles(flat)));
      expect(s.strength, inInclusiveRange(0, 100));
    });
  });

  group('Scans and backtests', () {
    Scan scan(String id) => presetScans.firstWhere((s) => s.id == id);

    test('strong uptrend scan matches a rising series', () {
      final up = [for (var i = 0; i < 260; i++) 100 + i.toDouble()];
      expect(
        scan('strong_trend').matchesNow(TechSeries.of(_info, candles(up))),
        isTrue,
      );
    });

    test('golden cross is detected when the 50-day overtakes the 200-day', () {
      // Long decline, then a sharp rally: EMA50 crosses above EMA200 near the end.
      final closes = <double>[
        for (var i = 0; i < 220; i++) 200 - i * 0.4,
        for (var i = 0; i < 60; i++) 112 + i * 2.5,
      ];
      final s = TechSeries.of(_info, candles(closes));
      final crossedSomewhere = [
        for (var i = 200; i < s.length; i++) scan('golden_cross').test(s, i),
      ].any((x) => x);
      expect(crossedSomewhere, isTrue);
    });

    test('volume spike scan needs volume above 2× the 20-day average', () {
      final closes = List<double>.filled(60, 100);
      final quiet = TechSeries.of(_info, candles(closes));
      final spiky = TechSeries.of(
        _info,
        candles(closes, volumes: [...List.filled(59, 1000), 5000]),
      );
      expect(scan('volume_spike').matchesNow(quiet), isFalse);
      expect(scan('volume_spike').matchesNow(spiky), isTrue);
    });

    test('backtest counts signal onsets and judges wins by bias', () {
      // Rising prices; a scan that turns on every 20th candle.
      final up = TechSeries.of(
        _info,
        candles([for (var i = 0; i < 200; i++) 100 + i.toDouble()]),
      );
      bool every20(TechSeries s, int i) => i % 20 == 0;
      final bullish = Scan('t', 'T', 'test', Bias.bullish, every20);
      final bearish = Scan('t', 'T', 'test', Bias.bearish, every20);

      // Onsets at 60, 80, …, 180 (indices 51..189 with a 10-candle horizon).
      final r = backtest(bullish, [up]);
      expect(r.signals, 7);
      expect(r.hitRate, 1.0); // price always higher 10 candles later
      expect(r.averageReturnPercent, greaterThan(0));

      expect(backtest(bearish, [up]).hitRate, 0.0); // bearish calls all wrong
    });

    test('a scan that stays on counts only its first day', () {
      final up = TechSeries.of(
        _info,
        candles([for (var i = 0; i < 120; i++) 100 + i.toDouble()]),
      );
      final always = Scan('t', 'T', 'test', Bias.bullish, (s, i) => true);
      expect(
        backtest(always, [up]).signals,
        0,
      ); // never "turns on" after day 51
      final from70 = Scan('t', 'T', 'test', Bias.bullish, (s, i) => i >= 70);
      expect(backtest(from70, [up]).signals, 1);
    });

    test('backtest of a scan that never fires has no hit rate', () {
      final flat = List<double>.filled(100, 50);
      final r = backtest(scan('rsi_oversold'), [
        TechSeries.of(_info, candles(flat)),
      ]);
      expect(r.signals, 0);
      expect(r.hitRate, isNull);
    });
  });

  test('CustomFilter applies RSI, trend and change limits', () {
    final up = TechSeries.of(
      _info,
      candles([for (var i = 0; i < 260; i++) 100 + i.toDouble()]),
    );
    expect(
      const CustomFilter(aboveEma50: true, aboveEma200: true).matches(up),
      isTrue,
    );
    expect(const CustomFilter(rsiMax: 50).matches(up), isFalse); // RSI is 100
    expect(
      const CustomFilter(minChangePercent: 5).matches(up),
      isFalse,
    ); // ~0.3% a day
  });

  test('Quote derives change and 52-week position', () {
    const q = Quote(
      symbol: 'X',
      name: 'X',
      price: 110,
      previousClose: 100,
      yearLow: 100,
      yearHigh: 120,
    );
    expect(q.change, 10);
    expect(q.changePercent, 10);
    expect(q.yearRangePosition, 0.5);
    expect(displayTicker('^NSEI'), 'NIFTY 50');
    expect(displayTicker('M&M.NS'), 'M&M');
  });
}
