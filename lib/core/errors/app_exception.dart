import 'dart:async';
import 'dart:io';

/// Why a request failed, in terms the UI can explain to the user.
enum AppErrorKind {
  missingKey,
  unauthorized,
  offline,
  rateLimited,
  notFound,
  server,
  badData,
  unknown,
}

/// A failure with a user-facing message. Repositories throw this instead of
/// returning empty lists, so screens can show "what went wrong" rather than
/// a misleading "no results".
class AppException implements Exception {
  final AppErrorKind kind;

  /// Which service failed, e.g. "IndianAPI", "Yahoo Finance", "Gemini".
  final String source;

  /// Developer detail for logs; never shown to users.
  final String? detail;

  const AppException(this.kind, {required this.source, this.detail});

  factory AppException.fromStatus(int status, {required String source}) {
    final kind = switch (status) {
      400 || 401 || 403 => AppErrorKind.unauthorized,
      404 => AppErrorKind.notFound,
      429 => AppErrorKind.rateLimited,
      >= 500 => AppErrorKind.server,
      _ => AppErrorKind.unknown,
    };
    return AppException(kind, source: source, detail: 'HTTP $status');
  }

  /// Wraps any error thrown during a request into an [AppException].
  factory AppException.from(Object error, {required String source}) {
    if (error is AppException) return error;
    if (error is SocketException || error is HttpException) {
      return AppException(
        AppErrorKind.offline,
        source: source,
        detail: '$error',
      );
    }
    if (error is TimeoutException) {
      return AppException(
        AppErrorKind.offline,
        source: source,
        detail: 'timeout',
      );
    }
    if (error is FormatException || error is TypeError) {
      return AppException(
        AppErrorKind.badData,
        source: source,
        detail: '$error',
      );
    }
    return AppException(AppErrorKind.unknown, source: source, detail: '$error');
  }

  String get title => switch (kind) {
    AppErrorKind.missingKey => 'API key not set',
    AppErrorKind.unauthorized => 'Access denied',
    AppErrorKind.offline => 'You are offline',
    AppErrorKind.rateLimited => 'Too many requests',
    AppErrorKind.notFound => 'Not found',
    AppErrorKind.server => 'Service unavailable',
    AppErrorKind.badData => 'Unexpected data',
    AppErrorKind.unknown => 'Something went wrong',
  };

  String get message => switch (kind) {
    AppErrorKind.missingKey =>
      'Add your $source key to the .env file to load this data.',
    AppErrorKind.unauthorized =>
      '$source rejected the request. Check that your API key is valid.',
    AppErrorKind.offline => 'Check your internet connection and try again.',
    AppErrorKind.rateLimited =>
      '$source is limiting requests. Please try again in a minute.',
    AppErrorKind.notFound => '$source has no data for this item.',
    AppErrorKind.server =>
      '$source is having problems. Please try again later.',
    AppErrorKind.badData => '$source sent data we could not read.',
    AppErrorKind.unknown => 'Could not load data from $source.',
  };

  @override
  String toString() =>
      'AppException(${kind.name}, $source${detail == null ? '' : ', $detail'})';
}

/// Returns a user-facing (title, message) pair for any error.
(String, String) describeError(Object error) {
  final e = error is AppException
      ? error
      : AppException.from(error, source: 'the server');
  return (e.title, e.message);
}
