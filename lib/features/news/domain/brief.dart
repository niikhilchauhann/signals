/// A name and today's percentage move.
typedef Move = ({String name, double change});

/// Everything the daily brief is written from.
class BriefInput {
  /// Nifty 50, Bank Nifty, Sensex… (first is the headline index).
  final List<Move> indices;
  final List<Move> global;
  final List<Move> sectors;

  /// Today's moves of the 50 large caps.
  final List<Move> stocks;
  final List<String> headlines;

  /// Today's moves of stocks the user follows.
  final List<Move> mine;
  final DateTime nowIst;

  const BriefInput({
    required this.indices,
    required this.global,
    required this.sectors,
    required this.stocks,
    required this.headlines,
    required this.mine,
    required this.nowIst,
  });
}

enum BriefMood { up, down, flat }

class BriefCard {
  final String title;
  final String headline;
  final String body;
  final BriefMood mood;
  final List<Move> items;

  const BriefCard({
    required this.title,
    required this.headline,
    required this.body,
    this.mood = BriefMood.flat,
    this.items = const [],
  });
}

/// Pre-market brief before 9:15 am, midday pulse during the session, and
/// market wrap after 3:30 pm (IST), on weekdays.
String briefTitle(DateTime ist) {
  final m = ist.hour * 60 + ist.minute;
  if (ist.weekday > 5) return 'Weekend recap';
  if (m < 9 * 60 + 15) return 'Pre-market brief';
  if (m < 15 * 60 + 30) return 'Midday pulse';
  return 'Market wrap';
}

String _pct(double v) =>
    '${v > 0 ? '+' : (v < 0 ? '−' : '')}${v.abs().toStringAsFixed(2)}%';

BriefMood _mood(double v) =>
    v > 0.15 ? BriefMood.up : (v < -0.15 ? BriefMood.down : BriefMood.flat);

String _describe(double v) {
  final a = v.abs();
  final dir = v >= 0 ? 'up' : 'down';
  if (a < 0.15) return 'flat';
  if (a < 0.5) return 'slightly $dir';
  if (a < 1.2) return dir;
  return v >= 0 ? 'sharply higher' : 'sharply lower';
}

/// Writes the brief as a few short cards, in plain language.
List<BriefCard> buildBrief(BriefInput x) {
  final cards = <BriefCard>[];
  final title = briefTitle(x.nowIst);
  // Only the midday pulse talks about a session in progress.
  final past = title != 'Midday pulse';

  // 1. Mood. India VIX is a fear gauge, so it is described, not listed
  // with the indices (a rising VIX is not good news).
  final vix = x.indices.where((i) => i.name.contains('VIX')).firstOrNull;
  final indices = x.indices.where((i) => i != vix).toList();
  if (indices.isNotEmpty) {
    final lead = indices.first;
    final adv = x.stocks.where((s) => s.change > 0).length;
    final dec = x.stocks.where((s) => s.change < 0).length;
    final breadth = x.stocks.isEmpty
        ? ''
        : ' Among 50 large caps, $adv ${past ? 'rose' : 'are rising'} and '
              '$dec ${past ? 'fell' : 'are falling'}.';
    final verb = past ? 'closed' : 'is';
    cards.add(
      BriefCard(
        title: title,
        headline: '${lead.name} $verb ${_describe(lead.change)}',
        body:
            '${lead.name} ${past ? 'ended the last session' : 'is'} '
            '${_pct(lead.change)}.$breadth'
            '${adv > dec * 2
                ? ' Buyers were clearly in charge.'
                : dec > adv * 2
                ? ' Sellers were clearly in charge.'
                : ''}'
            '${vix == null || vix.change.abs() < 3 ? '' : ' India VIX, the fear gauge, ${vix.change > 0 ? 'jumped' : 'eased'} ${_pct(vix.change)}.'}',
        mood: _mood(lead.change),
        items: indices,
      ),
    );
  }

  // 2. Global cues.
  if (x.global.isNotEmpty) {
    final avg = x.global.fold(0.0, (a, g) => a + g.change) / x.global.length;
    final up = x.global.where((g) => g.change > 0).length;
    cards.add(
      BriefCard(
        title: 'Global cues',
        headline: avg > 0.2
            ? 'World markets are positive'
            : avg < -0.2
            ? 'World markets are under pressure'
            : 'World markets are mixed',
        body:
            '$up of ${x.global.length} global markets and commodities are up. '
            'Strong overseas cues often lift Indian stocks at the open; weak '
            'ones can pull them down.',
        mood: _mood(avg),
        items: x.global,
      ),
    );
  }

  // 3. Sectors.
  if (x.sectors.length >= 2) {
    final sorted = [...x.sectors]..sort((a, b) => b.change.compareTo(a.change));
    final best = sorted.first, worst = sorted.last;
    cards.add(
      BriefCard(
        title: 'Sectors',
        headline: '${best.name} led, ${worst.name} lagged',
        body:
            '${best.name} was the strongest sector (${_pct(best.change)}) and '
            '${worst.name} the weakest (${_pct(worst.change)}). Money moving '
            'between sectors shows where traders see opportunity.',
        mood: _mood(best.change + worst.change),
        items: [...sorted.take(3), ...sorted.reversed.take(2)],
      ),
    );
  }

  // 4. Movers.
  if (x.stocks.length >= 4) {
    final sorted = [...x.stocks]..sort((a, b) => b.change.compareTo(a.change));
    final top = sorted.first, bottom = sorted.last;
    cards.add(
      BriefCard(
        title: 'Big movers',
        headline: '${top.name} led, ${bottom.name} lagged',
        body:
            'The biggest gainer among large caps was ${top.name}; the biggest '
            'loser was ${bottom.name}. Check the news before chasing a big '
            'move: the reason matters more than the move.',
        mood: BriefMood.flat,
        items: [...sorted.take(3), ...sorted.reversed.take(3)],
      ),
    );
  }

  // 5. Your stocks.
  if (x.mine.isNotEmpty) {
    final up = x.mine.where((m) => m.change > 0).length;
    final sorted = [...x.mine]
      ..sort((a, b) => b.change.abs().compareTo(a.change.abs()));
    cards.add(
      BriefCard(
        title: 'Your stocks',
        headline: '$up of ${x.mine.length} of your stocks are up',
        body:
            'Your biggest mover is ${sorted.first.name} '
            '(${_pct(sorted.first.change)}). Tap Portfolio or Watchlist for '
            'details.',
        mood: _mood(x.mine.fold(0.0, (a, m) => a + m.change) / x.mine.length),
        items: sorted.take(5).toList(),
      ),
    );
  }

  // 6. Headlines.
  if (x.headlines.isNotEmpty) {
    cards.add(
      BriefCard(
        title: 'Headlines',
        headline: x.headlines.first,
        body: x.headlines.skip(1).take(3).map((h) => '• $h').join('\n'),
      ),
    );
  }

  // 7. Lesson of the day.
  cards.add(
    BriefCard(
      title: 'Tip of the day',
      headline: _tips[x.nowIst.day % _tips.length].$1,
      body: _tips[x.nowIst.day % _tips.length].$2,
    ),
  );
  return cards;
}

const _tips = [
  (
    'Decide your exit before you enter',
    'Write down your stop loss and target before buying. It turns '
        'emotional decisions into planned ones.',
  ),
  (
    'Risk 1–2% per trade',
    'If a stop loss would cost more than 2% of your capital, trade a smaller '
        'quantity.',
  ),
  (
    'Volume confirms moves',
    'Breakouts on high volume are more trustworthy than those on thin '
        'volume.',
  ),
  (
    'Don\'t average down blindly',
    'Adding to a losing trade raises your risk in a position the market says '
        'is wrong.',
  ),
  (
    'The trend is your friend',
    'Trades in the direction of the 50 and 200-day averages tend to work '
        'better than trades against them.',
  ),
  (
    'Keep a journal',
    'Tag every paper trade with how you felt. Patterns in your mistakes '
        'show up within weeks.',
  ),
  (
    'Check the calendar',
    'Results, budgets and policy meetings cause gaps. Know what is coming '
        'before you hold overnight.',
  ),
];
