import 'package:flutter/material.dart';

class AnimatedCartBadge extends StatelessWidget {
  final int itemCount;
  final IconData icon;
  final Color backgroundColor;

  const AnimatedCartBadge({
    super.key,
    required this.itemCount,
    required this.icon,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(itemCount),
      tween: Tween(begin: 0.75, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.elasticOut,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Badge(
        isLabelVisible: itemCount > 0,
        backgroundColor: backgroundColor,
        label: Text('$itemCount'),
        child: Icon(icon),
      ),
    );
  }
}
