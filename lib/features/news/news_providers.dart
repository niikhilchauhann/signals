import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '/core/errors/app_exception.dart';
import 'domain/news.dart';

/// Free Indian market headlines from Google News RSS (no key needed).
/// For a commercial launch, switch to a licensed news feed.
class NewsSource {
  final http.Client _client;

  NewsSource([http.Client? client]) : _client = client ?? http.Client();

  static const _source = 'Google News';

  Future<List<NewsItem>> search(String query, {int limit = 20}) async {
    final uri = Uri.https('news.google.com', '/rss/search', {
      'q': '$query when:7d',
      'hl': 'en-IN',
      'gl': 'IN',
      'ceid': 'IN:en',
    });
    try {
      final res = await _client
          .get(uri, headers: {'User-Agent': 'Mozilla/5.0 (Signals app)'})
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        throw AppException.fromStatus(res.statusCode, source: _source);
      }
      return parseRss(res.body).take(limit).toList();
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const AppException(AppErrorKind.offline, source: _source);
    } on SocketException {
      throw const AppException(AppErrorKind.offline, source: _source);
    }
  }

  /// Headlines about the Indian market as a whole.
  Future<List<NewsItem>> market() =>
      search('Sensex OR Nifty OR "stock market" India', limit: 30);

  /// Headlines about one company, by its name.
  Future<List<NewsItem>> forCompany(String name) {
    final short = name
        .replaceAll(
          RegExp(
            r'\b(Limited|Ltd\.?|Corporation|Company)\b',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    return search('"$short" share OR stock', limit: 15);
  }
}

final newsSourceProvider = Provider<NewsSource>((ref) => NewsSource());

/// Market headlines, kept for 10 minutes.
final marketNewsProvider = FutureProvider<List<NewsItem>>((ref) async {
  final link = ref.keepAlive();
  Timer(const Duration(minutes: 10), link.close);
  return ref.read(newsSourceProvider).market();
});

/// Headlines for one company name.
final companyNewsProvider = FutureProvider.autoDispose
    .family<List<NewsItem>, String>((ref, name) async {
      final link = ref.keepAlive();
      Timer(const Duration(minutes: 10), link.close);
      return ref.read(newsSourceProvider).forCompany(name);
    });
