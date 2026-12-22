import 'dart:math' as math;

import 'app_exception.dart';

/// Retry policy for all Riverpod providers (passed to `ProviderScope`).
///
/// Riverpod 3 retries every failed provider up to 10 times by default. That
/// wastes API quota on failures that can't recover, so:
/// * missing/invalid key, not found and bad data: never retried;
/// * offline, rate-limited and server errors: up to [maxRetries] times with
///   exponential backoff (1s, 2s, 4s);
/// * programming errors ([Error]): never retried.
Duration? appRetryPolicy(int retryCount, Object error) {
  const maxRetries = 3;
  if (retryCount >= maxRetries || error is Error) return null;

  if (error is AppException) {
    switch (error.kind) {
      case AppErrorKind.missingKey:
      case AppErrorKind.unauthorized:
      case AppErrorKind.notFound:
      case AppErrorKind.badData:
        return null;
      case AppErrorKind.offline:
      case AppErrorKind.rateLimited:
      case AppErrorKind.server:
      case AppErrorKind.unknown:
        break;
    }
  }

  return Duration(seconds: math.pow(2, retryCount).toInt());
}
