import '/features/market/domain/market_models.dart';

/// What the user is asking for.
enum Intent {
  /// "Why is Infosys down today?"
  whyMove,

  /// "Should I buy TCS?" (answered with education, never a recommendation)
  advice,

  /// "What is RSI?" / "Explain a hammer candle"
  explain,

  /// "How is the market today?"
  market,

  /// "How is my portfolio doing?"
  portfolio,

  /// Anything else about one stock: "Tell me about Reliance"
  stock,

  help,
}

final _advice = RegExp(
  r'\b(should i|shall i|buy or sell|good (time|buy|stock|investment)|'
  r'worth buying|invest in|target price|recommend|will .* (go up|rise|fall))',
);
final _why = RegExp(
  r'\b(why|what happened|reason)\b.*\b(up|down|fall|falling|fell|rise|rising|'
  r'rose|drop|dropping|dropped|jump|jumped|crash|crashed|surge|surged|moving|'
  r'gain|gaining|lose|losing|red|green)',
);
final _explain = RegExp(
  r'^\s*(what (is|are|does)|what.s|explain|meaning of|define|how (does|do) '
  r'|tell me about (the )?(rsi|macd|ema|sma|vwap|candle|pattern|stop|sip))',
);
final _market = RegExp(r'\b(market|nifty|sensex|bank nifty|indices|index)\b');
final _portfolio = RegExp(r'\b(my (portfolio|positions|holdings|trades|p&l))');

/// Classifies [question]. [hasStock] says whether a stock was recognised.
Intent classify(String question, {required bool hasStock}) {
  final q = question.toLowerCase();
  if (_portfolio.hasMatch(q)) return Intent.portfolio;
  if (_advice.hasMatch(q)) return Intent.advice;
  if (hasStock && _why.hasMatch(q)) return Intent.whyMove;
  if (_explain.hasMatch(q) && !hasStock) return Intent.explain;
  if (hasStock) return Intent.stock;
  if (_market.hasMatch(q)) return Intent.market;
  if (q.trim().split(RegExp(r'\s+')).length <= 4) return Intent.explain;
  return Intent.help;
}

/// The topic of an "explain" question: "What is a hammer candle?" → "hammer
/// candle".
String explainTopic(String question) => question
    .toLowerCase()
    .replaceAll(RegExp(r'[?!.]'), '')
    .replaceAll(
      RegExp(
        r'^\s*(what (is|are|does)|what.s|explain|meaning of|define|'
        r'how (does|do)|tell me about)\s+',
      ),
      '',
    )
    .replaceAll(RegExp(r'^(an?|the)\s+'), '')
    .replaceAll(RegExp(r'\s+(mean|work|works)$'), '')
    .trim();

const _stopWords = {
  'is',
  'the',
  'a',
  'an',
  'why',
  'what',
  'how',
  'today',
  'stock',
  'share',
  'price',
  'down',
  'up',
  'should',
  'i',
  'buy',
  'sell',
  'of',
  'in',
  'about',
  'me',
  'tell',
  'doing',
  'and',
  'or',
  'it',
  'to',
  'for',
  'my',
  'india',
  'limited',
  'ltd',
  'bank',
  'motors',
};

/// Finds the stock a question is about, by ticker or company name, among
/// [universe]. Returns null if nothing matches clearly.
SymbolInfo? findStock(String question, List<SymbolInfo> universe) {
  final q = question.toLowerCase();
  final words = q
      .replaceAll(RegExp(r'[^a-z0-9& ]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toSet();
  // Exact ticker wins ("tcs", "infy", "m&m").
  for (final s in universe) {
    if (words.contains(s.ticker.toLowerCase())) return s;
  }
  // Then the longest company name whose meaningful words all appear.
  SymbolInfo? best;
  var bestLen = 0;
  for (final s in universe) {
    final nameWords = s.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9& ]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 1 && !_stopWords.contains(w))
        .toList();
    if (nameWords.isEmpty) continue;
    final key = nameWords.first;
    if (key.length < 3 || !words.contains(key)) continue;
    final matched = nameWords.where(words.contains).length;
    final score = matched * 10 + key.length;
    if (score > bestLen) {
      bestLen = score;
      best = s;
    }
  }
  return best;
}

/// Facts about one stock, gathered before answering.
class StockFacts {
  final SymbolInfo info;
  final Quote? quote;

  /// Plain-language technical insights, strongest first.
  final List<String> insights;

  /// "bullish", "bearish" or "neutral" from the technical read.
  final String? bias;
  final List<String> headlines;

  const StockFacts({
    required this.info,
    this.quote,
    this.insights = const [],
    this.bias,
    this.headlines = const [],
  });
}

/// A link shown under an answer.
class Source {
  final String label;
  final SourceKind kind;

  /// Yahoo symbol, article id or URL depending on [kind].
  final String target;

  const Source(this.label, this.kind, this.target);
}

enum SourceKind { stock, article, news }

class Answer {
  final String text;
  final List<Source> sources;
  final bool byAi;

  const Answer(this.text, {this.sources = const [], this.byAi = false});
}

const disclaimer =
    'Signals explains markets for learning. It is not investment advice.';

String _pct(double? v) => v == null
    ? 'unchanged'
    : '${v >= 0 ? 'up' : 'down'} ${v.abs().toStringAsFixed(2)}%';

/// Answers about a stock from gathered facts, without any AI service.
String stockAnswer(Intent intent, StockFacts f) {
  final b = StringBuffer();
  final q = f.quote;
  final name = f.info.name;
  if (q?.price != null) {
    b.writeln(
      '$name (${f.info.ticker}) is at ₹${q!.price!.toStringAsFixed(2)}, '
      '${_pct(q.changePercent)} today.',
    );
  } else {
    b.writeln('I could not load a live price for $name right now.');
  }
  switch (intent) {
    case Intent.advice:
      b.writeln(
        '\nI can\'t tell you whether to buy or sell: that depends on your '
        'goals and risk, and a SEBI-registered adviser is the right person '
        'for personal advice. Here is what the chart and news show, so you '
        'can decide for yourself:',
      );
    case Intent.whyMove:
      b.writeln(
        '\nPrices move when buyers or sellers become more eager, usually '
        'because of news, results, sector moves or the overall market. '
        'Here is what might explain it:',
      );
    default:
      break;
  }
  if (f.headlines.isNotEmpty) {
    b.writeln('\nRecent headlines:');
    for (final h in f.headlines.take(3)) {
      b.writeln('• $h');
    }
  } else if (intent == Intent.whyMove) {
    b.writeln(
      '\nI found no company-specific headlines this week, so the move may '
      'follow the wider market or its sector.',
    );
  }
  if (f.insights.isNotEmpty) {
    b.writeln('\nThe daily chart reads ${f.bias ?? 'mixed'}:');
    for (final i in f.insights.take(3)) {
      b.writeln('• $i');
    }
  }
  if (intent == Intent.advice) {
    b.writeln(
      '\nIf you want to practise an idea, try it as a paper trade first and '
      'decide your stop loss before you enter.',
    );
  }
  return b.toString().trim();
}

const helpText =
    'I can help with questions like:\n'
    '• "Why is Infosys down today?"\n'
    '• "Tell me about Reliance"\n'
    '• "What is RSI?" or "Explain a hammer candle"\n'
    '• "How is the market today?"\n'
    '• "How is my portfolio doing?"\n\n'
    'I use live prices, the technical read, recent headlines and the Learn '
    'guides. I don\'t give buy or sell recommendations.';

/// The instructions given to Gemini when a key is configured.
String aiPrompt(String question, String facts) =>
    '''
You are Signals, a friendly assistant in an Indian stock market learning app.
Answer the user's question in under 160 words, in plain English a beginner
understands. Use ONLY the facts below; if they don't answer the question, say
what you don't know. Never recommend buying or selling a specific security,
never give price targets, and never claim certainty about future prices. For
"should I buy" questions, explain what to consider instead. Mention which
headline or data point you relied on.

FACTS:
$facts

QUESTION: $question
''';
