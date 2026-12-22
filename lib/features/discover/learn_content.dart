/// Full text for the Learn articles that used to be one-line placeholders,
/// keyed by article title. Written for Indian markets (NSE/BSE, SEBI rules).
/// Figures that change often (tax rates, margins, lot sizes) are described
/// in general terms on purpose; check current rules before acting.
library;

typedef Section = (String heading, String body);

const learnContent = <String, List<Section>>{
  // ── Options Basics ────────────────────────────────────────────────────
  'Understanding Calls & Puts': [
    (
      'What an option is',
      'An option is a contract that gives you the right, but not the obligation, to buy or sell an asset at a fixed price (the strike) before a set date (the expiry). You pay a price for this right, called the premium. In India, most retail options trading happens on NSE in Nifty, Bank Nifty and individual stock options, all settled in cash or by delivery depending on the contract.',
    ),
    (
      'Calls and puts',
      'A call option gains value when the underlying rises above the strike: you expect prices to go up. A put option gains value when the underlying falls below the strike: you expect prices to go down. As a buyer, your maximum loss is the premium you paid. As a seller (writer), you collect the premium but can lose much more if the market moves sharply against you, which is why selling needs large margin.',
    ),
    (
      'In, at and out of the money',
      'A call is in the money when the market price is above the strike, at the money when they are about equal, and out of the money when the market is below the strike. Puts are the mirror image. Out-of-the-money options are cheap because they will expire worthless unless the price moves enough before expiry.',
    ),
    (
      'Key takeaway',
      'SEBI studies have repeatedly found that most individual F&O traders lose money. Learn options on paper first, size positions so a full loss of the premium is acceptable, and never sell options without understanding the unlimited risk.',
    ),
  ],
  'Option Greeks Simplified': [
    (
      'Delta: sensitivity to price',
      'Delta tells you how much an option\'s price moves for a ₹1 move in the underlying. A call with delta 0.5 gains about ₹0.50 when Nifty rises ₹1. Deep in-the-money options have delta near 1, far out-of-the-money options near 0. Delta also works as a rough probability that the option expires in the money.',
    ),
    (
      'Gamma: how fast delta changes',
      'Gamma measures how quickly delta changes as the price moves. It is highest for at-the-money options close to expiry, which is why option prices can swing violently on expiry day. High gamma means your position\'s risk changes fast.',
    ),
    (
      'Theta: time decay',
      'Theta is how much value an option loses each day just from time passing, all else equal. Time decay speeds up as expiry approaches. Option buyers fight theta every day; option sellers earn it. That is why buying cheap weekly options and waiting rarely works.',
    ),
    (
      'Vega: sensitivity to volatility',
      'Vega shows how much an option\'s price changes when implied volatility changes by one point. Before big events (results, budget, elections) implied volatility rises and options get expensive; after the event it often collapses, the "IV crush", hurting buyers even when they guessed the direction right.',
    ),
  ],

  // ── Swing Trading ─────────────────────────────────────────────────────
  'Swing Trading Fundamentals': [
    (
      'What swing trading is',
      'Swing trading means holding a stock for a few days to a few weeks to capture one "swing" of a trend. It sits between intraday trading and long-term investing. Because positions are held overnight, you buy in delivery (CNC) and do not need to watch the screen all day.',
    ),
    (
      'The basic recipe',
      'Trade in the direction of the bigger trend: look for stocks above their 50 and 200-day averages, wait for a pullback to support or a short-term average, and enter when price turns back up. Place a stop loss below the recent swing low and aim for a target at least twice your risk.',
    ),
    (
      'Risks to respect',
      'Overnight gaps can jump past your stop loss on news or results, so check the results calendar before entering and keep position sizes small. Avoid holding through events you can\'t predict. A good swing trader takes many small losses and a few larger wins.',
    ),
    (
      'Key takeaway',
      'Patience beats activity. Two or three well-planned swing trades a month, with a defined stop and target, usually beat dozens of impulsive ones.',
    ),
  ],
  'Finding Swing Setups': [
    (
      'Start with a screen',
      'Narrow the market down first. Useful screens: stocks in a strong uptrend (price above the 20, 50 and 200-day averages), stocks pulling back with RSI cooling to 40–50, and stocks near a 52-week high with rising volume. The Screener tab in Signals runs these scans for you.',
    ),
    (
      'Confirm on the chart',
      'Open the daily chart and check that the trend is clear, the pullback is orderly (smaller candles, lower volume) and there is a nearby support level: a prior breakout zone, a rising trend line or the 20 or 50-day average.',
    ),
    (
      'Time the entry',
      'Enter only when price confirms the turn: a bullish candle that closes above the previous day\'s high, ideally on higher volume. Put your stop under the pullback low. If the stop is too far away for your risk budget, skip the trade.',
    ),
  ],

  // ── Intraday ──────────────────────────────────────────────────────────
  'Intraday Trading Basics': [
    (
      'How intraday works',
      'Intraday (MIS) trades are opened and closed on the same day. Brokers give some leverage, capped by SEBI\'s margin rules, and automatically square off open intraday positions near the close, usually between 3:15 and 3:25 pm. Because you never hold overnight, you avoid gap risk but face fast, noisy price moves.',
    ),
    (
      'Rules that keep you alive',
      'Decide a maximum loss for the day and stop trading when you hit it. Risk a small, fixed amount per trade (many traders use 0.5–1% of capital). Trade only liquid stocks or index futures where spreads are tight, and avoid the first few minutes after 9:15 am when prices are erratic.',
    ),
    (
      'Costs add up',
      'Brokerage, exchange charges, STT and GST are paid on every trade. Frequent small trades can lose money even with a decent win rate. Always check your profit after charges, not before.',
    ),
    (
      'Key takeaway',
      'Intraday trading is the hardest style to profit from. Practise with small sizes or on paper first, and keep a journal of every trade.',
    ),
  ],
  'Scalping vs Momentum': [
    (
      'Scalping',
      'Scalpers aim for very small moves, often a few points, many times a day. It needs very liquid instruments, low costs, fast execution and strict discipline. Because each gain is tiny, a few large losses or high charges can wipe out a day\'s work.',
    ),
    (
      'Momentum trading',
      'Momentum traders look for stocks moving strongly on volume, often after news or a breakout from the opening range, and ride the move for longer, from minutes to hours. They accept fewer trades and larger swings in exchange for bigger wins.',
    ),
    (
      'Which suits you',
      'If you can watch the screen continuously and act instantly, scalping may fit. If you prefer fewer decisions with clear rules, momentum is easier to manage. Either way, use VWAP as a guide: momentum longs work best above VWAP, shorts below it.',
    ),
  ],

  // ── Investing ─────────────────────────────────────────────────────────
  'Value vs Growth Investing': [
    (
      'Value investing',
      'Value investors buy good businesses priced below what they are worth, judged by measures like price-to-earnings, price-to-book and dividend yield compared with history and peers. The idea is that the market eventually recognises the value. The risk is a "value trap": a stock that is cheap because the business is declining.',
    ),
    (
      'Growth investing',
      'Growth investors pay higher valuations for companies whose sales and profits are growing fast, betting that growth will justify the price. The risk is paying too much: if growth slows, these stocks can fall sharply.',
    ),
    (
      'Combining both',
      'Many investors look for "growth at a reasonable price": steady earnings growth, strong return on equity, low debt and a valuation that isn\'t extreme. Whatever style you choose, buy businesses you understand and hold them long enough for the thesis to play out.',
    ),
  ],
  'SIP and Compounding': [
    (
      'What a SIP is',
      'A Systematic Investment Plan invests a fixed amount in a mutual fund at regular intervals, usually monthly. It builds discipline, removes the need to time the market and lets you start small: many funds accept SIPs from a few hundred rupees.',
    ),
    (
      'Rupee cost averaging',
      'Because the amount is fixed, you buy more units when prices are low and fewer when they are high. Over time this smooths your average cost, and market dips become opportunities rather than worries.',
    ),
    (
      'The power of compounding',
      'Returns earn returns. As an illustration, ₹5,000 a month for 20 years is ₹12 lakh invested; at an assumed 12% yearly return it would grow to roughly ₹50 lakh. The last few years contribute the most, which is why starting early and staying invested matter more than picking the perfect fund.',
    ),
    (
      'Key takeaway',
      'Returns are never guaranteed and equity funds can fall for years. Match the fund to your time horizon, check costs (expense ratio), and increase your SIP as your income grows.',
    ),
  ],

  // ── Moving Averages ───────────────────────────────────────────────────
  'SMA vs EMA': [
    (
      'Simple moving average',
      'An SMA is the plain average of the last N closing prices. A 50-day SMA treats each of the last 50 days equally. It is smooth and widely watched, but slow to react to new moves.',
    ),
    (
      'Exponential moving average',
      'An EMA gives more weight to recent prices, so it turns faster when the trend changes. Short-term traders often prefer the 9, 20 or 21-day EMA; the 50 and 200-day averages are popular for the bigger trend.',
    ),
    (
      'Using them well',
      'Moving averages show trend direction and act as dynamic support or resistance. Price above a rising average is bullish; below a falling one is bearish. They lag by design, so use them to stay on the right side of the trend, not to predict turns. You can switch on EMA 20, 50 and 200 on any chart in this app.',
    ),
  ],
  'Golden & Death Cross': [
    (
      'The signals',
      'A golden cross happens when the 50-day average crosses above the 200-day average; it suggests a new long-term uptrend. A death cross is the opposite: the 50-day crosses below the 200-day, a sign of a long-term downtrend.',
    ),
    (
      'Why they lag',
      'By the time two slow averages cross, much of the move has often already happened. Golden crosses can also flip back quickly in sideways markets, giving false signals.',
    ),
    (
      'How to use them',
      'Treat a cross as a change in the backdrop rather than an instant buy or sell signal. Combine it with price structure, volume and support levels. The Signals tab shows how often golden and death crosses on large-cap stocks were followed by the expected move.',
    ),
  ],

  // ── RSI & MACD ────────────────────────────────────────────────────────
  'RSI: Overbought & Oversold': [
    (
      'What RSI measures',
      'The Relative Strength Index compares the size of recent gains with recent losses over, usually, 14 periods. It moves between 0 and 100. Above 70 is called overbought, below 30 oversold.',
    ),
    (
      'Reading it properly',
      'Overbought does not mean "sell now". In strong uptrends RSI can stay above 70 for weeks. RSI works best for spotting pullbacks within a trend (RSI dipping to 40–50 in an uptrend) and for divergences: price making a new high while RSI makes a lower high warns that momentum is fading.',
    ),
    (
      'Key takeaway',
      'Use RSI as a context tool, not a trigger. Oversold bounces are more reliable in uptrending stocks near support. Turn on the RSI pane on any chart to practise.',
    ),
  ],
  'MACD Signal Line Crossovers': [
    (
      'How MACD is built',
      'MACD is the difference between the 12 and 26-period EMAs. The signal line is a 9-period EMA of MACD, and the histogram shows the gap between them. When the histogram grows, momentum is strengthening.',
    ),
    (
      'Crossovers',
      'MACD crossing above its signal line is a bullish momentum signal; crossing below is bearish. Crossovers above the zero line (in an existing uptrend) are generally more reliable than those deep below it.',
    ),
    (
      'Avoiding whipsaws',
      'In sideways markets MACD crosses back and forth, producing many false signals. Combine it with trend (price above the 50-day average) and a price trigger, and look at the weekly chart for the bigger picture.',
    ),
  ],

  // ── Support & Resistance ──────────────────────────────────────────────
  'Identifying Key Levels': [
    (
      'What support and resistance are',
      'Support is a price area where buying has repeatedly stopped a fall; resistance is where selling has repeatedly stopped a rise. They exist because traders remember those prices and act there again.',
    ),
    (
      'How to find them',
      'Look for prices where the chart turned at least two or three times, previous swing highs and lows, round numbers (like Nifty 25,000) and gaps. Treat them as zones, not exact lines. Levels on daily and weekly charts matter more than those on 5-minute charts.',
    ),
    (
      'Role reversal',
      'When resistance breaks convincingly, it often becomes support on a retest, and broken support often becomes resistance. These retests are among the clearest places to plan entries and stops.',
    ),
  ],
  'Breakouts and Fakeouts': [
    (
      'A real breakout',
      'A genuine breakout closes decisively beyond the level, ideally on volume well above average, and holds there for the next session or two. The more times a level was tested before, the more meaningful the break.',
    ),
    (
      'Spotting fakeouts',
      'Fakeouts poke above a level intraday and close back inside, often on weak volume. They trap traders who buy too early. Waiting for a daily close, or for a retest of the broken level, filters many of them out.',
    ),
    (
      'Managing the risk',
      'Place the stop back inside the range, below the broken level. If the price returns there, the breakout has failed and you should exit without hesitation.',
    ),
  ],

  // ── Volume Analysis ───────────────────────────────────────────────────
  'Volume Price Analysis': [
    (
      'Why volume matters',
      'Volume is the number of shares traded. It shows conviction: price moves on high volume are backed by many participants, moves on low volume are easier to reverse.',
    ),
    (
      'Healthy and unhealthy patterns',
      'In a healthy uptrend, volume rises on up days and shrinks on pullbacks. A breakout on two or more times average volume is more trustworthy. Rising prices on falling volume, or a huge-volume day with little price progress, can warn that buyers are tiring.',
    ),
    (
      'Climaxes',
      'Extreme volume after a long trend, a "climax", often marks exhaustion: panic selling near bottoms or euphoric buying near tops. The Volume spike scan in Signals finds stocks trading at more than twice their usual volume.',
    ),
  ],
  'Volume Indicators': [
    (
      'On-Balance Volume (OBV)',
      'OBV adds the day\'s volume when the price closes up and subtracts it when the price closes down. A rising OBV while price is flat can signal quiet accumulation before a breakout; a falling OBV during a rally warns of distribution.',
    ),
    (
      'VWAP',
      'Volume-Weighted Average Price is the average price weighted by volume, reset each day. Institutions use it as a benchmark. Intraday, price holding above VWAP shows buyers in control. Turn on VWAP on the 1D or 1W chart in this app.',
    ),
    (
      'Volume Profile',
      'Volume Profile shows how much traded at each price level rather than each time period. High-volume nodes act like support and resistance; low-volume gaps are areas price tends to move through quickly.',
    ),
  ],

  // ── Fibonacci ─────────────────────────────────────────────────────────
  'Fibonacci Retracements': [
    (
      'The levels',
      'After a strong move, prices often retrace part of it before continuing. Traders draw Fibonacci retracement levels at 23.6%, 38.2%, 50% (not a Fibonacci ratio, but widely used), 61.8% and 78.6% of the move to estimate where a pullback might stop.',
    ),
    (
      'How to draw them',
      'In an uptrend, draw from the swing low to the swing high; in a downtrend, from the high to the low. The 38.2–61.8% zone is the most watched area for a pullback to end.',
    ),
    (
      'Use with confluence',
      'A Fibonacci level is far more useful when it lines up with something else: an old support level, a rising moving average or a trend line. Never trade a level on its own, and always wait for price to show it is turning.',
    ),
  ],
  'Fibonacci Extensions': [
    (
      'Projecting targets',
      'Extensions estimate how far a move might go beyond its previous high. Common levels are 127.2%, 161.8% and 261.8% of the prior swing, measured from the end of the pullback.',
    ),
    (
      'Applying them',
      'Once price breaks above the previous high after a pullback, the 127.2% and 161.8% extensions offer logical places to book partial profits or tighten stops.',
    ),
    (
      'Keep perspective',
      'Extensions are rough guides, not promises. Combine them with resistance zones and trail your stop as the trade moves in your favour.',
    ),
  ],

  // ── Common Mistakes ───────────────────────────────────────────────────
  'Top 10 Beginner Mistakes': [
    (
      'Mistakes with money',
      '1. Risking too much on one trade. 2. Trading without a stop loss. 3. Using leverage you don\'t understand, especially in F&O. 4. Ignoring brokerage, taxes and charges.',
    ),
    (
      'Mistakes with decisions',
      '5. Following tips from social media or chat groups. 6. Averaging down on losing trades. 7. Trading against the main trend. 8. Changing the plan in the middle of a trade.',
    ),
    (
      'Mistakes with habits',
      '9. Not keeping a trading journal, so mistakes repeat. 10. Expecting to get rich quickly. Markets reward patience and process, not excitement.',
    ),
    (
      'Key takeaway',
      'Most beginner losses come from poor risk management rather than bad stock picks. Fix position size and stop losses first.',
    ),
  ],
  'Overtrading & Revenge Trading': [
    (
      'Overtrading',
      'Overtrading is taking trades out of boredom or habit rather than because a clear setup appeared. Each extra trade adds costs and mistakes. Signs: trading every day regardless of conditions, or feeling restless when not in a position.',
    ),
    (
      'Revenge trading',
      'After a loss, the urge to "win it back" immediately leads to bigger, rushed trades. This is how one bad trade becomes a bad week.',
    ),
    (
      'How to stop',
      'Set a daily loss limit and a maximum number of trades, and walk away when you hit either. Write down the reason for each trade before you place it. If you can\'t name a setup, don\'t trade.',
    ),
  ],

  // ── Market Terminology ────────────────────────────────────────────────
  'Essential Market Terms': [
    (
      'Market direction',
      'A bull market is a sustained rise; a bear market a sustained fall, often defined as 20% from the peak. "Bullish" and "bearish" describe expectations of rising or falling prices.',
    ),
    (
      'Positions',
      'Going long means buying to profit from a rise. Going short means selling first to profit from a fall; in India retail traders usually short intraday or through futures and options, since overnight shorting of shares needs stock lending (SLB).',
    ),
    (
      'Other essentials',
      'Margin is the money you must deposit to take a leveraged position. Circuit limits are the maximum moves a stock may make in a day. F&O means futures and options. Settlement in Indian equities is T+1: shares and money move the next working day.',
    ),
  ],
  'Order Types Glossary': [
    (
      'Basic orders',
      'Market order: buy or sell immediately at the best available price. Limit order: only at your price or better. Stop-loss (SL) order: becomes active when a trigger price is hit, to limit losses.',
    ),
    (
      'Timing orders',
      'IOC (Immediate or Cancel): fill what you can right now and cancel the rest. AMO (After Market Order): placed outside market hours, sent when the market opens. GTT (Good Till Triggered): a broker feature that waits, sometimes for months, until your trigger price is reached.',
    ),
    (
      'Combined orders',
      'Cover order: an intraday order with a compulsory stop loss. Bracket order: entry, target and stop loss together; several brokers have discontinued it. Check what your broker supports before relying on any of these.',
    ),
  ],

  // ── Portfolio Building ────────────────────────────────────────────────
  'Diversification Basics': [
    (
      'Why diversify',
      'Diversification spreads money across different investments so one bad outcome can\'t sink the whole portfolio. A single stock can fall 50% on bad news; a basket of unrelated stocks rarely does.',
    ),
    (
      'How to do it',
      'Spread across sectors (banks, IT, consumer, pharma), company sizes (large, mid, small caps) and asset classes. Fifteen to twenty-five well-chosen stocks, or a few diversified mutual funds or index ETFs, give most of the benefit.',
    ),
    (
      'Avoid false diversification',
      'Owning ten bank stocks, or five funds that hold the same top companies, is not real diversification. Check what you actually own and how it is likely to behave in the same market conditions.',
    ),
  ],
  'Asset Allocation': [
    (
      'What it means',
      'Asset allocation is how you divide money between equity, debt (bonds, fixed deposits, debt funds), gold and cash. It drives most of a portfolio\'s long-term risk and return, more than individual stock picks.',
    ),
    (
      'Choosing a mix',
      'Longer time horizons and higher tolerance for swings allow more equity. Money needed in the next few years belongs in safer assets. A common starting point is a fixed split, for example 60% equity and 40% debt, adjusted to your goals.',
    ),
    (
      'Rebalancing',
      'Markets move your mix away from the plan. Once or twice a year, sell some of what has grown and add to what has lagged to return to your target. This makes you trim near highs and add near lows, automatically.',
    ),
  ],

  // ── Trading Strategies ────────────────────────────────────────────────
  'Breakout Trading': [
    (
      'The idea',
      'Breakout traders buy when price moves above a well-defined resistance level, or out of a consolidation pattern, expecting the new move to continue as trapped sellers and new buyers join.',
    ),
    (
      'A simple plan',
      'Find a stock consolidating near a 52-week high or a long-tested resistance with shrinking volume. Buy when it closes above the level on strong volume. Put the stop below the breakout level or the bottom of the consolidation. Trail the stop as the move develops.',
    ),
    (
      'What to expect',
      'Many breakouts fail, so the win rate is often below 50%. The strategy works because winners run much further than losers. Keep losses small and let the winners run.',
    ),
  ],
  'Mean Reversion': [
    (
      'The idea',
      'Mean reversion assumes that prices stretched far from their average tend to snap back. Traders buy sharp drops and sell sharp spikes, expecting a return towards normal.',
    ),
    (
      'Tools',
      'Bollinger Bands, RSI extremes and distance from the 20-day average are common measures. A close below the lower Bollinger Band with RSI under 30, in a stock still above its 200-day average, is a classic setup.',
    ),
    (
      'The danger',
      'Stretched prices can stretch further, especially when news changes the story. Mean reversion works best in range-bound markets and quality stocks, with strict stops. Never fight a strong trend on the assumption that it "must" reverse.',
    ),
  ],

  // ── Market Indicators ─────────────────────────────────────────────────
  'Market Breadth': [
    (
      'What breadth tells you',
      'Breadth measures how many stocks take part in a market move. If Nifty rises but most stocks fall, the rally depends on a few heavyweights and is fragile.',
    ),
    (
      'Common measures',
      'The advance-decline ratio compares rising with falling stocks. The percentage of stocks above their 50 or 200-day average shows how broad a trend is. The Signals tab shows both for 50 large caps.',
    ),
    (
      'Using it',
      'Strong, broad participation supports buying pullbacks. Weakening breadth while the index makes new highs is an early warning to tighten stops and be selective.',
    ),
  ],
  'VIX: Fear Index': [
    (
      'What India VIX is',
      'India VIX estimates the volatility traders expect in Nifty over the next 30 days, calculated from Nifty option prices. Higher VIX means the market expects bigger swings.',
    ),
    (
      'Reading the level',
      'Low VIX (roughly the low teens or below) signals calm, often confident markets. Spikes, such as during sharp sell-offs or major events, signal fear. Very high readings have historically come near panic lows, but timing them is hard.',
    ),
    (
      'Practical use',
      'When VIX is high, widen stops, reduce position size and expect option premiums to be expensive. When it is very low, complacency can precede sudden moves. You can open India VIX from search.',
    ),
  ],

  // ── Chart Reading ─────────────────────────────────────────────────────
  'Timeframe Selection': [
    (
      'Match timeframe to style',
      'Investors use weekly and monthly charts. Swing traders work mainly with daily charts. Intraday traders use 5 to 15-minute charts, with the daily chart for context.',
    ),
    (
      'Noise versus signal',
      'Shorter timeframes show more detail but also more random noise and false signals. Longer timeframes are slower but more reliable. Patterns and levels on higher timeframes carry more weight.',
    ),
    (
      'Key takeaway',
      'Pick a primary timeframe that fits how often you can check the market, and stick to it. Switching timeframes to justify a trade is a common mistake.',
    ),
  ],
  'Multiple Timeframe Analysis': [
    (
      'Top-down approach',
      'Start on a higher timeframe to find the trend, use your main timeframe to find the setup, and a lower timeframe to fine-tune the entry. A common combination for swing traders is weekly, daily and hourly.',
    ),
    (
      'Alignment',
      'The best trades line up across timeframes: an uptrend on the weekly chart, a pullback to support on the daily, and a bullish reversal on the hourly. Conflicting timeframes call for smaller size or patience.',
    ),
    (
      'In this app',
      'On any stock page, switch between 5Y, 1Y, 6M and 1D to see the bigger trend before zooming in.',
    ),
  ],

  // ── IPO Investing ─────────────────────────────────────────────────────
  'How IPOs Work': [
    (
      'From filing to listing',
      'A company files a draft offer document (DRHP) with SEBI, sets a price band, and opens its issue for bidding, usually for three working days. Investors bid in lots through their broker or bank using ASBA, with UPI for retail applications.',
    ),
    (
      'Allotment',
      'If the issue is oversubscribed, retail allotment is decided by a lottery so that as many applicants as possible get at least one lot. Money is blocked, not debited, until allotment, and released if you get nothing.',
    ),
    (
      'Listing',
      'Under SEBI\'s T+3 timeline, shares list on the exchange three working days after the issue closes. The listing price can be well above or below the issue price depending on demand.',
    ),
  ],
  'Evaluating IPOs': [
    (
      'Read the offer document',
      'Check what the money is for (growth or paying off existing shareholders), the company\'s revenue and profit trend, debt, and how its valuation compares with listed peers. The risk factors section is worth reading in full.',
    ),
    (
      'Subscription and GMP',
      'Subscription data shows demand from institutions (QIB), high-net-worth and retail investors; strong QIB demand is often considered a positive sign. The grey market premium (GMP) is an unofficial, unregulated indicator of expected listing price and can change quickly; this app only shows GMP when a news source states it.',
    ),
    (
      'Red flags',
      'Be careful with very high valuations, falling profits, heavy promoter selling, related-party dealings and hype-driven SME issues. Decide whether you are applying for listing gains or as a long-term owner, and size the bet accordingly.',
    ),
  ],
};
