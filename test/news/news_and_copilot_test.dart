import 'package:flutter_test/flutter_test.dart';
import 'package:signals/features/copilot/domain/copilot.dart';
import 'package:signals/features/market/domain/market_models.dart';
import 'package:signals/features/market/domain/universe.dart';
import 'package:signals/features/news/domain/brief.dart';
import 'package:signals/features/news/domain/news.dart';

const _rss = '''
<?xml version="1.0"?><rss><channel>
<item><title>Sensex tumbles 1,000 points: why markets fell &amp; what next - India Today</title>
<link>https://news.example/a</link><pubDate>Fri, 18 Dec 2026 08:00:00 GMT</pubDate>
<source url="https://indiatoday.in">India Today</source></item>
<item><title>Infosys shares surge after big order win - Mint</title>
<link>https://news.example/b</link><pubDate>Sat, 19 Dec 2026 10:30:00 GMT</pubDate></item>
<item><title>Infosys shares surge after big order win - Other Site</title>
<link>https://news.example/c</link><pubDate>Sat, 19 Dec 2026 09:00:00 GMT</pubDate></item>
<item><title>No link here</title></item>
</channel></rss>
''';

void main() {
  group('RSS parsing', () {
    final items = parseRss(_rss);

    test('reads items, splits source, unescapes and de-duplicates', () {
      expect(items, hasLength(2));
      expect(items.first.title, 'Infosys shares surge after big order win');
      expect(items.first.source, 'Mint');
      expect(items.last.title, contains('fell & what next'));
      expect(items.last.source, 'India Today');
      expect(items.first.published, DateTime.utc(2026, 12, 19, 10, 30));
    });

    test('tone from headline words', () {
      expect(items.first.tone, NewsTone.positive);
      expect(items.last.tone, NewsTone.negative);
      expect(toneOf('RBI policy meeting today'), NewsTone.neutral);
      // "gain" must not match inside "against".
      expect(toneOf('Rupee steady against dollar'), NewsTone.neutral);
    });

    test('mentions a followed company by its main name', () {
      expect(items.first.mentions('Infosys Limited'), isTrue);
      expect(items.first.mentions('Tata Consultancy Services'), isFalse);
    });

    test('garbage input gives no items', () {
      expect(parseRss('not xml'), isEmpty);
    });
  });

  group('Daily brief', () {
    BriefInput input({required DateTime at, List<Move>? mine}) => BriefInput(
      indices: const [
        (name: 'Nifty 50', change: -1.3),
        (name: 'Bank Nifty', change: -0.8),
        (name: 'India VIX', change: 6.0),
      ],
      global: const [
        (name: 'S&P 500', change: 0.5),
        (name: 'Nikkei', change: 0.4),
      ],
      sectors: const [
        (name: 'IT', change: -3.0),
        (name: 'Pharma', change: 1.2),
        (name: 'Bank', change: -0.5),
      ],
      stocks: [
        for (var i = 0; i < 10; i++)
          (name: 'S$i', change: i < 2 ? 1.0 + i : -1.0 - i),
      ],
      headlines: const ['Headline one', 'Headline two'],
      mine: mine ?? const [],
      nowIst: at,
    );

    test('title follows the session', () {
      expect(briefTitle(DateTime(2026, 3, 2, 8)), 'Pre-market brief');
      expect(briefTitle(DateTime(2026, 3, 2, 11)), 'Midday pulse');
      expect(briefTitle(DateTime(2026, 3, 2, 16)), 'Market wrap');
      expect(briefTitle(DateTime(2026, 3, 7, 11)), 'Weekend recap');
    });

    test('mood card describes the lead index, breadth and VIX', () {
      final cards = buildBrief(input(at: DateTime(2026, 3, 2, 16)));
      final mood = cards.first;
      expect(mood.title, 'Market wrap');
      expect(mood.headline, 'Nifty 50 closed sharply lower');
      expect(mood.body, contains('2 rose and 8 fell'));
      expect(mood.body, contains('Sellers were clearly in charge'));
      expect(mood.body, contains('India VIX, the fear gauge, jumped +6.00%'));
      expect(mood.items.map((m) => m.name), isNot(contains('India VIX')));
      expect(mood.mood, BriefMood.down);
    });

    test('uses present tense during the session', () {
      final cards = buildBrief(input(at: DateTime(2026, 3, 2, 11)));
      expect(cards.first.headline, startsWith('Nifty 50 is'));
    });

    test('sector, movers, headlines and tip cards', () {
      final cards = buildBrief(input(at: DateTime(2026, 3, 2, 8)));
      final titles = cards.map((c) => c.title).toList();
      expect(titles, [
        'Pre-market brief',
        'Global cues',
        'Sectors',
        'Big movers',
        'Headlines',
        'Tip of the day',
      ]);
      expect(cards[2].headline, 'Pharma led, IT lagged');
      expect(cards[3].headline, 'S1 led, S9 lagged');
      expect(cards[4].headline, 'Headline one');
    });

    test('adds a "Your stocks" card when the user follows stocks', () {
      final cards = buildBrief(
        input(
          at: DateTime(2026, 3, 2, 8),
          mine: const [
            (name: 'TCS', change: -2.0),
            (name: 'INFY', change: 1.0),
          ],
        ),
      );
      final mine = cards.firstWhere((c) => c.title == 'Your stocks');
      expect(mine.headline, '1 of 2 of your stocks are up');
      expect(mine.body, contains('TCS'));
    });
  });

  group('Copilot', () {
    test('finds stocks by ticker or company name', () {
      SymbolInfo? f(String q) => findStock(q, largeCapUniverse);
      expect(f('Why is INFY down?')?.symbol, 'INFY.NS');
      expect(f('why is infosys falling today')?.symbol, 'INFY.NS');
      expect(f('Tell me about Reliance')?.symbol, 'RELIANCE.NS');
      expect(f('how is tata steel doing')?.ticker, 'TATASTEEL');
      expect(f('What is RSI?'), isNull);
      expect(f('How is the market today?'), isNull);
    });

    test('classifies intents', () {
      expect(
        classify('Why is Infosys down today?', hasStock: true),
        Intent.whyMove,
      );
      expect(classify('Should I buy TCS?', hasStock: true), Intent.advice);
      expect(
        classify('is reliance a good investment', hasStock: true),
        Intent.advice,
      );
      expect(classify('What is RSI?', hasStock: false), Intent.explain);
      expect(classify('stop loss', hasStock: false), Intent.explain);
      expect(
        classify('How is the market today?', hasStock: false),
        Intent.market,
      );
      expect(
        classify('How is my portfolio doing?', hasStock: false),
        Intent.portfolio,
      );
      expect(classify('Tell me about Reliance', hasStock: true), Intent.stock);
      expect(
        classify(
          'please write me a long poem about the ocean and the moon',
          hasStock: false,
        ),
        Intent.help,
      );
    });

    test('extracts the explain topic', () {
      expect(explainTopic('What is RSI?'), 'rsi');
      expect(explainTopic('Explain a hammer candle'), 'hammer candle');
      expect(explainTopic('what does VWAP mean'), 'vwap');
      expect(explainTopic('Define the golden cross'), 'golden cross');
    });

    final facts = StockFacts(
      info: largeCapUniverse.firstWhere((s) => s.symbol == 'TCS.NS'),
      quote: const Quote(
        symbol: 'TCS.NS',
        name: 'TCS',
        price: 3000,
        previousClose: 3100,
      ),
      insights: const ['Price is below its 50-day average.'],
      bias: 'bearish',
      headlines: const ['IT stocks fall on weak US demand'],
    );

    test('advice answers refuse to recommend and teach instead', () {
      final text = stockAnswer(Intent.advice, facts);
      expect(text, contains('can\'t tell you whether to buy or sell'));
      expect(text, contains('SEBI-registered adviser'));
      expect(text, contains('paper trade'));
      expect(text.toLowerCase(), isNot(contains('you should buy')));
    });

    test('why-move answers include price, headlines and the chart read', () {
      final text = stockAnswer(Intent.whyMove, facts);
      expect(text, contains('₹3000.00, down 3.23% today'));
      expect(text, contains('IT stocks fall on weak US demand'));
      expect(text, contains('The daily chart reads bearish'));
    });

    test('no headlines: says the move may follow the market', () {
      final text = stockAnswer(
        Intent.whyMove,
        StockFacts(info: facts.info, quote: facts.quote),
      );
      expect(text, contains('no company-specific headlines'));
    });

    test('the AI prompt forbids recommendations and limits to the facts', () {
      final prompt = aiPrompt('Should I buy TCS?', 'Price: 3000');
      expect(prompt, contains('Never recommend buying or selling'));
      expect(prompt, contains('Use ONLY the facts below'));
      expect(prompt, contains('Price: 3000'));
    });
  });
}
