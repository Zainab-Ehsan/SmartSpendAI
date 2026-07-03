import 'package:flutter/material.dart';

class AppCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? foregroundColor;
  final Color? borderColor;
  final Gradient? gradient;
  final double radius;
  final double? width;
  final double? height;
  final bool showShadow;
  final bool animate;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.color,
    this.foregroundColor,
    this.borderColor,
    this.gradient,
    this.radius = 24,
    this.width,
    this.height,
    this.showShadow = true,
    this.animate = true,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final surfaceColor = widget.color ??
        (isDark
            ? const Color(0xFF111827)
            : const Color(0xFFF1F5F9)); // changed from pure white

    final effectiveForegroundColor = widget.foregroundColor ??
        (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A));

    final borderColor = widget.borderColor ??
        (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1));

    final shadowColor = isDark
        ? Colors.black.withOpacity(0.30)
        : const Color(0xFF0F172A).withOpacity(0.08);

    final scale = !widget.animate
        ? 1.0
        : _isPressed
            ? 0.985
            : _isHovered && widget.onTap != null
                ? 1.01
                : 1.0;

    return MouseRegion(
      cursor: widget.onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) {
        if (!widget.animate) return;
        setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (!widget.animate) return;
        setState(() {
          _isHovered = false;
          _isPressed = false;
        });
      },
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: widget.width,
          height: widget.height,
          margin: widget.margin,
          decoration: BoxDecoration(
            color: widget.gradient == null ? surfaceColor : null,
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: _isHovered && widget.onTap != null
                  ? colorScheme.primary.withOpacity(0.32)
                  : borderColor,
              width: 0.9,
            ),
            boxShadow: widget.showShadow
                ? [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: _isHovered && widget.onTap != null ? 30 : 22,
                      offset: Offset(
                        0,
                        _isHovered && widget.onTap != null ? 14 : 10,
                      ),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(widget.radius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(widget.radius),
              splashColor: colorScheme.primary.withOpacity(0.08),
              highlightColor: colorScheme.primary.withOpacity(0.04),
              onTapDown: widget.onTap == null
                  ? null
                  : (_) {
                      if (!widget.animate) return;
                      setState(() => _isPressed = true);
                    },
              onTapCancel: widget.onTap == null
                  ? null
                  : () {
                      if (!widget.animate) return;
                      setState(() => _isPressed = false);
                    },
              onTapUp: widget.onTap == null
                  ? null
                  : (_) {
                      if (!widget.animate) return;
                      setState(() => _isPressed = false);
                    },
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: effectiveForegroundColor,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(
                    color: effectiveForegroundColor,
                  ),
                  child: Padding(
                    padding: widget.padding,
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}