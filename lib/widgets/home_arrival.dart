import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class HomeArrival extends StatefulWidget {
  const HomeArrival({super.key, required this.child});
  final Widget child;
  @override
  State<HomeArrival> createState() => _HomeArrivalState();
}

class _HomeArrivalState extends State<HomeArrival>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1620),
  );
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.value = 1;
    } else if (!_started) {
      _clock.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ArrivalClock(clock: _clock, child: widget.child);
}

class _ArrivalClock extends InheritedWidget {
  const _ArrivalClock({required this.clock, required super.child});
  final Animation<double> clock;
  @override
  bool updateShouldNotify(_ArrivalClock oldWidget) => clock != oldWidget.clock;
}

enum EntryPart {
  card(0, .78, .76, 13),
  title(.045, .64, .76, 9),
  search(.10, .71, .68, 9),
  details(.15, .75, .86, 7),
  bookmark(.20, .84, .82, 8),
  controls(.25, .93, .8, 10),
  dock(.30, 1, .90, 7);

  const EntryPart(this.start, this.end, this.scale, this.blur);
  final double start, end, scale, blur;
}

class Arrive extends StatelessWidget {
  const Arrive(this.part, {super.key, required this.child});
  final EntryPart part;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final clock = context
        .dependOnInheritedWidgetOfExactType<_ArrivalClock>()
        ?.clock;
    if (clock == null) return child;
    return AnimatedBuilder(
      animation: clock,
      child: child,
      builder: (context, content) {
        final t = ((clock.value - part.start) / (part.end - part.start)).clamp(
          0.0,
          1.0,
        );
        final focus = const Cubic(.30, .20, .23, 1).transform(t);
        final zoom = const Cubic(.24, .52, .26, 1.16).transform(t);
        final sigma = part.blur * (1 - focus);
        return Transform.scale(
          scale: part.scale + (1 - part.scale) * zoom,
          alignment: switch (part) {
            EntryPart.title ||
            EntryPart.details ||
            EntryPart.bookmark => Alignment.centerLeft,
            EntryPart.dock => Alignment.bottomCenter,
            _ => Alignment.center,
          },
          child: ImageFiltered(
            enabled: sigma > .08,
            imageFilter: ui.ImageFilter.blur(
              sigmaX: sigma,
              sigmaY: sigma,
              tileMode: TileMode.decal,
            ),
            child: content!,
          ),
        );
      },
    );
  }
}
