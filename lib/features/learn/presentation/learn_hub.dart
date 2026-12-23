import '/core/ui/phosphor_icons.dart';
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
          icon: PhosphorIconsDuotone.path,
          accent: Accent.indigo,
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
        const SectionHeader(
          icon: PhosphorIconsDuotone.puzzlePiece,
          accent: Accent.pink,
          title: 'Practice',
          subtitle: 'Learn by doing',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _PracticeCard(
                art: Art.candles,
                icon: PhosphorIconsDuotone.puzzlePiece,
                title: 'Spot the pattern',
                detail: progress.gamesPlayed == 0
                    ? '10 quick rounds'
                    : 'Best ${progress.bestGameScore}/10',
                color: context.palette.pink,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PatternGameScreen()),
                ),
              ).entrance(context, index: 8),
            ),
            const SizedBox(width: AppSpacing.itemGap),
            Expanded(
              child: _PracticeCard(
                art: Art.growth,
                icon: PhosphorIconsDuotone.clockCounterClockwise,
                title: 'Market replay',
                detail: progress.replaysFinished == 0
                    ? 'Trade a past day'
                    : '${progress.replaysFinished} day'
                          '${progress.replaysFinished == 1 ? '' : 's'} replayed',
                color: context.palette.teal,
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

    const white = Colors.white;
    final dim = Colors.white.withValues(alpha: 0.85);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        gradient: const LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF6D28D9), Color(0xFFBE185D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: p.glow(const Color(0xFF6D28D9)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.5),
                              width: 2,
                            ),
                          ),
                          child: Text(
                            '${progress.level}',
                            style: t.title.copyWith(color: white),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Level ${progress.level}',
                                style: t.titleSmall.copyWith(color: white),
                              ),
                              Text(
                                '${progress.xp} XP earned',
                                style: t.caption.copyWith(color: dim),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Semantics(
                          label: '$streak day streak',
                          excludeSemantics: true,
                          child: _HeroPill(
                            icon: PhosphorIconsFill.fire,
                            text: '$streak day${streak == 1 ? '' : 's'}',
                            iconColor: activeToday
                                ? const Color(0xFFFBBF24)
                                : white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          button: true,
                          label: 'Badges',
                          excludeSemantics: true,
                          child: PressableScale(
                            onTap: onBadges,
                            child: const _HeroPill(
                              icon: PhosphorIconsFill.medalMilitary,
                              text: 'Badges',
                              iconColor: Color(0xFFFDE68A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AppLottie(progress.xp == 0 ? Art.books : Art.trophy, size: 96),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress.levelXp / Xp.perLevel,
                minHeight: 8,
                color: const Color(0xFFFBBF24),
                backgroundColor: Colors.white.withValues(alpha: 0.2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            activeToday
                ? '${Xp.perLevel - progress.levelXp} XP to level '
                      '${progress.level + 1}. You\'ve learned today: nice.'
                : streak > 0
                ? 'Do one lesson or game today to keep your $streak-day streak.'
                : 'Pass a lesson or play a game to start a streak.',
            style: t.caption.copyWith(color: dim),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color iconColor;

  const _HeroPill({
    required this.icon,
    required this.text,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PhosphorIcon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Text(
          text,
          style: context.type.label.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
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
    PhosphorIconsDuotone.graduationCap,
    PhosphorIconsDuotone.presentationChart,
    PhosphorIconsDuotone.brain,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final done = progress.passedIn(path);
    final total = path.lessons.length;
    final complete = done == total;
    final colors = [p.green, p.blue, p.violet];
    final color = colors[index % colors.length];

    return AppCard(
      onTap: onOpen,
      child: Row(
        children: [
          IconTile(
            icon: _icons[index % _icons.length],
            color: color,
            size: 52,
            filled: true,
          ),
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
          PhosphorIcon(PhosphorIconsBold.caretRight, color: p.textDim),
        ],
      ),
    );
  }
}

class _PracticeCard extends StatelessWidget {
  final IconData icon;
  final Art art;
  final String title;
  final String detail;
  final Color color;
  final VoidCallback onTap;

  const _PracticeCard({
    required this.icon,
    required this.art,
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
      color: Color.alphaBlend(
        context.palette.tint(color),
        context.palette.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: icon, color: color, filled: true),
              const Spacer(),
              AppLottie(art, size: 64),
            ],
          ),
          const SizedBox(height: 8),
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
                    PhosphorIcon(
                      PhosphorIconsDuotone.sun,
                      size: 14,
                      color: p.warn,
                    ),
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
    'first': PhosphorIconsDuotone.flag,
    'perfect': PhosphorIconsDuotone.medal,
    'streak3': PhosphorIconsDuotone.fire,
    'streak7': PhosphorIconsDuotone.flame,
    'beginner': PhosphorIconsDuotone.graduationCap,
    'intermediate': PhosphorIconsDuotone.presentationChart,
    'advanced': PhosphorIconsDuotone.brain,
    'spotter': PhosphorIconsDuotone.puzzlePiece,
    'replay': PhosphorIconsDuotone.trendUp,
    'xp500': PhosphorIconsDuotone.lightning,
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
      child: PhosphorIcon(
        _icons[badge.id] ?? PhosphorIconsFill.star,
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
            if (earned)
              PhosphorIcon(PhosphorIconsDuotone.checkCircle, color: p.gain),
          ],
        ),
      ),
    );
  }
}
