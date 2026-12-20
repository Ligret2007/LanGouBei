import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart' as apple;

import '../models/word.dart';
import 'glass.dart';
import 'intro_space.dart';

class YearWheel extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int value;
  final ValueChanged<int> onChanged;

  const YearWheel({
    super.key,
    required this.controller,
    required this.value,
    required this.onChanged,
  });

  static const double itemExtent = 56;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (kLiquidGlass) {
      final station = context
          .dependOnInheritedWidgetOfExactType<FlightStation>();
      return _YearLens(
        value: value,
        onChanged: onChanged,
        flat: station?.flat ?? true,
        opacity: station?.glass ?? 1,
      );
    }
    final years = kExamYears;
    final textSize = MediaQuery.textScalerOf(context)
        .scale(theme.textTheme.headlineSmall?.fontSize ?? 24);
    final extent = (textSize * 1.25 + 12).clamp(itemExtent, 108.0).toDouble();
    final compact =
        MediaQuery.sizeOf(context).height < 650 || extent > itemExtent;

    return SizedBox(
      height: extent * (compact ? 3 : 4),
      child: Stack(
        children: [
          Center(
            child: Container(
              height: extent,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: extent,
            diameterRatio: 1.7,
            perspective: 0.002,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (i) => onChanged(years[i]),
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: years.length,
              builder: (context, i) {
                final selected = years[i] == value;
                return Center(
                  child: Text(
                    '${years[i]} 年',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (selected
                                ? theme.textTheme.headlineSmall
                                : theme.textTheme.titleLarge)
                            ?.copyWith(
                              fontSize:
                                  (selected
                                          ? textSize
                                          : theme
                                                    .textTheme
                                                    .titleLarge
                                                    ?.fontSize ??
                                                20)
                                      .clamp(18.0, extent - 8),
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: selected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _YearLens extends StatelessWidget {
  const _YearLens({
    required this.value,
    required this.onChanged,
    required this.flat,
    required this.opacity,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final bool flat;
  final double opacity;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$value 年',
            style: TextStyle(
              fontSize: 42,
              height: 1.25,
              letterSpacing: -1.1,
              color: scheme.onSurface,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 74,
          child: !flat
              ? null
              : Center(
                  child: Opacity(
                    opacity: opacity,
                    child: apple.LiquidGlassSlider(
                      height: 54,
                      min: kExamYearMin.toDouble(),
                      max: kExamYearMax.toDouble(),
                      step: 1,
                      value: value.toDouble(),
                      color: scheme.primary,
                      onChanged: (v) {
                        final next = clampExamYear(v.round());
                        if (next == value) return;
                        HapticFeedback.selectionClick();
                        onChanged(next);
                      },
                    ),
                  ),
                ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final y in [kExamYearMin, kExamYearMax])
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$y',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
