/// Headline tone, from words in the headline. A rough guide, not a
/// prediction.
enum NewsTone { positive, negative, neutral }

class NewsItem {
  final String title;
  final String source;
  final String link;
  final DateTime published;

  /// The publisher's web domain, e.g. "livemint.com", when the feed gives it.
  final String? sourceDomain;

  const NewsItem({
    required this.title,
    required this.source,
    required this.link,
    required this.published,
    this.sourceDomain,
  });

  NewsTone get tone => toneOf(title);

  /// Whether the headline mentions [name] (a company name or ticker).
  bool mentions(String name) {
    final words = name
        .toLowerCase()
        .replaceAll(RegExp(r'\b(limited|ltd|india|industries|company)\b'), '')
        .trim();
    if (words.length < 3) return false;
    return title.toLowerCase().contains(words.split(' ').first);
  }
}

const _positive = [
  'surge',
  'soar',
  'jump',
  'rall',
  'gain',
  'rise',
  'rises',
  'climb',
  'record high',
  'all-time high',
  'upgrade',
  'beats',
  'profit up',
  'profit rises',
  'order win',
  'wins order',
  'bags',
  'buyback',
  'dividend',
  'bullish',
  'outperform',
  'strong',
  'boost',
  'recover',
  'higher',
];
const _negative = [
  'fall',
  'falls',
  'plunge',
  'slump',
  'tumble',
  'crash',
  'sink',
  'slide',
  'drop',
  'decline',
  'downgrade',
  'miss',
  'loss',
  'probe',
  'penalty',
  'fraud',
  'sell-off',
  'selloff',
  'bearish',
  'weak',
  'lower',
  'raid',
  'default',
  'warning',
  'concern',
];

/// Positive, negative or neutral from headline keywords.
NewsTone toneOf(String headline) {
  final h = headline.toLowerCase();
  // Match at word starts, so "gain" doesn't hit "against".
  int count(List<String> words) =>
      words.where((w) => RegExp('\\b${RegExp.escape(w)}').hasMatch(h)).length;
  final pos = count(_positive), neg = count(_negative);
  if (pos > neg) return NewsTone.positive;
  if (neg > pos) return NewsTone.negative;
  return NewsTone.neutral;
}

String _unescape(String s) => s
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ')
    .replaceAll(RegExp(r'<!\[CDATA\[|\]\]>'), '')
    .trim();

String? _tag(String item, String tag) {
  final m = RegExp(
    '<$tag(?:\\s[^>]*)?>(.*?)</$tag>',
    dotAll: true,
  ).firstMatch(item);
  return m == null ? null : _unescape(m.group(1)!);
}

/// Host of the <source url="..."> attribute, without "www.".
String? _sourceDomain(String item) {
  final m = RegExp(r'<source[^>]*url="https?://([^"/]+)').firstMatch(item);
  return m?.group(1)?.replaceFirst(RegExp(r'^www\.'), '');
}

/// Parses a Google News RSS feed. Titles there end in " - Source"; that
/// suffix is moved into [NewsItem.source]. Items are de-duplicated by title
/// and returned newest first.
List<NewsItem> parseRss(String xml) {
  final items = <NewsItem>[];
  final seen = <String>{};
  for (final m in RegExp(r'<item>(.*?)</item>', dotAll: true).allMatches(xml)) {
    final body = m.group(1)!;
    var title = _tag(body, 'title');
    final link = _tag(body, 'link');
    if (title == null || link == null || link.isEmpty) continue;
    var source = _tag(body, 'source') ?? '';
    final dash = title.lastIndexOf(' - ');
    if (dash > 0) {
      if (source.isEmpty) source = title.substring(dash + 3);
      title = title.substring(0, dash);
    }
    final key = title.toLowerCase();
    if (!seen.add(key)) continue;
    items.add(
      NewsItem(
        title: title,
        source: source,
        link: link,
        sourceDomain: _sourceDomain(body),
        published:
            _parseRfc822(_tag(body, 'pubDate')) ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      ),
    );
  }
  items.sort((a, b) => b.published.compareTo(a.published));
  return items;
}

const _months = {
  'Jan': 1,
  'Feb': 2,
  'Mar': 3,
  'Apr': 4,
  'May': 5,
  'Jun': 6,
  'Jul': 7,
  'Aug': 8,
  'Sep': 9,
  'Oct': 10,
  'Nov': 11,
  'Dec': 12,
};

/// Parses "Fri, 18 Dec 2026 08:00:00 GMT".
DateTime? _parseRfc822(String? s) {
  if (s == null) return null;
  final m = RegExp(
    r'(\d{1,2}) (\w{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2})',
  ).firstMatch(s);
  if (m == null) return null;
  final month = _months[m.group(2)];
  if (month == null) return null;
  return DateTime.utc(
    int.parse(m.group(3)!),
    month,
    int.parse(m.group(1)!),
    int.parse(m.group(4)!),
    int.parse(m.group(5)!),
    int.parse(m.group(6)!),
  );
}
