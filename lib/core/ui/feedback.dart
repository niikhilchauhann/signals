import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '/config/theme/design_constants.dart';
import '/config/theme/theme_context.dart';
import 'surfaces.dart';
import 'visuals.dart';

/// Shimmering placeholder block shown while content loads.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.chip,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: p.surfaceHi,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    if (context.reduceMotion) return box;
    return Shimmer.fromColors(
      baseColor: p.surfaceHi,
      highlightColor: p.isDark
          ? Color.lerp(p.surfaceHi, p.text, 0.08)!
          : Color.lerp(p.surfaceHi, Colors.white, 0.7)!,
      child: box,
    );
  }
}

/// A column of card-shaped skeletons, for lists that are loading.
class SkeletonList extends StatelessWidget {
  final int count;
  final double itemHeight;
  final EdgeInsetsGeometry padding;

  const SkeletonList({
    super.key,
    this.count = 4,
    this.itemHeight = 88,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenPadding,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Padding(
        padding: padding,
        child: Column(
          children: [
            for (var i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.itemGap),
                child: SkeletonBox(height: itemHeight, radius: AppRadius.card),
              ),
          ],
        ),
      ),
    );
  }
}

/// Friendly message for a list with nothing in it.
class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final Art? art;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateView({
    super.key,
    required this.icon,
    this.art,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (art != null)
              AppLottie(art!, size: 150)
            else
              IconTile(icon: icon, size: 72),
            const SizedBox(height: 12),
            Text(title, style: t.titleSmall, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message,
              style: t.dim(t.bodySmall),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const PhosphorIcon(PhosphorIconsBold.plus, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A short celebration: success tick over confetti, a title, a message and
/// a Done button. Use for milestones such as a filled order or a passed quiz.
Future<void> showCelebration(
  BuildContext context, {
  required String title,
  required String message,
  Art art = Art.success,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final t = context.type;
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const AppLottie(Art.confetti, size: 170, repeat: false),
                    AppLottie(art, size: 110, repeat: false),
                  ],
                ),
              ),
              Text(title, style: t.title, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(
                message,
                style: t.dim(t.bodySmall),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
