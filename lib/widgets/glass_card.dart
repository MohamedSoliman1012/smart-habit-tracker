import 'dart:ui';

import 'package:flutter/material.dart';

/// Approximation of Apple's "Liquid Glass" look:
///  - BackdropFilter blurs whatever is behind the card,
///  - a translucent fill lets the colours show through,
///  - a soft light border gives the glass edge.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.symmetric(vertical: 6),
    this.radius = 20,
  });
  final Widget child;
  final EdgeInsetsGeometry margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = (dark ? Colors.white : Colors.white).withValues(alpha: dark ? 0.08 : 0.45);
    final border = Colors.white.withValues(alpha: dark ? 0.18 : 0.7);
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: border, width: 1.2),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
