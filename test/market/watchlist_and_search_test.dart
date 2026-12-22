import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:signals/config/api/yahoo_client.dart';
import 'package:signals/features/market/domain/market_models.dart';
import 'package:signals/features/market/presentation/widgets/candle_chart.dart';
import 'package:signals/features/watchlist/domain/repository/watchlist_provider.dart';
import 'package:signals/features/watchlist/domain/repository/watchlist_repository.dart';

import '../helpers.dart';

void main() {
  group('Watchlists', () {
    late Directory dir;
    late Box<List> box;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('watchlist_test_');
      Hive.init(dir.path);
      box = await Hive.openBox<List>(WatchlistRepository.boxName);
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await dir.delete(recursive: true);
    });

    ProviderContainer container() {
      final c = ProviderContainer(
        overrides: [
          watchlistRepositoryProvider.overrideWithValue(
            WatchlistRepository(box),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('migrates the old single list into "My watchlist"', () async {
      await box.put('symbols', ['RELIANCE', 'TCS']);
      final c = container();
      final s = c.read(watchlistsProvider);
      expect(s.names, [WatchlistRepository.defaultList]);
      expect(s.symbols, ['RELIANCE', 'TCS']);
    });

    test('add, remove, undo and reorder in the active list', () async {
      final c = container();
      final n = c.read(watchlistsProvider.notifier);
      await n.add('A');
      await n.add('B');
      await n.add('C');
      await n.add('A'); // duplicate ignored
      expect(c.read(watchlistProvider), ['A', 'B', 'C']);

      await n.remove('B');
      expect(c.read(watchlistProvider), ['A', 'C']);
      await n.insert('B', 1);
      expect(c.read(watchlistProvider), ['A', 'B', 'C']);

      await n.reorder(0, 2); // drag A to the end
      expect(c.read(watchlistProvider), ['B', 'C', 'A']);
    });

    test('create, rename, select and delete lists', () async {
      final c = container();
      final n = c.read(watchlistsProvider.notifier);
      expect(await n.createList('Banks'), isTrue);
      expect(await n.createList('Banks'), isFalse); // duplicate
      expect(await n.createList('  '), isFalse); // empty
      expect(c.read(watchlistsProvider).active, 'Banks');

      await n.add('HDFCBANK');
      expect(await n.renameList('Banks', 'Big banks'), isTrue);
      expect(c.read(watchlistsProvider).symbols, ['HDFCBANK']);

      await n.deleteList('Big banks');
      expect(c.read(watchlistsProvider).names, [
        WatchlistRepository.defaultList,
      ]);
      await n.deleteList(WatchlistRepository.defaultList); // last list is kept
      expect(c.read(watchlistsProvider).names, [
        WatchlistRepository.defaultList,
      ]);
    });

    test('lists persist across restarts', () async {
      final n = container().read(watchlistsProvider.notifier);
      await n.createList('Long term');
      await n.add('INFY');
      final reopened = WatchlistRepository(box);
      expect(reopened.names(), [WatchlistRepository.defaultList, 'Long term']);
      expect(reopened.lists()['Long term'], ['INFY']);
      expect(reopened.active(), 'Long term');
    });
  });

  test(
    'Yahoo search keeps Indian listings, NSE first, without BSE duplicates',
    () async {
      final body = jsonEncode({
        'quotes': [
          {
            'symbol': 'HDFCBANK.BO',
            'longname': 'HDFC Bank',
            'exchDisp': 'BSE',
            'quoteType': 'EQUITY',
          },
          {
            'symbol': 'HDB',
            'longname': 'HDFC Bank ADR',
            'exchDisp': 'NYSE',
            'quoteType': 'EQUITY',
          },
          {
            'symbol': 'HDFCBANK.NS',
            'longname': 'HDFC Bank',
            'exchDisp': 'NSE',
            'quoteType': 'EQUITY',
            'sectorDisp': 'Financial',
          },
          {
            'symbol': 'HDFCAMC.BO',
            'longname': 'HDFC AMC',
            'exchDisp': 'BSE',
            'quoteType': 'EQUITY',
          },
        ],
      });
      final client = YahooClient(
        httpClient: MockClient((_) async => http.Response(body, 200)),
      );
      final hits = await client.search('hdfc');
      expect(hits.map((h) => h.symbol), ['HDFCBANK.NS', 'HDFCAMC.BO']);
      expect(hits.first.sector, 'Financial');
    },
  );

  testWidgets('CandleChart reports the candle under a tap', (tester) async {
    final data = [
      for (var i = 0; i < 20; i++)
        Candle(
          time: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
          open: 100.0 + i,
          high: 102.0 + i,
          low: 99.0 + i,
          close: 101.0 + i,
          volume: 1000,
        ),
    ];
    Candle? picked;
    await pumpThemed(
      tester,
      SizedBox(
        width: 400,
        child: CandleChart(candles: data, onSelect: (c) => picked = c),
      ),
    );
    // The plot spans 400 - 52 (price axis) px; the last candle is at the right edge.
    await tester.tapAt(
      tester.getTopLeft(find.byType(CandleChart)) + const Offset(345, 100),
    );
    await tester.pump();
    expect(picked?.close, 120);
    await tester.pump(
      const Duration(seconds: 2),
    ); // let the tooltip auto-hide timer finish
  });
}
