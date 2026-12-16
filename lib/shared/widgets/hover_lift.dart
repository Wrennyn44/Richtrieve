import 'package:flutter/material.dart';

class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.onTap,
    this.liftY = -2.0,
    this.pressScale = 0.96,
    this.hoverColor,
    this.hoverShadow,
    this.borderRadius = BorderRadius.zero,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double liftY;
  final double pressScale;
  final Color? hoverColor;
  final List<BoxShadow>? hoverShadow;
  final BorderRadius borderRadius;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: (!reduceMotion && _pressed) ? widget.pressScale : 1.0,
          duration: duration,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(
              0,
              (!reduceMotion && _hovered) ? widget.liftY : 0,
              0,
            ),
            decoration: BoxDecoration(
              color: _hovered ? widget.hoverColor : null,
              borderRadius: widget.borderRadius,
              boxShadow: (!reduceMotion && _hovered)
                  ? widget.hoverShadow
                  : null,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
