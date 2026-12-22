import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '/config/theme/design_constants.dart';
import '/config/theme/theme_context.dart';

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
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: p.tint(p.primaryText),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: p.primaryText),
            ),
            const SizedBox(height: 16),
            Text(title, style: t.titleSmall, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message,
              style: t.dim(t.bodySmall),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
