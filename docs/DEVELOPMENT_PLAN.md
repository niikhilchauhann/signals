# Signals: Analysis and Development Plan

*Written 22 Dec 2026, from commit `0c690ae` on `master`.*

This document has four parts:

1. **How the app works today:** structure, screens and data flow.
2. **What is broken or risky:** bugs, security and performance problems, each with its file.
3. **Where it should go:** the product vision and a new visual design.
4. **The phased roadmap:** each phase ends with a prompt you can paste into Claude Code to build it.

---

## 1. How the app works today

### 1.1 What Signals is

Signals is a Flutter app for Indian retail traders (NSE/BSE). Its promise is *"Analyze. Trade. Learn."*: it turns raw market data into plain-language guidance. It tells you whether the market is bullish today, which stocks have a technical setup, which IPOs look good, and what a chart pattern means. Today it is an **analysis and education app**. It has no accounts, portfolio, orders or real-time prices.

### 1.2 Tech stack

| Layer | Choice |
|---|---|
| UI | Flutter (Material), light theme only, `custom_navigation_bar` |
| State | Riverpod 3 (`FutureProvider`, legacy `StateProvider` and `StateNotifier`) |
| Local storage | Hive (`api_cache`, `watchlist_box`, and an unused `cache` box) |
| Network | `http`; no API client abstraction beyond `ApiService` |
| Market data | IndianAPI (`stock.indianapi.in`), Yahoo Finance chart API (unofficial) |
| News | NewsAPI.org |
| AI | Google Gemini (`google_generative_ai` SDK for IPOs, raw REST for Lens) |
| Secrets | `.env` bundled as a Flutter asset (`flutter_dotenv`) |
| Backend | None. Firebase is configured only for hosting `public/index.html` |

### 1.3 Folder structure

```
lib/
├── main.dart                     # loads .env, opens Hive boxes, runs ProviderScope
├── config/
│   ├── api/api_service.dart      # IndianAPI GET with Hive TTL cache and stale fallback
│   ├── api/network_provider.dart # connectivity notifier and offline snackbar wrapper
│   ├── constants/                # assets, (empty) auth URLs
│   └── theme/                    # colors, text styles, spacing, decorations, ThemeData
├── core/
│   ├── app_structure.dart        # bottom nav: Home · Learn · [Signals sheet] · Lens · Watchlist
│   ├── export.dart               # barrel file
│   ├── global_widgets/           # buttons, text fields, loaders, tabs (several unused)
│   ├── helper/ & utils/          # validators, countries, phone, logging (mostly template leftovers)
│   └── extensions/               # context/widget extensions, unused NotificationService
└── features/
    ├── algorithm_engine/         # models, StockRepository (IndianAPI), IPO AI enrichment
    ├── cache_service/            # static Hive TTL cache
    ├── home/                     # market pulse, IPOs, top trades; repositories for Yahoo, Gemini, News
    ├── discover/                 # "Learn" tab: static articles, candlestick and chart patterns
    ├── lens/                     # upload a chart image, Gemini vision analysis
    └── watchlist/                # chips: Watchlist/Trending/NSE/BSE/52W/Price shockers
```

### 1.4 Screens

| Tab | Screen | Data source | What it shows |
|---|---|---|---|
| Home | `HomeScreen` | Yahoo `^NSEI` 5 min candles | **Market Pulse:** bias (bullish, bearish or range), intraday high and low, buy-above and sell-below levels |
| | `TopIPOsSection` → `IpoScreen` | IndianAPI `/ipo`, then NewsAPI, then Gemini | Active IPOs with AI-estimated GMP, sentiment and confidence |
| | `TopTradesSection` → `AllTradesScreen` | IndianAPI trending and most-active lists, then Yahoo 6-month 1 h candles per stock | Scored setups (Buy, Watch, Avoid) with RSI, support, volume spike, entry, target and stop |
| Learn | `DiscoverScreen`, `ArticleDetailScreen`, `LearnChartsScreen` | Hard-coded in `discover_repository.dart` | Article categories, 15 candlestick and 15 chart patterns drawn with `CustomPaint` |
| Signals (centre) | `_AppInfoSheet` | none | An "about" bottom sheet with a disclaimer. The centre button promises "Signals" but opens no signals |
| Lens | `LensScreen` | Gemini REST (vision) | Pick a chart from the gallery and get trend, signal, confidence, risks and action |
| Watchlist | `WatchlistScreen` | IndianAPI (5 endpoints) and Hive | Chip-filtered stock lists, add or remove from watchlist |

### 1.5 Data flow

```
App start
  main() ─► dotenv.load(.env) ─► Hive init (cache, watchlist_box, api_cache)
        ─► ProviderScope ─► ConnectivityWrapper ─► AppStructure (IndexedStack)

IndexedStack builds ALL tabs at launch, so every provider below fires at once:

Home
  marketOverviewProvider ─► MarketRepository ─► Yahoo ^NSEI ─► bias and levels (computed on device)
  enrichedActiveIposProvider
      └─ ipoProvider ─► StockRepository.fetchAllIpos ─► ApiService ─► IndianAPI /ipo   (12 h cache)
      └─ for each active IPO (in sequence):
            CacheService (12 h) ─miss─► NewsAPI (5 headlines) ─► Gemini 2.5 Flash ─► {gmp, sentiment, confidence}
  topTradesProvider ─► TradeRepository.fetchTopTrades
      ├─ IndianAPI /trending, /NSE_most_active, /BSE_most_active   (24 h cache)
      └─ up to 30 stocks IN SEQUENCE ─► Yahoo 6mo/1h candles ─► RSI, support, volume ─► score
                                         (fallback: score from IndianAPI fields)
Watchlist
  trending, NSE, BSE, 52-week and price-shocker providers ─► IndianAPI (24 h cache)
  watchlistProvider ─► Hive watchlist_box (symbols only; prices only if the symbol
                       happens to be in today's most-active list)
Lens
  ImagePicker ─► base64 ─► POST Gemini REST (key from --dart-define) ─► JSON or raw text
Learn
  Static, in-memory Dart lists
```

There is no backend. Every API key and every computation lives on the user's phone.

---

## 2. What is broken or risky

### 2.1 The app cannot build right now

| # | Problem | Where | Fix |
|---|---|---|---|
| B1 | `pubspec.yaml` requires Dart `^3.12.2`, but the installed Flutter 3.38.5 has Dart 3.10.4. `flutter pub get` fails. | [pubspec.yaml](../pubspec.yaml) | Run `flutter upgrade` (Flutter suggests 3.50.4), or lower the constraint if the team agrees |
| B2 | `.env` is declared as an asset but does not exist locally, so the build fails. `main()` also throws if it is missing. | [pubspec.yaml](../pubspec.yaml), [lib/main.dart](../lib/main.dart) | Add a `.env.example` file. Long term, remove secrets from the client (see S1) |
| B3 | `signingConfigs.release` casts missing `key.properties` values with `as String`. With no keystore file, Gradle configuration (and so every build) is likely to fail. | [android/app/build.gradle.kts](../android/app/build.gradle.kts) | Create the release signing config only when `key.properties` exists, and fall back to debug signing |

### 2.2 Security

| # | Problem | Severity |
|---|---|---|
| S1 | **API keys ship inside the APK.** `.env` is a bundled asset that anyone can unzip from the APK. This covers the IndianAPI, NewsAPI and Gemini keys, so anyone can drain your quotas or bill. | Critical |
| S2 | **Keys are in git history.** `.env` was committed (commit `1345c84` and others) and later deleted, so the keys can still be recovered. **Rotate every key** that was ever in it. | Critical |
| S3 | API keys are sent in URL query strings (Gemini `?key=`, NewsAPI `&apiKey=`), where they leak into logs and proxies. | High |
| S4 | No backend, auth, rate limiting or App Check, so anyone can call your paid AI endpoints through the app. | High |
| S5 | Unofficial Yahoo Finance endpoints break their terms of service and can disappear or rate-limit without notice. They aren't safe to build a commercial product on. | High (business) |
| S6 | **Regulatory:** showing *Buy, Watch or Avoid* on named stocks to the public can count as research analyst activity under SEBI rules (SEBI RA Regulations). The disclaimer helps, but it is not a licence. | High (legal) |

### 2.3 Functional bugs

| # | Bug | Where |
|---|---|---|
| F1 | **Lens never works.** It reads the key with `String.fromEnvironment('GEMINI_API')`, which is empty unless you build with `--dart-define`. It also calls the retired `gemini-1.5-flash-latest` model and always sends `image/png`, even for JPEGs. | [lib/features/lens/lens_screen.dart](../lib/features/lens/lens_screen.dart) |
| F2 | **RSI bug creates false Buy signals.** `rs = loss == 0 ? 0 : gain/loss` makes RSI = **0** when a stock only went up (it should be 100). Strong uptrends are scored as "oversold" and get +20. RSI also uses a simple average instead of Wilder smoothing. | [lib/features/home/data/repository/trade_setup_repository.dart](../lib/features/home/data/repository/trade_setup_repository.dart) |
| F3 | **Price Shockers chip is always empty.** `d.stocks as List<StockModel>` fails because the list holds `PriceShockerStock`, and the `catch` silently returns `[]`. | [lib/features/watchlist/watchlist_screen.dart](../lib/features/watchlist/watchlist_screen.dart) |
| F4 | **IPO GMP can be invented.** The Gemini prompt says *"If GMP is not explicitly stated, predict it by your own internet search"*. The model has no search tool here, so it can make up a number that the UI shows as data. | [lib/features/home/data/repository/ai_repository.dart](../lib/features/home/data/repository/ai_repository.dart) |
| F5 | Watchlist items show no price unless the symbol happens to be in today's NSE or BSE most-active list. | `watchlist_screen.dart` |
| F6 | `MarketRepository` and `NewsRepository` don't check HTTP status codes, and IPO names aren't URL-encoded in the NewsAPI query. | `market_overview_repository.dart`, `news_repository.dart` |
| F7 | `searchTradeAnalysis()` returns a hard-coded "Kalyan Jewellers, score 82, verdict *avoid*". It's dead demo code. | `trade_setup_repository.dart` |
| F8 | The centre "Signals" button opens an About sheet, not signals. | [lib/core/app_structure.dart](../lib/core/app_structure.dart) |
| F9 | A Hive box named `cache` is opened but never used, and `CacheEntry`, `NotificationService`, `UrlConstants` and many global widgets are unused. The README says "Envy Music". | various |

### 2.4 Performance

- **Launch storm.** `IndexedStack` builds every tab, so at startup the app fires about 5 IndianAPI calls, up to **30 sequential Yahoo requests**, 1 NewsAPI and 1 Gemini call per active IPO, all on a phone connection.
- Trade scoring runs on the UI isolate, and nothing is batched or limited.
- There are no skeleton loaders on some lists, and there is no pagination.

### 2.5 Quality

- There is no `test/` folder and no CI.
- The `StateProvider` and `StateNotifier` legacy APIs are mixed with Riverpod 3.
- Errors are swallowed (`catch (_) {}`), so the UI shows "empty" when the real state is "failed".

---

## 3. Where it should go

### 3.1 Vision

> **Signals is the daily trading companion for Indian retail traders.** Open it before 9:15, and it tells you in 30 seconds what the market is doing, what matters for *your* stocks, and what to learn next. It explains the market in plain language, never pressures you, and lets you practise risk-free before you risk money.

There are three pillars:

1. **Understand:** market pulse, news that is explained, AI chart reading, and learning paths.
2. **Decide:** a real stock detail page with charts and indicators, a screener, signals with clear reasoning, alerts.
3. **Act:** a watchlist, **paper trading** first, then real orders through a SEBI-registered broker's API (Zerodha Kite Connect, Upstox, Angel One SmartAPI, Dhan). Signals should not become a broker itself.

### 3.2 Daily-use loop (what brings users back)

| When | Hook |
|---|---|
| 8:30 am | Push notification: "Pre-market brief: GIFT Nifty +0.4%, 3 of your watchlist stocks have news" |
| 9:15 to 15:30 | Live watchlist ticks, price and signal alerts, intraday market pulse |
| 15:45 | "Market wrap": a 60-second story-style recap with your paper-portfolio P&L |
| Evening | One 3-minute lesson and a quiz, streaks, and a pattern of the day |
| Weekly | Portfolio report card, signal accuracy report (which shows honesty and builds trust) |

### 3.3 Visual design: "Midnight Neon"

The current look is pale lavender on white with low contrast. Trading apps are used for hours and are read at a glance, so the plan is **dark-first** with vivid, meaningful accents and a matching light theme.

| Token | Dark | Light | Use |
|---|---|---|---|
| `bg` | `#0A0E1A` | `#F6F7FB` | App background |
| `surface` | `#121829` | `#FFFFFF` | Cards |
| `surfaceHi` | `#1B2338` | `#EEF1F8` | Raised cards, sheets |
| `border` | `#263049` | `#E2E6F0` | Hairlines |
| `primary` | `#7C5CFF` (electric violet) | `#6A4DF5` | Brand, CTAs, selected tab |
| `accent` | `#22D3EE` (cyan) | `#0891B2` | Links, highlights, AI features |
| `gain` | `#00E19B` (neon mint) | `#059669` | Price up, Buy |
| `loss` | `#FF4D6D` (coral) | `#E11D48` | Price down, Sell |
| `warn` | `#FFB547` (amber) | `#D97706` | Watch, caution |
| `text` | `#F2F4FA` | `#0F1222` | Primary text |
| `textDim` | `#8A93AD` | `#5B6478` | Secondary text |
| Brand gradient | `#7C5CFF → #22D3EE` | same | Hero cards, centre button, AI badges |

Rules:

- Every text and background pair must reach **WCAG AA contrast (4.5:1)**.
- Gain and loss are never shown by color alone. Always add ▲/▼ and a +/− sign, for color-blind users.
- Numbers use a **tabular** font (Inter or JetBrains Mono with tabular figures), so prices don't jitter as they change.
- Fonts: Inter (UI) and Space Grotesk (big numbers and headings).

### 3.4 Animation language

| Moment | Animation |
|---|---|
| Price tick | Number rolls (odometer) and the row background flashes green or red for 400 ms |
| App open | Splash logo morphs into the market-pulse gauge |
| Market pulse | Animated semicircle gauge (bearish ↔ bullish) with a spring needle |
| Lists | Staggered fade-and-slide-in (40 ms per item); shimmer skeletons while loading |
| Charts | Line draws in left to right; crosshair with haptic feedback on long-press |
| Tab switch | Shared-axis transition; the centre button pulses with the gradient while live signals exist |
| Add to watchlist | Star bursts into particles; haptic tick |
| Pull to refresh | Custom candlestick refresh indicator |
| Order or paper trade placed | Confetti-free success check with a soft spring (no gamified "win" feel for losses) |
| Lens analysing | Scan-line sweeps across the uploaded chart |

Keep animation durations at 150 to 400 ms, respect the OS "reduce motion" setting, and use `flutter_animate`, `rive` or `lottie` (Lottie is already a dependency).

---

## 4. Phased roadmap

Each phase is self-contained and ends in a shippable, tested build. The **prompt** at the end of each phase is written to paste into Claude Code as-is.

### Phase 0: Make it build, run and stay safe (about 2 to 3 days)

**Goal:** a clean build on the emulator with no secrets in the client.

- Fix B1 to B3. Upgrade Flutter, or align the SDK constraint. Make signing conditional. Add `.env.example`.
- Rotate all keys that were ever committed (S2).
- Stand up a thin **backend proxy**: Firebase Cloud Functions (already on Firebase) or Supabase Edge Functions. It holds the IndianAPI, NewsAPI and Gemini keys. The app calls `/api/*` with Firebase App Check. Remove `.env` from assets (S1, S3, S4).
- Fix F1 to F7, especially the RSI bug (F2) and the invented GMP (F4).
- Lazy-load tabs instead of building every tab in `IndexedStack`. Run Yahoo requests in parallel with a concurrency limit of 4, or better, move scoring to the backend.
- Add `flutter analyze` and `flutter test` with a first unit-test suite for indicators, models and cache. Add GitHub Actions CI.

**Status (22 Dec 2026, branch `phase-0-stabilize`):**

- **Done:** B1 to B3; F1 to F7; lazy tabs; at most 4 Yahoo requests at once; typed errors (`AppException`) with an `ErrorStateView` and retry; an app-wide Riverpod retry policy (no retries for missing or invalid keys); 52 unit and widget tests; CI in `.github/workflows/ci.yml`. Watchlist prices now come from Yahoo, so they work without an IndianAPI key.
- **Not done, needs the owner:** rotating the committed keys (S2), and the backend proxy (S1, S3, S4), which needs a Firebase project and billing decisions. Until then, `.env` still ships inside the APK.
- **Found during Phase 0:**
  - Gemini 2.5 Flash is deprecated, so the model is now configurable (`GEMINI_MODEL` in `.env`, default `gemini-3.5-flash-lite`).
  - Flutter 3.47+ marks `package:flutter/material.dart` as deprecated in favour of `material_ui`. Migrate in Phase 1.
  - Gradle and Kotlin daemons can exhaust RAM on 8 GB machines. Run `gradlew --stop` after builds if the emulator becomes unstable.

> **Prompt (Phase 0):**
> "Work in e:\signals (Flutter, Riverpod, Hive). Read docs/DEVELOPMENT_PLAN.md sections 2.1 to 2.4. Do Phase 0. (1) Make the project build on the installed Flutter: fix the pubspec SDK constraint mismatch, make the Android release signing config conditional on android/key.properties existing, and add .env.example. (2) Fix bugs F1 to F7 from the plan. For RSI, write a pure `Indicators` class (Wilder RSI, EMA, SMA, ATR, VWAP) with unit tests, including the all-gains case (RSI = 100). Remove the 'predict GMP' instruction and show 'GMP unavailable' instead. Fix Lens to use the current Gemini model, the correct mime type, and a header-based key. (3) Replace IndexedStack eager loading with lazy tab loading, and limit Yahoo fetches to 4 concurrent requests. (4) Replace silent `catch (_) {}` with typed error states shown in the UI. (5) Add a test/ folder and a GitHub Actions workflow running flutter analyze and flutter test. Run the app on the Pixel_8_API36 emulator, test every tab, and report what you verified. Don't add new features."

### Phase 1: Design system and UI overhaul (about 1 to 1.5 weeks)

**Goal:** the "Midnight Neon" look everywhere, dark and light, with motion.

- Build a new `AppTheme` from the tokens in section 3.3 (a `ThemeExtension` for gain, loss, warn and gradients). Add dark and light themes with a toggle that follows the system.
- Component library: `PriceText` (tabular, flash on change), `ChangePill` (▲ +1.2%), `SparklineChart`, `GlassCard`, `GradientButton`, `SkeletonList`, `SignalBadge`, `SectionHeader`, `EmptyState` and `ErrorState` with retry.
- Redesign every screen: Home, IPO list and detail, All Trades, Learn, article detail, pattern library, Lens and Watchlist. Replace the About sheet behind the centre button with a real **Signals hub** (Phase 2).
- Add the animations from section 3.4. Respect reduce-motion. Use haptics with `HapticFeedback`.
- Onboarding (3 screens: experience level, interests, risk appetite) and a splash screen.
- Golden tests for key components.

**Status (22 Dec 2026, branch `phase-1-design-system`):**

- **Done:**
  - Design system (`AppPalette`, `AppTypography`, `AppTheme`) with dark and light themes. The choice is saved, defaults to dark and can follow the system.
  - Inter and Space Grotesk bundled offline, with their OFL licences registered.
  - Component library in `lib/core/ui/`.
  - Every screen redesigned. Old `AppColors`, `AppTextTheme` and 30 unused template files removed, along with 9 unused packages.
  - Splash, 3-step onboarding, floating nav bar, Appearance setting.
  - Motion respects reduce-motion; haptics on taps.
  - Dark native launch screen.
  - Tests: 46 contrast checks, component and settings tests, 2 golden sheets.
- **Token changes from section 3.3,** made to pass WCAG AA (the contrast test enforces them):
  - Fill `primary` `#6D4BFF` and text `primaryText` (dark `#A594FF`, light `#5B3DF0`).
  - Button gradient `#5B3DF0 → #7C3AED`.
  - Light `gain` `#047857`, light `loss` `#BE123C`, light `warn` `#92400E`.
- **Fixed on the way:**
  - Chart patterns were drawn upside down: the data is y-down and the painter flipped it.
  - IPO sorting mutated the cached list.
  - The gauge label overlapped the needle.
- **Deferred:**
  - Migrating to `package:material_ui`. It is a separate copy of Material, and the app's dependencies still use the framework's copy, so mixing them would split the theme.
  - Golden files render text as placeholder blocks in tests, so they check layout and colour only. Run `flutter test --tags golden`; CI excludes them because rendering differs across operating systems.
  - Many Learn articles are generated placeholders (one paragraph that repeats the subtitle). Write real content in Phase 5.

> **Prompt (Phase 1):**
> "Read docs/DEVELOPMENT_PLAN.md sections 1.4, 3.3 and 3.4. Do Phase 1 of Signals: implement the 'Midnight Neon' design system as Flutter ThemeData plus a ThemeExtension (dark-first, with light theme and a system-following toggle) using the exact color tokens in the plan, Inter and Space Grotesk fonts, and tabular figures for numbers. Build the component library listed in Phase 1, with golden tests. Then restyle every existing screen to use it, with no hard-coded colors left in feature code. Add the animations from section 3.4 with flutter_animate, honouring MediaQuery.disableAnimations. Add a 3-step onboarding flow stored in Hive. Keep all existing behaviour working. Verify each screen on the Pixel_8_API36 emulator in both themes, take screenshots, and check contrast is WCAG AA."

### Phase 2: A real market experience (about 2 to 3 weeks)

**Goal:** a user can research any stock end to end without leaving the app.

- **Licensed data feed.** Replace scraping Yahoo with a vendor that allows commercial use (for example a broker's market-data API, TrueData, Global Datafeeds or the paid IndianAPI tier). Route it through the backend. Use WebSocket for live ticks during market hours.
- **Universal search** across all NSE and BSE symbols, indices, mutual funds and IPOs, with recent searches.
- **Stock detail page:** interactive candlestick chart (1D, 1W, 1M, 1Y, 5Y; line or candle; crosshair; indicators: EMA, RSI, MACD, Bollinger, VWAP, volume). Also key stats, fundamentals (P/E, market cap, ROE, debt), shareholding, corporate actions, results calendar, peers, and news for that stock.
- **Signals hub** (centre tab): today's setups, each with *why* (the indicators behind it as plain-language bullets), entry, target, stop loss and risk:reward. Add a **historical hit-rate** for each signal type, for honesty.
- **Screener:** preset scans (RSI oversold, 52-week breakout, volume shockers, golden cross) and a custom filter builder.
- **Markets tab:** indices heatmap, sector performance, top gainers and losers, FII/DII flows, global cues (GIFT Nifty, Dow, crude, USD/INR), commodities, and a market-hours banner.
- **Watchlist v2:** multiple named lists, live prices for every symbol, reordering, swipe actions, sorting.

**Status (23 Dec 2026, branch `phase-2-market`):**

- **Done:**
  - `MarketDataSource` interface (Yahoo implementation) and universal search with recent searches.
  - Stock detail: an interactive candle/line chart from 1D to 5Y with EMA 20/50/200, Bollinger, VWAP, and volume/RSI/MACD panes; crosshair with haptics; key stats and a 52-week bar; a plain-language technical read with ATR levels.
  - Signals hub on the centre tab: market breadth, strongest and weakest setups, and 9 preset scans, each with a 2-year historical hit rate.
  - Screener with presets and a custom filter.
  - Home market sections: index strip, sector heatmap, large-cap movers, global cues.
  - Watchlist v2: named lists, migration, reorder, swipe with undo, sorting, refresh every 15 s while the market is open.
- **Built differently from the plan:**
  - No licensed feed yet. Everything runs on Yahoo's public endpoints over a 50-stock large-cap universe, so it needs no key.
  - Live prices use 15-second polling, not WebSocket.
  - Markets content lives on Home instead of a separate tab.
  - The old IndianAPI picks are linked from the Signals hub.
- **Not possible without a licensed feed or a paid source:**
  - Fundamentals (P/E, market cap): Yahoo returns `401` without its cookie.
  - FII/DII flows and GIFT Nifty.
  - Stock-specific news, which needs the NewsAPI key.

> **Prompt (Phase 2):**
> "Read docs/DEVELOPMENT_PLAN.md. Do Phase 2 of Signals. Add a market-data abstraction (`MarketDataSource` interface with quote, candles, search and stream methods) behind the backend proxy, with a mock implementation for tests. Build: universal symbol search; a stock detail screen with an interactive candlestick chart (timeframes 1D to 5Y, indicator overlays EMA, RSI, MACD, Bollinger and VWAP from the Indicators class, crosshair with haptics), key stats, fundamentals and stock news; a Signals hub screen on the centre nav button showing setups with plain-language reasons, entry, target, stop and risk:reward; a screener with preset scans; a Markets tab with an index and sector heatmap and global cues; and Watchlist v2 with multiple lists and live prices. Use the Phase 1 design system. Write unit tests for indicators and scans and widget tests for the new screens. Verify on the Pixel_8_API36 emulator."

### Phase 3: Accounts, paper trading and alerts (about 2 to 3 weeks)

**Goal:** a personal, sticky daily habit with zero financial risk.

- **Auth:** Firebase Auth (phone OTP and Google). Sync the profile, watchlists and settings to Firestore. Keep using the app as a guest, with migration on sign-up.
- **Paper trading:** virtual ₹10,00,000 balance. Market, limit and stop-loss orders, intraday and delivery, an order book, positions, holdings, P&L, brokerage and tax estimation, and trade history. Matching runs on the backend against live prices.
- **Alerts:** price above or below, % move, signal triggered, IPO opening or allotment, results date. Delivered with FCM push notifications and an in-app inbox.
- **Journal:** tag each trade with a reason and emotion, and see weekly stats (win rate, average R, biggest mistakes).
- **Security hardening:** App Check, biometric app lock (`local_auth`), secure storage for tokens (`flutter_secure_storage`), certificate pinning for the API, root and jailbreak warning, and no PII in logs.

**Status (23 Dec 2026, branch `phase-3-accounts-trading`, built without a backend):**

- **Done:**
  - Paper trading engine with ₹10 lakh of virtual money: market, limit and stop-loss orders; delivery and intraday (20% margin, shorts allowed, auto square-off at 3:20 pm); an Indian charges estimate (brokerage, STT, exchange, SEBI, GST, stamp duty); funds checks that include charges.
  - Portfolio tab (replaces the Lens tab, which moved to a tools row on Home): account value, open and booked P&L, holdings, intraday positions, orders with cancel, and a help sheet with account reset.
  - Order ticket on every stock page (Buy, Sell and an alert bell), plus a "Your paper position" card.
  - Trade journal: reason and emotion tags, notes, win rate, payoff ratio, weekly stats, and the emotion behind most losses.
  - Price alerts (above, below, day move %) with an inbox, an unread badge, and on-device notifications.
  - A market monitor that fills paper orders, fires alerts and squares off positions every 30 s in market hours.
  - Settings: theme, experience level, notifications, copy my data, delete all data, legal pages, a crash log and licences.
- **Not possible without a Firebase project (needs your Google account):** sign-in (phone OTP or Google), cloud sync, server-side order matching, push notifications when the app is closed, App Check. The app runs in guest mode; Settings says so.
- **Skipped:** the biometric app lock, because the emulator can't test it and it adds native risk on this PC. Certificate pinning waits for the backend.


> **Prompt (Phase 3):**
> "Read docs/DEVELOPMENT_PLAN.md. Do Phase 3 of Signals: Firebase Auth (phone OTP and Google) with guest mode and data migration; Firestore sync for profile, watchlists and settings; a paper-trading engine (virtual ₹10 lakh, market, limit and SL orders, intraday and delivery, positions, holdings, P&L with brokerage and tax estimate) with order matching in Cloud Functions; price, signal and IPO alerts through FCM with an in-app inbox; a trade journal with weekly stats; and the security items listed in Phase 3 (App Check, biometric lock, secure storage, cert pinning). Add Firestore security rules with tests. Verify every flow end to end on the Pixel_8_API36 emulator."

### Phase 4: News and AI copilot (about 2 weeks)

**Goal:** Signals explains the market better than anyone.

- **News feed:** curated Indian market news (licensed source) with an AI **30-word summary**, **impact tag** (bullish, bearish or neutral for the affected stocks) and *"Why it matters for you"* when a watchlist stock is involved.
- **Pre-market brief and market wrap:** auto-generated daily stories (swipeable cards) with optional audio.
- **AI copilot chat:** "Why is Tata Motors down today?" or "Explain this candle". It is grounded in the app's own data (quotes, news, indicators) through backend tool calls, cites its sources, and always shows a disclaimer. It refuses personalised buy or sell advice.
- **Lens v2:** camera capture, pattern overlay drawn on the uploaded image, and a "learn this pattern" deep link into Learn.
- **IPO centre:** subscription status by category, GMP from a cited source only, an allotment status checker, and listing-day tracking.
- Use Claude or Gemini on the server only, with prompt caching, per-user rate limits and cost dashboards.

**Status (23 Dec 2026, branch `phase-4-news-copilot`, all free and keyless):**

- **Done:**
  - News from Google News RSS (no key): market and per-company headlines, a headline-tone tag, a "You follow …" flag, a Home section, a filtered News screen, and news on every stock page.
  - Daily brief as story cards (pre-market brief, midday pulse or market wrap), written on the phone from live data: index mood, breadth, India VIX, global cues, sectors, big movers, your stocks, headlines and a tip.
  - "Ask Signals" copilot: answers why a stock is moving, what a term means, how the market and your paper portfolio are doing, using prices, the technical read, headlines and Learn guides, with tappable sources. It refuses personal buy or sell advice. With a Gemini key it only rephrases the same facts.
  - Lens v2: camera capture and a back button. IPO allotment checker linking to KFin, MUFG Intime, Bigshare and BSE.
  - Market Pulse now uses the official last price, and its levels are worded as neutral education instead of "buy above / sell below".
- **Built differently:** Google News RSS instead of a licensed feed (switch before a commercial launch). Summaries are not AI-generated without a key; the tone tag is keyword-based.
- **Needs your keys:** IPO subscription data (IndianAPI), Lens analysis and AI phrasing (Gemini).


> **Prompt (Phase 4):**
> "Read docs/DEVELOPMENT_PLAN.md. Do Phase 4 of Signals: a news feed with server-side AI summaries and impact tags linked to the user's watchlist; a daily pre-market brief and market-wrap story cards; an AI copilot chat whose answers use backend tools (quote, candles, news, indicators) and cite sources, refuse personal buy and sell advice, and show the disclaimer; Lens v2 with camera capture and pattern overlays; and an IPO centre with subscription data, a sourced-only GMP, and an allotment checker. All LLM calls go through the backend with per-user rate limits. Add tests for the prompt and response parsers. Verify on the Pixel_8_API36 emulator."

### Phase 5: Learning and community (about 1.5 weeks)

**Goal:** turn beginners into confident traders. This is the app's differentiator.

- **Learning paths** (Beginner → Intermediate → Advanced) with bite-sized lessons, quizzes, XP, streaks and badges. Lessons can open a live chart showing the pattern on a real stock.
- **Pattern of the day** and **"spot the pattern"** mini-game on historical charts.
- **Replay mode:** replay a historical trading day candle by candle and paper trade it.
- Optional, moderated **community ideas** (post a chart idea; others can follow it in paper mode). Ship only after the moderation and compliance review.

**Status (23 Dec 2026, branch `phase-5-learning`):**

- **Done:**
  - Real content for all 32 placeholder guides, and extra sections for the 7 thin original guides. A test now fails if any guide has fewer than 2 sections or 50 words.
  - Learning paths (Beginner, Intermediate, Advanced; 7 lessons each) in `assets/learning_paths.json`. Each lesson is a guide plus a 3-question quiz with explanations. Passing (2 of 3) unlocks the next lesson.
  - XP (levels every 200 XP; retakes only earn XP for improvement), a daily streak, and 10 badges. Progress is saved locally in the settings box.
  - Pattern of the day on the Learn tab.
  - "Spot the pattern": 10 rounds over the 30 library patterns. Decoys are drawn from the same kind (chart or candlestick), and lines stay a neutral color until you answer, so the color doesn't give the answer away.
  - Market replay: a random large-cap stock and a random full session from the last 60 days (Yahoo 5-minute data), revealed candle by candle at 1×, 2× or 4×. Paper long or short with ₹1,00,000, and auto square-off at the close with a day summary.
- **Built differently from the plan:**
  - The spot-the-pattern game uses the pattern library's drawn shapes, not historical candles: no reliable pattern detector exists yet to label real charts.
  - Lessons don't yet open a live chart of the pattern on a real stock.
  - Paths load from the bundled JSON; fetching them from a backend waits for Phase 3.
- **Not done:** community ideas, which need moderation and a compliance review.

> **Prompt (Phase 5):**
> "Read docs/DEVELOPMENT_PLAN.md. Do Phase 5 of Signals: learning paths with lessons, quizzes, XP, streaks and badges (content in JSON, so it can be updated from the backend); pattern of the day; a 'spot the pattern' game on historical candles; and a market replay mode that plays a past session candle by candle with paper trading. Use the Phase 1 design system and animations. Add tests and verify on the Pixel_8_API36 emulator."

### Phase 6: Real trading through broker APIs and launch (about 3 to 4 weeks, with compliance)

**Goal:** let users act on their own decisions, legally.

- **Compliance first:** get legal advice. Either register as a SEBI Research Analyst or reframe every signal as education ("pattern detected", not "Buy"). Add a privacy policy, terms of service, DPDP Act 2023 consent, data deletion and grievance officer details.
- **Broker connect:** OAuth with Zerodha Kite Connect, Upstox, Angel One or Dhan. Show the real portfolio and place orders through the broker. Signals never holds funds or securities.
- **Release:** Play Store listing, Play Integrity, Crashlytics, Analytics (privacy-respecting), feature flags (Remote Config), staged rollout, iOS build.
- **Monetisation (optional):** a Pro tier with more alerts, advanced scans, unlimited AI copilot and ad-free use.

**Status (23 Dec 2026, branch `phase-6-launch-ux`, engineering parts that work locally):**

- **Done:**
  - Risk disclosure, privacy and terms pages describing how the app actually works (still need a lawyer's review), with a link on the last onboarding step.
  - Copy-my-data and delete-all-data.
  - An on-device crash log in place of Crashlytics.
  - Educational wording for Market Pulse levels.
  - Version 2.0.0, and the launcher icon recoloured to the brand violet (the original mark is unchanged).
  - UX pass: a "Getting started" checklist on Home, clearer breadth labels, AA-contrast chips, and the brief and Ask entry points.
- **Needs you:**
  - **SEBI advice:** decide on Research Analyst registration or keep everything educational.
  - **Broker developer account:** Zerodha Kite Connect is paid; Upstox and Dhan are alternatives. It also needs the backend proxy to hold the API secret.
  - **Accounts:** a Play Console account, and a Firebase project for Crashlytics, Analytics and Remote Config.
  - **Release signing:** an upload keystore in `android/key.properties`.
- **Next engineering step once those exist:** a `BrokerConnector` interface with the paper engine as the first implementation, and Kite Connect behind the backend.


> **Prompt (Phase 6):**
> "Read docs/DEVELOPMENT_PLAN.md. Do Phase 6 of Signals, engineering parts only: a pluggable `BrokerConnector` interface with a Zerodha Kite Connect implementation (OAuth login, holdings, positions, place, modify and cancel orders) where the backend holds the API secret and never stores user credentials; an order-confirmation UX with risk warnings; Crashlytics, Analytics and Remote Config feature flags; Play Integrity; release build configuration; and in-app privacy, terms, data-deletion and consent screens. Test against the broker sandbox. Produce a release checklist."

---

## 5. Test strategy for every phase

- **Unit:** indicators, scoring, order matching, parsers, cache TTL. Target 80% coverage on `domain` and `data`.
- **Widget and golden:** every shared component, in both themes.
- **Integration (`integration_test`):** launch, then each tab, search, stock detail, add to watchlist, paper buy and sell, alert creation. Run on the **Pixel_8_API36** emulator.
- **Manual on the emulator each phase:** cold start time, scroll jank (DevTools performance overlay), offline mode (toggle the emulator network), market-closed state, small font and large font, dark and light.
- **Security:** `flutter build apk` and then unzip it to confirm no keys are inside. Run a dependency audit and test Firestore rules.

## 6. Suggested target architecture

```
lib/
├── app/            # router (go_router), theme, DI, bootstrap
├── core/           # design system, network client, error types, utils
├── data/           # DTOs, remote sources (backend API), local (Hive), repositories impl
├── domain/         # entities, repository interfaces, indicators, use cases (pure Dart, tested)
└── features/<x>/   # presentation only: screens, widgets, Riverpod notifiers
backend/            # Firebase Functions (TypeScript): data proxy, AI, paper-trade engine, alerts
```

Use Riverpod `Notifier` and `AsyncNotifier` everywhere (drop the legacy providers), `go_router` with deep links, `freezed` and `json_serializable` for models, and `dio` with interceptors (auth, retry, logging).

---

## Phase 7: Visual and UX pass (done, v2.1.0)

- Phosphor icon set across the app (two-tone style), with colored icon tiles.
- 18 animated illustrations (LottieFiles, free licence) on onboarding, empty
  states, errors, hero cards, the quiz result and order confirmations.
- Logo-style badges for every stock, sector icons, country flags for global
  markets, and publisher logos on news.
- Home: search bar, practice-trading hero card, 8-tool grid, section icons.
- Learn: gradient level card, colored learning paths and practice cards.
- Ask AI: suggestion rows with icons; orders and passed quizzes celebrate.
