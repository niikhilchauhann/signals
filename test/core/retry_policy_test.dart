import 'package:flutter_test/flutter_test.dart';
import 'package:signals/core/errors/app_exception.dart';
import 'package:signals/core/errors/retry_policy.dart';

AppException err(AppErrorKind kind) => AppException(kind, source: 'X');

void main() {
  test('permanent failures are never retried', () {
    for (final kind in [
      AppErrorKind.missingKey,
      AppErrorKind.unauthorized,
      AppErrorKind.notFound,
      AppErrorKind.badData,
    ]) {
      expect(appRetryPolicy(0, err(kind)), isNull, reason: kind.name);
    }
  });

  test('transient failures back off 1s, 2s, 4s then stop', () {
    final e = err(AppErrorKind.offline);
    expect(appRetryPolicy(0, e), const Duration(seconds: 1));
    expect(appRetryPolicy(1, e), const Duration(seconds: 2));
    expect(appRetryPolicy(2, e), const Duration(seconds: 4));
    expect(appRetryPolicy(3, e), isNull);
  });

  test('programming errors are not retried', () {
    expect(appRetryPolicy(0, StateError('bug')), isNull);
  });
}
