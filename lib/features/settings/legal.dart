/// In-app legal and risk texts. They describe how the app actually works
/// today (local data, paper trading, education only). Have them reviewed by a
/// lawyer before a public release.
library;

typedef LegalDoc = ({String title, List<(String, String)> sections});

const riskDisclosure = (
  title: 'Risk disclosure',
  sections: [
    (
      'Education only',
      'Signals is an educational tool. Nothing in the app is investment '
          'advice, a research report or a recommendation to buy or sell any '
          'security. Signals is not registered with SEBI as an investment '
          'adviser or research analyst.',
    ),
    (
      'Trading is risky',
      'Prices of shares, futures and options can fall as well as rise, and '
          'you can lose some or all of your money. SEBI studies have found '
          'that most individual traders in equity futures and options lose '
          'money. Only trade with money you can afford to lose.',
    ),
    (
      'Signals and scans',
      'Technical reads, scans and hit rates are calculated from past prices. '
          'Past performance does not guarantee future results, and a signal '
          'can be wrong at any time.',
    ),
    (
      'Paper trading',
      'Paper trades use virtual money. Fills, charges and results are '
          'simulated and may differ from what a real broker would give you.',
    ),
    (
      'Data',
      'Market data comes from free public sources, may be delayed or '
          'incorrect, and is provided as is. Always check prices with your '
          'broker before trading.',
    ),
  ],
);

const privacyPolicy = (
  title: 'Privacy',
  sections: [
    (
      'Your data stays on your phone',
      'Signals has no account system yet. Your watchlists, paper trades, '
          'journal, alerts, learning progress and settings are stored only on '
          'this device. We do not collect, sell or share them.',
    ),
    (
      'Network requests',
      'To show prices, charts, search results and news, the app requests '
          'public data from Yahoo Finance. If you add API keys, it also calls '
          'IndianAPI, NewsAPI or Google Gemini. These requests contain the '
          'stock symbols or questions involved, not your personal details.',
    ),
    (
      'Chart Lens and the copilot',
      'When you analyse a chart image or ask the AI copilot with a Gemini '
          'key configured, the image or question is sent to Google to produce '
          'the answer. Without a key, the copilot answers on the device.',
    ),
    (
      'Deleting your data',
      'Settings → Delete all data erases everything Signals stored on this '
          'phone. Uninstalling the app does the same.',
    ),
  ],
);

const termsOfUse = (
  title: 'Terms of use',
  sections: [
    (
      'Using Signals',
      'You may use Signals for personal, non-commercial learning. Do not '
          'misuse the app, attempt to break it, or use it to mislead others.',
    ),
    (
      'No advice, no warranty',
      'The app is provided as is, without warranties of any kind. You are '
          'responsible for your own investment decisions. The makers of '
          'Signals are not liable for any loss arising from use of the app.',
    ),
    (
      'Third-party data',
      'Prices, news and other content belong to their providers and are '
          'shown for information only.',
    ),
    (
      'Changes',
      'These terms may change as the app gains new features, such as '
          'accounts or broker connections. The current version is always '
          'available in Settings.',
    ),
  ],
);
