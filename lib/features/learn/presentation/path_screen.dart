import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/discover/article_detail_screen.dart';
import '/features/discover/discover_repository.dart';
import '../domain/learning.dart';
import '../learn_providers.dart';
import 'quiz_screen.dart';

/// Opens lesson [index] of [path]: the guide, then its quiz.
Future<void> openLesson(
  BuildContext context,
  WidgetRef ref,
  LearningPath path,
  int index,
) async {
  final lesson = path.lessons[index];
  final article = ref.read(articleRepositoryProvider).byId[lesson.articleId];
  if (article == null) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => ArticleDetailScreen(
        article: article,
        footer: GradientButton(
          label: 'Take the quiz · ${lesson.quiz.length} questions',
          icon: PhosphorIconsDuotone.question,
          onPressed: () async {
            final passed = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    QuizScreen(lesson: lesson, title: article.title),
              ),
            );
            if (passed == true && context.mounted) Navigator.pop(context);
          },
        ),
      ),
    ),
  );
}

/// One learning path: its lessons in order, each unlocked by passing the
/// one before.
class PathScreen extends ConsumerWidget {
  final LearningPath path;

  const PathScreen({super.key, required this.path});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final progress = ref.watch(learnProgressProvider);
    final articles = ref.watch(articleRepositoryProvider).byId;
    final done = progress.passedIn(path);
    final next = progress.nextLesson(path);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(title: path.title, subtitle: path.subtitle),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    8,
                    AppSpacing.screenPadding,
                    40,
                  ),
                  children: [
                    AppCard(
                      gradientBorder: true,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$done of ${path.lessons.length} lessons passed',
                                  style: t.titleSmall,
                                ),
                                const SizedBox(height: 10),
                                LearnProgressBar(
                                  value: done / path.lessons.length,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          PhosphorIcon(
                            next == null
                                ? PhosphorIconsDuotone.trophy
                                : PhosphorIconsDuotone.flag,
                            color: next == null ? p.warn : p.primaryText,
                            size: 32,
                          ),
                        ],
                      ),
                    ).entrance(context),
                    const SizedBox(height: 18),
                    for (final (i, lesson) in path.lessons.indexed)
                      _LessonRow(
                        number: i + 1,
                        title: articles[lesson.articleId]?.title ?? 'Lesson',
                        minutes:
                            articles[lesson.articleId]?.readingTimeMinutes ?? 0,
                        questions: lesson.quiz.length,
                        best: progress.bestScores[lesson.articleId],
                        state: progress.passed.contains(lesson.articleId)
                            ? _LessonState.passed
                            : progress.isUnlocked(path, i)
                            ? _LessonState.open
                            : _LessonState.locked,
                        isNext: i == next,
                        last: i == path.lessons.length - 1,
                        onTap: () => openLesson(context, ref, path, i),
                      ).entrance(context, index: i + 1),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _LessonState { locked, open, passed }

class _LessonRow extends StatelessWidget {
  final int number;
  final String title;
  final int minutes;
  final int questions;
  final int? best;
  final _LessonState state;
  final bool isNext;
  final bool last;
  final VoidCallback onTap;

  const _LessonRow({
    required this.number,
    required this.title,
    required this.minutes,
    required this.questions,
    required this.best,
    required this.state,
    required this.isNext,
    required this.last,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final locked = state == _LessonState.locked;
    final passed = state == _LessonState.passed;
    final nodeColor = passed
        ? p.gain
        : locked
        ? p.surfaceHi
        : p.primary;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline node and connector.
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: nodeColor,
                    shape: BoxShape.circle,
                    boxShadow: isNext
                        ? [
                            BoxShadow(
                              color: p.primary.withValues(alpha: 0.5),
                              blurRadius: 14,
                            ),
                          ]
                        : null,
                  ),
                  child: passed
                      ? PhosphorIcon(
                          PhosphorIconsBold.check,
                          color: p.bg,
                          size: 20,
                        )
                      : locked
                      ? PhosphorIcon(
                          PhosphorIconsDuotone.lock,
                          color: p.textDim,
                          size: 16,
                        )
                      : Text(
                          '$number',
                          style: t.label.copyWith(
                            color: p.onPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: passed ? p.gain.withValues(alpha: 0.5) : p.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Semantics(
                label: locked
                    ? 'Lesson $number, $title, locked. Pass the previous lesson first.'
                    : null,
                child: AppCard(
                  onTap: locked ? null : onTap,
                  gradientBorder: isNext,
                  padding: const EdgeInsets.all(14),
                  child: Opacity(
                    opacity: locked ? 0.5 : 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: t.titleSmall),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            PhosphorIcon(
                              PhosphorIconsDuotone.clock,
                              size: 14,
                              color: p.textDim,
                            ),
                            const SizedBox(width: 4),
                            Text('$minutes min', style: t.dim(t.caption)),
                            const SizedBox(width: 12),
                            PhosphorIcon(
                              PhosphorIconsRegular.question,
                              size: 14,
                              color: p.textDim,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              best == null
                                  ? '$questions questions'
                                  : 'Best $best/$questions',
                              style: t.dim(t.caption),
                            ),
                            const Spacer(),
                            if (isNext)
                              Text(
                                'START',
                                style: t.label.copyWith(
                                  color: p.primaryText,
                                  letterSpacing: 1,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded gradient progress bar that animates to [value] (0..1).
class LearnProgressBar extends StatelessWidget {
  final double value;
  final double height;

  const LearnProgressBar({super.key, required this.value, this.height = 8});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: '${(value * 100).round()} percent',
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: p.surfaceHi,
          borderRadius: BorderRadius.circular(height),
        ),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: context.reduceMotion ? value : 0, end: value),
          duration: Motion.of(context, const Duration(milliseconds: 700)),
          curve: Motion.emphasized,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v.clamp(0, 1),
            child: Container(
              decoration: BoxDecoration(
                gradient: p.brandGradient,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
