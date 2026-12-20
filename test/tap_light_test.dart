import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langobei/widgets/hold_light.dart';
import 'package:langobei/widgets/glass.dart';

void main() {
  final pulse = find.byKey(const ValueKey('ios-tap-pulse'));
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  Widget scene(Widget child, {bool reduced = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Scaffold(body: Center(child: child)),
    ),
  );
  testWidgets('轻点发散保留轮廓，内层优先，替换按钮后仍可连点', (t) async {
    int hits = 0;
    await t.pumpWidget(
      scene(
        StatefulBuilder(
          builder: (_, set) => IosHoldLight(
            card: true,
            child: SizedBox(
              width: 280,
              height: 150,
              child: Center(
                child: GlassAction(
                  key: ValueKey(hits),
                  onPressed: () => set(() => hits++),
                  child: Text('选择$hits'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('选择0'));
    await t.pump();
    expect(pulse, findsOneWidget);
    await t.pump(const Duration(milliseconds: 85));
    await t.tap(find.text('选择1'));
    await t.pump();
    expect(hits, 2);
    expect(pulse, findsNWidgets(2));
    await t.pumpAndSettle();
    expect(pulse, findsNothing);
  }, variant: ios);
  testWidgets('卡片轻点可见，拖动、取消、长按无重复脉冲', (t) async {
    await t.pumpWidget(
      scene(
        const IosHoldLight(
          card: true,
          child: SizedBox(width: 240, height: 150),
        ),
      ),
    );
    const center = Offset(400, 300);
    await t.tapAt(center);
    await t.pump();
    expect(pulse, findsOneWidget);
    await t.pumpAndSettle();
    final drag = await t.startGesture(center);
    await drag.moveBy(const Offset(0, 30));
    await drag.up();
    await t.pump();
    expect(pulse, findsNothing);
    final cancel = await t.startGesture(center);
    await cancel.cancel();
    await t.pump();
    expect(pulse, findsNothing);
    final hold = await t.startGesture(center);
    await t.pump(const Duration(milliseconds: 420));
    await hold.up();
    await t.pump();
    expect(pulse, findsNothing);
    await t.pumpAndSettle();
  }, variant: ios);
  for (final os in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('$os 安卓及减少动态效果不发散', (t) async {
      await t.pumpWidget(
        scene(
          const IosHoldLight(child: Text('确认')),
          reduced: os == TargetPlatform.iOS,
        ),
      );
      await t.tap(find.text('确认'));
      await t.pump();
      expect(pulse, findsNothing);
      await t.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(os));
  }
}
