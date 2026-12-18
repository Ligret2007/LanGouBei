import 'package:flutter/material.dart';

import '../app_state.dart';
import '../motion.dart';
import '../widgets/tab_bar.dart';
import 'more_screen.dart';
import 'quant_screen.dart';
import 'reflect_screen.dart';
import 'study_screen.dart';

const _items = [
  TabDestination('知新', Icons.bolt_outlined, Icons.bolt_rounded),
  TabDestination('反思', Icons.menu_book_outlined, Icons.menu_book_rounded),
  TabDestination('量化', Icons.insights_outlined, Icons.insights_rounded),
  TabDestination('更多', Icons.tune_outlined, Icons.tune_rounded),
];

class Shell extends StatefulWidget {
  final AppState state;
  const Shell({super.key, required this.state});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  final _reflectKey = GlobalKey<ReflectScreenState>();
  late final _page = AnimationController(
    vsync: this,
    upperBound: _items.length - 1.0,
  );
  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _scrub(double position) {
    // 设置 value 会立即停止尚未完成的点按动画，不排队、不启动第二个时钟。
    _page.value = position;
  }

  void _select(int index, {bool snap = false}) {
    if (index == 1) _reflectKey.currentState?.refreshIfStale();
    final duration = Motion.duration(
      context,
      snap ? Motion.settle : Motion.page,
    );
    if (duration == Duration.zero || _page.value == index) {
      _page.value = index.toDouble();
      return;
    }
    _page.animateTo(
      index.toDouble(),
      duration: duration,
      curve: snap ? Motion.snap : Motion.emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      StudyScreen(
        key: ValueKey(widget.state.settings.bank),
        state: widget.state,
      ),
      ReflectScreen(key: _reflectKey, state: widget.state),
      QuantScreen(state: widget.state),
      MoreScreen(state: widget.state),
    ];
    return Scaffold(
      backgroundColor: Colors.transparent,
      // 只有内容视口移动。底栏采样静止的背景，不采样滑动的文字或换词动画。
      body: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < pages.length; i++)
              AnimatedBuilder(
                animation: _page,
                child: RepaintBoundary(child: pages[i]),
                builder: (context, child) {
                  final dx = i - _page.value;
                  final hidden = dx.abs() >= 1;
                  final inactive = dx != 0;
                  return Offstage(
                    offstage: hidden,
                    child: TickerMode(
                      enabled: !hidden,
                      child: ExcludeFocus(
                        excluding: inactive,
                        child: ExcludeSemantics(
                          excluding: inactive,
                          child: IgnorePointer(
                            ignoring: inactive,
                            child: FractionalTranslation(
                              translation: Offset(dx, 0),
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
      bottomNavigationBar: GlassTabBar(
        position: _page,
        items: _items,
        onSelected: _select,
        onScrub: _scrub,
        onRelease: (index) => _select(index ?? _page.value.round(), snap: true),
      ),
    );
  }
}
