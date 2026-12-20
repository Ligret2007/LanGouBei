import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'glass.dart';

abstract final class WordMotion {
  static const turn = Duration(milliseconds: 620);
  static const arrival = Duration(milliseconds: 540);
  static const open = Duration(milliseconds: 660);
  static const close = Duration(milliseconds: 610);
  static const rotation = Cubic(.37, .08, .34, 1);
  static const division = Cubic(.30, .12, .31, 1);
  static const union = Cubic(.28, .18, .32, 1);
}

class WordStage extends StatefulWidget {
  const WordStage({super.key, required this.child});
  final Widget child;
  static void landed(BuildContext context) {
    context.findAncestorStateOfType<_WordStageState>()?._launch(context);
  }

  @override
  State<WordStage> createState() => _WordStageState();
}

class _WordStageState extends State<WordStage>
    with SingleTickerProviderStateMixin {
  final _random = math.Random();
  late final _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late final _meteor = _Meteor(_flight);
  bool _enabled = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        kLiquidGlass &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.highContrastOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_enabled && _flight.isAnimating) _flight.value = 1;
  }

  void _launch(BuildContext cardContext) {
    if (!_enabled) return;
    final card = cardContext.findRenderObject();
    final stage = context.findRenderObject();
    if (card is! RenderBox ||
        stage is! RenderBox ||
        !card.hasSize ||
        !stage.hasSize) {
      return;
    }
    final corner = card.localToGlobal(
      card.size.bottomLeft(Offset.zero),
      ancestor: stage,
    );
    if (!corner.isFinite || !(Offset.zero & stage.size).contains(corner)) {
      return;
    }
    final scale = _random.nextDouble();
    _meteor.origin =
        corner +
        Offset(_random.nextDouble() * 8 - 4, _random.nextDouble() * 8 - 4);
    _meteor.radius = 1.08 + .72 * scale;
    _meteor.tail = 216 + 76 * scale;
    _flight.forward(from: 0);
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_enabled)
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _meteor)),
          ),
        ),
      widget.child,
    ],
  );
}

class _Meteor extends CustomPainter {
  _Meteor(this.clock) : super(repaint: clock);
  final Animation<double> clock;
  double radius = 1.44, tail = 254;
  Offset origin = Offset.zero;
  @override
  void paint(Canvas canvas, Size size) {
    if (clock.value <= 0 || clock.value >= 1 || size.isEmpty) return;
    const angle = -math.pi / 4;
    final direction = Offset.fromDirection(angle);
    final exit = math.min(
      (size.width - origin.dx) / direction.dx,
      -origin.dy / direction.dy,
    );
    final distance = (exit + tail + radius) * clock.value;
    final length = math.min(distance, tail);
    final head = origin + direction * distance;
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(angle);
    canvas.drawPath(
      Path()
        ..moveTo(-length, 0)
        ..cubicTo(
          -length * .67,
          -radius * .05,
          -length * .33,
          -radius * .64,
          0,
          -radius,
        )
        ..arcToPoint(Offset(0, radius), radius: Radius.circular(radius))
        ..cubicTo(
          -length * .33,
          radius * .64,
          -length * .67,
          radius * .05,
          -length,
          0,
        )
        ..close(),
      Paint()..color = Colors.white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Meteor old) => old.clock != clock;
}
