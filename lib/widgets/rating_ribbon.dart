import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/word.dart';
import '../theme.dart';
import 'glass.dart';
import 'hold_light.dart';
import 'word_stage.dart';

const _revealText = '点击卡片 / 显示释义';
const _choices = [
  (rating: Rating.unknown, label: '不认识', color: kBad),
  (rating: Rating.fuzzy, label: '模糊', color: kWarn),
  (rating: Rating.know, label: '认识', color: kGood),
];

class RatingRibbon extends StatefulWidget {
  const RatingRibbon({
    super.key,
    required this.revealed,
    required this.onReveal,
    required this.onRate,
    this.review = false,
    this.confirm = false,
  });
  final bool revealed, review, confirm;
  final VoidCallback onReveal;
  final ValueChanged<Rating> onRate;
  @override
  State<RatingRibbon> createState() => _RatingRibbonState();
}

class _RatingRibbonState extends State<RatingRibbon>
    with SingleTickerProviderStateMixin {
  late final _phase = AnimationController(vsync: this, value: 1);
  late bool _split = widget.revealed;
  late bool _showConfirm = widget.confirm;
  late double _start = _split ? 1 : 0;
  bool _animate = false;
  Rating? _origin;
  int _anchor = -1;
  double get _u =>
      (_split ? WordMotion.division : WordMotion.union).transform(_phase.value);
  double get _progress => lerpDouble(_start, _split ? 1 : 0, _u)!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate =
        defaultTargetPlatform == TargetPlatform.iOS &&
        !MediaQuery.disableAnimationsOf(context);
    if (!_animate) _phase.value = 1;
  }

  @override
  void didUpdateWidget(RatingRibbon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revealed == _split) return;
    _start = _split ? _progress : (_anchor >= 0 ? 0 : _progress);
    _split = widget.revealed;
    if (_split) {
      _showConfirm = widget.confirm;
      _origin = null;
    }
    _anchor = switch (_origin) {
      Rating.unknown => 0,
      Rating.know => widget.review ? 1 : 2,
      Rating.fuzzy => 1,
      _ => -1,
    };
    final distance = _split ? 1 - _start : _start;
    if (!_animate || distance < .001) {
      _phase.value = 1;
      return;
    }
    _phase.duration = Duration(
      milliseconds:
          ((_split ? WordMotion.open : WordMotion.close).inMilliseconds *
                  math.sqrt(distance))
              .round(),
    );
    _phase.forward(from: 0);
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  void _rate(Rating answer) {
    if (!mounted || !widget.revealed || _origin != null) return;
    _origin = answer;
    widget.onRate(answer);
  }

  @override
  Widget build(BuildContext context) {
    final choices = widget.review ? [_choices.first, _choices.last] : _choices;
    final scale = MediaQuery.textScalerOf(context);
    final h = math.max(52.0, scale.scale(16) * 1.35 + 22);
    final split = widget.revealed;
    return WordTapScope(
      child: LayoutBuilder(
        builder: (context, box) {
          final gap = box.maxWidth < 320 ? 6.0 : 10.0;
          final cell =
              (box.maxWidth - gap * (choices.length - 1)) / choices.length;
          Widget button(String text, VoidCallback tap, [Color? color]) =>
              GlassAction(
                onPressed: tap,
                color: color,
                minHeight: h,
                glow: defaultTargetPlatform != TargetPlatform.android,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              );
          final controls = split
              ? Row(
                  children: [
                    for (final entry in choices.indexed) ...[
                      if (entry.$1 != 0) SizedBox(width: gap),
                      Expanded(
                        child: button(
                          entry.$2.label,
                          () => _rate(entry.$2.rating),
                          entry.$2.color,
                        ),
                      ),
                    ],
                  ],
                )
              : button(_revealText, widget.onReveal);
          final row = SizedBox(width: box.maxWidth, height: h, child: controls);
          final confirm = Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: box.maxWidth,
              child: GlassAction(
                onPressed: () => _rate(Rating.confirm),
                color: kActionPrimary,
                glow: defaultTargetPlatform != TargetPlatform.android,
                child: const Text('确定认识（直接加入已掌握）', textAlign: TextAlign.center),
              ),
            ),
          );
          if (!_animate) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [if (split && widget.confirm) confirm, row],
            );
          }
          return AnimatedBuilder(
            animation: _phase,
            child: row,
            builder: (context, child) {
              final p = _progress;
              final covering = !split && _anchor >= 0;
              final live = _phase.value == 1;
              final revealAlpha = _ease(.81, 1, split ? p : _u);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_showConfirm && (split || !live))
                    IgnorePointer(
                      ignoring: !split || p < .38,
                      child: Opacity(
                        opacity: _ease(.22, .84, p),
                        child: confirm,
                      ),
                    ),
                  SizedBox(
                    height: h,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: revealAlpha,
                          alwaysIncludeSemantics: true,
                          child: child,
                        ),
                        if (!live)
                          Positioned.fill(
                            child: GestureDetector(
                              excludeFromSemantics: true,
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (tap) {
                                if (split && p >= .30) {
                                  final i =
                                      ((tap.localPosition.dx + gap / 2) /
                                              (cell + gap))
                                          .floor()
                                          .clamp(0, choices.length - 1);
                                  iosTapPulse(
                                    context,
                                    color: choices[i].color,
                                    bounds: Rect.fromLTWH(
                                      i * (cell + gap),
                                      context.size!.height - h,
                                      cell,
                                      h,
                                    ),
                                  );
                                  _rate(choices[i].rating);
                                } else if (!split && _u > .32) {
                                  iosTapPulse(
                                    context,
                                    bounds: Rect.fromLTWH(
                                      0,
                                      context.size!.height - h,
                                      box.maxWidth,
                                      h,
                                    ),
                                  );
                                  widget.onReveal();
                                }
                              },
                              child: IgnorePointer(
                                child: Opacity(
                                  opacity: 1 - revealAlpha,
                                  child: CustomPaint(
                                    key: const ValueKey('rating-liquid'),
                                    painter: _Drops(
                                      covering ? _start : p,
                                      covering ? _u : 0,
                                      _anchor,
                                      gap,
                                      choices,
                                      Theme.of(context).colorScheme,
                                      scale,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

typedef _Option = ({Rating rating, String label, Color color});
double _ease(double a, double b, double t) {
  final u = ((t - a) / (b - a)).clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

class _Drops extends CustomPainter {
  const _Drops(
    this.p,
    this.cover,
    this.anchor,
    this.gap,
    this.choices,
    this.scheme,
    this.scaler,
  );
  final double p, cover, gap;
  final int anchor;
  final List<_Option> choices;
  final ColorScheme scheme;
  final TextScaler scaler;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, r = h / 2;
    final n = choices.length;
    final stride = (w + gap) / n;
    final seams = [for (int i = 1; i < n; i++) i * stride - gap / 2];
    final attraction =
        math.min(3.0, gap * .30) *
        _ease(.01, .17, cover) *
        (1 - _ease(.17, .52, cover));
    double pull(int index) => (anchor - index).sign * attraction;
    const cut = .59;
    final path = Path();
    final stops = [0.0, ...seams, w];
    final dark = scheme.brightness == Brightness.dark;
    final opening = gap * (1.48 * _ease(cut, .78, p) - .48 * _ease(.78, 1, p));
    if (p >= cut) {
      for (int i = 0; i < n; i++) {
        final a = stops[i] + (i == 0 ? 0 : opening / 2);
        final b = stops[i + 1] - (i == n - 1 ? 0 : opening / 2);
        path.addRRect(
          RRect.fromLTRBR(a + pull(i), 0, b + pull(i), h, Radius.circular(r)),
        );
      }
    } else {
      final v = _ease(0, cut, p), y = r * v;
      final radius = math.min(r, stride * .29);
      final neck = 1 - _ease(.45, 1, v);
      final k = radius * .34 * neck;
      final shoulder = y * (.45 + .55 * neck);
      path.moveTo(r, 0);
      for (final x in seams) {
        path.lineTo(x - radius, 0);
        path.cubicTo(x - radius * .45, 0, x - k, shoulder, x, y);
        path.cubicTo(x + k, shoulder, x + radius * .45, 0, x + radius, 0);
      }
      path.lineTo(w - r, 0);
      path.arcToPoint(Offset(w - r, h), radius: Radius.circular(r));
      for (final x in seams.reversed) {
        path.lineTo(x + radius, h);
        path.cubicTo(x + radius * .45, h, x + k, h - shoulder, x, h - y);
        path.cubicTo(x - k, h - shoulder, x - radius * .45, h, x - radius, h);
      }
      path.lineTo(r, h);
      path.arcToPoint(Offset(r, 0), radius: Radius.circular(r));
      path.close();
    }
    final rect = Offset.zero & size;
    final colors = <Color>[], locations = <double>[];
    for (int i = 0; i < n; i++) {
      final tint = Color.alphaBlend(
        choices[i].color.withValues(
          alpha: (dark ? .19 : .24) * _ease(.03, .85, p),
        ),
        dark ? const Color(0xff303136) : scheme.surface,
      );
      final feather = math.min(
        stride * .21,
        math.max(.2, stride * (1 - p) * .26),
      );
      colors.addAll([tint, tint]);
      locations.addAll([
        (stops[i] + feather) / w,
        (stops[i + 1] - feather) / w,
      ]);
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: colors,
          stops: locations,
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: dark ? .065 : .36),
            Colors.white.withValues(alpha: 0),
            scheme.primary.withValues(alpha: .06),
          ],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = Colors.white.withValues(alpha: dark ? .16 : .86),
    );
    void label(String text, double x, double width, double alpha) {
      if (alpha <= 0) return;
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        maxLines: 1,
        textScaler: scaler,
        text: TextSpan(
          text: text,
          style: AppStyle.action.copyWith(
            fontWeight: FontWeight.w700,
            color: scheme.onSurface.withValues(alpha: alpha),
          ),
        ),
      )..layout();
      final s = math.min(1.0, math.max(0.0, width - 12) / painter.width);
      canvas.save();
      canvas.translate(x, r);
      canvas.scale(s);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
      painter.dispose();
    }

    label(_revealText, w / 2, w, 1 - _ease(.04, .32, p));
    for (int i = 0; i < n; i++) {
      final a = stops[i] + (i == 0 ? 0 : opening / 2),
          b = stops[i + 1] - (i == n - 1 ? 0 : opening / 2);
      final fade = anchor == i
          ? _ease(0, .09, cover)
          : _ease(.08, .23 + .095 * (anchor - i).abs(), cover);
      label(
        choices[i].label,
        (a + b) / 2 + pull(i),
        b - a,
        _ease(.24, .56, p) * (1 - fade),
      );
    }
    if (cover > 0) {
      final start = anchor * stride;
      final end = start + stride - gap;
      final growth = 1 - math.pow(1 - _ease(0, .84, cover), 1.32).toDouble();
      final a = start * (1 - growth);
      final b = end + (w - end) * growth;
      final face = RRect.fromLTRBR(a, 0, b, h, Radius.circular(r));
      final neutral = dark ? const Color(0xff303136) : scheme.surface;
      final opacity = _ease(0, .09, cover);
      final tint = Color.alphaBlend(
        choices[anchor].color.withValues(
          alpha: (dark ? .21 : .26) * (1 - _ease(.46, .9, cover)),
        ),
        neutral,
      );
      canvas.drawRRect(face, Paint()..color = tint.withValues(alpha: opacity));
      canvas.drawRRect(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: opacity * (dark ? .09 : .38)),
              Colors.white.withValues(alpha: 0),
              scheme.primary.withValues(alpha: .055 * opacity),
            ],
          ).createShader(rect),
      );
      canvas.drawRRect(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Colors.white.withValues(
            alpha: opacity * (dark ? .21 : .88),
          ),
      );
      label(
        choices[anchor].label,
        (a + b) / 2,
        b - a,
        opacity * (1 - _ease(.08, .36, cover)),
      );
      label(_revealText, (a + b) / 2, b - a, _ease(.55, .83, cover));
    }
  }

  @override
  bool shouldRepaint(_Drops old) =>
      old.p != p ||
      old.cover != cover ||
      old.anchor != anchor ||
      old.scheme != scheme ||
      old.scaler != scaler ||
      old.choices.length != choices.length;
}
