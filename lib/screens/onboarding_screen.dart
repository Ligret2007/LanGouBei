import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/glass.dart';
import '../widgets/hold_light.dart';

import '../app_state.dart';
import '../motion.dart';
import '../models/word.dart';
import '../widgets/book_mark.dart';
import '../widgets/intro_space.dart';
import '../widgets/year_wheel.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.state});
  final AppState state;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late final _flight = AnimationController(vsync: this, upperBound: 3);
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );
  late final _veil = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 145),
  );
  late final _frame = Listenable.merge([_flight, _opening, _drift, _veil]);
  bool _departing = false;
  bool get _busy => _departing || _flight.isAnimating;
  void _land() {
    if (!mounted) return;
    if (_reduced! || !kLiquidGlass) {
      _veil.value = 1;
      return;
    }
    _veil.forward();
  }

  final _yearController = FixedExtentScrollController();
  final _stops = GlobalKey();
  final _keys = List.generate(6, (_) => GlobalKey());
  final _banks = [
    for (final id in [kBankCore, kBankExt])
      (id: id, title: bankTitle(id), subtitle: bankSubtitle(id)),
    ...kOtherBanks,
  ];
  int _index = 0, _selected = 0, _examYear = kExamYearMin;
  Offset _focus = Offset.zero;
  bool? _reduced;
  bool get _gaokao => _selected < 2;
  int get _last => _gaokao ? 3 : 2;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced == reduced) return;
    final first = _reduced == null;
    _reduced = reduced;
    if (reduced) {
      _opening.value = 1;
      _flight.value = _index.toDouble();
      _drift.value = 0;
      _veil.value = 1;
    } else {
      if (first) {
        _opening.forward().then((_) {
          if (mounted && !_busy) _land();
        });
      }
      _drift.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _veil.dispose();
    _opening.dispose();
    _flight.dispose();
    _drift.dispose();
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _travel(int target) async {
    if (_busy) return;
    _departing = true;
    if (kLiquidGlass && !_reduced! && _veil.value > 0) {
      try {
        await _veil.reverse().orCancel;
      } on TickerCanceled {
        if (!mounted) return;
      }
    }
    if (!mounted) return;
    _departing = false;
    _opening.value = 1;
    setState(() => _index = target);
    if (_reduced!) {
      _flight.value = target.toDouble();
    } else {
      _flight
          .animateTo(
            target.toDouble(),
            duration: const Duration(milliseconds: 1080),
            curve: target < _flight.value
                ? const Cubic(.55, .02, .18, 1).flipped
                : const Cubic(.55, .02, .18, 1),
          )
          .then((_) => _land());
    }
  }

  void _choose(int i) {
    if (_busy) return;
    final stage = _stops.currentContext!.findRenderObject()! as RenderBox;
    final card = _keys[i].currentContext!.findRenderObject()! as RenderBox;
    final point = card.localToGlobal(
      card.size.center(Offset.zero),
      ancestor: stage,
    );
    _focus = Offset(
      point.dx / stage.size.width - .5,
      point.dy / stage.size.height - .5,
    );
    _selected = i;
    _travel(2);
  }

  void _next() {
    if (_busy) return;
    if (_index == _last) {
      widget.state.completeOnboarding(
        bank: _banks[_selected].id,
        examYear: _gaokao ? _examYear : null,
      );
    } else {
      _travel(_index + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = _scheme.brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _scheme.surface,
        body: LayoutBuilder(
          builder: (context, box) {
            final compact = box.maxHeight < 720;
            final screens = [
              _welcome(compact),
              _library(compact),
              if (_gaokao) _year(),
              _finish(),
            ];
            return AnimatedBuilder(
              animation: _frame,
              child: _footer(),
              builder: (context, footer) {
                final p = _flight.value;
                final entry = const Interval(
                  0,
                  .66,
                  curve: Cubic(.24, .76, .22, 1),
                ).transform(_opening.value);
                final drift =
                    math.sin(_drift.value * math.pi * 4) *
                    math.sin(_drift.value * math.pi);
                final lens = Flight(
                  p,
                  entry,
                  p >= 1 && p <= 2 ? _focus : Offset.zero,
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: NightSky(lens, drift, dark: dark),
                      ),
                    ),
                    SafeArea(
                      child: Column(
                        children: [
                          _rail(p),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, view) {
                                return Stack(
                                  key: _stops,
                                  fit: StackFit.expand,
                                  clipBehavior: Clip.none,
                                  children: [
                                    for (
                                      int i = screens.length - 1;
                                      i >= 0;
                                      i--
                                    )
                                      _station(
                                        i,
                                        lens,
                                        view.biggest,
                                        screens[i],
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                          footer!,
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  ColorScheme get _scheme => Theme.of(context).colorScheme;
  Color get _secondary => _scheme.onSurfaceVariant;

  Widget _station(int i, Flight camera, Size size, Widget child) {
    final delta = i - camera.time;
    final opacity = (1 - (delta.abs() - .19) * 1.6).clamp(0.0, 1.0);
    final active = delta.abs() < .0001;
    final atRest = delta == 0 && _opening.value == 1 && !_flight.isAnimating;
    return Offstage(
      key: ValueKey(i),
      offstage: opacity == 0,
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeSemantics(
          excluding: !active,
          child: Transform(
            transform: atRest ? Matrix4.identity() : camera.pose(i, size),
            alignment: Alignment.center,
            child: Opacity(
              opacity: opacity,
              child: FlightStation(
                flat: atRest,
                glass: Motion.standard.transform(_veil.value),
                child: RepaintBoundary(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rail(double p) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 18, 4),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 46,
          child: _index == 0
              ? const Center(child: BookMark(size: 34))
              : iosHold(
                  IconButton(
                    tooltip: '上一步',
                    style: IconButton.styleFrom(
                      backgroundColor: _scheme.primary.withValues(alpha: .12),
                    ),
                    onPressed: () => _travel(_index - 1),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'LangoBei',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -.6,
            ),
          ),
        ),
        Semantics(
          label: '第 ${_index + 1} 步，共 ${_last + 1} 步',
          child: Row(
            children: [
              for (var i = 0; i <= _last; i++)
                Container(
                  margin: const EdgeInsets.only(left: 5),
                  height: 5,
                  width: 7 + 16 * (1 - (p - i).abs()).clamp(0, 1),
                  decoration: BoxDecoration(
                    color: i <= p.round()
                        ? _scheme.primary
                        : _scheme.primary.withValues(alpha: .21),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _footer() => Padding(
    padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
    child: SizedBox(
      width: double.infinity,
      child: _index == 1
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                '轻点一张词卡，进入下一站',
                textAlign: TextAlign.center,
                style: TextStyle(color: _secondary, fontSize: 14),
              ),
            )
          : kLiquidGlass
          ? GlassAction(
              onPressed: _next,
              color: const Color(0xff99a8e4),
              minHeight: 58,
              child: Text(
                _index == 0
                    ? '去选词库'
                    : _index == _last
                    ? '开始背单词'
                    : '确认年份',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : iosHold(
              FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: _scheme.primary,
                  foregroundColor: _scheme.onPrimary,
                  minimumSize: const Size.fromHeight(58),
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 18,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        _index == 0
                            ? '去选词库'
                            : _index == _last
                            ? '开始背单词'
                            : '确认年份',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.arrow_forward_rounded),
                  ],
                ),
              ),
            ),
    ),
  );

  Widget _frameBody(List<Widget> children) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      primary: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );

  Widget _title(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 32,
      height: 1.16,
      color: _scheme.onSurface,
      fontWeight: FontWeight.w900,
      letterSpacing: -1.2,
    ),
  );
  Widget _caption(String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 15, height: 1.5, color: _secondary),
    ),
  );
  Widget _welcome(bool small) => _frameBody([
    AnimatedBuilder(
      animation: _frame,
      builder: (context, _) => SizedBox(
        height: small ? 148 : 218,
        child: NapOrbit(
          approach: Curves.easeOutCubic.transform(_opening.value),
          drift:
              math.sin(_drift.value * math.pi * 4) *
              math.sin(_drift.value * math.pi),
        ),
      ),
    ),
    const SizedBox(height: 14),
    _appear(
      .15,
      const Text(
        '懒狗背',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 46,
          letterSpacing: 2,
          height: 1.18,
          fontWeight: FontWeight.w900,
        ),
      ),
    ),
    _appear(.24, _caption('源于一个负责的老师催我背单词\n——Ligret')),
    SizedBox(height: small ? 18 : 30),
    _appear(
      .35,
      FlightPanel(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              _feature(Icons.wifi_off_rounded, '无广告，不联网', '词库和学习记录都保存在本机。'),
              Divider(
                height: 28,
                color: _scheme.primary.withValues(alpha: .16),
              ),
              _feature(
                Icons.code_rounded,
                '代码、词库已开源',
                'GitHub · Ligret2007 / LanGouBei',
              ),
            ],
          ),
        ),
      ),
    ),
  ]);

  Widget _appear(double start, Widget child) => AnimatedBuilder(
    animation: _opening,
    child: child,
    builder: (context, content) {
      final t = Interval(
        start,
        start + .52,
        curve: Curves.easeOutCubic,
      ).transform(_opening.value);
      return Transform.translate(
        offset: Offset(0, 48 * (1 - t)),
        child: Opacity(opacity: t, child: content),
      );
    },
  );

  Widget _feature(IconData icon, String label, String sub) => Row(
    children: [
      Icon(icon, color: _scheme.primary, size: 24),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(sub, style: TextStyle(fontSize: 12, color: _secondary)),
          ],
        ),
      ),
    ],
  );

  Widget _library(bool small) => _frameBody([
    _title('选一个词库'),
    _caption('以后可以在「更多」里切换，进度会保留。'),
    const SizedBox(height: 24),
    LayoutBuilder(
      builder: (context, box) {
        final columns =
            box.maxWidth < 282 ||
                MediaQuery.textScalerOf(context).scale(16) > 22
            ? 1
            : 2;
        return Wrap(
          spacing: 12,
          runSpacing: 14,
          children: [
            for (var i = 0; i < _banks.length; i++)
              SizedBox(
                width: (box.maxWidth - 12 * (columns - 1)) / columns,
                child: _tile(i, small),
              ),
          ],
        );
      },
    ),
  ]);

  Widget _tile(int i, bool small) {
    final bank = _banks[i];
    const symbols = [
      Icons.eco_rounded,
      Icons.bolt_rounded,
      Icons.school_rounded,
      Icons.workspace_premium_rounded,
      Icons.public_rounded,
      Icons.menu_book_rounded,
    ];
    final accent = Color.lerp(
      _scheme.primary,
      _scheme.brightness == Brightness.dark
          ? const Color(0xffdec9ff)
          : const Color(0xff705c95),
      (i % 3) * .42,
    )!;
    final selected = _selected == i;
    final tile = Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        key: _keys[i],
        behavior: HitTestBehavior.opaque,
        onTap: () => _choose(i),
        child: FlightPanel(
          selected: selected,
          radius: 22,
          child: Padding(
            padding: EdgeInsets.all(small ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(symbols[i], color: accent, size: 25),
                    const Spacer(),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.north_east_rounded,
                      color: selected ? _scheme.primary : _secondary,
                      size: 18,
                    ),
                  ],
                ),
                SizedBox(height: small ? 10 : 18),
                Text(
                  bank.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  bank.subtitle.split('·').first.trim(),
                  style: TextStyle(fontSize: 13, color: _secondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _flight,
      child: tile,
      builder: (context, child) {
        final d = (_flight.value - 1).clamp(-1.0, 1.0);
        final spread = math.sin(d * math.pi);
        final side = i.isEven ? -1.0 : 1.0;
        final zoom = 1 + spread * (selected ? .34 : -.15);
        return Transform(
          alignment: Alignment.center,
          transform: d == 0
              ? Matrix4.identity()
              : (Matrix4.identity()
                  ..translateByDouble(
                    side * spread * (selected ? -48 : 48),
                    spread * (i ~/ 2 - 1) * 35,
                    0,
                    1,
                  )
                  ..setEntry(3, 2, -.0014)
                  ..rotateY(side * spread * 1.12)
                  ..rotateX(spread * (i ~/ 2 - 1) * .46)
                  ..scaleByDouble(zoom, zoom, 1, 1)),
          child: child,
        );
      },
    );
  }

  Widget _year() => _frameBody([
    const Center(child: BookMark(size: 60)),
    const SizedBox(height: 24),
    _title('哪一年参加高考？'),
    _caption(kLiquidGlass ? '左右拖动，选定你的高考年份。' : '上下滚动，选定你的高考年份。'),
    const SizedBox(height: 26),
    FlightPanel(
      draggable: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
        child: YearWheel(
          controller: _yearController,
          value: _examYear,
          onChanged: (year) => setState(() => _examYear = year),
        ),
      ),
    ),
    _caption(
      '距离 $_examYear 年高考还有 ${math.max(0, DateTime(_examYear, 6, 7).difference(DateUtils.dateOnly(DateTime.now())).inDays)} 天',
    ),
  ]);

  Widget _finish() => _frameBody([
    const Center(child: BookMark(size: 106)),
    const SizedBox(height: 32),
    _title('一切准备就绪'),
    _caption('从第一个单词开始。'),
    const SizedBox(height: 28),
    FlightPanel(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: _feature(
          Icons.check_circle_rounded,
          _banks[_selected].title,
          _gaokao
              ? '$_examYear 年高考'
              : _banks[_selected].subtitle.split('·').first.trim(),
        ),
      ),
    ),
  ]);
}
