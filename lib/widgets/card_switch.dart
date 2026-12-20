import 'package:flutter/material.dart';

import '../motion.dart';

class CardSwitch extends StatelessWidget {
  final Widget child;

  const CardSwitch({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: Motion.content,
      switchInCurve: Motion.enter,
      switchOutCurve: Motion.exit,
      transitionBuilder: (child, anim) {
        final scale = Tween<double>(begin: 0.97, end: 1.0).animate(anim);
        final slide = Tween<Offset>(
          begin: const Offset(0.26, 0),
          end: Offset.zero,
        ).animate(anim);
        return RepaintBoundary(
          child: FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: slide,
              child: ScaleTransition(scale: scale, child: child),
            ),
          ),
        );
      },
      child: child,
    );
  }
}
