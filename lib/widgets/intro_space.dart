import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:liquid_glass_native/liquid_glass_native.dart' as native_glass;

import 'package:flutter/foundation.dart';

import '../motion.dart';
import 'glass.dart';
import 'hold_light.dart';

class Flight {
  const Flight(this.time, this.entry, this.focus);
  final double time, entry;
  final Offset focus;
  double get pulse => math.pow(math.sin(time * math.pi), 2).toDouble();
  double get roll => .48 * math.sin(time * math.pi) - .35 * (1 - entry);
  double get depth => time * 2.75 + entry - 1;
  Offset get center => Offset(
    .5 + .32 * math.sin(time * 2.2) - focus.dx * .25 * pulse,
    .38 + .25 * math.sin(time * 3.4) - focus.dy * .23 * pulse,
  );

  Matrix4 pose(int station, Size box) {
    final d = station - time;
    final sign = station.isEven ? 1.0 : -1.0;
    final x = box.width * (sign * .83 * d + focus.dx * pulse * .66);
    final y =
        box.height * (-.52 * d + sign * .18 * pulse + focus.dy * pulse * .45);
    final zoom = math.pow(2.75, -d).toDouble() * (.35 + .65 * entry);
    return Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..setEntry(3, 2, -.00075)
      ..rotateZ(roll * .72 + sign * d * .63)
      ..rotateX(d * .92 + (1 - entry) * .7)
      ..rotateY(-sign * d * 1.18 - (1 - entry) * .9)
      ..scaleByDouble(zoom, zoom, 1, 1);
  }
}

class NightSky extends CustomPainter {
  const NightSky(this.camera, this.drift, {required this.dark});
  final bool dark;
  final Flight camera;
  final double drift;
  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s;
    final w = s.width, h = s.height;
    final base = camera.center;
    final eye = Offset(w * base.dx, h * base.dy);
    final beam = dark ? const Color(0xffc4ceff) : const Color(0xff7486c0);
    c.drawRect(
      rect,
      Paint()..color = dark ? const Color(0xff14172a) : const Color(0xfff4f5ff),
    );
    void glow(Offset p, double r, Color ink) {
      c.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(p, r, [ink, ink.withValues(alpha: 0)]),
      );
    }

    glow(
      eye + Offset(-w * .3, drift * 24),
      w * 1.28,
      dark ? const Color(0xff39466a) : const Color(0xffd7e5ff),
    );
    glow(
      Offset(w * .97, h * (.62 + .3 * math.sin(camera.depth))),
      w * .99,
      dark ? const Color(0xaa574c7d) : const Color(0xb0ded6f5),
    );
    glow(
      Offset(w * .38, h * 1.1),
      w * .88,
      dark ? const Color(0x704c659b) : const Color(0x99c3d3f6),
    );
    c.save();
    c.translate(eye.dx, eye.dy);
    c.rotate(camera.roll + drift * .036);
    final light = Paint()..style = PaintingStyle.stroke;
    for (var i = 0; i < 24; i++) {
      final f = i / 23;
      final y = (f - .5) * w;
      final bent = Path()
        ..moveTo(-w * 1.65, y - w * .52)
        ..cubicTo(
          -w * .34,
          w * (1.26 - f * .4),
          w * .55,
          -w * .85 + y + drift * 28,
          w * 1.5,
          w * (.25 + f),
        );
      light.shader = ui.Gradient.linear(
        Offset(-w * .85, 0),
        Offset(w * .85, 0),
        [
          const Color(0x00d0dbff),
          beam.withValues(alpha: .075 + .13 * f),
          const Color(0x65bdc6ff),
          const Color(0x00eae5ff),
        ],
        const [0, .36, .66, 1],
      );
      light.strokeWidth = i == 23 ? 1.45 : .48;
      c.drawPath(bent, light);
      if (i == 15) {
        c.drawPath(
          bent,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 28
            ..color = dark ? const Color(0x608ea5fa) : const Color(0xe0ffffff)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
        );
      }
    }
    final seed = math.Random(42);
    for (var i = 0; i < 108; i++) {
      final theta = seed.nextDouble() * math.pi * 2;
      final z = (seed.nextDouble() * 4 - camera.depth) % 4 + .28;
      final v =
          Offset(math.cos(theta) * w, math.sin(theta) * h) *
          (.26 + seed.nextDouble()) /
          z;
      final a = (.48 / z).clamp(.06, .67);
      c.drawLine(
        v,
        v * (1.001 + .09 * camera.pulse),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (2 / z).clamp(.6, 3.0)
          ..color = Colors.white.withValues(alpha: a),
      );
    }
    for (var i = 0; i < 6; i++) {
      final z = (i * .72 - camera.depth) % 4.32 + .24;
      final radius = w * .81 / z;
      c.save();
      c.rotate(i * 1.81 + camera.depth * .28);
      c.translate(radius * 1.6, 0);
      c.rotate(-.37);
      final shape = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * .56,
          height: radius * .78,
        ),
        Radius.circular(radius * .09),
      );
      c.drawRRect(shape, Paint()..color = beam.withValues(alpha: .035));
      c.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = beam.withValues(alpha: .14),
      );
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(NightSky old) =>
      old.dark != dark || old.camera != camera || old.drift != drift;
}

class FlightStation extends InheritedWidget {
  const FlightStation({
    super.key,
    required this.flat,
    required this.glass,
    required super.child,
  });
  final bool flat;
  final double glass;
  @override
  bool updateShouldNotify(FlightStation oldWidget) =>
      flat != oldWidget.flat || glass != oldWidget.glass;
}

class FlightPanel extends StatefulWidget {
  const FlightPanel({
    super.key,
    required this.child,
    this.selected = false,
    this.radius = 26,
    this.draggable = true,
  });
  final Widget child;
  final bool selected, draggable;
  final double radius;
  @override
  State<FlightPanel> createState() => _FlightPanelState();
}

class _FlightPanelState extends State<FlightPanel> {
  Offset _offset = Offset.zero;
  bool _dragging = false;
  void _return() {
    if (_dragging) {
      setState(() {
        _dragging = false;
        _offset = Offset.zero;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final glass = kLiquidGlass && !MediaQuery.highContrastOf(context);
    final station = context.dependOnInheritedWidgetOfExactType<FlightStation>();
    final native = glass && station?.flat == true;
    final radius = widget.radius;
    final selected = widget.selected;
    final corners = BorderRadius.circular(radius);
    final panel = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(
          color: selected
              ? scheme.primary
              : scheme.primary.withValues(alpha: glass ? .13 : .16),
          width: selected ? 1.8 : .8,
        ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: corners,
                color: glass
                    ? (dark ? const Color(0x365d679d) : const Color(0x55ffffff))
                    : selected
                    ? scheme.primaryContainer
                    : dark
                    ? const Color(0xff24283e)
                    : Colors.white,
              ),
            ),
          ),
          if (native)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: station!.glass,
                  child: native_glass.LiquidGlassContainer(
                    borderRadius: radius,
                    tint: selected
                        ? scheme.primary.withValues(alpha: .24)
                        : dark
                        ? const Color(0x20292e52)
                        : const Color(0x28ebefff),
                  ),
                ),
              ),
            ),
          widget.child,
        ],
      ),
    );
    if (!ios) return panel;
    final canDrag =
        widget.draggable && !MediaQuery.disableAnimationsOf(context);
    final surface = IosHoldLight(
      radius: radius,
      card: true,
      dragWhileHeld: canDrag,
      child: panel,
    );
    if (!canDrag) return surface;
    return GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => setState(() => _dragging = true),
      onLongPressMoveUpdate: (d) {
        final delta = d.offsetFromOrigin;
        setState(() => _offset = delta * (.72 / (1 + delta.distance / 78)));
      },
      onLongPressCancel: _return,
      onLongPressEnd: (_) => _return(),
      child: AnimatedContainer(
        duration: _dragging ? Duration.zero : const Duration(milliseconds: 410),
        curve: Motion.overshoot,
        transform: Matrix4.translationValues(_offset.dx, _offset.dy, 0),
        child: surface,
      ),
    );
  }
}
