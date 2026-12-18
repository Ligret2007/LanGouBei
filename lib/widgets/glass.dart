import 'dart:ui' show ImageFilter;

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

/// 弹窗：iOS 26+ 用原生 UIAlertController 的玻璃样式（native_liquid_glass 的
/// LiquidGlassAlert），其它平台继续用普通 AlertDialog。
///
/// [actions] 里每一项都返回一个 id 字符串，用户点了哪个按钮就返回哪个；
/// 取消或直接关掉则返回 null。这样调用方不用关心底层是原生还是 Material。
Future<String?> showGlassDialog({
  required BuildContext context,
  required String title,
  required String message,
  required List<({String id, String label, bool destructive})> actions,
}) async {
  if (kNativeGlassAvailable) {
    final result = await LiquidGlassAlert.show(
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
    return result;
  }
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        for (final a in actions)
          if (a.destructive)
            FilledButton(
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

/// iOS 26+ 的玻璃底部弹窗容器：半透明毛玻璃 + 顶部圆角 + 抓取条。
/// 用在「高考年份」滚轮、词库操作这类需要在弹窗里放 Flutter 控件的场景。
/// 非玻璃平台上退化成普通纯色底，布局一样。
class GlassSheetFrame extends StatelessWidget {
  final Widget child;

  const GlassSheetFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;

    if (!kNativeGlassAvailable) {
      return Material(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Material(
          color: (dark ? scheme.surface : Colors.white).withValues(alpha: dark ? 0.62 : 0.78),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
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
///
/// 做成 StatefulWidget 是为了让 [LiquidGlassTabBar] 的入参（items / 回调 / 样式）
/// 引用保持稳定：页面 setState 时这些值虽然相等，但如果每次 build 都重新造列表和闭包，
/// 会给原生 platform view 造成无谓的 diff。这里只在必要时重建。
class GlassTabBar extends StatefulWidget {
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
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar> {
  /// 原生底栏的 items 列表只按内容重建，避免每次 build 都给 platform view 传新列表。
  /// 同时用稳定的回调（drop 到同一实例），让包内的 didUpdateWidget 判定为「没变化」。
  List<LiquidGlassTabItem>? _nativeItems;
  String? _lastSig;
  late final ValueChanged<int> _onSelected;

  /// 切换期间临时抑制玻璃：页面在滑，原生玻璃每帧都在采样移动中的画面，会闪。
  /// 包文档要求在「同一路由内的切换」手动包一层 suppress/unsuppress。
  int _suppressDepth = 0;

  @override
  void initState() {
    super.initState();
    _onSelected = _handleSelected;
  }

  void _handleSelected(int i) {
    if (kNativeGlassAvailable) {
      _suppressDepth++;
      NativeLiquidGlassLifecycle.suppressGlassEffects();
      Future<void>.delayed(const Duration(milliseconds: 420), () {
        if (!mounted) return;
        _suppressDepth--;
        if (_suppressDepth <= 0) {
          _suppressDepth = 0;
          NativeLiquidGlassLifecycle.unsuppressGlassEffects();
        }
      });
    }
    widget.onSelected(i);
  }

  @override
  void dispose() {
    if (_suppressDepth > 0) {
      NativeLiquidGlassLifecycle.unsuppressGlassEffects();
    }
    super.dispose();
  }

  List<LiquidGlassTabItem> _buildNativeItems() {
    final sig = [for (final i in widget.items) '${i.label}|${i.sfSymbol}|${i.selectedSfSymbol}'].join(';');
    if (_nativeItems != null && _lastSig == sig) return _nativeItems!;
    _lastSig = sig;
    _nativeItems = [
      for (final item in widget.items)
        LiquidGlassTabItem(
          label: item.label,
          icon: NativeLiquidGlassIcon.sfSymbol(item.sfSymbol),
          selectedIcon: NativeLiquidGlassIcon.sfSymbol(item.selectedSfSymbol),
        ),
    ];
    return _nativeItems!;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (!kLiquidGlass) {
      return _PlainNavBar(
        selectedIndex: widget.selectedIndex,
        onSelected: widget.onSelected,
        items: widget.items,
      );
    }

    final nativeItems = _buildNativeItems();
    // 原生底栏：不要用 key 绑 selectedIndex，否则每次切换都会重建 platform view。
    // 外面包一层 RepaintBoundary，把原生视图的合成和页面内容分开：
    // 翻到下一个词时页面局部重绘，不会连带把底栏的 platform view 一起重建/抖动。
    return RepaintBoundary(
      child: LiquidGlassTabBar(
        key: const ValueKey('langobei-native-tab-bar'),
        currentIndex: widget.selectedIndex,
        onTabSelected: _onSelected,
        items: nativeItems,
        height: 72,
        iconSize: 19,
        labelTextStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        selectedItemColor: scheme.primary,
        showLabels: true,
        // 横向铺满：automatic 在 iOS 上把四项挤在中间一小段，
        // 图标和文字叠在一起（之前看到的重叠就是这么来的）。
        iosItemPositioning: LiquidGlassTabBarItemPositioning.fill,
      ),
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

/// 可透出底层（网格背景）的玻璃卡片。主界面的单词卡、量化页的统计卡用它；
/// 内容列表里的普通卡片仍然用 SurfaceCard（纯白、不透明）。
///
/// iOS 26+ 用真实 BackdropFilter 模糊 + 半透明着色 + 高光描边，
/// 其它平台用同样的半透明底但没有模糊（省电，观感也一致）。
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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    final base = tint ?? scheme.primary;

    final content = Padding(padding: padding, child: child);

    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? [
                Colors.white.withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.04),
              ]
            : [
                Colors.white.withValues(alpha: 0.88),
                Colors.white.withValues(alpha: 0.66),
              ],
      ),
      border: Border.all(
        color: dark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.92),
        width: 1,
      ),
      boxShadow: elevated
          ? [
              BoxShadow(
                color: Color.alphaBlend(
                  base.withValues(alpha: dark ? 0.07 : 0.05),
                  Colors.black.withValues(alpha: dark ? 0.30 : 0.06),
                ),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ]
          : null,
    );

    // 模糊层和着色层分开：BackdropFilter 不裁剪时模糊整个区域（含边角），
    // 着色/描边/阴影再按圆角裁。若把 DecoratedBox 放进 BackdropFilter 里，
    // 圆角外的模糊就没了，四角会出现「硬边玻璃」。
    Widget body = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: decoration,
          child: content,
        ),
      ),
    );

    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: body),
    );
  }
}