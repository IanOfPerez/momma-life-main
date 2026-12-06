import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/admin_colors.dart';

enum BadgeVariant {
  defaultVariant,
  secondary,
  destructive,
  outline,
  ghost,
  link,
}

class Badge extends StatelessWidget {
  final BadgeVariant variant;
  final Widget? leading;
  final Widget? trailing;
  final String? label;
  final TextStyle? style;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double? radius;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final MainAxisSize mainAxisSize;

  const Badge({
    super.key,
    this.variant = BadgeVariant.defaultVariant,
    this.leading,
    this.trailing,
    this.label,
    this.style,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    this.radius,
    this.backgroundColor,
    this.foregroundColor,
    this.mainAxisSize = MainAxisSize.min,
  }) : assert(leading != null || trailing != null || label != null,
            'Badge requires at least one child or a label');

  @override
  Widget build(BuildContext context) {
    final resolved = _resolveColors(context);

    final children = <Widget>[
      ?leading,
      if (label != null)
        Text(
          label!,
          softWrap: true,
          overflow: TextOverflow.visible,
          style: style ??
              GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: resolved.foreground,
              ),
        ),
      ?trailing,
    ];

    final content = children.length == 1
        ? children.first
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                children[i],
              ],
            ],
          );

    return _BadgeContainer(
      onTap: onTap,
      decoration: BoxDecoration(
        color: resolved.background,
        borderRadius: BorderRadius.circular(radius ?? 12),
        border: resolved.border,
      ),
      padding: padding,
      mainAxisSize: mainAxisSize,
      child: content,
    );
  }

  _BadgeColors _resolveColors(BuildContext context) {
    Color background;
    Color foreground;
    Border? border;

    switch (variant) {
      case BadgeVariant.defaultVariant:
        background = AdminColors.primary;
        foreground = Colors.white;
        break;
      case BadgeVariant.secondary:
        background = const Color(0xFFF0E6E2);
        foreground = AdminColors.textSecondary;
        break;
      case BadgeVariant.destructive:
        background = AdminColors.errorBg;
        foreground = AdminColors.error;
        break;
      case BadgeVariant.outline:
        background = Colors.transparent;
        foreground = AdminColors.textPrimary;
        border = Border.all(color: AdminColors.border);
        break;
      case BadgeVariant.ghost:
        background = Colors.transparent;
        foreground = AdminColors.textSecondary;
        break;
      case BadgeVariant.link:
        background = Colors.transparent;
        foreground = AdminColors.primary;
        break;
    }

    return _BadgeColors(
      background: backgroundColor ?? background,
      foreground: foregroundColor ?? foreground,
      border: border,
    );
  }
}

class _BadgeContainer extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BoxDecoration decoration;
  final EdgeInsetsGeometry padding;
  final MainAxisSize mainAxisSize;

  const _BadgeContainer({
    required this.child,
    required this.decoration,
    required this.padding,
    required this.mainAxisSize,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = DecoratedBox(
      decoration: decoration,
      child: Padding(padding: padding, child: child),
    );

    Widget body;
    if (mainAxisSize == MainAxisSize.max) {
      body = SizedBox(width: double.infinity, child: content);
    } else {
      body = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: content,
      );
    }
    if (onTap == null) return body;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: body,
    );
  }
}

class _BadgeColors {
  final Color background;
  final Color foreground;
  final Border? border;

  const _BadgeColors({
    required this.background,
    required this.foreground,
    this.border,
  });
}
