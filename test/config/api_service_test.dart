import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:signals/config/api/api_service.dart';
import 'package:signals/core/errors/app_exception.dart';
import 'package:signals/features/cache_service/data/repository/cache_service.dart';

Matcher throwsKind(AppErrorKind kind) =>
    throwsA(isA<AppException>().having((e) => e.kind, 'kind', kind));

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('signals_test_');
    Hive.init(tempDir.path);
    await CacheService.init();
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() async {
    await CacheService.clearAll();
    dotenv.loadFromString(envString: 'INDIANAPI=test-key');
  });

  test('missing key fails fast without a network call', () async {
    dotenv.loadFromString(envString: 'INDIANAPI=');
    var called = false;
    final api = ApiService(
      httpClient: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );
    await expectLater(
      api.getRequest('/ipo'),
      throwsKind(AppErrorKind.missingKey),
    );
    expect(called, isFalse);
  });

  test('sends the key in a header and caches the result', () async {
    var calls = 0;
    final api = ApiService(
      httpClient: MockClient((req) async {
        calls++;
        expect(req.headers['X-Api-Key'], 'test-key');
        expect(req.url.query, isEmpty);
        return http.Response('{"ok":true}', 200);
      }),
    );

    final first = await api.getRequest('/ipo', ttl: const Duration(hours: 1));
    final second = await api.getRequest('/ipo', ttl: const Duration(hours: 1));
    expect(first, {'ok': true});
    expect(second, {'ok': true});
    expect(calls, 1, reason: 'second call should be served from cache');
  });

  test('maps HTTP 400 to unauthorized when nothing is cached', () async {
    final api = ApiService(
      httpClient: MockClient((_) async => http.Response('bad key', 400)),
    );
    await expectLater(
      api.getRequest('/trending'),
      throwsKind(AppErrorKind.unauthorized),
    );
  });

  test('falls back to stale cache when the request fails', () async {
    await CacheService.set('/news', ['cached']);
    final api = ApiService(
      httpClient: MockClient((_) async => http.Response('down', 503)),
    );
    expect(await api.getRequest('/news', forceRefresh: true), ['cached']);
  });
}
