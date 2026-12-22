import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '/core/errors/app_exception.dart';

class NewsRepository {
  static const source = 'NewsAPI';
  static const _timeout = Duration(seconds: 15);

  NewsRepository({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;

  String get _apiKey => dotenv.env['NEWAPI_API'] ?? '';

  /// Up to five recent headlines and descriptions about [ipoName]'s GMP,
  /// joined into one text block for the AI to read.
  Future<String> fetchIpoNewsText(String ipoName) async {
    if (_apiKey.isEmpty) {
      throw const AppException(AppErrorKind.missingKey, source: source);
    }

    // Uri.https percent-encodes the query, so names with '&' or spaces are
    // safe. The key goes in a header so it never appears in URLs or logs.
    final uri = Uri.https('newsapi.org', '/v2/everything', {
      'q': '$ipoName IPO GMP grey market',
      'language': 'en',
      'sortBy': 'publishedAt',
      'pageSize': '5',
    });

    try {
      final response = await _http
          .get(
            uri,
            headers: {'X-Api-Key': _apiKey, 'Accept': 'application/json'},
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw AppException.fromStatus(response.statusCode, source: source);
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final articles = (json['articles'] as List?) ?? const [];
      return articles
          .map((a) => '${a['title'] ?? ''}. ${a['description'] ?? ''}')
          .join('\n');
    } catch (e) {
      throw AppException.from(e, source: source);
    }
  }
}
