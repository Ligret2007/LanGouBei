import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/word.dart';
import '../motion.dart';
import '../theme.dart';
import 'glass.dart';
import 'word_stage.dart';
import 'hold_light.dart';

class FlipWordCard extends StatefulWidget {
  final Word word;
  final bool revealed;
  final bool isReview;
  final bool compact;
  final double textScale;
  final VoidCallback? onTap;

  const FlipWordCard({
    super.key,
    required this.word,
    required this.revealed,
    this.isReview = false,
    this.compact = false,
    this.textScale = 1,
    this.onTap,
  });

  @override
  State<FlipWordCard> createState() => _FlipWordCardState();
}

class _FlipWordCardState extends State<FlipWordCard>
    with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.flip,
    value: widget.revealed ? 1 : 0,
  );
  late final AnimationController _wordController = AnimationController(
    vsync: this,
    duration: Motion.wordChange,
    value: 1,
  );
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 85),
    reverseDuration: const Duration(milliseconds: 145),
  );
  late final Listenable _motion = Listenable.merge([
    _controller,
    _wordController,
    _press,
  ]);

  bool _ios = false;
  static const _arrival = Motion.enter;
  static const _return = Cubic(.22, .68, .26, 1);
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ios = Theme.of(context).platform == TargetPlatform.iOS;
    _wordController.duration = _ios ? WordMotion.arrival : Motion.wordChange;
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _press.value = 0;
      _controller.value = widget.revealed ? 1 : 0;
      _wordController.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant FlipWordCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.revealed ? 1.0 : 0.0;
    if (oldWidget.word.id != widget.word.id) {
      _press.value = 0;
      _controller.value = target;
      if (_reduceMotion) {
        _wordController.value = 1;
      } else {
        _wordController.forward(from: 0).then((_) {
          if (mounted && _ios && !_reduceMotion) WordStage.landed(context);
        });
      }
    } else if (oldWidget.revealed != widget.revealed) {
      _press.reverse();
      _controller.animateTo(
        target,
        duration: _reduceMotion
            ? Duration.zero
            : (_ios ? WordMotion.turn : Motion.flip),
      );
    }
  }

  @override
  void dispose() {
    _press.dispose();
    _controller.dispose();
    _wordController.dispose();
    super.dispose();
  }

  double _offset(double t, bool ios) {
    const landing = .72;
    final rebound = ios ? .006 : .021;
    final travel = ios ? .185 : .24;
    final arrival = ios ? const Cubic(.24, .44, .27, 1) : _arrival;
    if (t < landing) {
      return travel - (travel + rebound) * arrival.transform(t / landing);
    }
    return -rebound * (1 - _return.transform((t - landing) / (1 - landing)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ios = theme.platform == TargetPlatform.iOS;

    final padding = EdgeInsets.symmetric(
      horizontal: widget.compact ? 16 : 24,
      vertical: widget.compact ? 18 : 24,
    );
    late final front = Center(child: _front(theme));
    late final back = Align(alignment: Alignment.topLeft, child: _back(theme));
    return Listener(
      onPointerDown: (_) {
        if (!ios &&
            !_reduceMotion &&
            !widget.revealed &&
            widget.onTap != null) {
          _press.forward();
        }
      },
      onPointerUp: (_) => _press.reverse(),
      onPointerCancel: (_) => _press.reverse(),
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, _) {
          final t = (ios ? WordMotion.rotation : Motion.flipCurve).transform(
            _controller.value,
          );
          final showBack = t > .5;
          final angle = (showBack ? t - 1 : t) * math.pi;
          final edge = t >= 1 ? 0.0 : math.sin(math.pi * t);
          final scale = 1 - .024 * _press.value - (ios ? .026 : .044) * edge;
          return FractionalTranslation(
            translation: Offset(_offset(_wordController.value, ios), 0),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, ios ? .00046 : .00072)
                ..rotateY(angle)
                ..scaleByDouble(scale, scale, 1, 1),
              child: WordTapScope(
                child: GlassCard(
                  padding: padding,
                  onTap: showBack ? null : widget.onTap,
                  child: SizedBox.expand(child: showBack ? back : front),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _front(ThemeData theme) {
    final w = widget.word;
    final wordFont = _wordFont(theme);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 480),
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
              RepaintBoundary(child: _wordContent(theme, w, wordFont)),
              const SizedBox(height: 18),
              Text(
                '轻点卡片查看释义',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );
          if (constraints.maxHeight.isFinite && constraints.maxHeight <= 480) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 16).clamp(0.0, 464.0),
                ),
                child: Center(child: body),
              ),
            );
          }
          return Center(child: body);
        },
      ),
    );
  }

  Widget _wordContent(ThemeData theme, Word word, double fontSize) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          word.word,
          textAlign: TextAlign.center,
          softWrap: true,
          maxLines: 3,
          overflow: TextOverflow.visible,
          style: theme.textTheme.displaySmall?.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        if (word.phonetic.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            word.phonetic,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  double _wordFont(ThemeData theme) {
    final baseFont = (theme.textTheme.displaySmall?.fontSize ?? 36) * 1.3;
    final scale = widget.textScale;
    return scale > 1.4
        ? baseFont * (1.4 + (scale - 1.4) * .35) / 1.4
        : baseFont;
  }

  Widget _back(ThemeData theme) {
    final w = widget.word;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 520),
      child: SingleChildScrollView(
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
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: _wordFont(theme),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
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
                return Wrap(spacing: 8, runSpacing: 6, children: [word, level]);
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (w.senses.isNotEmpty) ...[
                  for (final sense in w.senses) ...[
                    Text(
                      sense.partOfSpeech,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sense.meaning,
                      softWrap: true,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ] else ...[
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
              ],
            ),
          ],
        ),
      ),
    );
  }
}
