import 'dart:convert';
import 'dart:ui' show FramePhase;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, rootBundle;

import '../app_state.dart';
import '../widgets/hold_light.dart';
import '../export_service.dart';
import '../models/word.dart';
import '../widgets/glass.dart';
import '../widgets/book_mark.dart';
import '../widgets/year_wheel.dart';
import '../theme.dart';
import 'bank_picker_screen.dart';
import 'search_screen.dart';
import 'wrong_book_screen.dart';
import '../version.dart';

class _ExamYearPicker extends StatefulWidget {
  final FixedExtentScrollController controller;
  final int picked;
  final ValueChanged<int> onChanged;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _ExamYearPicker({
    required this.controller,
    required this.picked,
    required this.onChanged,
    required this.onCancel,
    required this.onSave,
  });

  @override
  State<_ExamYearPicker> createState() => _ExamYearPickerState();
}

class _ExamYearPickerState extends State<_ExamYearPicker> {
  late int _picked = widget.picked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '哪一年参加高考？',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            YearWheel(
              controller: widget.controller,
              value: _picked,
              onChanged: (year) {
                setState(() => _picked = year);
                widget.onChanged(year);
              },
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth < 300
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        iosHold(
                          OutlinedButton(
                            onPressed: widget.onCancel,
                            child: const Text('取消'),
                          ),
                        ),
                        iosHold(
                          FilledButton(
                            onPressed: widget.onSave,
                            child: const Text('保存'),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: iosHold(
                            OutlinedButton(
                              onPressed: widget.onCancel,
                              child: const Text('取消'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: iosHold(
                            FilledButton(
                              onPressed: widget.onSave,
                              child: const Text('保存'),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class MoreScreen extends StatelessWidget {
  final AppState state;

  const MoreScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final s = state.settings;
            final counts = state.levelCounts;
            final horizontalInset = MediaQuery.sizeOf(context).width < 370
                ? 16.0
                : 20.0;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                horizontalInset,
                12,
                horizontalInset,
                28,
              ),
              children: [
                Text(
                  '更多',
                  style: AppStyle.pageTitle.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),

                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.palette_outlined,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '外观',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '深色模式',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: iosHold(
                          SegmentedButton<ThemeModeSetting>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ThemeModeSetting.system,
                                label: Text('跟随系统'),
                                icon: Icon(
                                  Icons.brightness_auto_outlined,
                                  size: 16,
                                ),
                              ),
                              ButtonSegment(
                                value: ThemeModeSetting.light,
                                label: Text('浅色'),
                                icon: Icon(Icons.light_mode_outlined, size: 16),
                              ),
                              ButtonSegment(
                                value: ThemeModeSetting.dark,
                                label: Text('深色'),
                                icon: Icon(Icons.dark_mode_outlined, size: 16),
                              ),
                            ],
                            selected: {s.themeMode},
                            onSelectionChanged: (v) =>
                                state.setThemeMode(v.first),
                            style: SegmentedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              textStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: _navRow(
                    theme,
                    icon: Icons.library_books_outlined,
                    label: '词库',
                    detail: state.activeBank?.name ?? '—',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BankPickerScreen(state: state),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '当前设置',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _row(theme, '词库', state.activeBank?.name ?? '—'),
                      _row(theme, '词数', '${state.bankTotal} 词'),
                      if (state.usesGaokaoCountdown)
                        _editableRow(
                          context,
                          theme,
                          '高考年份',
                          s.examYear == null ? '未设置' : '${s.examYear} 年',
                          () => _editExamYear(context),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        '分级',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final level in kLevels)
                            TagChip(
                              '$level ${counts[level] ?? 0}',
                              color: levelColor(level, theme.brightness),
                              strength: 0.18,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '数据',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked =
                              constraints.maxWidth < 340 ||
                              MediaQuery.textScalerOf(context).scale(1) > 1.35;
                          final exportButton = SizedBox(
                            width: stacked ? double.infinity : null,
                            child: iosHold(
                              FilledButton.icon(
                                onPressed: () => _export(context),
                                icon: const Icon(
                                  Icons.save_alt_rounded,
                                  size: 18,
                                ),
                                label: const Text('导出为文件'),
                              ),
                            ),
                          );
                          final copyButton = SizedBox(
                            width: stacked ? double.infinity : null,
                            child: iosHold(
                              OutlinedButton.icon(
                                onPressed: () => _copyJson(context),
                                icon: const Icon(
                                  Icons.copy_all_rounded,
                                  size: 18,
                                ),
                                label: const Text('复制 JSON'),
                              ),
                            ),
                          );
                          return stacked
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    exportButton,
                                    const SizedBox(height: 8),
                                    copyButton,
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(child: exportButton),
                                    const SizedBox(width: 10),
                                    Expanded(child: copyButton),
                                  ],
                                );
                        },
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: iosHold(
                          TextButton.icon(
                            onPressed: () => _shareJson(context),
                            icon: const Icon(Icons.ios_share_rounded, size: 16),
                            label: const Text('分享文本'),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              textStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      _navRow(
                        theme,
                        icon: Icons.search_rounded,
                        label: '查词',
                        detail: 'ECDICT 词典',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SearchScreen(state: state),
                          ),
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.68,
                        ),
                      ),
                      _navRow(
                        theme,
                        icon: Icons.bookmark_border_rounded,
                        label: '错题本',
                        detail: '${state.wrongCount} 词',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => WrongBookScreen(state: state),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      _navRow(
                        theme,
                        icon: Icons.privacy_tip_outlined,
                        label: '隐私政策',
                        detail: '',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const _PrivacyPolicyScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SurfaceCard(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final vertical =
                          constraints.maxWidth < 520 ||
                          MediaQuery.textScalerOf(context).scale(14) > 18;
                      final identity = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LangoBei',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '——高三生 Ligret',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const _Diagnostics(),
                        ],
                      );
                      const icon = BookMark(size: 44);
                      if (vertical) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                icon,
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'LangoBei',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                TagChip('v$kAppVersion'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '——高三生 Ligret',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const _Diagnostics(),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          icon,
                          const SizedBox(width: 12),
                          Expanded(child: identity),
                          TagChip('v$kAppVersion'),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: iosHold(
                    OutlinedButton.icon(
                      onPressed: () => _confirmReset(context),
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text(
                        '清空进度，重新走一遍引导',
                        textAlign: TextAlign.center,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _navRow(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required String detail,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$label，$detail',
      child: Material(
        color: Colors.transparent,
        child: iosHold(
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppStyle.itemRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      detail,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          radius: 16,
        ),
      ),
    );
  }

  Widget _row(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _editableRow(
    BuildContext context,
    ThemeData theme,
    String label,
    String value,
    VoidCallback onTap,
  ) {
    return iosHold(
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final stacked = constraints.maxWidth < 300 || scale > 1.35;
            final valueWidget = Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            );
            final editIcon = Icon(
              Icons.edit_rounded,
              size: 15,
              color: theme.colorScheme.primary,
            );
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            valueWidget,
                            const SizedBox(width: 4),
                            editIcon,
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        valueWidget,
                        const SizedBox(width: 4),
                        editIcon,
                      ],
                    ),
            );
          },
        ),
      ),
      radius: 16,
    );
  }

  Future<void> _editExamYear(BuildContext context) async {
    var picked = clampExamYear(state.settings.examYear);
    final controller = FixedExtentScrollController(
      initialItem: picked - kExamYearMin,
    );

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (sheetContext) => GlassSheetFrame(
        child: _ExamYearPicker(
          controller: controller,
          picked: picked,
          onChanged: (year) => picked = year,
          onCancel: () => Navigator.pop(sheetContext, false),
          onSave: () => Navigator.pop(sheetContext, true),
        ),
      ),
    );

    controller.dispose();
    if (ok != true || !context.mounted) return;
    await state.setExamYear(picked);
    if (!context.mounted) return;
    _toast(context, '高考年份已改为 $picked 年');
  }

  void _toast(BuildContext context, String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 4),
          action: action,
        ),
      );
  }

  Future<void> _export(BuildContext context) async {
    final r = await ExportService.exportToFile(state);
    if (!context.mounted) return;
    if (!r.ok) {
      _toast(context, '导出失败：${r.message}');
      return;
    }
    final copyKey = GlobalKey();
    _toast(
      context,
      '已导出到 ${r.message}',
      action: SnackBarAction(
        key: copyKey,
        label: '复制路径',
        onPressed: () {
          final target = copyKey.currentContext;
          if (target != null) {
            iosTapPulse(target);
          }
          Clipboard.setData(ClipboardData(text: r.message));
        },
      ),
    );
  }

  Future<void> _copyJson(BuildContext context) async {
    await ExportService.copyToClipboard(state);
    if (!context.mounted) return;
    final kb = utf8.encode(ExportService.json(state)).length / 1024;
    _toast(context, '已复制 ${kb.toStringAsFixed(1)} KB JSON 到剪贴板');
  }

  Future<void> _shareJson(BuildContext context) async {
    final r = await ExportService.share(state);
    if (!context.mounted || r.ok) return;
    _toast(context, '分享失败：${r.message}');
  }

  Future<void> _confirmReset(BuildContext context) async {
    final action = await showGlassDialog(
      context: context,
      title: '清空全部进度？',
      message: '已掌握、错题本、连续天数和每日统计都会清空，然后回到引导页重新设置。主题外观会保留。',
      actions: const [
        (id: 'cancel', label: '取消', destructive: false),
        (id: 'reset', label: '确认清空', destructive: true),
      ],
    );
    if (action == 'reset') await state.resetAll();
  }
}

class _PrivacyPolicyScreen extends StatelessWidget {
  const _PrivacyPolicyScreen();

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('隐私政策')),
      body: FutureBuilder<String>(
        future: rootBundle.loadString('PRIVACY.md'),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('暂时无法打开隐私政策'));
          }
          final policy = snapshot.data;
          if (policy == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              for (final paragraph in policy.trim().split('\n\n'))
                if (!paragraph.startsWith('# '))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SelectableText(
                      paragraph.replaceFirst(RegExp(r'^## '), ''),
                      style: paragraph.startsWith('## ')
                          ? styles.titleMedium
                          : styles.bodyMedium,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _Diagnostics extends StatefulWidget {
  const _Diagnostics();

  @override
  State<_Diagnostics> createState() => _DiagnosticsState();
}

class _DiagnosticsState extends State<_Diagnostics> {
  double _fps = 0;
  double _fpsMin = 0;
  int _frames = 0;
  int _intervalTotalUs = 0;
  int _maxIntervalUs = 0;
  int _lastVsyncUs = 0;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      final us = t.timestampInMicroseconds(FramePhase.vsyncStart);
      if (_lastVsyncUs != 0) {
        final d = us - _lastVsyncUs;
        if (d > 1000 && d < 100000) {
          _intervalTotalUs += d;
          if (d > _maxIntervalUs) _maxIntervalUs = d;
          _frames++;
        }
      }
      _lastVsyncUs = us;
    }
    if (_frames >= 20) {
      final avg = _intervalTotalUs / _frames;
      final worst = _maxIntervalUs;
      _frames = 0;
      _intervalTotalUs = 0;
      _maxIntervalUs = 0;
      final fps = avg <= 0 ? 0.0 : (1000000 / avg).clamp(0.0, 240.0);
      final minFps = worst <= 0 ? 0.0 : (1000000 / worst).clamp(0.0, 240.0);
      if (mounted &&
          ((fps - _fps).abs() >= 1 || (minFps - _fpsMin).abs() >= 1)) {
        setState(() {
          _fps = fps;
          _fpsMin = minFps;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    final dpr = mq.devicePixelRatio;
    final w = (mq.size.width * dpr).round();
    final h = (mq.size.height * dpr).round();
    final scale = mq.textScaler.scale(14) / 14;
    final fpsText = _fps <= 0 ? '—' : _fps.toStringAsFixed(0);
    final minText = _fpsMin <= 0 ? '—' : _fpsMin.toStringAsFixed(0);
    return Text(
      '屏幕 $w×$h @${dpr.toStringAsFixed(2)} · 字号 ${scale.toStringAsFixed(2)}× · '
      '~$fpsText fps（最低 $minText）',
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontSize: 11,
      ),
    );
  }
}
