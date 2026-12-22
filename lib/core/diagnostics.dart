import 'package:flutter/foundation.dart';

import 'settings/app_settings.dart';

/// A small, free, on-device crash log. Uncaught Flutter and Dart errors are
/// kept (newest first, at most [maxEntries]) so they can be viewed and copied
/// from Settings. A hosted service such as Firebase Crashlytics can replace
/// this once the app has a backend.
class CrashLog {
  static const key = 'crashLog';
  static const maxEntries = 30;

  final AppSettings _settings;

  CrashLog(this._settings);

  List<Map> get entries => [
    for (final e in (_settings.json(key) as List?) ?? const [])
      if (e is Map) e,
  ];

  Future<void> record(Object error, StackTrace? stack, {String? context}) {
    final entry = {
      'time': DateTime.now().toIso8601String(),
      'error': error.toString(),
      'context': context,
      'stack': stack?.toString().split('\n').take(12).join('\n'),
    };
    return _settings.setJson(
      key,
      [entry, ...entries].take(maxEntries).toList(),
    );
  }

  Future<void> clear() => _settings.setJson(key, const []);

  /// Routes uncaught errors into the log while keeping Flutter's default
  /// console output.
  void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      record(
        details.exception,
        details.stack,
        context: details.context?.toDescription(),
      );
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught: $error');
      record(error, stack, context: 'Uncaught async error');
      return true;
    };
  }
}
