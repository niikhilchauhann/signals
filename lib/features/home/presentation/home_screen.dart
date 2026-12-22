import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '/core/ui/ui.dart';
import '/features/settings/settings_screen.dart';
import '/features/news/news_providers.dart';
import '/features/news/presentation/brief_screen.dart';
import '/features/news/presentation/news_widgets.dart';
import '../../algorithm_engine/data/providers/other_assets_provider.dart';
import '../providers/home_screen_providers.dart';
import '/features/market/presentation/search_screen.dart';
import '/features/market/market_providers.dart';
import '/features/market/presentation/widgets/home_market_sections.dart';
import 'widgets/getting_started.dart';
import 'widgets/home_tools.dart';
import 'widgets/indices_widget.dart';
import 'widgets/ipos_widget.dart';
import 'widgets/top_stocks_widget.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(marketOverviewProvider);
    ref.invalidate(ipoProvider);
    ref.invalidate(topTradesProvider);
    ref.invalidate(indexStripProvider);
    ref.invalidate(sectorQuotesProvider);
    ref.invalidate(globalQuotesProvider);
    ref.invalidate(universeProvider);
    ref.invalidate(marketNewsProvider);
    try {
      await ref.read(marketOverviewProvider.future);
    } catch (_) {
      // The card shows the error; the indicator just needs to finish.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
              children: [
                const SizedBox(height: 8),
                const _HomeHeader().entrance(context),
                const SizedBox(height: AppSpacing.sectionGap),
                const HomeTools(),
                const SizedBox(height: AppSpacing.sectionGap),
                const GettingStartedCard(),
                const SizedBox(height: AppSpacing.itemGap),
                const BriefCardEntry(),
                const SizedBox(height: AppSpacing.sectionGap),
                const IndexStrip(),
                const SizedBox(height: AppSpacing.sectionGap + 4),
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                  ),
                  child: SectionHeader(
                    title: 'Market Pulse',
                    subtitle: 'Nifty 50 bias and key levels for today',
                  ),
                ).entrance(context, index: 1),
                const SizedBox(height: AppSpacing.itemGap),
                const MarketOverviewCard().entrance(context, index: 2),
                const SizedBox(height: AppSpacing.sectionGap + 8),
                const SectorHeatmap(),
                const SizedBox(height: AppSpacing.sectionGap + 8),
                const LargeCapMovers(),
                const SizedBox(height: AppSpacing.sectionGap + 8),
                const GlobalCues(),
                const SizedBox(height: AppSpacing.sectionGap + 8),
                const MarketNewsSection(),
                const SizedBox(height: AppSpacing.sectionGap + 8),
                const TopIPOsSection(),
                const SizedBox(height: AppSpacing.sectionGap),
                const TopTradesSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final date = DateFormat('EEE, d MMM').format(DateTime.now());
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_greeting()} · $date', style: t.dim(t.bodySmall)),
                const SizedBox(height: 2),
                ShaderMask(
                  shaderCallback: (r) => p.brandGradient.createShader(r),
                  child: Text(
                    'Signals',
                    style: t.display.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.search_rounded,
            tooltip: 'Search stocks',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
          ),
          const SizedBox(width: 8),
          const AlertsBell(),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: Icons.settings_outlined,
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
