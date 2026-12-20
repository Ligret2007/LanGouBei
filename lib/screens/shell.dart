import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:liquid_glass_native/liquid_glass_native.dart' as native_glass;

import '../app_state.dart';
import '../motion.dart';
import '../widgets/tab_bar.dart';
import '../widgets/home_arrival.dart';
import '../widgets/word_stage.dart';
import '../widgets/hold_light.dart';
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
  int _selectedIndex = 0;
  PointerDownEvent? _barTouch;

  void _barUp(BuildContext bar, PointerUpEvent event) {
    final down = _barTouch;
    _barTouch = null;
    if (down == null ||
        down.pointer != event.pointer ||
        (event.timeStamp - down.timeStamp).inMilliseconds >= 180 ||
        (event.position - down.position).distance > 12) {
      return;
    }
    final size = bar.size!;
    final y =
        size.height -
        34 -
        MediaQuery.viewPaddingOf(bar).bottom.clamp(0.0, 34.0) * .5;
    if ((event.localPosition.dy - y).abs() > 31) return;
    final cell = (size.width - 32) / _items.length;
    final slot = ((event.localPosition.dx - 16) / cell).floor().clamp(
      0,
      _items.length - 1,
    );
    iosTapPulse(
      bar,
      bounds: Rect.fromCenter(
        center: Offset(16 + (slot + .5) * cell, y),
        width: cell - 2,
        height: 54,
      ),
    );
  }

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
    _page.value = position;
  }

  void _select(int index, {bool snap = false}) {
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        _selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }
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
    Widget stage(Widget page) => defaultTargetPlatform == TargetPlatform.iOS
        ? WordStage(child: page)
        : page;
    final pages = [
      stage(
        StudyScreen(
          key: ValueKey(widget.state.settings.bank),
          state: widget.state,
        ),
      ),
      stage(ReflectScreen(key: _reflectKey, state: widget.state)),
      QuantScreen(state: widget.state),
      MoreScreen(state: widget.state),
    ];
    return Scaffold(
      backgroundColor: Colors.transparent,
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
      bottomNavigationBar: Arrive(
        EntryPart.dock,
        child: defaultTargetPlatform == TargetPlatform.iOS
            ? Builder(
                builder: (bar) => Listener(
                  onPointerDown: (e) => _barTouch = e,
                  onPointerCancel: (_) => _barTouch = null,
                  onPointerMove: (e) {
                    if (_barTouch != null &&
                        (e.position - _barTouch!.position).distance > 12) {
                      _barTouch = null;
                    }
                  },
                  onPointerUp: (e) => _barUp(bar, e),
                  child: native_glass.LiquidGlassTabBar(
                    key: const ValueKey('langobei-ios-native-tabbar'),
                    items: const [
                      native_glass.TabItem(label: '知新', sfSymbol: 'bolt.fill'),
                      native_glass.TabItem(label: '反思', sfSymbol: 'book.fill'),
                      native_glass.TabItem(
                        label: '量化',
                        sfSymbol: 'chart.line.uptrend.xyaxis',
                      ),
                      native_glass.TabItem(
                        label: '更多',
                        sfSymbol: 'slider.horizontal.3',
                      ),
                    ],
                    currentIndex: _selectedIndex,
                    onTap: _select,
                    tint: Theme.of(context).colorScheme.primary,
                  ),
                ),
              )
            : GlassTabBar(
                position: _page,
                items: _items,
                onSelected: _select,
                onScrub: _scrub,
                onRelease: (index) =>
                    _select(index ?? _page.value.round(), snap: true),
              ),
      ),
    );
  }
}
