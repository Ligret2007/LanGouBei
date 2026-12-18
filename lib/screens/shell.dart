import 'package:flutter/material.dart';

import '../app_state.dart';
import '../motion.dart';
import '../widgets/glass.dart';
import 'more_screen.dart';
import 'quant_screen.dart';
import 'reflect_screen.dart';
import 'study_screen.dart';

class Shell extends StatefulWidget {
  final AppState state;

  const Shell({super.key, required this.state});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  final GlobalKey<ReflectScreenState> _reflectKey = GlobalKey<ReflectScreenState>();

  void _select(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    // 从「知新」清掉的错题，切到「反思」时要同步
    if (i == 1) _reflectKey.currentState?.refreshIfStale();
  }

  Widget _page(int i) {
    return switch (i) {
      0 => StudyScreen(state: widget.state),
      1 => ReflectScreen(key: _reflectKey, state: widget.state),
      2 => QuantScreen(state: widget.state),
      _ => MoreScreen(state: widget.state),
    };
  }

  @override
  Widget build(BuildContext context) {
    // 当前页放最上层，其余页在下面待命：切页时新页从一侧滑入、旧页向反侧淡出。
    // 四页都一直装着（不清状态），只是非当前页不响应触摸、不进语义树。
    final order = <int>[for (var i = 0; i < 4; i++) if (i != _index) i, _index];

    return Scaffold(
      body: Stack(
        children: [
          for (final i in order)
            _TabLayer(
              // 必须带 key：切页时当前页会被提到最上层（顺序变了），
              // 没有 key 的话 Flutter 按位置复用元素，整页会被当成换了控件直接替换，
              // 过渡动画就不会跑。
              key: ValueKey(i),
              active: i == _index,
              // 整屏平移：被选中的回到原位，其余的推到屏幕外一整屏
              // （左页推到左边、右页推到右边），两页同向滑动像翻页
              offset: i == _index ? Offset.zero : Offset(i < _index ? -1.0 : 1.0, 0),
              child: RepaintBoundary(child: _page(i)),
            ),
        ],
      ),
      // 底栏：两套材质共用同一组入口与行为。
      // - iOS：浮动玻璃胶囊（不贴底，距安全区 12）
      // - 其他平台：整宽普通底栏
      bottomNavigationBar: kLiquidGlass
          ? _GlassNavBar(selectedIndex: _index, onSelected: _select)
          : _PlainNavBar(selectedIndex: _index, onSelected: _select),
    );
  }
}

/// 四个入口的顺序与文案（两套底栏共用）
const List<({IconData icon, IconData selectedIcon, String label})> _kNavItems = [
  (icon: Icons.bolt_outlined, selectedIcon: Icons.bolt, label: '知新'),
  (icon: Icons.history_edu_outlined, selectedIcon: Icons.history_edu, label: '反思'),
  (icon: Icons.insights_outlined, selectedIcon: Icons.insights, label: '量化'),
  (icon: Icons.tune_outlined, selectedIcon: Icons.tune, label: '更多'),
];

/// 普通材质底栏（安卓）：整宽、贴底、白底，和改版前一致
class _PlainNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _PlainNavBar({required this.selectedIndex, required this.onSelected});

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
              for (var i = 0; i < _kNavItems.length; i++)
                Expanded(
                  child: _NavItem(
                    item: _kNavItems[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                    showLabel: true,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 液态玻璃浮动胶囊底栏（iOS）：左右留白、距安全区 12、高 60
class _GlassNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _GlassNavBar({required this.selectedIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    // 上下各 12 的透明留白：胶囊本身不贴底、不贴内容
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom > 0 ? 8 : 16,
        top: 8,
      ),
      child: SizedBox(
        height: 60,
        child: GlassSurface(
          radius: 30,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              for (var i = 0; i < _kNavItems.length; i++)
                Expanded(
                  child: _NavItem(
                    item: _kNavItems[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                    showLabel: false,
                    glass: true,
                    dark: dark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 一个入口：图标 + 文案；玻璃模式下选中项带一个“液滴”指示器
class _NavItem extends StatelessWidget {
  final ({IconData icon, IconData selectedIcon, String label}) item;
  final bool selected;
  final VoidCallback onTap;
  final bool showLabel;
  final bool glass;
  final bool dark;

  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
    this.showLabel = true,
    this.glass = false,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    final label = selected ? FontWeight.w700 : FontWeight.w500;

    final icon = AnimatedScale(
      scale: selected ? 1.06 : 1.0,
      duration: Motion.fade,
      curve: Motion.standard,
      child: Icon(selected ? item.selectedIcon : item.icon, size: 24, color: color),
    );

    final content = glass
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: Motion.fade,
                curve: Motion.standard,
                width: selected ? 34 : 28,
                height: selected ? 34 : 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? (dark
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.85))
                      : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: icon,
              ),
              const SizedBox(height: 2),
              Text(item.label, style: TextStyle(fontSize: 11, fontWeight: label, color: color)),
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 4),
              if (showLabel)
                Text(item.label, style: TextStyle(fontSize: 12, fontWeight: label, color: color)),
            ],
          );

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: content,
      ),
    );
  }
}

/// 一页内容：整屏横向平移——切走时推向一侧，切回时从同侧滑回。
/// 不做淡入淡出，两页同时滑动，接缝处拼成"翻过去"的画面。
class _TabLayer extends StatelessWidget {
  final bool active;
  final Offset offset;
  final Widget child;

  const _TabLayer({super.key, required this.active, required this.offset, required this.child});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: AnimatedSlide(
          offset: offset,
          duration: Motion.page,
          curve: Motion.emphasized,
          // 不在前台的页面暂停自己的动画，省电
          child: TickerMode(enabled: active, child: child),
        ),
      ),
    );
  }
}
