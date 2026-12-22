import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:signals/config/api/yahoo_client.dart';
import 'package:signals/core/errors/app_exception.dart';

Map<String, dynamic> chartJson({
  List<Object?> open = const [10, null, 12],
  List<Object?> high = const [11, 11, 13],
  List<Object?> low = const [9, 9, 11],
  List<Object?> close = const [10.5, 10, 12.5],
  List<Object?> volume = const [100, 200, null],
}) => {
  'chart': {
    'result': [
      {
        'meta': {
          'symbol': 'RELIANCE.NS',
          'longName': 'Reliance Industries Limited',
          'regularMarketPrice': 1235.0,
          'previousClose': 1235.5,
          'regularMarketDayHigh': 1237.5,
          'regularMarketDayLow': 1219.2,
          'fiftyTwoWeekHigh': 1611.8,
          'fiftyTwoWeekLow': 1152.2,
          'regularMarketVolume': 9039144,
        },
        'indicators': {
          'quote': [
            {
              'open': open,
              'high': high,
              'low': low,
              'close': close,
              'volume': volume,
            },
          ],
        },
      },
    ],
  },
};

void main() {
  group('YahooChart.fromJson', () {
    test('reads the quote summary', () {
      final c = YahooChart.fromJson(chartJson(), 'RELIANCE.NS');
      expect(c.name, 'Reliance Industries Limited');
      expect(c.price, 1235.0);
      expect(c.dayHigh, 1237.5);
      expect(c.change, closeTo(-0.5, 1e-9));
      expect(c.changePercent, closeTo(-0.0405, 0.001));
    });

    test(
      'drops candles with any missing OHLC value, keeping lists aligned',
      () {
        final c = YahooChart.fromJson(chartJson(), 'RELIANCE.NS');
        // Candle 1 has a null open, so only candles 0 and 2 remain.
        expect(c.closes, [10.5, 12.5]);
        expect(c.opens, [10, 12]);
        expect(c.volumes, [100, 0]); // null volume becomes 0
        expect(c.highs.length, c.closes.length);
      },
    );

    test('throws notFound when Yahoo returns no result', () {
      expect(
        () => YahooChart.fromJson({
          'chart': {'result': null},
        }, 'X.NS'),
        throwsA(
          isA<AppException>().having(
            (e) => e.kind,
            'kind',
            AppErrorKind.notFound,
          ),
        ),
      );
    });
  });

  group('YahooClient.chart', () {
    test('parses a successful response', () async {
      final client = YahooClient(
        httpClient: MockClient((req) async {
          expect(req.url.path, '/v8/finance/chart/RELIANCE.NS');
          expect(req.url.queryParameters['range'], '6mo');
          return http.Response(jsonEncode(chartJson()), 200);
        }),
      );
      final c = await client.chart('RELIANCE.NS', range: '6mo', interval: '1h');
      expect(c.closes, isNotEmpty);
    });

    test('maps 429 to rateLimited', () async {
      final client = YahooClient(
        httpClient: MockClient(
          (_) async => http.Response('Too Many Requests', 429),
        ),
      );
      await expectLater(
        client.chart('X.NS'),
        throwsA(
          isA<AppException>().having(
            (e) => e.kind,
            'kind',
            AppErrorKind.rateLimited,
          ),
        ),
      );
    });

    test('maps a socket failure to offline', () async {
      final client = YahooClient(
        httpClient: MockClient(
          (_) async => throw const SocketException('no route'),
        ),
      );
      await expectLater(
        client.chart('X.NS'),
        throwsA(
          isA<AppException>().having(
            (e) => e.kind,
            'kind',
            AppErrorKind.offline,
          ),
        ),
      );
    });
  });
}
