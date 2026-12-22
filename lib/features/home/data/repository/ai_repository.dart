import 'dart:convert';

import 'package:google_generative_ai/google_generative_ai.dart';

import '/config/api/gemini_config.dart';
import '/core/errors/app_exception.dart';
import '../../../algorithm_engine/data/models/ipo_model.dart';

class GeminiRepository {
  GenerativeModel _model() => GenerativeModel(
    model: GeminiConfig.model,
    apiKey: GeminiConfig.requireApiKey(),
    generationConfig: GenerationConfig(
      temperature: 0.2,
      responseMimeType: 'application/json',
    ),
  );

  /// Extracts GMP, sentiment and confidence for [ipoName] from [newsText].
  ///
  /// GMP is only ever taken from the news text. When the news does not state
  /// one, the result's GMP is unavailable ('—'), never an estimate.
  Future<IpoAIAnalysis> analyzeIpoGmp({
    required String ipoName,
    required String newsText,
  }) async {
    if (newsText.trim().isEmpty) return IpoAIAnalysis.unavailable();

    try {
      final response = await _model().generateContent([
        Content.text(buildIpoPrompt(ipoName, newsText)),
      ]);
      final cleaned = GeminiConfig.stripCodeFence(response.text ?? '');
      if (cleaned.isEmpty) {
        throw const AppException(
          AppErrorKind.badData,
          source: GeminiConfig.source,
          detail: 'empty response',
        );
      }
      return IpoAIAnalysis.fromJson(
        jsonDecode(cleaned) as Map<String, dynamic>,
      );
    } catch (e) {
      throw AppException.from(e, source: GeminiConfig.source);
    }
  }

  static String buildIpoPrompt(String ipoName, String newsText) =>
      '''
You are a financial data extractor. Read ONLY the news text below.

Respond with valid minified JSON and nothing else: no markdown, no explanations.

Rules:
- "gmp": the Grey Market Premium exactly as stated in the news (e.g. "+₹11.5").
  If several values appear, use the most recent one.
  If the news does not explicitly state a GMP, set "gmp" to null.
  Never estimate, predict or invent a GMP.
- "sentiment": overall tone of the news about this IPO.
- "confidence": how clearly the news supports your answer.

JSON schema:
{"gmp":"string or null","sentiment":"Positive|Neutral|Negative","confidence":"High|Medium|Low"}

IPO: $ipoName

News:
$newsText
''';
}
