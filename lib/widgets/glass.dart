import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart';

/// 材质开关。
///
/// - iOS 26+：用 native_liquid_glass 的原生 UIKit 玻璃控件（真玻璃，不是画出来的）；
/// - 安卓 / iOS 26 以下 / 桌面：普通 Material 版本，布局与交互动线完全相同；
/// - 调试时可用 `--dart-define=LANGOBEI_GLASS=true|false` 强制切换。
///
/// 注意：Android / web / desktop 上，原生玻璃控件会渲染成空的 SizedBox，
/// 所以这里必须始终走 `kLiquidGlass` 分支，不能直接把原生控件丢给安卓。
bool get kLiquidGlass {
  const override = String.fromEnvironment('LANGOBEI_GLASS');
  if (const bool.hasEnvironment('LANGOBEI_GLASS')) {
    // 手动指定时：只有 iOS 才可能用原生玻璃；其它平台一律走普通版
    return override == 'true' && defaultTargetPlatform == TargetPlatform.iOS;
  }
  return defaultTargetPlatform == TargetPlatform.iOS &&
      NativeLiquidGlassUtils.supportsLiquidGlass;
}

/// iOS 26 原生玻璃的可用性（含手动开关），普通底栏与玻璃底栏共用这一判断
bool get kNativeGlassAvailable => kLiquidGlass;

/// 玻璃大圆角：iOS 26 的悬浮层圆角普遍在 26–28。
const double kGlassRadius = 28;

/// 给非玻璃兜底用的普通半透明胶囊（仅当原生控件不可用时才会出现）。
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
    final base = color ?? theme.colorScheme.primary;
    final body = Container(
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: theme.colorScheme.surface.withValues(alpha: 0.92),
        border: Border.all(color: base.withValues(alpha: 0.25), width: 1),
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

/// 非 iOS 26+ 兜底的普通内容卡片/胶囊（不透明）。
/// 保留名字，旧页面用它的地方不用动。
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
    final box = Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.35 : 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: content,
    );
    if (onTap == null) return box;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: box);
  }
}

/// 给按钮用的玻璃胶囊：本身不模糊（贴在内容上方没有可透的东西），
/// 用“半透明白 + 高光边 + 轻阴影”取得和玻璃一致的观感，且更省电。
/// 注意：原生 LiquidGlassButton 里不要再套这个，避免玻璃叠玻璃。
class GlassButtonPill extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final double height;
  final double radius;

  const GlassButtonPill({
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

/// 一个底部导航项（两套材质共用）
class GlassTabItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// iOS SF Symbol 名（原生玻璃底栏用）
  final String sfSymbol;
  final String selectedSfSymbol;

  const GlassTabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.sfSymbol,
    required this.selectedSfSymbol,
  });
}

/// 原生玻璃底栏（iOS 26+）：真正的 UITabBarController，带系统玻璃、选中动画、无障碍。
/// 非 iOS 26+ 返回普通 Material 底栏，保证布局一致。
class GlassTabBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<GlassTabItem> items;

  const GlassTabBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (!kLiquidGlass) {
      return _PlainNavBar(
        selectedIndex: selectedIndex,
        onSelected: onSelected,
        items: items,
      );
    }

    // 原生底栏：不要用 key 绑 selectedIndex，否则每次切换都会重建 platform view
    return LiquidGlassTabBar(
      key: const ValueKey('langobei-native-tab-bar'),
      currentIndex: selectedIndex,
      onTabSelected: onSelected,
      items: [
        for (final item in items)
          LiquidGlassTabItem(
            label: item.label,
            icon: NativeLiquidGlassIcon.sfSymbol(item.sfSymbol),
            selectedIcon: NativeLiquidGlassIcon.sfSymbol(item.selectedSfSymbol),
          ),
      ],
      height: 64,
      iconSize: 24,
      labelTextStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      selectedItemColor: scheme.primary,
      showLabels: true,
    );
  }
}

/// 普通 Material 底栏（安卓 / 旧 iOS / 强制关闭玻璃）
class _PlainNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<GlassTabItem> items;

  const _PlainNavBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5), width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavItem(
                    item: items[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final GlassTabItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    final label = selected ? FontWeight.w700 : FontWeight.w500;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.06 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: Icon(selected ? item.selectedIcon : item.icon, size: 24, color: color),
            ),
            const SizedBox(height: 4),
            Text(item.label, style: TextStyle(fontSize: 12, fontWeight: label, color: color)),
          ],
        ),
      ),
    );
  }
}
