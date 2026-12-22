import 'dart:convert';

import 'package:http/http.dart' as http;

import '/core/errors/app_exception.dart';

/// Candles plus the summary quote Yahoo returns alongside them.
class YahooChart {
  final String symbol;
  final String? name;
  final double? price;
  final double? previousClose;
  final double? dayHigh;
  final double? dayLow;
  final double? yearHigh;
  final double? yearLow;
  final int? volume;

  /// Candles, oldest first. A candle is kept only when open, high, low and
  /// close are all present, so the lists always line up by index.
  final List<double> opens;
  final List<double> highs;
  final List<double> lows;
  final List<double> closes;
  final List<int> volumes;

  /// Candle start times (UTC), aligned with [closes].
  final List<DateTime> times;

  const YahooChart({
    required this.symbol,
    this.name,
    this.price,
    this.previousClose,
    this.dayHigh,
    this.dayLow,
    this.yearHigh,
    this.yearLow,
    this.volume,
    this.opens = const [],
    this.highs = const [],
    this.lows = const [],
    this.closes = const [],
    this.volumes = const [],
    this.times = const [],
  });

  double? get change =>
      price != null && previousClose != null ? price! - previousClose! : null;

  double? get changePercent =>
      change != null && previousClose != null && previousClose != 0
      ? change! / previousClose! * 100
      : null;

  /// Parses a Yahoo `v8/finance/chart` response body.
  factory YahooChart.fromJson(Map<String, dynamic> json, String symbol) {
    final results = json['chart']?['result'];
    if (results is! List || results.isEmpty) {
      throw AppException(
        AppErrorKind.notFound,
        source: YahooClient.source,
        detail: 'no chart result for $symbol',
      );
    }
    final result = results.first as Map<String, dynamic>;
    final meta = (result['meta'] as Map?)?.cast<String, dynamic>() ?? const {};

    double? d(Object? v) => v is num ? v.toDouble() : null;

    final opens = <double>[];
    final highs = <double>[];
    final lows = <double>[];
    final closes = <double>[];
    final volumes = <int>[];
    final times = <DateTime>[];
    final stamps = (result['timestamp'] as List?) ?? const [];

    final quote = (result['indicators']?['quote'] as List?)?.firstOrNull;
    if (quote is Map) {
      final o = quote['open'] as List? ?? const [];
      final h = quote['high'] as List? ?? const [];
      final l = quote['low'] as List? ?? const [];
      final c = quote['close'] as List? ?? const [];
      final v = quote['volume'] as List? ?? const [];
      for (var i = 0; i < c.length; i++) {
        final oi = i < o.length ? d(o[i]) : null;
        final hi = i < h.length ? d(h[i]) : null;
        final li = i < l.length ? d(l[i]) : null;
        final ci = d(c[i]);
        if (oi == null || hi == null || li == null || ci == null) continue;
        opens.add(oi);
        highs.add(hi);
        lows.add(li);
        closes.add(ci);
        final vi = i < v.length ? v[i] : null;
        volumes.add(vi is num ? vi.toInt() : 0);
        final ts = i < stamps.length ? stamps[i] : null;
        times.add(
          ts is num
              ? DateTime.fromMillisecondsSinceEpoch(
                  ts.toInt() * 1000,
                  isUtc: true,
                )
              : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        );
      }
    }

    return YahooChart(
      symbol: (meta['symbol'] as String?) ?? symbol,
      name: (meta['longName'] ?? meta['shortName']) as String?,
      price: d(meta['regularMarketPrice']),
      previousClose: d(meta['previousClose'] ?? meta['chartPreviousClose']),
      dayHigh: d(meta['regularMarketDayHigh']),
      dayLow: d(meta['regularMarketDayLow']),
      yearHigh: d(meta['fiftyTwoWeekHigh']),
      yearLow: d(meta['fiftyTwoWeekLow']),
      volume: (meta['regularMarketVolume'] as num?)?.toInt(),
      opens: opens,
      highs: highs,
      lows: lows,
      closes: closes,
      volumes: volumes,
      times: times,
    );
  }
}

/// Minimal client for Yahoo Finance's public chart endpoint.
///
/// This endpoint is unofficial and may change or rate-limit without notice;
/// see docs/DEVELOPMENT_PLAN.md (S5) for the plan to replace it.
class YahooClient {
  static const source = 'Yahoo Finance';
  static const _timeout = Duration(seconds: 15);

  final http.Client _http;

  YahooClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  Future<YahooChart> chart(
    String symbol, {
    String range = '1d',
    String interval = '5m',
  }) async {
    final uri = Uri.https(
      'query1.finance.yahoo.com',
      '/v8/finance/chart/$symbol',
      {'range': range, 'interval': interval},
    );
    try {
      final response = await _http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw AppException.fromStatus(response.statusCode, source: source);
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return YahooChart.fromJson(body, symbol);
    } catch (e) {
      throw AppException.from(e, source: source);
    }
  }
}

/// One search result from Yahoo's symbol search.
class YahooSearchHit {
  final String symbol;
  final String name;
  final String exchange; // NSE, BSE, …
  final String type; // EQUITY, INDEX, ETF, MUTUALFUND
  final String? sector;
  final String? industry;

  const YahooSearchHit({
    required this.symbol,
    required this.name,
    required this.exchange,
    required this.type,
    this.sector,
    this.industry,
  });

  factory YahooSearchHit.fromJson(Map<String, dynamic> j) => YahooSearchHit(
    symbol: j['symbol'] as String,
    name: (j['longname'] ?? j['shortname'] ?? j['symbol']) as String,
    exchange: (j['exchDisp'] ?? j['exchange'] ?? '') as String,
    type: (j['quoteType'] ?? '') as String,
    sector: j['sectorDisp'] as String?,
    industry: j['industryDisp'] as String?,
  );
}

extension YahooSearch on YahooClient {
  /// Indian stocks, ETFs and indices matching [query] (NSE first).
  Future<List<YahooSearchHit>> search(String query) async {
    final uri = Uri.https('query1.finance.yahoo.com', '/v1/finance/search', {
      'q': query,
      'quotesCount': '15',
      'newsCount': '0',
    });
    try {
      final response = await _http
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw AppException.fromStatus(
          response.statusCode,
          source: YahooClient.source,
        );
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final hits = ((body['quotes'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .where((q) => q['symbol'] is String)
          .map(YahooSearchHit.fromJson)
          .where(
            (h) =>
                h.symbol.endsWith('.NS') ||
                h.symbol.endsWith('.BO') ||
                h.symbol.startsWith('^'),
          )
          .toList();
      // NSE before BSE, and drop the BSE duplicate of an NSE listing.
      final nse = {
        for (final h in hits)
          if (h.symbol.endsWith('.NS')) h.symbol.replaceAll('.NS', ''),
      };
      return [
        ...hits.where((h) => !h.symbol.endsWith('.BO')),
        ...hits.where(
          (h) =>
              h.symbol.endsWith('.BO') &&
              !nse.contains(h.symbol.replaceAll('.BO', '')),
        ),
      ];
    } catch (e) {
      throw AppException.from(e, source: YahooClient.source);
    }
  }
}
