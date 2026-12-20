import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../motion.dart';

class WordTapScope extends InheritedWidget {
  const WordTapScope({super.key, required super.child});
  @override
  bool updateShouldNotify(WordTapScope oldWidget) => false;
}

Widget iosHold(
  Widget child, {
  double radius = 100,
  bool card = false,
  Color? color,
}) => defaultTargetPlatform == TargetPlatform.iOS
    ? IosHoldLight(radius: radius, card: card, color: color, child: child)
    : child;

class IosHoldLight extends StatefulWidget {
  const IosHoldLight({
    super.key,
    required this.child,
    this.radius = 100,
    this.color,
    this.card = false,
    this.dragWhileHeld = false,
  });
  final Widget child;
  final double radius;
  final Color? color;
  final bool card;
  final bool dragWhileHeld;
  @override
  State<IosHoldLight> createState() => _IosHoldLightState();
}

class _IosHoldLightState extends State<IosHoldLight>
    with TickerProviderStateMixin {
  static final _claimed = Expando<bool>();
  late final _glow = AnimationController(vsync: this);
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);
  late final _motion = Listenable.merge([_scale, _glow]);
  Timer? _delay;
  int? _pointer;
  Offset _origin = Offset.zero;
  Alignment _spot = Alignment.center;
  bool _reduced = false;
  bool _held = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) _scale.value = 1;
  }

  void _down(PointerDownEvent e) {
    final event = e.original ?? e;
    if (_claimed[event] == true) return;
    _claimed[event] = true;
    if (_pointer != null) return;
    final size = context.size!;
    if (size.isEmpty) return;
    _pointer = e.pointer;
    _origin = e.position;
    _spot = Alignment(
      (2 * e.localPosition.dx / size.width - 1).clamp(-1.0, 1.0),
      (2 * e.localPosition.dy / size.height - 1).clamp(-1.0, 1.0),
    );
    if (!_reduced) {
      _scale.animateTo(
        widget.card ? .985 : .964,
        duration: Motion.press,
        curve: Motion.compress,
      );
    }
    _delay = Timer(const Duration(milliseconds: 180), () {
      _held = true;
      if (!_reduced) {
        _scale.animateTo(
          widget.card ? 1.012 : 1.026,
          duration: Motion.settle,
          curve: Motion.overshoot,
        );
      }
      _glow.animateTo(
        1,
        duration: _reduced ? Duration.zero : const Duration(milliseconds: 210),
        curve: Motion.standard,
      );
    });
  }

  void _release(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _delay?.cancel();
    if (e is PointerUpEvent &&
        !_held &&
        !_reduced &&
        (e.position - _origin).distance <= 12) {
      iosTapPulse(
        context,
        radius: widget.radius,
        color: widget.color,
        point: _spot,
      );
    }
    _pointer = null;
    _held = false;
    if (!_reduced) {
      _scale.animateTo(1, duration: Motion.settle, curve: Motion.overshoot);
    }
    if (_glow.value > 0 || _glow.isAnimating) {
      _glow.animateBack(
        0,
        duration: _reduced ? Duration.zero : const Duration(milliseconds: 440),
        curve: const Cubic(.24, .12, .26, 1),
      );
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _scale.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return widget.child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color =
        widget.color ??
        (dark ? const Color(0xffb2c2ff) : const Color(0xff788bdb));
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerUp: _release,
      onPointerCancel: _release,
      onPointerMove: (e) {
        if (_held && widget.dragWhileHeld) return;
        if ((e.position - _origin).distance >
            (widget.card || !_held ? 12 : 54)) {
          _release(e);
        }
      },
      child: AnimatedBuilder(
        animation: _motion,
        child: widget.child,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: CustomPaint(
            foregroundPainter: _glow.value == 0
                ? null
                : _Halo(
                    color: color,
                    radius: widget.radius,
                    point: _spot,
                    light: _glow.value,
                    dark: dark,
                    spread: _held || _reduced ? 0 : 1 - _glow.value,
                  ),
            child: child,
          ),
        ),
      ),
    );
  }
}

void iosTapPulse(
  BuildContext context, {
  double radius = 100,
  Color? color,
  Alignment point = Alignment.center,
  Rect? bounds,
}) {
  if (defaultTargetPlatform != TargetPlatform.iOS ||
      !context.mounted ||
      MediaQuery.disableAnimationsOf(context)) {
    return;
  }
  final wordTap = context.getInheritedWidgetOfExactType<WordTapScope>() != null;
  final overlay = Overlay.maybeOf(context);
  final box = context.findRenderObject();
  if (overlay == null ||
      box is! RenderBox ||
      !box.attached ||
      !box.hasSize ||
      box.size.isEmpty) {
    return;
  }
  final rect = bounds ?? Offset.zero & box.size;
  final matrix = box.getTransformTo(overlay.context.findRenderObject())
    ..translateByDouble(rect.left, rect.top, 0, 1);
  final dark = Theme.of(context).brightness == Brightness.dark;
  final tint =
      color ?? (dark ? const Color(0xffb2c2ff) : const Color(0xff788bdb));
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 0,
      top: 0,
      width: rect.width,
      height: rect.height,
      child: IgnorePointer(
        child: Transform(
          transform: matrix,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: wordTap ? 235 : 510),
            onEnd: () {
              entry.remove();
              entry.dispose();
            },
            builder: (_, t, _) {
              final rise = const Interval(
                0,
                .14,
                curve: Curves.easeOut,
              ).transform(t);
              final fade = const Interval(
                .14,
                1,
                curve: Cubic(.24, .12, .26, 1),
              ).transform(t);
              return CustomPaint(
                key: const ValueKey('ios-tap-pulse'),
                painter: _Halo(
                  color: tint,
                  radius: radius,
                  point: point,
                  dark: dark,
                  light: rise * (1 - fade) * (wordTap ? .68 : 1),
                  spread: (1.22 * fade + .09 * rise) * (wordTap ? .68 : 1),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
}

class _Halo extends CustomPainter {
  const _Halo({
    required this.color,
    required this.radius,
    required this.point,
    required this.light,
    required this.dark,
    required this.spread,
  });
  final Color color;
  final double radius, light, spread;
  final Alignment point;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rim = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius),
    ).scaleRadii();
    final stroke = Paint()..style = PaintingStyle.stroke;
    canvas.drawRRect(
      rim.inflate(4 * spread),
      stroke
        ..strokeWidth = 6 + 5 * spread
        ..color = color.withValues(alpha: light * (dark ? .65 : .50))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + 9 * spread),
    );
    canvas.drawRRect(
      rim.deflate(.8).inflate(3 * spread),
      stroke
        ..strokeWidth = 1.6 + spread * 2
        ..color = Color.lerp(
          color,
          Colors.white,
          .6,
        )!.withValues(alpha: .92 * light)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, .55 + 5 * spread),
    );
    canvas.drawRRect(
      rim,
      Paint()
        ..shader = RadialGradient(
          center: point,
          radius: 1.1 + spread,
          colors: [
            Colors.white.withValues(alpha: light * (dark ? .16 : .22)),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
  }

  @override
  bool? hitTest(Offset position) => false;
  @override
  bool shouldRepaint(_Halo old) =>
      old.light != light ||
      old.spread != spread ||
      old.point != point ||
      old.color != color ||
      old.dark != dark ||
      old.radius != radius;
}
