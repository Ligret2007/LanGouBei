import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/word.dart';
import '../motion.dart';
import '../theme.dart';
import 'glass.dart';

/// 3D 翻转单词卡：正面只给单词，翻面看释义
class FlipWordCard extends StatefulWidget {
  final Word word;
  final bool revealed;
  final bool isReview;
  final bool compact;
  final double textScale;

  const FlipWordCard({
    super.key,
    required this.word,
    required this.revealed,
    this.isReview = false,
    this.compact = false,
    this.textScale = 1,
  });

  @override
  State<FlipWordCard> createState() => _FlipWordCardState();
}

class _FlipWordCardState extends State<FlipWordCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.flip,
    value: widget.revealed ? 1 : 0,
  );

  @override
  void didUpdateWidget(covariant FlipWordCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revealed != widget.revealed) {
      _controller.animateTo(
        widget.revealed ? 1 : 0,
        duration: Motion.duration(context, Motion.flip),
        curve: Motion.flipCurve,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final angle = _controller.value * math.pi;
        final showBack = _controller.value > 0.5;
        // 转到侧面时略微缩小，翻面更有「卡片厚度」的感觉（幅度比改版前克制）
        final scale = 1 - 0.03 * math.sin(angle);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle)
            ..scaleByDouble(scale, scale, 1.0, 1.0),
          child: showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: _back(theme),
                )
              : _front(theme),
        );
      },
    );
  }

  Widget _front(ThemeData theme) {
    final w = widget.word;
    final scale = widget.textScale;
    final horizontal = widget.compact ? 16.0 : 24.0;
    final baseFont = theme.textTheme.displaySmall?.fontSize ?? 36;
    final wordFont = scale > 1.4
        ? baseFont * (1.4 + (scale - 1.4) * .35)
        : baseFont;
    return GlassCard(
      padding: EdgeInsets.symmetric(
        horizontal: horizontal,
        vertical: widget.compact ? 20 : 28,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 190, maxHeight: 480),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final body = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    TagChip(
                      w.levelLabel,
                      color: levelColor(w.level, theme.brightness),
                      strength: 0.18,
                    ),
                    if (widget.isReview) TagChip('错题复习', color: kWarn),
                  ],
                ),
                SizedBox(height: widget.compact ? 16 : 24),
                Text(
                  w.word,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  maxLines: 3,
                  overflow: TextOverflow.visible,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: wordFont,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                if (w.phonetic.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    w.phonetic,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  '轻点卡片查看释义',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            );
            if (constraints.maxHeight.isFinite &&
                constraints.maxHeight <= 480) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Center(child: body),
              );
            }
            return Center(child: body);
          },
        ),
      ),
    );
  }

  Widget _back(ThemeData theme) {
    final w = widget.word;
    final horizontal = widget.compact ? 16.0 : 24.0;
    return GlassCard(
      padding: EdgeInsets.symmetric(
        horizontal: horizontal,
        vertical: widget.compact ? 16 : 22,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 240, maxHeight: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow =
                    constraints.maxWidth < 320 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3;
                final word = Text(
                  w.word,
                  softWrap: true,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                );
                final level = TagChip(
                  w.levelLabel,
                  color: levelColor(w.level, theme.brightness),
                  strength: 0.18,
                );
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [word, const SizedBox(height: 6), level],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: word),
                    const SizedBox(width: 8),
                    level,
                  ],
                );
              },
            ),
            if (w.phonetic.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                w.phonetic,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (w.pos.isNotEmpty) ...[
                      TagChip(
                        w.pos,
                        color: theme.colorScheme.primary,
                        strength: .12,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      w.meaning,
                      softWrap: true,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
