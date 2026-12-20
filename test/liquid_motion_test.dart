import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langobei/widgets/rating_ribbon.dart';
import 'package:langobei/models/word.dart';

void main() {
  final liquid = find.byKey(const ValueKey('rating-liquid'));
  const text = '点击卡片 / 显示释义';
  Future<void> mount(
    WidgetTester tester,
    List<Rating> values, {
    bool reduced = false,
  }) async {
    bool open = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 336,
                child: StatefulBuilder(
                  builder: (_, set) => RatingRibbon(
                    revealed: open,
                    confirm: true,
                    onReveal: () => set(() => open = true),
                    onRate: (r) {
                      values.add(r);
                      set(() => open = false);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('iOS 连续反向分合，底边固定，一次评分只写一次', (t) async {
    final ratings = <Rating>[];
    await mount(t, ratings);
    final center = t.getCenter(find.text(text));
    for (final x in [-112.0, 0.0, 112.0]) {
      await t.tapAt(center);
      await t.pump();
      await t.pump(const Duration(milliseconds: 330));
      expect(liquid, findsOneWidget);
      expect(t.getCenter(liquid).dy, closeTo(center.dy, 1));
      await t.tapAt(center + Offset(x, 0));
      await t.pump();
      await t.tapAt(center + Offset(x, 0));
      await t.pump(const Duration(milliseconds: 295));
      expect(t.getCenter(liquid).dy, closeTo(center.dy, 1));
      expect(t.takeException(), isNull);
    }
    await t.pumpAndSettle();
    expect(ratings, [Rating.unknown, Rating.fuzzy, Rating.know]);
    expect(liquid, findsNothing);
    expect(find.text(text).hitTestable(), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('$platform 直接切换按钮', (t) async {
      final ratings = <Rating>[];
      await mount(t, ratings, reduced: platform == TargetPlatform.iOS);
      await t.tap(find.text(text));
      await t.pump();
      expect(liquid, findsNothing);
      await t.tap(find.text('模糊'));
      await t.pump();
      expect(liquid, findsNothing);
      expect(ratings, [Rating.fuzzy]);
      await t.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(platform));
  }
}
