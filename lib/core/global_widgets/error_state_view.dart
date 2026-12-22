import 'package:flutter/material.dart';

import '/config/theme/app_colors.dart';
import '/config/theme/app_text_theme.dart';
import '/core/errors/app_exception.dart';

/// Explains why data failed to load, with an optional retry button.
///
/// Use instead of an empty list when a request fails, so users can tell
/// "nothing here" apart from "couldn't load".
class ErrorStateView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  /// Smaller card layout for use inside a scrolling page section.
  final bool compact;

  const ErrorStateView({
    super.key,
    required this.error,
    this.onRetry,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (title, message) = describeError(error);
    final isMissingKey =
        error is AppException &&
        (error as AppException).kind == AppErrorKind.missingKey;
    final icon = isMissingKey ? Icons.key_off_rounded : Icons.cloud_off_rounded;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: compact ? 32 : 56, color: AppColors.grey),
        SizedBox(height: compact ? 8 : 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextTheme.size16Bold.copyWith(color: AppColors.darkGrey),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextTheme.size14Normal.copyWith(color: AppColors.darkGrey),
        ),
        if (onRetry != null) ...[
          SizedBox(height: compact ? 8 : 16),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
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
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: content,
    );
  }
}
