import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langobei/app_state.dart';
import 'package:langobei/screens/quant_screen.dart';
import 'package:langobei/widgets/glass.dart';
import 'package:langobei/widgets/word_stage.dart';

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  for (final bank in ['core', 'cet4']) {
    testWidgets('iOS 量化 $bank 连续大幅滚动保留首卡及原始尺寸', (t) async {
      t.view.physicalSize = const Size(360, 540);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final state = AppState();
      state.settings.bank = bank;
      state.settings.examYear = 2030;
      await t.pumpWidget(MaterialApp(home: QuantScreen(state: state)));
      final first = find.byType(GlassCard).first;
      final element = t.element(first);
      final rect = t.getRect(first);
      final scroll = t
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      expect(scroll.maxScrollExtent, greaterThan(0));
      for (int i = 0; i < 3; i++) {
        await t.flingFrom(rect.center, const Offset(0, -800), 2400);
        await t.pumpAndSettle();
        expect(scroll.pixels, greaterThan(0));
        expect(element.mounted, isTrue);
        await t.flingFrom(const Offset(165, 180), const Offset(0, 900), 3200);
        await t.pumpAndSettle();
        expect(scroll.pixels, closeTo(0, .01));
        expect(t.element(first), same(element));
        expect(t.getRect(first), rect);
        expect(t.takeException(), isNull);
      }
    }, variant: ios);
  }
  test('翻至侧面与三按钮分离的时间差小于一帧半', () {
    int cross(Curve curve, Duration duration, double point) {
      for (int i = 0; i <= duration.inMilliseconds; i++) {
        if (curve.transform(i / duration.inMilliseconds) >= point) return i;
      }
      throw StateError('curve');
    }

    final card = cross(WordMotion.rotation, WordMotion.turn, .5);
    final buttons = cross(WordMotion.division, WordMotion.open, .59);
    expect(
      (buttons - card).abs(),
      lessThan(25),
      reason: 'card $card ms, buttons $buttons ms',
    );
  });
}
