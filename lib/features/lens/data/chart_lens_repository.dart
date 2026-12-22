import 'dart:convert';
import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';

import '/config/api/gemini_config.dart';
import '/core/errors/app_exception.dart';

/// Result of a chart analysis: structured JSON when the model complied, or the
/// raw text when it did not.
class ChartLensResult {
  final Map<String, dynamic>? parsed;
  final String? rawText;

  const ChartLensResult({this.parsed, this.rawText});
}

class ChartLensRepository {
  static const prompt =
      'Analyze this trading chart. Return ONLY valid JSON with no markdown formatting:\n'
      '{"trend":"Bullish/Bearish/Sideways",'
      '"signal":"Buy/Sell/Wait",'
      '"confidence":75,'
      '"summary":"One concise line about the setup",'
      '"risks":["risk1","risk2"],'
      '"action":"Specific actionable recommendation"}';

  /// Sends the chart image to Gemini and parses its answer.
  Future<ChartLensResult> analyze(
    Uint8List imageBytes, {
    required String fileName,
  }) async {
    try {
      final model = GenerativeModel(
        model: GeminiConfig.model,
        apiKey: GeminiConfig.requireApiKey(),
        generationConfig: GenerationConfig(temperature: 0.2),
      );
      final response = await model.generateContent([
        Content.multi([
          TextPart(prompt),
          DataPart(mimeTypeFor(fileName), imageBytes),
        ]),
      ]);
      return parseResponse(response.text ?? '');
    } catch (e) {
      throw AppException.from(e, source: GeminiConfig.source);
    }
  }

  /// Parses the model's text into JSON, falling back to raw text.
  static ChartLensResult parseResponse(String text) {
    final cleaned = GeminiConfig.stripCodeFence(text);
    if (cleaned.isEmpty) {
      throw const AppException(
        AppErrorKind.badData,
        source: GeminiConfig.source,
        detail: 'empty response',
      );
    }
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) {
        return ChartLensResult(parsed: decoded);
      }
    } on FormatException {
      // Not JSON: fall through and show the text as-is.
    }
    return ChartLensResult(rawText: cleaned.replaceAll('**', ''));
  }

  /// MIME type from the picked file's extension. Image pickers return JPEG
  /// for most photos, so that is the default.
  static String mimeTypeFor(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'image/jpeg',
    };
  }
}
