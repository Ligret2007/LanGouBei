import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langobei/app_state.dart';
import 'package:langobei/models/word.dart';
import 'package:langobei/screens/shell.dart';
import 'package:langobei/screens/study_screen.dart';
import 'package:langobei/screens/reflect_screen.dart';
import 'package:langobei/screens/quant_screen.dart';
import 'package:langobei/screens/more_screen.dart';
import 'package:langobei/theme.dart';
import 'package:langobei/widgets/flip_card.dart';
import 'package:langobei/widgets/tab_bar.dart';
import 'package:langobei/widgets/glass.dart';

Finder tab(int i) => find.byKey(ValueKey('tab-$i'));
final dock = find.byType(GlassTabBar);
final lens = find.byKey(const ValueKey('tab-lens'));

AppState example() {
  final state = AppState()..settings.examYear = 2040;
  state.allWords = List.generate(
    4,
    (i) => Word(
      id: '$i',
      word: 'internationalization$i',
      phonetic: '/ˌɪntəˌnæʃənəlaɪˈzeɪʃən/',
      pos: 'n. / adj.',
      meaning: '较长的释义需要换行，不能和标签重叠。' * 5,
      level: 'normal',
      tier: 'core',
    ),
  );
  state.progress['0'] = WordProgress()..inWrongBook = true;
  return state;
}

Widget frame(Widget home, {double scale = 1, bool reduce = false}) =>
    MaterialApp(
      theme: buildTheme(Brightness.light, defaultSeedColor),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: reduce,
          padding: const EdgeInsets.only(top: 30, bottom: 22),
        ),
        child: child!,
      ),
      home: home,
    );

void main() {
  testWidgets('知新卡片翻面前后外框位置和尺寸固定', (tester) async {
    await tester.pumpWidget(frame(Shell(state: example())));
    await tester.pumpAndSettle();
    final card = find.descendant(
      of: find.byType(FlipWordCard),
      matching: find.byType(GlassCard),
    );
    final before = tester.getRect(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    final after = tester.getRect(card);
    expect(after.top, closeTo(before.top, 1));
    expect(after.bottom, closeTo(before.bottom, 1));
  });

  testWidgets('底栏拖动过程中两页拼接，反向移动和取消均可恢复', (tester) async {
    await tester.pumpWidget(frame(Shell(state: example())));
    final anchor = tester.getCenter(tab(0));
    final pitch = tester.getCenter(tab(1)).dx - anchor.dx;
    final width = tester.getSize(find.byType(StudyScreen)).width;
    final gesture = await tester.startGesture(anchor);
    await gesture.moveBy(Offset(pitch * .5, 0));
    await tester.pump();
    expect(tester.getCenter(lens).dx, closeTo(anchor.dx + pitch * .5, 1));
    expect(
      tester.getTopLeft(find.byType(StudyScreen)).dx,
      closeTo(-.5 * width, 1),
    );
    expect(
      tester.getTopLeft(find.byType(ReflectScreen)).dx,
      closeTo(.5 * width, 1),
    );
    await gesture.moveBy(Offset(pitch * 1.8, 0));
    await tester.pump();
    expect(
      tester.getTopLeft(find.byType(QuantScreen)).dx,
      closeTo(-.3 * width, 1),
    );
    await gesture.moveBy(Offset(-pitch * 1.1, 0));
    await tester.pump();
    expect(
      tester.getTopLeft(find.byType(ReflectScreen)).dx,
      closeTo(-.2 * width, 1),
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(lens).dx, closeTo(tester.getCenter(tab(1)).dx, .1));
    expect(find.byType(ReflectScreen), findsOneWidget);
  });

  testWidgets('快速点按、换词和多格拖动均不卸载或淡出底栏', (tester) async {
    final state = example();
    await tester.pumpWidget(
      frame(
        ListenableBuilder(
          listenable: state,
          builder: (context, _) => Shell(state: state),
        ),
      ),
    );
    final dockElement = tester.element(dock);
    final bounds = tester.getRect(dock);
    void checkDock() {
      expect(tester.element(dock), same(dockElement));
      expect(tester.getRect(dock), bounds);
      expect(tab(0).hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: dock, matching: find.byType(FadeTransition)),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byType(FlipWordCard));
    await tester.pumpAndSettle();
    for (final i in [3, 0, 1, 2, 2, 0]) {
      await tester.tap(tab(i));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 81));
      checkDock();
    }
    await tester.pumpAndSettle();
    expect(
      tester.widget<FlipWordCard>(find.byType(FlipWordCard)).revealed,
      isTrue,
    );
    await tester.tap(find.text('认识'));
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      checkDock();
    }
    expect(state.todayStat.choices, 1);
    final g = await tester.startGesture(tester.getCenter(tab(0)));
    await g.moveTo(tester.getCenter(tab(3)));
    await g.up();
    await tester.pumpAndSettle();
    checkDock();
    expect(find.byType(MoreScreen), findsOneWidget);
    expect(tester.getCenter(lens).dx, closeTo(tester.getCenter(tab(3)).dx, .1));
    await state.flush();
  });

  testWidgets('减少动态效果直接切页，Android 无磨砂和网格', (tester) async {
    await tester.pumpWidget(frame(Shell(state: example()), reduce: true));
    await tester.tap(tab(2));
    await tester.pump();
    expect(find.byType(QuantScreen), findsOneWidget);
    expect(find.byType(StudyScreen), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(GridBackground), findsNothing);
    expect(find.byType(GlassCard), findsWidgets);
  });

  testWidgets('小屏双倍字号仍能翻卡并滚动到评分按钮', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final state = example();
    await tester.pumpWidget(frame(Shell(state: state), scale: 2));
    await tester.pumpAndSettle();
    final card = find.byType(FlipWordCard);
    expect(tester.getSize(card).height, greaterThan(220));
    final size = tester.getSize(card);
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(tester.widget<FlipWordCard>(card).revealed, isTrue);
    expect(tester.getSize(card), size);
    final know = find.text('认识');
    await tester.ensureVisible(know);
    await tester.pumpAndSettle();
    expect(know.hitTestable(), findsOneWidget);
    await tester.tap(know);
    await tester.pumpAndSettle();
    expect(state.todayStat.choices, 1);
    expect(tester.takeException(), isNull);
    await state.flush();
  });

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(375, 667), 1.3),
    (const Size(430, 932), 3.0),
    (const Size(560, 640), .85),
  ]) {
    testWidgets('不同屏幕与系统字号 $size × $scale', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final state = example();
      await tester.pumpWidget(frame(Shell(state: state), scale: scale));
      await tester.pumpAndSettle();
      for (final i in [0, 1, 2, 3]) {
        await tester.tap(tab(i));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(GlassTabBar), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'tab $i');
      }
    });
  }
}
