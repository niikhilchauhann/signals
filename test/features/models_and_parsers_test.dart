import 'package:flutter_test/flutter_test.dart';
import 'package:signals/core/errors/app_exception.dart';
import 'package:signals/core/utils/concurrency.dart';
import 'package:signals/features/algorithm_engine/data/models/ipo_model.dart';
import 'package:signals/features/algorithm_engine/data/models/price_shockers_model.dart';
import 'package:signals/features/home/data/models/market_overview.dart';
import 'package:signals/features/home/data/repository/ai_repository.dart';
import 'package:signals/features/lens/data/chart_lens_repository.dart';

void main() {
  group('IPO GMP never invented (F4)', () {
    test('missing or placeholder GMP becomes unavailable', () {
      for (final value in [
        null,
        '',
        'null',
        'N/A',
        'Not available',
        'unknown',
      ]) {
        final a = IpoAIAnalysis.fromJson({
          'gmp': value,
          'sentiment': 'Positive',
        });
        expect(a.gmp, IpoAIAnalysis.gmpUnavailable, reason: 'gmp=$value');
      }
    });

    test('a stated GMP is kept as-is', () {
      expect(IpoAIAnalysis.fromJson({'gmp': '+₹11.5'}).gmp, '+₹11.5');
    });

    test('the prompt forbids estimating GMP', () {
      final prompt = GeminiRepository.buildIpoPrompt('Acme', 'news');
      expect(prompt, contains('Never estimate, predict or invent a GMP'));
      expect(prompt.toLowerCase(), isNot(contains('your own internet search')));
    });
  });

  group('Price shockers (F3)', () {
    test('convert to StockModel rows', () {
      final json = {
        'BSE_PriceShocker': [
          {
            'tickerId': 'S0001',
            'displayName': 'Acme Ltd',
            'price': 120.5, // IndianAPI sometimes sends numbers
            'percentChange': '9.8',
            'netChange': '10.7',
            'high': '121',
            'low': '110',
            'shortTermTrends': 'Bullish',
          },
        ],
      };
      final rows = PriceShockerResponse.fromJson(
        json,
      ).stocks.map((s) => s.toStockModel()).toList();
      expect(rows, hasLength(1));
      expect(rows.first.companyName, 'Acme Ltd');
      expect(rows.first.price, '120.5');
      expect(rows.first.percentChange, '9.8');
    });
  });

  group('Chart Lens (F1)', () {
    test('picks the MIME type from the file extension', () {
      expect(ChartLensRepository.mimeTypeFor('/a/chart.PNG'), 'image/png');
      expect(ChartLensRepository.mimeTypeFor('/a/chart.webp'), 'image/webp');
      expect(ChartLensRepository.mimeTypeFor('/a/photo.jpg'), 'image/jpeg');
      expect(ChartLensRepository.mimeTypeFor('/a/unknown'), 'image/jpeg');
    });

    test('parses fenced JSON', () {
      final r = ChartLensRepository.parseResponse(
        '```json\n{"trend":"Bullish","confidence":80}\n```',
      );
      expect(r.parsed?['trend'], 'Bullish');
      expect(r.rawText, isNull);
    });

    test('falls back to raw text when the model does not return JSON', () {
      final r = ChartLensRepository.parseResponse('**Trend** looks bullish');
      expect(r.parsed, isNull);
      expect(r.rawText, 'Trend looks bullish');
    });

    test('an empty response is an error', () {
      expect(
        () => ChartLensRepository.parseResponse('  '),
        throwsA(isA<AppException>()),
      );
    });
  });

  group('MarketOverview.fromCandles', () {
    test('is bullish when the close is > 0.2% above the open', () {
      final m = MarketOverview.fromCandles(
        opens: [100, 101],
        highs: [102, 105],
        lows: [99, 100],
        closes: [101, 104],
      );
      expect(m.bias, 'Bullish');
      expect(m.intradayHigh, 105);
      expect(m.intradayLow, 99);
      expect(m.buyAbove, closeTo(105 - 6 * 0.2, 1e-9));
    });

    test('reports Market Closed with no candles', () {
      final m = MarketOverview.fromCandles(
        opens: [],
        highs: [],
        lows: [],
        closes: [],
      );
      expect(m.bias, 'Market Closed');
    });
  });

  group('AppException', () {
    test('maps status codes to kinds', () {
      AppErrorKind kind(int s) => AppException.fromStatus(s, source: 'X').kind;
      expect(kind(400), AppErrorKind.unauthorized);
      expect(kind(404), AppErrorKind.notFound);
      expect(kind(429), AppErrorKind.rateLimited);
      expect(kind(503), AppErrorKind.server);
    });

    test('messages name the failing service', () {
      const e = AppException(AppErrorKind.missingKey, source: 'IndianAPI');
      expect(e.message, contains('IndianAPI'));
      expect(e.message, contains('.env'));
    });
  });

  group('mapWithConcurrency', () {
    test('keeps order and never exceeds the limit', () async {
      var inFlight = 0;
      var peak = 0;
      final results = await mapWithConcurrency(List.generate(10, (i) => i), 3, (
        i,
      ) async {
        inFlight++;
        peak = inFlight > peak ? inFlight : peak;
        await Future<void>.delayed(Duration(milliseconds: 10 - i));
        inFlight--;
        return i * 2;
      });
      expect(results, List.generate(10, (i) => i * 2));
      expect(peak, lessThanOrEqualTo(3));
    });

    test('a failing task leaves null and reports the error', () async {
      final errors = <int>[];
      final results = await mapWithConcurrency(
        [1, 2, 3],
        2,
        (i) async => i == 2 ? throw StateError('boom') : i,
        onError: (item, _, __) => errors.add(item),
      );
      expect(results, [1, null, 3]);
      expect(errors, [2]);
    });
  });
}
