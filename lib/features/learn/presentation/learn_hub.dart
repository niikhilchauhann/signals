import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/discover/discover_repository.dart';
import '/features/discover/learn_charts_screen.dart';
import '/features/market/market_providers.dart';
import '../domain/learning.dart';
import '../learn_providers.dart';
import 'path_screen.dart';
import 'pattern_game_screen.dart';
import 'replay_screen.dart';

/// Top of the Learn tab: level and streak, learning paths, practice games
/// and the pattern of the day.
class LearnHub extends ConsumerWidget {
  const LearnHub({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paths = ref.watch(learningPathsProvider);
    final progress = ref.watch(learnProgressProvider);
    final now = ref.watch(clockProvider)();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProgressCard(
          progress: progress,
          now: now,
          onBadges: () => _showBadges(context, progress, paths.value ?? []),
        ).entrance(context, index: 3),
        const SizedBox(height: AppSpacing.sectionGap),
        const SectionHeader(
          title: 'Learning paths',
          subtitle: 'Read, then pass a short quiz to unlock the next lesson',
        ),
        const SizedBox(height: 12),
        paths.when(
          loading: () => const SkeletonBox(height: 120),
          error: (e, _) => ErrorStateView(error: e, compact: true),
          data: (list) => Column(
            children: [
              for (final (i, path) in list.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.itemGap),
                  child: _PathCard(
                    path: path,
                    index: i,
                    progress: progress,
                    onOpen: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => PathScreen(path: path)),
                    ),
                  ).entrance(context, index: i + 4),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sectionGap - AppSpacing.itemGap),
        const SectionHeader(title: 'Practice', subtitle: 'Learn by doing'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _PracticeCard(
                icon: Icons.extension_rounded,
                title: 'Spot the pattern',
                detail: progress.gamesPlayed == 0
                    ? '10 quick rounds'
                    : 'Best ${progress.bestGameScore}/10',
                color: context.palette.accent,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PatternGameScreen()),
                ),
              ).entrance(context, index: 8),
            ),
            const SizedBox(width: AppSpacing.itemGap),
            Expanded(
              child: _PracticeCard(
                icon: Icons.history_rounded,
                title: 'Market replay',
                detail: progress.replaysFinished == 0
                    ? 'Trade a past day'
                    : '${progress.replaysFinished} day'
                          '${progress.replaysFinished == 1 ? '' : 's'} replayed',
                color: context.palette.warn,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReplayScreen()),
                ),
              ).entrance(context, index: 9),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        _PatternOfTheDay(now: now).entrance(context, index: 10),
      ],
    );
  }

  void _showBadges(
    BuildContext context,
    LearnProgress progress,
    List<LearningPath> paths,
  ) {
    final badges = badgesFor(progress, paths);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text('Badges', style: context.type.headline),
            const SizedBox(height: 4),
            Text(
              '${badges.where((b) => b.earned).length} of ${badges.length} earned',
              style: context.type.dim(context.type.body),
            ),
            const SizedBox(height: 16),
            for (final (i, b) in badges.indexed)
              _BadgeRow(badge: b).entrance(context, index: i),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final LearnProgress progress;
  final DateTime now;
  final VoidCallback onBadges;

  const _ProgressCard({
    required this.progress,
    required this.now,
    required this.onBadges,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final streak = progress.streakOn(now);
    final activeToday = progress.activeOn(now);

    return AppCard(
      gradientBorder: true,
      glow: p.primary,
      radius: AppRadius.cardLarge,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: p.buttonGradient,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${progress.level}',
                  style: t.title.copyWith(color: p.onPrimary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Level ${progress.level}', style: t.titleSmall),
                    Text('${progress.xp} XP', style: t.dim(t.caption)),
                  ],
                ),
              ),
              Semantics(
                label: '$streak day streak',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: p.tint(activeToday ? p.warn : p.textDim),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 18,
                        color: activeToday ? p.warn : p.textDim,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$streak',
                        style: t.num.copyWith(
                          color: activeToday ? p.warn : p.textDim,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleIconButton(
                icon: Icons.military_tech_rounded,
                tooltip: 'Badges',
                onPressed: onBadges,
              ),
            ],
          ),
          const SizedBox(height: 14),
          LearnProgressBar(value: progress.levelXp / Xp.perLevel),
          const SizedBox(height: 8),
          Text(
            activeToday
                ? '${Xp.perLevel - progress.levelXp} XP to level '
                      '${progress.level + 1}. You\'ve learned today: nice.'
                : streak > 0
                ? 'Do one lesson or game today to keep your $streak-day streak.'
                : 'Pass a lesson or play a game to start a streak.',
            style: t.dim(t.caption),
          ),
        ],
      ),
    );
  }
}

class _PathCard extends StatelessWidget {
  final LearningPath path;
  final int index;
  final LearnProgress progress;
  final VoidCallback onOpen;

  const _PathCard({
    required this.path,
    required this.index,
    required this.progress,
    required this.onOpen,
  });

  static const _icons = [
    Icons.school_rounded,
    Icons.insights_rounded,
    Icons.psychology_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final done = progress.passedIn(path);
    final total = path.lessons.length;
    final complete = done == total;
    final colors = [p.gain, p.accent, p.primary];
    final color = colors[index % colors.length];

    return AppCard(
      onTap: onOpen,
      child: Row(
        children: [
          IconTile(icon: _icons[index % _icons.length], color: color, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(path.title, style: t.titleSmall)),
                    Text(
                      complete ? 'Complete' : '$done/$total',
                      style: t.label.copyWith(
                        color: complete ? p.gain : p.textDim,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(path.subtitle, style: t.dim(t.caption)),
                const SizedBox(height: 10),
                LearnProgressBar(value: done / total, height: 6),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, color: p.textDim),
        ],
      ),
    );
  }
}

class _PracticeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final Color color;
  final VoidCallback onTap;

  const _PracticeCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return AppCard(
      onTap: onTap,
      glow: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: icon, color: color),
          const SizedBox(height: 14),
          Text(title, style: t.titleSmall),
          const SizedBox(height: 2),
          Text(detail, style: t.dim(t.caption)),
        ],
      ),
    );
  }
}

class _PatternOfTheDay extends ConsumerWidget {
  final DateTime now;

  const _PatternOfTheDay({required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final all = [
      ...ref.watch(chartPatternsProvider),
      ...ref.watch(candlestickPatternsProvider),
    ];
    if (all.isEmpty) return const SizedBox.shrink();
    final pattern = all[patternOfTheDay(now, all.length)];
    final color = directionColor(context, pattern.direction);

    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LearnChartsScreen()),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.wb_sunny_rounded, size: 14, color: p.warn),
                    const SizedBox(width: 6),
                    Text(
                      'PATTERN OF THE DAY',
                      style: t.caption.copyWith(
                        color: p.warn,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(pattern.title, style: t.title),
                const SizedBox(height: 4),
                Text(
                  pattern.description,
                  style: t.dim(t.bodySmall),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  pattern.direction.name.toUpperCase(),
                  style: t.caption.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            height: 84,
            child: PatternVisual(pattern: pattern),
          ),
        ],
      ),
    );
  }
}

class _BadgeRow extends StatelessWidget {
  final Badge badge;

  const _BadgeRow({required this.badge});

  static const _icons = {
    'first': Icons.flag_rounded,
    'perfect': Icons.workspace_premium_rounded,
    'streak3': Icons.local_fire_department_rounded,
    'streak7': Icons.whatshot_rounded,
    'beginner': Icons.school_rounded,
    'intermediate': Icons.insights_rounded,
    'advanced': Icons.psychology_rounded,
    'spotter': Icons.extension_rounded,
    'replay': Icons.trending_up_rounded,
    'xp500': Icons.bolt_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final earned = badge.earned;
    final tile = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: earned ? p.buttonGradient : null,
        color: earned ? null : p.surfaceHi,
        shape: BoxShape.circle,
        boxShadow: earned
            ? [
                BoxShadow(
                  color: p.primary.withValues(alpha: 0.4),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Icon(
        _icons[badge.id] ?? Icons.star_rounded,
        color: earned ? p.onPrimary : p.textDim,
      ),
    );
    return Semantics(
      label:
          '${badge.title}, ${earned ? 'earned' : 'not earned yet'}. '
          '${badge.description}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            earned && !context.reduceMotion
                ? tile
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .shimmer(
                        duration: Motion.of(
                          context,
                          const Duration(milliseconds: 1800),
                        ),
                      )
                : tile,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badge.title,
                    style: t.titleSmall.copyWith(
                      color: earned ? p.text : p.textDim,
                    ),
                  ),
                  Text(badge.description, style: t.dim(t.caption)),
                ],
              ),
            ),
            if (earned) Icon(Icons.check_circle_rounded, color: p.gain),
          ],
        ),
      ),
    );
  }
}
