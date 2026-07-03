import 'package:flutter/material.dart';

enum CustomButtonVariant {
  filled,
  outlined,
  tonal,
  danger,
}

class CustomButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Widget? icon;
  final double height;
  final bool fullWidth;
  final CustomButtonVariant variant;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.height = 54,
    this.fullWidth = true,
    this.variant = CustomButtonVariant.filled,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  bool get _disabled => widget.onPressed == null || widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading)
          SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(
                widget.variant == CustomButtonVariant.outlined
                    ? theme.colorScheme.primary
                    : Colors.white,
              ),
            ),
          )
        else if (widget.icon != null)
          widget.icon!,
        if (widget.isLoading || widget.icon != null) const SizedBox(width: 10),
        Flexible(
          child: Text(
            widget.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final scale = _disabled
        ? 1.0
        : _isPressed
            ? 0.985
            : _isHovered
                ? 1.012
                : 1.0;

    return MouseRegion(
      cursor: _disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) {
        setState(() {
          _isHovered = false;
          _isPressed = false;
        });
      },
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: widget.fullWidth ? double.infinity : null,
          height: widget.height,
          child: _buildButton(child),
        ),
      ),
    );
  }

  Widget _buildButton(Widget child) {
    final onPressed = _disabled ? null : widget.onPressed;

    void onTapDown(_) {
      if (_disabled) return;
      setState(() => _isPressed = true);
    }

    void onTapUp(_) {
      if (_disabled) return;
      setState(() => _isPressed = false);
    }

    void onTapCancel() {
      if (_disabled) return;
      setState(() => _isPressed = false);
    }

    switch (widget.variant) {
      case CustomButtonVariant.outlined:
        return Listener(
          onPointerDown: onTapDown,
          onPointerUp: onTapUp,
          onPointerCancel: (_) => onTapCancel(),
          child: OutlinedButton(
            onPressed: onPressed,
            child: child,
          ),
        );

      case CustomButtonVariant.tonal:
        return Listener(
          onPointerDown: onTapDown,
          onPointerUp: onTapUp,
          onPointerCancel: (_) => onTapCancel(),
          child: FilledButton.tonal(
            onPressed: onPressed,
            child: child,
          ),
        );

      case CustomButtonVariant.danger:
        return Listener(
          onPointerDown: onTapDown,
          onPointerUp: onTapUp,
          onPointerCancel: (_) => onTapCancel(),
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: onPressed,
            child: child,
          ),
        );

      case CustomButtonVariant.filled:
        return Listener(
          onPointerDown: onTapDown,
          onPointerUp: onTapUp,
          onPointerCancel: (_) => onTapCancel(),
          child: FilledButton(
            onPressed: onPressed,
            child: child,
          ),
        );
    }
  }
}