import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/word.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class QuantScreen extends StatelessWidget {
  final AppState state;

  const QuantScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stat = state.todayStat;
    final recent = state.recentDays(7);
    final weekChoices = recent.fold<int>(0, (s, e) => s + e.value.choices);
    final weekCorrect = recent.fold<int>(0, (s, e) => s + e.value.correct);
    final heading = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: _StatsScroll(
          children: [
            Text(
              '量化',
              style: AppStyle.pageTitle.copyWith(color: scheme.primary),
            ),
            const SizedBox(height: 4),
            Text('把进度看得见，才不容易半途而废', style: secondary),
            const SizedBox(height: 18),
            _Countdown(state: state),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final scaler = MediaQuery.textScalerOf(context);
                final sideBySide = width >= scaler.scale(14) * 10 + 88;
                final cardWidth = sideBySide ? (width - 12) / 2 : width;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _MetricCard(
                        label: '今日正确率',
                        value: stat.choices == 0
                            ? '--'
                            : '${(stat.accuracy * 100).round()}%',
                        hint: '今日 ${stat.choices} 次选择',
                        icon: Icons.track_changes_rounded,
                        color: scheme.primary,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _MetricCard(
                        label: '错题本',
                        value: '${state.wrongCount}',
                        hint: '待清出',
                        icon: Icons.menu_book_rounded,
                        color: kWarn,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text('已掌握', style: heading),
                      Text(
                        '${state.masteredCount} / ${state.bankTotal}',
                        style: secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: state.masteredRatio,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: scheme.primary.withValues(alpha: 0.075),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${(state.masteredRatio * 100).toStringAsFixed(1)}%',
                    style: heading?.copyWith(color: scheme.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('7 日成果', style: heading),
                  const SizedBox(height: 4),
                  Text(
                    weekChoices == 0
                        ? '这 7 天还没开始'
                        : '$weekChoices 次选择 · 正确率 ${(weekCorrect * 100 / weekChoices).round()}%',
                    style: secondary,
                  ),
                  const SizedBox(height: 18),
                  _WeekChart(recent: recent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsScroll extends StatelessWidget {
  const _StatsScroll({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(20, 12, 20, 28);
    if (Theme.of(context).platform != TargetPlatform.iOS) {
      return ListView(padding: padding, children: children);
    }
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  final AppState state;

  const _Countdown({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final days = state.daysToExam;
    final label = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final streak = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: kAccent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppStyle.itemRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            color: kAccent,
            size: 22,
          ),
          const SizedBox(height: 4),
          Text('已连续', style: label),
          Text(
            '${state.streak} 天',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    if (!state.usesGaokaoCountdown) {
      return SizedBox(
        height: (112 * textScale).clamp(112, 240).toDouble(),
        child: GlassCard(
          child: SizedBox.expand(
            child: Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: kAccent,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text('连续学习', style: label),
                const Spacer(),
                Text(
                  '${state.streak} 天',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final countdown = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('距离高考还有', style: label),
        const SizedBox(height: 4),
        if (days != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$days',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.55,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '天',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          )
        else
          Text('未设置高考年份', style: theme.textTheme.titleMedium),
        if (state.settings.examYear != null)
          Text('${state.settings.examYear} 年 6 月 7 日', style: label),
      ],
    );
    return LayoutBuilder(
      builder: (context, outerConstraints) {
        final vertical =
            outerConstraints.maxWidth <
            MediaQuery.textScalerOf(context).scale(16) * 15;
        final cardHeight = vertical
            ? (260 * textScale).clamp(260, 520).toDouble()
            : (152 * textScale).clamp(152, 300).toDouble();
        return SizedBox(
          height: cardHeight,
          child: GlassCard(
            child: SizedBox.expand(
              child: vertical
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [countdown, const SizedBox(height: 14), streak],
                    )
                  : Row(
                      children: [
                        Expanded(flex: 3, child: countdown),
                        const SizedBox(width: 10),
                        Flexible(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: streak,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String hint;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -.55,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  final List<MapEntry<String, DayStat>> recent;

  const _WeekChart({required this.recent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = AppState.dayKey();
    final maxChoices = recent.fold<int>(
      1,
      (m, e) => e.value.choices > m ? e.value.choices : m,
    );
    final label = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaled = MediaQuery.textScalerOf(context)
            .scale(label?.fontSize ?? 11);
        final horizontal =
            constraints.maxWidth / recent.length < 3.2 * scaled ||
            maxChoices > 9999;
        final bars = recent.map((e) {
          final total = e.value.choices;
          final ratio = total / maxChoices;
          final isToday = e.key == today;
          final color = isToday
              ? scheme.primary
              : scheme.primary.withValues(alpha: 0.35);
          final date = Text(
            e.key.substring(5),
            style: isToday
                ? label?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  )
                : label,
          );
          final count = Text('$total', style: label);
          final Widget chart;
          if (horizontal) {
            chart = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [date, count],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: scheme.primary.withValues(alpha: 0.065),
                ),
              ],
            );
          } else {
            chart = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                count,
                const SizedBox(height: 5),
                Container(
                  width: 16,
                  height: 100 * ratio + 4,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 8),
                date,
              ],
            );
          }
          return Semantics(
            label: '${e.key}，$total 次选择',
            excludeSemantics: true,
            child: chart,
          );
        }).toList();
        return horizontal
            ? Column(spacing: 12, children: bars)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [for (final bar in bars) Expanded(child: bar)],
              );
      },
    );
  }
}
