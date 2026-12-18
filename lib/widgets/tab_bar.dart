import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'glass.dart';

class TabDestination {
  const TabDestination(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// 底栏外框不参与转场。坐标从每一格的中心计起，供页面和指示块共同使用。
class GlassTabBar extends StatefulWidget {
  const GlassTabBar({
    super.key,
    required this.items,
    required this.position,
    required this.onSelected,
    required this.onScrub,
    required this.onRelease,
  });
  final List<TabDestination> items;
  final Animation<double> position;
  final ValueChanged<int> onSelected;
  final ValueChanged<double> onScrub;
  final ValueChanged<int?> onRelease;

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = widget.items.length;
    final scaledLabel = MediaQuery.textScalerOf(context).scale(12);
    final largeLabel = scaledLabel.clamp(11.0, 22.0);
    final baseHeight = (38 + (largeLabel - 12) * 1.25).clamp(38.0, 52.0);
    final labelFont = largeLabel.clamp(11.0, 14.0);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: RepaintBoundary(
        child: GlassCard(
          radius: 48,
          padding: const EdgeInsets.all(5),
          child: SizedBox(
            height: baseHeight + largeLabel * 1.15,
            child: LayoutBuilder(
              builder: (context, box) {
                final cell = box.maxWidth / count;
                final rtl = Directionality.of(context) == TextDirection.rtl;
                double pageAt(double x) =>
                    ((rtl ? box.maxWidth - x : x) / cell - .5).clamp(
                      0.0,
                      count - 1.0,
                    );
                return GestureDetector(
                  key: const ValueKey('tab-track'),
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  dragStartBehavior: DragStartBehavior.down,
                  onHorizontalDragStart: (d) {
                    setState(() => _dragging = true);
                    widget.onScrub(pageAt(d.localPosition.dx));
                  },
                  onHorizontalDragUpdate: (d) =>
                      widget.onScrub(pageAt(d.localPosition.dx)),
                  onHorizontalDragEnd: (d) {
                    setState(() => _dragging = false);
                    final speed = (d.primaryVelocity ?? 0) * (rtl ? -1 : 1);
                    final nudge = (speed * .045 / cell).clamp(-.26, .26);
                    widget.onRelease(
                      (widget.position.value + nudge).round().clamp(
                        0,
                        count - 1,
                      ),
                    );
                  },
                  onHorizontalDragCancel: () {
                    if (!_dragging) return;
                    setState(() => _dragging = false);
                    widget.onRelease(widget.position.value.round());
                  },
                  onTapUp: (d) => widget.onSelected(
                    ((rtl
                                ? box.maxWidth - d.localPosition.dx
                                : d.localPosition.dx) /
                            cell)
                        .floor()
                        .clamp(0, count - 1),
                  ),
                  child: AnimatedBuilder(
                    animation: widget.position,
                    builder: (context, _) {
                      final p = widget.position.value;
                      final fraction = (p - p.round()).abs();
                      final swell = _dragging ? 4.0 : 0.0;
                      final stretch = (cell * .19 * fraction + swell).clamp(
                        0.0,
                        cell * (p < count - 1 - p ? p : count - 1 - p),
                      );
                      final liquid =
                          kLiquidGlass && !MediaQuery.highContrastOf(context);
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          PositionedDirectional(
                            start: cell * p - stretch,
                            width: cell + 2 * stretch,
                            top: 0,
                            bottom: 0,
                            child: DecoratedBox(
                              key: const ValueKey('tab-lens'),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(40),
                                color: liquid ? null : scheme.primaryContainer,
                                gradient: liquid
                                    ? LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          scheme.primary.withValues(alpha: .21),
                                          scheme.primary.withValues(alpha: .09),
                                        ],
                                      )
                                    : null,
                                border: liquid
                                    ? Border.all(
                                        color: Colors.white.withValues(
                                          alpha: .52,
                                        ),
                                        width: .8,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < count; i++)
                                Expanded(
                                  child: Semantics(
                                    button: true,
                                    selected: p.round() == i,
                                    label: widget.items[i].label,
                                    excludeSemantics: true,
                                    onTap: () => widget.onSelected(i),
                                    child: _Destination(
                                      key: ValueKey('tab-$i'),
                                      item: widget.items[i],
                                      selected: p.round() == i,
                                      emphasis: (1 - (p - i).abs()).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                      fontSize: labelFont,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    super.key,
    required this.item,
    required this.selected,
    required this.emphasis,
    required this.fontSize,
  });
  final TabDestination item;
  final bool selected;
  final double emphasis;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = Color.lerp(
      scheme.onSurfaceVariant,
      scheme.primary,
      emphasis,
    )!;
    // Only the outer dock detector performs pointer selection. Attribute the
    // whole tab cell to the ancestor Semantics above rather than letting the
    // InkWell's smaller visual rectangle swallow physical taps.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: null,
        canRequestFocus: false,
        excludeFromSemantics: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.activeIcon : item.icon,
              size: 22 + emphasis * 2,
              color: color,
            ),
            const SizedBox(height: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  textScaler: TextScaler.noScaling,
                  maxLines: 1,
                  style: TextStyle(
                    height: 1.22,
                    fontSize: fontSize,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
