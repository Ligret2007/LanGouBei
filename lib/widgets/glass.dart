import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart';

import '../motion.dart';

/// 只切换材质，不改变尺寸、交互或路由。原生组件只用于系统警告框。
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
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: () => Navigator.pop(ctx, a.id),
              child: Text(a.label),
            )
          else
            TextButton(
              onPressed: () => Navigator.pop(ctx, a.id),
              child: Text(a.label),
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

/// 阴影在裁剪之外；磨砂、斜向光泽和边缘高光都限制在同一轮廓内。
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
                  color: shade.withValues(alpha: dark ? .23 : .075),
                  blurRadius: 22,
                  offset: const Offset(0, 7),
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
    final content = Padding(padding: padding, child: child);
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

/// 使用 Flutter 的按钮语义、焦点和键盘交互，避免滑动时跨平台视图重新合成。
class GlassAction extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  const GlassAction({
    super.key,
    required this.child,
    required this.onPressed,
    this.color,
    this.minHeight = 52,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  });

  @override
  State<GlassAction> createState() => _GlassActionState();
}

class _GlassActionState extends State<GlassAction> {
  final _states = WidgetStatesController();
  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = widget.onPressed == null
        ? scheme.surfaceContainerHigh
        : widget.color;
    final ink = fill == null
        ? scheme.primary
        : fill.computeLuminance() > .28
        ? const Color(0xff101520)
        : Colors.white;
    return ValueListenableBuilder(
      valueListenable: _states,
      child: _Surface(
        corners: BorderRadius.circular(100),
        elevated: true,
        fill: fill,
        tint: fill,
        child: TextButton(
          statesController: _states,
          onPressed: widget.onPressed,
          style: TextButton.styleFrom(
            minimumSize: Size(widget.minHeight, widget.minHeight),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            foregroundColor: ink,
            padding: widget.padding,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            shape: const StadiumBorder(),
          ),
          child: widget.child,
        ),
      ),
      builder: (context, states, child) {
        final down = states.contains(WidgetState.pressed);
        return AnimatedScale(
          scale: down ? .965 : 1,
          duration: Motion.duration(context, down ? Motion.press : Motion.fade),
          curve: down ? Motion.compress : Motion.snap,
          child: child,
        );
      },
    );
  }
}
