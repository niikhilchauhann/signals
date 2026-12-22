import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '/core/errors/app_exception.dart';
import '../../features/cache_service/data/repository/cache_service.dart';

/// Client for IndianAPI (stock.indianapi.in) with a Hive-backed TTL cache.
class ApiService {
  static const source = 'IndianAPI';
  static const _timeout = Duration(seconds: 20);

  final String baseUrl;
  final http.Client _http;

  ApiService({
    this.baseUrl = 'https://stock.indianapi.in',
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  String get _apiKey => dotenv.env['INDIANAPI'] ?? '';

  Map<String, String> get _headers => {
    'X-Api-Key': _apiKey,
    'Accept': 'application/json',
  };

  /// GETs [path], caching the decoded JSON for [ttl].
  ///
  /// * Fresh cache (within [ttl]) is returned without a network call, unless
  ///   [forceRefresh] is set.
  /// * If the request fails, stale cache is returned when available.
  /// * Otherwise throws an [AppException] describing the failure.
  Future<dynamic> getRequest(
    String path, {
    Duration? ttl,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && ttl != null && CacheService.isFresh(path, ttl)) {
      final cached = CacheService.getAny(path);
      if (cached != null) return cached;
    }

    try {
      if (_apiKey.isEmpty) {
        throw const AppException(AppErrorKind.missingKey, source: source);
      }

      final response = await _http
          .get(Uri.parse('$baseUrl$path'), headers: _headers)
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw AppException.fromStatus(response.statusCode, source: source);
      }

      final decoded = jsonDecode(response.body);
      if (ttl != null) await CacheService.set(path, decoded);
      return decoded;
    } catch (e) {
      final error = AppException.from(e, source: source);
      final stale = CacheService.getAny(path);
      if (stale != null) {
        debugPrint('ApiService: serving stale cache for $path ($error)');
        return stale;
      }
      debugPrint('ApiService: $path failed: $error');
      throw error;
    }
  }
}
