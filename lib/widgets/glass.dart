import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// 强制材质模式的编译期开关：
/// - 没给 `--dart-define=LANGOBEI_GLASS=...`：按平台判断（iOS 用玻璃）；
/// - 给 true：所有平台都用玻璃；
/// - 给 false：所有平台都用普通材质。
/// 这样在安卓模拟器上也能预览 iOS 的玻璃效果，不用改代码。
bool get kLiquidGlass => const bool.hasEnvironment('LANGOBEI_GLASS')
    ? const bool.fromEnvironment('LANGOBEI_GLASS')
    : defaultTargetPlatform == TargetPlatform.iOS;

/// 玻璃大圆角：iOS 26 的悬浮层圆角普遍在 26–28。
const double kGlassRadius = 28;

/// 玻璃的“折射感”来自由上到下的两层高光：顶部内亮边 + 底部外亮边，
/// 再叠一条沿对角线的极淡白渐变。
class GlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final bool elevated;
  final bool interactive;
  final VoidCallback? onTap;
  final Clip clipBehavior;

  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.radius = kGlassRadius,
    this.elevated = true,
    this.interactive = false,
    this.onTap,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final content = padding == null ? child : Padding(padding: padding!, child: child);

    if (!kLiquidGlass) {
      final plain = Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
          boxShadow: elevated
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.35 : 0.06),
                    blurRadius: elevated ? 18 : 0,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: content,
      );
      if (onTap == null) return plain;
      return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: plain);
    }

    final scheme = theme.colorScheme;
    // 白底不透明度：浅色 0.78，深色 0.58（深色下太实会失去玻璃感）
    final fill = dark
        ? Color.alphaBlend(Colors.black.withValues(alpha: 0.58), scheme.surface)
        : Color.alphaBlend(Colors.white.withValues(alpha: 0.78), scheme.surface);
    final borderColor = dark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.white.withValues(alpha: 0.70);

    final blurred = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: clipBehavior,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: elevated ? 26 : 18,
          sigmaY: elevated ? 26 : 18,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor, width: 1),
          ),
          // 渐变：从顶部高光到底部略暗，模拟玻璃受光后的薄厚变化
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: dark ? 0.16 : 0.34),
                dark ? Colors.black.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.10),
              ],
            ),
          ),
          child: content,
        ),
      ),
    );

    if (onTap == null) return blurred;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: blurred,
      ),
    );
  }
}

/// 给按钮用的玻璃胶囊：本身不模糊（贴在内容上方没有可透的东西），
/// 用“半透明白 + 高光边 + 轻阴影”取得和玻璃一致的观感，且更省电。
class GlassPill extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final double height;
  final double radius;

  const GlassPill({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.height = 52,
    this.radius = 26,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final base = color ?? theme.colorScheme.primary;

    final body = Container(
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: dark
            ? Color.alphaBlend(base.withValues(alpha: 0.22), const Color(0xFF1B1C1F))
            : Colors.white.withValues(alpha: 0.82),
        border: Border.all(
          color: dark ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.85),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: base.withValues(alpha: dark ? 0.18 : 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: body,
      ),
    );
  }
}
