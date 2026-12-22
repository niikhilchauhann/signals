import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '/config/api/gemini_config.dart';
import '/core/utils/format.dart';
import '/features/discover/discover_repository.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/domain/technical_analysis.dart';
import '/features/market/domain/universe.dart';
import '/features/market/market_providers.dart';
import '/features/news/news_providers.dart';
import '/features/portfolio/portfolio_providers.dart';
import 'domain/copilot.dart';

/// Answers questions from the app's own data. Uses Gemini to phrase the
/// answer when a key is configured; otherwise answers on the device.
class CopilotService {
  final Ref ref;

  CopilotService(this.ref);

  Future<Answer> ask(String question) async {
    final stock =
        findStock(question, [...largeCapUniverse, ...indianIndices]) ??
        await _searchStock(question);
    final intent = classify(question, hasStock: stock != null);

    final (local, facts) = switch (intent) {
      Intent.whyMove ||
      Intent.advice ||
      Intent.stock when stock != null => await _aboutStock(intent, stock),
      Intent.explain => _explain(question),
      Intent.market => await _market(),
      Intent.portfolio => _portfolio(),
      _ => (const Answer(helpText), ''),
    };

    // Phrase with Gemini when available and there are facts to ground it.
    if (facts.isNotEmpty && GeminiConfig.apiKey.isNotEmpty) {
      try {
        final model = GenerativeModel(
          model: GeminiConfig.model,
          apiKey: GeminiConfig.apiKey,
          generationConfig: GenerationConfig(temperature: 0.3),
        );
        final res = await model.generateContent([
          Content.text(aiPrompt(question, facts)),
        ]);
        final text = res.text?.trim();
        if (text != null && text.isNotEmpty) {
          return Answer(text, sources: local.sources, byAi: true);
        }
      } catch (e) {
        debugPrint('Copilot AI failed, answering locally: $e');
      }
    }
    return local;
  }

  /// Looks a company up by name when it isn't one of the 50 large caps.
  Future<SymbolInfo?> _searchStock(String question) async {
    final q = question.toLowerCase();
    if (!RegExp(
      r'\b(why|tell me about|should i|buy|sell|about)\b',
    ).hasMatch(q)) {
      return null;
    }
    final phrase = q
        .replaceAll(RegExp(r'[^a-z0-9& ]'), ' ')
        .split(RegExp(r'\s+'))
        .where(
          (w) =>
              w.length > 2 &&
              !const {
                'why',
                'is',
                'the',
                'today',
                'stock',
                'share',
                'price',
                'down',
                'up',
                'should',
                'buy',
                'sell',
                'about',
                'tell',
                'falling',
                'rising',
                'what',
                'happened',
                'with',
                'doing',
                'how',
                'now',
                'going',
                'this',
                'week',
              }.contains(w),
        )
        .join(' ');
    if (phrase.length < 3) return null;
    try {
      final hits = await ref.read(marketDataSourceProvider).search(phrase);
      return hits.where((h) => h.type == 'EQUITY').firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Future<(Answer, String)> _aboutStock(Intent intent, SymbolInfo s) async {
    final source = ref.read(marketDataSourceProvider);
    Quote? quote;
    TechnicalSummary? read;
    List<String> headlines = const [];
    List<String> links = const [];
    // Each part is optional: a failure just leaves it out of the answer.
    Future<void> loadQuote() async {
      try {
        quote = await source.quote(s.symbol);
      } catch (_) {}
    }

    Future<void> loadRead() async {
      try {
        final (_, candles) = await source.history(
          s.symbol,
          range: '1y',
          interval: '1d',
        );
        read = TechnicalSummary.of(TechSeries.of(s, candles));
      } catch (_) {}
    }

    Future<void> loadNews() async {
      if (s.isIndex) return;
      try {
        final n = await ref.read(newsSourceProvider).forCompany(s.name);
        headlines = [for (final x in n.take(4)) x.title];
        links = [for (final x in n.take(4)) x.link];
      } catch (_) {}
    }

    await Future.wait([loadQuote(), loadRead(), loadNews()]);
    final insights = [
      for (final i in read?.insights ?? const <Insight>[])
        if (i.weight > 0) i.text,
    ];
    final facts = StockFacts(
      info: s,
      quote: quote,
      insights: insights,
      bias: read?.bias.name,
      headlines: headlines,
    );
    final text = '${stockAnswer(intent, facts)}\n\n$disclaimer';
    final factText = [
      'Stock: ${s.name} (${s.ticker})',
      if (quote?.price != null)
        'Price: ₹${quote!.price!.toStringAsFixed(2)}, today '
            '${Fmt.percent(quote!.changePercent)}',
      if (read != null) 'Technical read: ${read!.bias.name}',
      for (final i in insights.take(4)) 'Chart: $i',
      for (final h in headlines) 'Headline: $h',
    ].join('\n');
    return (
      Answer(
        text,
        sources: [
          Source('${s.ticker} chart', SourceKind.stock, s.symbol),
          for (var i = 0; i < links.length && i < 2; i++)
            Source(
              headlines[i].length > 40
                  ? '${headlines[i].substring(0, 40)}…'
                  : headlines[i],
              SourceKind.news,
              links[i],
            ),
        ],
      ),
      factText,
    );
  }

  (Answer, String) _explain(String question) {
    final topic = explainTopic(question);
    if (topic.isEmpty) return (const Answer(helpText), '');
    // Patterns first ("hammer", "doji", "double top").
    final patterns = [
      ...ref.read(chartPatternsProvider),
      ...ref.read(candlestickPatternsProvider),
    ];
    for (final p in patterns) {
      final title = p.title.toLowerCase();
      if (topic.contains(title) || title.contains(topic)) {
        final text =
            '${p.title} is a ${p.direction.name} pattern. '
            '${p.detailedDescription ?? p.description}\n\n'
            '${(p.tradingTips ?? const []).isEmpty ? '' : 'Tip: ${p.tradingTips!.first}'}';
        return (
          Answer(text.trim()),
          'Pattern: ${p.title}\n${p.detailedDescription ?? p.description}',
        );
      }
    }
    final repo = ref.read(articleRepositoryProvider);
    final hits = repo.searchArticles(topic);
    if (hits.isEmpty) {
      return (
        Answer(
          'I couldn\'t find "$topic" in the Learn guides yet. Try a shorter '
          'term, such as "RSI", "stop loss" or "breakout".',
        ),
        '',
      );
    }
    // Prefer a guide whose title or heading names the topic.
    final best = hits.firstWhere(
      (a) =>
          a.title.toLowerCase().contains(topic) ||
          a.sections.any((s) => s.heading.toLowerCase().contains(topic)),
      orElse: () => hits.first,
    );
    final section = best.sections.firstWhere(
      (s) =>
          s.heading.toLowerCase().contains(topic) ||
          s.body.toLowerCase().contains(topic),
      orElse: () => best.sections.first,
    );
    return (
      Answer(
        '${section.body}\n\nRead the full guide "${best.title}" in Learn.',
        sources: [Source(best.title, SourceKind.article, best.id)],
      ),
      'Guide "${best.title}": ${section.body}',
    );
  }

  Future<(Answer, String)> _market() async {
    final strip = await ref
        .read(indexStripProvider.future)
        .catchError((_) => <(Quote, List<double>)>[]);
    if (strip.isEmpty) {
      return (
        const Answer('I couldn\'t load index prices right now. Try again.'),
        '',
      );
    }
    final lines = [
      for (final (q, _) in strip)
        '${q.name} is at ${Fmt.decimal(q.price)}, '
            '${_word(q.changePercent)} ${Fmt.percent(q.changePercent)}.',
    ];
    final text =
        '${lines.join('\n')}\n\nOpen the Daily brief on Home for sectors, '
        'movers and global cues.';
    return (
      Answer(
        text,
        sources: [
          for (final (q, _) in strip.take(2))
            Source(q.name, SourceKind.stock, q.symbol),
        ],
      ),
      lines.join('\n'),
    );
  }

  static String _word(double? v) =>
      v == null ? 'with no change data' : (v >= 0 ? 'up' : 'down');

  (Answer, String) _portfolio() {
    final a = ref.read(paperAccountProvider);
    if (a.positions.isEmpty && a.trades.isEmpty) {
      return (
        const Answer(
          'You have no paper trades yet. Open any stock and tap Buy to start '
          'practising with ₹10 lakh of virtual money.',
        ),
        '',
      );
    }
    final text =
        'You hold ${a.positions.length} paper position'
        '${a.positions.length == 1 ? '' : 's'} with '
        '${Fmt.price(a.cash)} cash available. Booked profit and loss so far: '
        '${Fmt.price(a.realizedPnl)} across ${a.trades.length} closed '
        'trade${a.trades.length == 1 ? '' : 's'}. The Portfolio tab shows live '
        'values and your journal stats.';
    return (Answer(text), '');
  }
}

final copilotProvider = Provider<CopilotService>((ref) => CopilotService(ref));
