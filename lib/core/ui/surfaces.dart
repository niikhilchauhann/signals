import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';

import '/config/theme/design_constants.dart';
import '/config/theme/theme_context.dart';
import 'motion.dart';
import 'visuals.dart';

/// Full-screen page background with the theme's top glow.
///
/// Always fills the screen, so short pages never show a bare strip below.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(color: p.bg),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: p.backgroundGradient),
        child: SizedBox.expand(child: child),
      ),
    );
  }
}

/// The standard card: surface fill, hairline border, rounded corners.
///
/// * [glow] adds a soft colored shadow (use for hero or highlighted cards).
/// * [gradientBorder] draws the brand gradient as the border.
/// * [onTap] makes it pressable with a scale animation and haptic tick.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? glow;
  final bool gradientBorder;
  final Color? color;
  final double radius;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.onTap,
    this.glow,
    this.gradientBorder = false,
    this.color,
    this.radius = AppRadius.card,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final borderRadius = BorderRadius.circular(radius);

    Widget card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: gradientBorder
            ? BorderRadius.circular(radius - 1.2)
            : borderRadius,
        border: gradientBorder ? null : Border.all(color: p.border),
      ),
      child: child,
    );

    if (gradientBorder) {
      card = Container(
        padding: const EdgeInsets.all(1.2),
        decoration: BoxDecoration(
          gradient: p.brandGradient,
          borderRadius: borderRadius,
        ),
        child: card,
      );
    }

    card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: glow != null ? p.glow(glow!) : p.cardShadow,
      ),
      child: card,
    );

    return onTap == null ? card : PressableScale(onTap: onTap, child: card);
  }
}

/// Rounded square holding a colored two-tone icon.
///
/// * default: soft tint of [color] behind the icon.
/// * [filled]: a gradient of [color] with a white icon, for primary actions.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  final bool filled;

  const IconTile({
    super.key,
    required this.icon,
    this.color,
    this.size = 40,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.primaryText;
    final radius = BorderRadius.circular(size * 0.32);
    return Container(
      width: size,
      height: size,
      decoration: filled
          ? BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                colors: p.isDark
                    ? [c, Color.lerp(c, Colors.black, 0.38)!]
                    : [Color.lerp(c, Colors.white, 0.18)!, c],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: c.withValues(alpha: p.isDark ? 0.35 : 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            )
          : BoxDecoration(color: p.tint(c), borderRadius: radius),
      child: PhosphorIcon(
        icon,
        color: filled ? Colors.white : c,
        size: size * 0.54,
        duotoneSecondaryOpacity: filled ? 0.35 : 0.28,
      ),
    );
  }
}

/// Section title with optional subtitle and trailing action ("See all").
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Accent? accent;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.accent,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          IconTile(
            icon: icon!,
            color: iconColor ?? accent?.of(context.palette),
            size: 36,
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.title),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: t.dim(t.bodySmall)),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(48, 36),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel!),
                const SizedBox(width: 2),
                const PhosphorIcon(PhosphorIconsBold.caretRight, size: 18),
              ],
            ),
          ),
      ],
    );
  }
}

/// One option in an [AppChipBar].
class ChipOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ChipOption(this.value, this.label, {this.icon});
}

/// Horizontally scrolling single-select chips with an animated selection.
class AppChipBar<T> extends StatelessWidget {
  final List<ChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  const AppChipBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenPadding,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final o = options[i];
          final isSelected = o.value == selected;
          final fg = isSelected ? p.onPrimary : p.textDim;
          return Semantics(
            selected: isSelected,
            button: true,
            child: PressableScale(
              onTap: () => onSelected(o.value),
              child: AnimatedContainer(
                duration: Motion.of(context, Motion.medium),
                curve: Motion.emphasized,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: isSelected ? p.buttonGradient : null,
                  color: isSelected ? null : p.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill + 10),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : p.border,
                  ),
                  boxShadow: isSelected
                      ? p.glow(p.primary, strength: 0.6)
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (o.icon != null) ...[
                      PhosphorIcon(o.icon, size: 16, color: fg),
                      const SizedBox(width: 6),
                    ],
                    Text(o.label, style: t.label.copyWith(color: fg)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Rounded search input with a clear button.
class AppSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: context.type.body,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const PhosphorIcon(PhosphorIconsBold.magnifyingGlass),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: const PhosphorIcon(PhosphorIconsBold.x),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
      ),
    );
  }
}

/// Top bar for pushed screens: back button, title, optional subtitle and a
/// trailing action.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// Shown between the back button and the title, e.g. a [StockLogo].
  final Widget? leading;

  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        8,
        AppSpacing.screenPadding,
        8,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: PressableScale(
              onTap: () => Navigator.maybePop(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.border),
                ),
                child: PhosphorIcon(
                  PhosphorIconsBold.arrowLeft,
                  size: 20,
                  color: p.text,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: t.dim(t.caption),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A card title with a small colored icon tile in front.
class IconTitle extends StatelessWidget {
  final IconData icon;
  final String text;
  final Accent accent;
  final TextStyle? style;

  const IconTitle(
    this.icon,
    this.text, {
    super.key,
    this.accent = Accent.violet,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconTile(icon: icon, color: accent.of(context.palette), size: 30),
        const SizedBox(width: 10),
        Flexible(child: Text(text, style: style ?? context.type.title)),
      ],
    );
  }
}
