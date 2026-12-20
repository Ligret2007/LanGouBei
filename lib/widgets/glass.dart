import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart';
import 'package:liquid_glass_native/liquid_glass_native.dart' as native_glass;

import '../motion.dart';
import 'hold_light.dart';
import '../theme.dart' show AppStyle, kActionPrimary, kWarn;

bool get kLiquidGlass =>
    defaultTargetPlatform == TargetPlatform.iOS &&
    const bool.fromEnvironment('LANGOBEI_GLASS', defaultValue: true) &&
    NativeLiquidGlassUtils.supportsLiquidGlass;
bool get kNativeGlassAvailable => kLiquidGlass;
const kGlassRadius = 28.0;

Future<String?> showGlassDialog({
  required BuildContext context,
  required String title,
  required String message,
  required List<({String id, String label, bool destructive})> actions,
}) async {
  if (kNativeGlassAvailable) {
    return LiquidGlassAlert.show(
      context: context,
      title: title,
      message: message,
      actions: [
        for (final a in actions)
          LiquidGlassAlertAction(
            id: a.id,
            title: a.label,
            isDestructive: a.destructive,
          ),
      ],
    );
  }
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(message),
      actions: [
        for (final a in actions)
          if (a.destructive)
            iosHold(
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: () => Navigator.pop(ctx, a.id),
                child: Text(a.label),
              ),
            )
          else
            iosHold(
              TextButton(
                onPressed: () => Navigator.pop(ctx, a.id),
                child: Text(a.label),
              ),
            ),
      ],
    ),
  );
}

class GlassSheetFrame extends StatelessWidget {
  final Widget child;
  const GlassSheetFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Surface(
      corners: const BorderRadius.vertical(top: Radius.circular(28)),
      elevated: false,
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 5,
                margin: const EdgeInsets.only(top: 9),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({
    required this.child,
    required this.corners,
    required this.elevated,
    this.tint,
    this.fill,
  });
  final Widget child;
  final BorderRadius corners;
  final bool elevated;
  final Color? tint;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final glass = kLiquidGlass && !MediaQuery.highContrastOf(context);
    final base = fill ?? scheme.surface;
    final shade = tint ?? const Color(0xff16264b);
    Widget layer = DecoratedBox(
      decoration: BoxDecoration(
        color: glass ? null : base,
        gradient: glass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    base,
                    Colors.white,
                    fill != null
                        ? .10
                        : dark
                        ? .11
                        : 0,
                  )!.withValues(alpha: .94),
                  base.withValues(
                    alpha: fill != null
                        ? .90
                        : dark
                        ? .68
                        : .56,
                  ),
                  Color.lerp(
                    base,
                    tint ?? scheme.primary,
                    fill != null ? 0 : .045,
                  )!.withValues(alpha: .82),
                ],
              )
            : null,
      ),
      child: child,
    );
    if (glass) {
      layer = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: layer,
      );
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: shade.withValues(alpha: dark ? .20 : .055),
                  blurRadius: 22,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(
          width: .9,
          color: glass
              ? Colors.white.withValues(
                  alpha: fill != null
                      ? .42
                      : dark
                      ? .2
                      : .94,
                )
              : scheme.outlineVariant.withValues(alpha: fill != null ? 0 : .65),
        ),
      ),
      child: ClipRRect(borderRadius: corners, child: layer),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final bool elevated;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = kGlassRadius,
    this.tint,
    this.elevated = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      width: double.infinity,
      child: Padding(padding: padding, child: child),
    );
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final scheme = Theme.of(context).colorScheme;
      return IosHoldLight(
        radius: radius,
        color: tint,
        card: true,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: elevated
                ? [
                    BoxShadow(
                      color: (tint ?? const Color(0xff16264b)).withValues(
                        alpha: scheme.brightness == Brightness.dark
                            ? .23
                            : .075,
                      ),
                      blurRadius: 22,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          child: native_glass.LiquidGlassCard(
            borderRadius: radius,
            padding: EdgeInsets.zero,
            tint: tint,
            onTap: onTap,
            child: content,
          ),
        ),
      );
    }
    return _Surface(
      corners: BorderRadius.circular(radius),
      tint: tint,
      elevated: elevated,
      child: onTap == null
          ? content
          : Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}

class GlassAction extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final bool glow;
  const GlassAction({
    super.key,
    required this.child,
    required this.onPressed,
    this.color,
    this.minHeight = 52,
    this.glow = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  });

  @override
  State<GlassAction> createState() => _GlassActionState();
}

class _GlassActionState extends State<GlassAction> {
  final _states = WidgetStatesController();
  Offset _dragOffset = Offset.zero;
  bool _pointerDown = false;

  void _pointerEvent(PointerEvent event) {
    if (event is PointerDownEvent) {
      setState(() {
        _pointerDown = true;
        _dragOffset = Offset.zero;
      });
    } else if (event is PointerMoveEvent && _pointerDown) {
      final delta = event.delta;
      setState(() {
        _dragOffset = Offset(
          (_dragOffset.dx + delta.dx * .22).clamp(-8.0, 8.0),
          (_dragOffset.dy + delta.dy * .22).clamp(-6.0, 6.0),
        );
      });
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      setState(() {
        _pointerDown = false;
        _dragOffset = Offset.zero;
      });
    }
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    if (kNativeGlassAvailable && widget.onPressed != null) {
      final ink = dark ? Colors.white : const Color(0xff151820);
      final tint = widget.color == null
          ? null
          : dark
          ? Color.lerp(widget.color, Colors.black, .28)!
          : widget.color;
      return IosHoldLight(
        color: widget.color,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _pointerEvent,
          onPointerMove: _pointerEvent,
          onPointerUp: _pointerEvent,
          onPointerCancel: _pointerEvent,
          child: AnimatedContainer(
            duration: Motion.duration(
              context,
              _pointerDown ? Motion.press : Motion.settle,
            ),
            curve: _pointerDown ? Motion.compress : Motion.overshoot,
            transform: Matrix4.identity()
              ..translateByDouble(_dragOffset.dx, _dragOffset.dy, 0, 1),
            transformAlignment: Alignment.center,
            child: Semantics(
              button: true,
              enabled: true,
              onTap: widget.onPressed,
              child: native_glass.LiquidGlassContainer(
                tint: tint?.withValues(alpha: .43),
                borderRadius: 100,
                onPressed: widget.onPressed,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: widget.minHeight),
                  child: Padding(
                    padding: widget.padding,
                    child: Center(
                      child: DefaultTextStyle.merge(
                        style: AppStyle.action.copyWith(color: ink),
                        child: IconTheme.merge(
                          data: IconThemeData(color: ink),
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final ink = widget.color == null || widget.color == kActionPrimary
        ? scheme.primary
        : Color.lerp(
            widget.color,
            dark ? Colors.white : Colors.black,
            dark
                ? .36
                : widget.color == kWarn
                ? .44
                : .29,
          )!;
    final fill = widget.onPressed == null
        ? scheme.surfaceContainerHigh
        : widget.color?.withValues(alpha: dark ? .17 : .105);
    final action = ValueListenableBuilder(
      valueListenable: _states,
      child: _Surface(
        corners: BorderRadius.circular(100),
        elevated: widget.glow,
        fill: fill,
        tint: widget.color,
        child: TextButton(
          statesController: _states,
          onPressed: widget.onPressed,
          style: TextButton.styleFrom(
            minimumSize: Size(widget.minHeight, widget.minHeight),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            foregroundColor: ink,
            padding: widget.padding,
            textStyle: AppStyle.action,
            shape: const StadiumBorder(),
          ),
          child: widget.child,
        ),
      ),
      builder: (context, states, child) {
        final down = states.contains(WidgetState.pressed);
        return AnimatedScale(
          scale: down ? .95 : 1,
          duration: Motion.duration(
            context,
            down ? Motion.press : Motion.settle,
          ),
          curve: down ? Motion.compress : Motion.overshoot,
          child: child,
        );
      },
    );
    return widget.onPressed == null ||
            defaultTargetPlatform == TargetPlatform.android
        ? action
        : iosHold(action, color: widget.color);
  }
}
