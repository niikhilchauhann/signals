import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';

import '/config/theme/design_constants.dart';
import '/config/theme/theme_context.dart';
import '/core/errors/app_exception.dart';
import '/core/ui/visuals.dart';

/// Explains why data failed to load, with an optional retry button.
///
/// Use instead of an empty list when a request fails, so users can tell
/// "nothing here" apart from "couldn't load".
class ErrorStateView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  /// Card layout for use inside a scrolling page section.
  final bool compact;

  const ErrorStateView({
    super.key,
    required this.error,
    this.onRetry,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final (title, message) = describeError(error);
    final isMissingKey =
        error is AppException &&
        (error as AppException).kind == AppErrorKind.missingKey;
    final icon = isMissingKey
        ? PhosphorIconsDuotone.key
        : PhosphorIconsDuotone.cloudSlash;
    final color = isMissingKey ? p.warn : p.loss;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact && !isMissingKey)
          const AppLottie(Art.offline, size: 130)
        else
          Container(
            width: compact ? 48 : 64,
            height: compact ? 48 : 64,
            decoration: BoxDecoration(
              color: p.tint(color),
              shape: BoxShape.circle,
            ),
            child: PhosphorIcon(icon, size: compact ? 24 : 30, color: color),
          ),
        SizedBox(height: compact ? 10 : 14),
        Text(title, textAlign: TextAlign.center, style: t.titleSmall),
        const SizedBox(height: 6),
        Text(message, textAlign: TextAlign.center, style: t.dim(t.bodySmall)),
        if (onRetry != null) ...[
          SizedBox(height: compact ? 6 : 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const PhosphorIcon(PhosphorIconsBold.arrowsClockwise),
            label: const Text('Try again'),
          ),
        ],
      ],
    );

    if (!compact) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(24), child: content),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: p.border),
      ),
      child: content,
    );
  }
}
