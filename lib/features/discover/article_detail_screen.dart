import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';

import '/core/ui/ui.dart';
import 'discover_repository.dart';
import 'discover_screen.dart' show DifficultyBadge, ReadingTime;

/// A learning guide with a reading-progress bar.
class ArticleDetailScreen extends StatefulWidget {
  final ArticleModel article;

  /// Shown after the article, e.g. the lesson's "Take the quiz" button.
  final Widget? footer;

  const ArticleDetailScreen({super.key, required this.article, this.footer});

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  final _scroll = ScrollController();
  final _progress = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final max = _scroll.position.maxScrollExtent;
      _progress.value = max <= 0 ? 1 : (_scroll.offset / max).clamp(0, 1);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final a = widget.article;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(title: a.category),
              ValueListenableBuilder<double>(
                valueListenable: _progress,
                builder: (context, v, _) => Semantics(
                  label: 'Reading progress ${(v * 100).round()} percent',
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceHi,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: v,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: p.brandGradient,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    20,
                    AppSpacing.screenPadding,
                    40,
                  ),
                  children: [
                    Row(
                      children: [
                        IconTile(icon: a.icon, size: 52),
                        const SizedBox(width: 14),
                        DifficultyBadge(difficulty: a.difficulty),
                        const SizedBox(width: 10),
                        ReadingTime(minutes: a.readingTimeMinutes),
                      ],
                    ).entrance(context),
                    const SizedBox(height: 18),
                    Text(
                      a.title,
                      style: t.headline,
                    ).entrance(context, index: 1),
                    const SizedBox(height: 8),
                    Text(
                      a.subtitle,
                      style: t.dim(t.body),
                    ).entrance(context, index: 2),
                    const SizedBox(height: 24),
                    for (final (i, s) in a.sections.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: p.buttonGradient,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${i + 1}',
                                style: t.caption.copyWith(
                                  color: p.onPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.heading, style: t.title),
                                  const SizedBox(height: 8),
                                  Text(
                                    s.body,
                                    style: t.body.copyWith(height: 1.7),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).entrance(context, index: i + 3),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surfaceHi,
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: Row(
                        children: [
                          PhosphorIcon(
                            PhosphorIconsRegular.info,
                            size: 18,
                            color: p.textDim,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'For education only. This is not financial advice.',
                              style: t.dim(t.bodySmall),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.footer != null) ...[
                      const SizedBox(height: 20),
                      widget.footer!,
                    ],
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
