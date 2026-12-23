import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import 'article_detail_screen.dart';
import 'discover_repository.dart';
import 'learn_charts_screen.dart';
import '/features/learn/presentation/learn_hub.dart';

/// Learn tab: pattern library, featured guides, topics and search.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openArticle(ArticleModel a) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ArticleDetailScreen(article: a)),
  );

  void _openCategory(ArticleCategory c) {
    final articles = ref
        .read(articleRepositoryProvider)
        .getArticlesForCategory(c.name);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _CategoryScreen(
          category: c,
          articles: articles,
          onOpen: _openArticle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final categories = ref.watch(categoriesProvider);
    final featured = ref.watch(featuredArticlesProvider);
    final searching = _query.trim().isNotEmpty;
    final results = searching
        ? ref.read(articleRepositoryProvider).searchArticles(_query)
        : const <ArticleModel>[];
    const pad = EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  8,
                  AppSpacing.screenPadding,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    Text('Learn', style: t.display).entrance(context),
                    const SizedBox(height: 4),
                    Text(
                      'Master the market one concept at a time',
                      style: t.dim(t.body),
                    ).entrance(context, index: 1),
                    const SizedBox(height: 16),
                    AppSearchField(
                      controller: _search,
                      hint: 'Search guides, e.g. RSI, hammer, stop loss',
                      onChanged: (v) => setState(() => _query = v),
                    ).entrance(context, index: 2),
                    const SizedBox(height: AppSpacing.sectionGap),
                  ],
                ),
              ),
              if (searching) ...[
                SliverPadding(
                  padding: pad,
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      '${results.length} guide${results.length == 1 ? '' : 's'} found',
                      style: t.dim(t.label),
                    ),
                  ),
                ),
                if (results.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyStateView(
                      art: Art.searchEmpty,
                      icon: PhosphorIconsDuotone.magnifyingGlassMinus,
                      title: 'No guides found',
                      message: 'Try a broader term like "chart" or "risk".',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      12,
                      AppSpacing.screenPadding,
                      0,
                    ),
                    sliver: SliverList.separated(
                      itemCount: results.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.itemGap),
                      itemBuilder: (context, i) => ArticleListCard(
                        article: results[i],
                        onTap: () => _openArticle(results[i]),
                      ).entrance(context, index: i),
                    ),
                  ),
              ] else ...[
                const SliverPadding(
                  padding: pad,
                  sliver: SliverToBoxAdapter(child: LearnHub()),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.itemGap),
                ),
                SliverPadding(
                  padding: pad,
                  sliver: SliverToBoxAdapter(
                    child: _PatternLibraryCard(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LearnChartsScreen(),
                        ),
                      ),
                    ).entrance(context, index: 3),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.sectionGap + 4),
                ),
                const SliverPadding(
                  padding: pad,
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      icon: PhosphorIconsDuotone.star,
                      accent: Accent.amber,
                      title: 'Featured guides',
                      subtitle: 'Start here',
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 176,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        12,
                        AppSpacing.screenPadding,
                        4,
                      ),
                      itemCount: featured.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => _FeaturedCard(
                        article: featured[i],
                        onTap: () => _openArticle(featured[i]),
                      ).entrance(context, index: i, offset: 0.12),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.sectionGap),
                ),
                const SliverPadding(
                  padding: pad,
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      icon: PhosphorIconsDuotone.squaresFour,
                      accent: Accent.violet,
                      title: 'All topics',
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    12,
                    AppSpacing.screenPadding,
                    0,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 150,
                        ),
                    itemCount: categories.length,
                    itemBuilder: (context, i) => _CategoryCard(
                      category: categories[i],
                      onTap: () => _openCategory(categories[i]),
                    ).entrance(context, index: i),
                  ),
                ),
              ],
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.navClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PatternLibraryCard extends StatelessWidget {
  final VoidCallback onTap;

  const _PatternLibraryCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return AppCard(
      onTap: onTap,
      gradientBorder: true,
      glow: p.primary,
      radius: AppRadius.cardLarge,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pattern library', style: t.title),
                const SizedBox(height: 4),
                Text(
                  '30 chart and candlestick patterns, drawn out with tips and '
                  'common mistakes.',
                  style: t.dim(t.bodySmall),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Explore',
                      style: t.label.copyWith(color: p.primaryText),
                    ),
                    const SizedBox(width: 4),
                    PhosphorIcon(
                      PhosphorIconsBold.arrowRight,
                      size: 16,
                      color: p.primaryText,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            height: 72,
            child: CandlesVisual(
              candles: const [
                [0.7, 0.45, 0.35, 0.8],
                [0.45, 0.3, 0.2, 0.5],
                [0.3, 0.55, 0.25, 0.6],
                [0.55, 0.85, 0.5, 0.95],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final ArticleModel article;
  final VoidCallback onTap;

  const _FeaturedCard({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return SizedBox(
      width: 230,
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconTile(
                  icon: article.icon,
                  color: context.palette.accentFor(article.category),
                ),
                const Spacer(),
                DifficultyBadge(difficulty: article.difficulty),
              ],
            ),
            const Spacer(),
            Text(
              article.title,
              style: t.titleSmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            ReadingTime(minutes: article.readingTimeMinutes),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final ArticleCategory category;
  final VoidCallback onTap;

  const _CategoryCard({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                icon: category.icon,
                color: p.accentFor(category.name),
                filled: true,
              ),
              const Spacer(),
              Text('${category.articleCount}', style: t.dim(t.numSmall)),
            ],
          ),
          const Spacer(),
          Text(
            category.name,
            style: t.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            category.subtitle,
            style: t.dim(t.caption),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Beginner / Intermediate / Advanced badge.
class DifficultyBadge extends StatelessWidget {
  final Difficulty difficulty;

  const DifficultyBadge({super.key, required this.difficulty});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (label, color) = switch (difficulty) {
      Difficulty.beginner => ('Beginner', p.gain),
      Difficulty.intermediate => ('Intermediate', p.warn),
      Difficulty.advanced => ('Advanced', p.loss),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.tint(color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: context.type.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class ReadingTime extends StatelessWidget {
  final int minutes;

  const ReadingTime({super.key, required this.minutes});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PhosphorIcon(PhosphorIconsDuotone.clock, size: 14, color: p.textDim),
        const SizedBox(width: 4),
        Text('$minutes min read', style: t.dim(t.caption)),
      ],
    );
  }
}

/// Article row used in category lists and search results.
class ArticleListCard extends StatelessWidget {
  final ArticleModel article;
  final VoidCallback onTap;

  const ArticleListCard({
    super.key,
    required this.article,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          IconTile(
            icon: article.icon,
            size: 46,
            color: context.palette.accentFor(article.category),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.title,
                  style: t.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  article.subtitle,
                  style: t.dim(t.bodySmall),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    DifficultyBadge(difficulty: article.difficulty),
                    const SizedBox(width: 10),
                    ReadingTime(minutes: article.readingTimeMinutes),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryScreen extends StatelessWidget {
  final ArticleCategory category;
  final List<ArticleModel> articles;
  final ValueChanged<ArticleModel> onOpen;

  const _CategoryScreen({
    required this.category,
    required this.articles,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(title: category.name, subtitle: category.subtitle),
              Expanded(
                child: articles.isEmpty
                    ? const EmptyStateView(
                        art: Art.books,
                        icon: PhosphorIconsDuotone.bookOpenText,
                        title: 'Guides coming soon',
                        message: 'We are still writing this topic.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          8,
                          AppSpacing.screenPadding,
                          32,
                        ),
                        itemCount: articles.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.itemGap),
                        itemBuilder: (context, i) => ArticleListCard(
                          article: articles[i],
                          onTap: () => onOpen(articles[i]),
                        ).entrance(context, index: i),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
