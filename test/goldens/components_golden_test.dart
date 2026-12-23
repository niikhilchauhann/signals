@Tags(['golden'])
library;

import 'package:signals/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:signals/config/theme/app_theme.dart';
import 'package:signals/core/ui/ui.dart';
import 'package:signals/features/home/data/models/trade_setup_model.dart';
import 'package:signals/features/home/presentation/widgets/top_stocks_widget.dart';

/// Golden images of the core components in both themes. Rendering differs
/// slightly between operating systems, so CI skips the `golden` tag; run
/// `flutter test --tags golden` locally, and `--update-goldens` after an
/// intended visual change.
void main() {
  Widget sheet() => Builder(
    builder: (context) => Container(
      color: context.palette.bg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Market Pulse',
            subtitle: 'Nifty 50 today',
            actionLabel: 'See all',
            onAction: _noop,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const MarketGauge(value: 0.6, label: 'Bullish', size: 120),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PriceText(25465.2, currency: false),
                    const SizedBox(height: 6),
                    const Wrap(
                      spacing: 6,
                      children: [ChangePill(1.02), ChangePill(-0.45)],
                    ),
                    const SizedBox(height: 8),
                    Sparkline(const [
                      10,
                      12,
                      11,
                      14,
                      13,
                      16,
                      18,
                      17,
                      20,
                    ], height: 36),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            children: [
              SignalBadge(label: 'Buy', kind: SignalKind.bullish),
              SignalBadge(label: 'Watch', kind: SignalKind.neutral),
              SignalBadge(label: 'Avoid', kind: SignalKind.bearish),
            ],
          ),
          const SizedBox(height: 12),
          TradeCard(
            trade: TradeSetup(
              name: 'Reliance Industries',
              symbol: 'RELIANCE',
              score: 85,
              horizon: '1–2 Weeks',
              signals: 'RSI 28.4, Support 1219, Volume High',
              verdict: TradeVerdict.buy,
              entry: 1235,
              target: 1290,
              stopLoss: 1205,
            ),
          ),
          const SizedBox(height: 12),
          const GradientButton(
            label: 'Start exploring',
            icon: PhosphorIconsDuotone.lightning,
            onPressed: _noop,
          ),
        ],
      ),
    ),
  );

  for (final (name, theme) in [
    ('dark', AppTheme.dark),
    ('light', AppTheme.light),
  ]) {
    testWidgets('component sheet ($name)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2000);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          home: Scaffold(body: sheet()),
        ),
      );
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('components_$name.png'),
      );
    });
  }
}

void _noop() {}
