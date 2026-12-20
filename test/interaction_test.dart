import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langobei/models/word.dart';
import 'package:langobei/widgets/glass.dart';
import 'package:langobei/widgets/flip_card.dart';
import 'package:langobei/widgets/home_arrival.dart';
import 'package:langobei/widgets/intro_space.dart';
import 'package:langobei/widgets/rating_ribbon.dart';

void main() {
  testWidgets('能单行显示的长词翻面后不被词级标签截断', (t) async {
    const term = 'abcdef';
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 350,
              height: 420,
              child: FlipWordCard(
                revealed: true,
                word: Word(
                  id: term,
                  word: term,
                  level: 'normal',
                  tier: 'core',
                  phonetic: '',
                  pos: 'n.',
                  meaning: '释义',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(find.text('normal')).dy,
      greaterThanOrEqualTo(t.getBottomLeft(find.text(term)).dy),
    );
    expect(t.getSize(find.text(term)).height, lessThan(90));
    expect(t.takeException(), isNull);
  });
  testWidgets('引导卡长按拖动后回位，不触发选择，松开后可再次点击', (t) async {
    int selections = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: GestureDetector(
            onTap: () => selections++,
            child: const FlightPanel(
              child: SizedBox(
                width: 200,
                height: 120,
                child: Center(child: Text('四级词汇')),
              ),
            ),
          ),
        ),
      ),
    );
    final title = find.text('四级词汇');
    final origin = t.getCenter(title);
    final gesture = await t.startGesture(origin);
    await t.pump(const Duration(milliseconds: 610));
    await gesture.moveBy(const Offset(100, 40));
    await t.pump();
    final distance = (t.getCenter(title) - origin).distance;
    expect(distance, greaterThan(15));
    expect(distance, lessThan(60));
    await gesture.up();
    await t.pumpAndSettle();
    expect(t.getCenter(title), origin);
    expect(selections, 0);
    await t.tap(title);
    await t.pumpAndSettle();
    expect(selections, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('进入首页时模糊逐渐消失，重建不重播', (t) async {
    Widget frame(String word) => MaterialApp(
      home: HomeArrival(
        child: Center(
          child: Arrive(
            EntryPart.card,
            child: SizedBox(width: 200, height: 240, child: Text(word)),
          ),
        ),
      ),
    );
    await t.pumpWidget(frame('one'));
    final filter = find.byType(ImageFiltered);
    expect(t.widget<ImageFiltered>(filter).enabled, isTrue);
    final x = t.getTopLeft(find.text('one')).dx;
    await t.pumpAndSettle();
    expect(t.widget<ImageFiltered>(filter).enabled, isFalse);
    expect(t.getTopLeft(find.text('one')).dx, lessThan(x));
    await t.pumpWidget(frame('two'));
    expect(t.widget<ImageFiltered>(filter).enabled, isFalse);
  });

  for (final (answer, label) in [
    (Rating.unknown, '不认识'),
    (Rating.fuzzy, '模糊'),
    (Rating.know, '认识'),
    (Rating.confirm, '确定认识（直接加入已掌握）'),
  ]) {
    testWidgets('分裂再从$label收回，连按只记录一次', (t) async {
      final ratings = <Rating>[];
      bool revealed = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: StatefulBuilder(
                  builder: (_, set) => RatingRibbon(
                    revealed: revealed,
                    confirm: true,
                    onReveal: () => set(() => revealed = true),
                    onRate: (r) {
                      ratings.add(r);
                      set(() => revealed = false);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final reveal = find.text('点击卡片 / 显示释义');
      await t.tap(reveal);
      await t.pump();
      for (int i = 0; i < 30; i++) {
        await t.pump(const Duration(milliseconds: 16));
        expect(t.takeException(), isNull);
      }
      final rects = ['不认识', '模糊', '认识']
          .map(
            (s) => t.getRect(
              find.ancestor(
                of: find.text(s),
                matching: find.byType(GlassAction),
              ),
            ),
          )
          .toList();
      expect(rects[0].width, closeTo(rects[2].width, .01));
      expect(rects[0].center.dy, rects[1].center.dy);
      final point = t.getCenter(find.text(label));
      await t.tapAt(point);
      await t.pump();
      await t.tapAt(point);
      for (int i = 0; i < 26; i++) {
        await t.pump(const Duration(milliseconds: 16));
        expect(t.takeException(), isNull);
      }
      await t.pumpAndSettle();
      expect(ratings, [answer]);
      expect(reveal.hitTestable(), findsOneWidget);
    });
  }

  testWidgets('减少动态效果时直接显示反馈选项，复习仍为两项', (t) async {
    bool revealed = false;
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (_, set) => RatingRibbon(
                revealed: revealed,
                review: true,
                onReveal: () => set(() => revealed = true),
                onRate: (_) => set(() => revealed = false),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('点击卡片 / 显示释义'));
    await t.pump();
    expect(find.text('认识').hitTestable(), findsOneWidget);
    expect(find.text('模糊'), findsNothing);
    await t.tap(find.text('认识'));
    await t.pump();
    expect(find.text('点击卡片 / 显示释义').hitTestable(), findsOneWidget);
    await t.pumpAndSettle();
  });
}
