import 'package:flutter_dotenv/flutter_dotenv.dart';

import '/core/errors/app_exception.dart';

/// Single source of truth for Gemini settings used by IPO analysis and Lens.
abstract final class GeminiConfig {
  static const source = 'Gemini';

  /// Per Google's release notes, gemini-2.5-flash is deprecated and has been
  /// routed to this model since 1 Dec 2026. Override with GEMINI_MODEL in .env.
  static const defaultModel = 'gemini-3.5-flash-lite';

  static String get apiKey => dotenv.env['GEMINI_API'] ?? '';

  static String get model {
    final configured = dotenv.env['GEMINI_MODEL']?.trim();
    return (configured == null || configured.isEmpty)
        ? defaultModel
        : configured;
  }

  /// Throws [AppException] with [AppErrorKind.missingKey] if no key is set.
  static String requireApiKey() {
    final key = apiKey;
    if (key.isEmpty) {
      throw const AppException(AppErrorKind.missingKey, source: source);
    }
    return key;
  }

  /// Strips a Markdown code fence that models sometimes wrap around JSON.
  static String stripCodeFence(String text) {
    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
      cleaned = cleaned.replaceFirst(RegExp(r'\s*```$'), '');
    }
    return cleaned.trim();
  }
}
