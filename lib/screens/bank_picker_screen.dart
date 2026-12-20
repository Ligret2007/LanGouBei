import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../app_state.dart';
import '../widgets/hold_light.dart';
import '../theme.dart';
import '../bank/bank_registry.dart';
import '../bank/bank_storage.dart';
import '../bank/word_bank.dart';
import '../export_service.dart';
import '../widgets/bank_option.dart';
import '../widgets/glass.dart';

class BankPickerScreen extends StatefulWidget {
  final AppState state;

  const BankPickerScreen({super.key, required this.state});

  @override
  State<BankPickerScreen> createState() => _BankPickerScreenState();
}

class _BankPickerScreenState extends State<BankPickerScreen> {
  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final active = state.activeBank;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 16, 0),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact =
                          constraints.maxWidth < 350 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.3;
                      return Row(
                        children: [
                          iosHold(
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded),
                              tooltip: '返回',
                            ),
                          ),
                          Text(
                            '词库',
                            style: AppStyle.subTitle.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const Spacer(),
                          iosHold(
                            TextButton.icon(
                              onPressed: () => _importBank(context),
                              icon: const Icon(
                                Icons.file_open_rounded,
                                size: 18,
                              ),
                              label: Text(compact ? '导入' : '导入词库'),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      MediaQuery.sizeOf(context).width < 370 ? 16 : 20,
                      8,
                      MediaQuery.sizeOf(context).width < 370 ? 16 : 20,
                      28,
                    ),
                    children: [
                      for (final bank in state.availableBanks) ...[
                        BankOption(
                          title: bank.name,
                          subtitle: bank.detail,
                          selected: active?.id == bank.id,
                          onTap: () => _switchBank(context, bank),
                          trailing: iosHold(
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: '导出或删除',
                              icon: const Icon(
                                Icons.more_horiz_rounded,
                                size: 20,
                              ),
                              onPressed: () => _bankActions(context, bank),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        state.importedBanks.isEmpty
                            ? '导入的词库存在 App 里，随时能切回来'
                            : '已导入 ${state.importedBanks.length} 个词库',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _switchBank(BuildContext context, BankSummary bank) async {
    if (state.activeBank?.id == bank.id) return;
    final before = state.bankTotal;
    await _busy(context, () => state.setBank(bank.id));
    if (!context.mounted) return;
    final delta = state.bankTotal - before;
    final tail = delta == 0
        ? ''
        : '，${delta > 0 ? '增加' : '减少'} ${delta.abs()} 个词';
    _toast(context, '已切到「${bank.name}」$tail，知新会按新词库重新排队');
  }

  Future<void> _importBank(BuildContext context) async {
    final mode = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (sheet) => GlassSheetFrame(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              iosHold(
                ListTile(
                  leading: const Icon(Icons.folder_open_rounded),
                  title: const Text('从文件选择'),
                  subtitle: const Text('选一个 .json 词库文件'),
                  onTap: () => Navigator.pop(sheet, 'file'),
                ),
                radius: 16,
              ),
              iosHold(
                ListTile(
                  leading: const Icon(Icons.content_paste_rounded),
                  title: const Text('粘贴 JSON'),
                  subtitle: const Text('把词库文本直接贴进来'),
                  onTap: () => Navigator.pop(sheet, 'paste'),
                ),
                radius: 16,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (mode == null || !context.mounted) return;

    String? raw;
    String? filename;
    if (mode == 'file') {
      final PickedBankFile? picked = await _busy(
        context,
        () => const PlatformBankStorage().pickFile(),
      );
      if (picked == null || !context.mounted) return;
      raw = picked.content;
      filename = picked.name;
    } else {
      raw = await _pasteDialog(context);
      if (raw == null || !context.mounted) return;
    }
    await _importText(context, raw, filename: filename);
  }

  Future<void> _importText(
    BuildContext context,
    String raw, {
    String? filename,
  }) async {
    try {
      final result = await _busy(
        context,
        () => state.importBank(raw, filename: filename),
      );
      if (!context.mounted) return;
      final extra = result.warnings.isEmpty
          ? ''
          : '（${result.warnings.join('；')}）';
      _toast(
        context,
        '已导入「${result.bank.name}」，${result.bank.wordCount} 词$extra',
      );
    } on BankFormatException catch (e) {
      if (context.mounted) _toast(context, '导入失败：${e.message}');
    } catch (e) {
      if (context.mounted) _toast(context, '导入失败：$e');
    }
  }

  Future<String?> _pasteDialog(BuildContext context) async {
    final text = await showDialog<String>(
      context: context,
      useSafeArea: true,
      builder: (_) => const _PasteBankDialog(),
    );
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  Future<void> _bankActions(BuildContext context, BankSummary bank) async {
    final scheme = Theme.of(context).colorScheme;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (sheet) => GlassSheetFrame(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              iosHold(
                ListTile(
                  title: Text(
                    bank.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(bank.detail),
                ),
                radius: 16,
              ),
              const Divider(height: 1),
              iosHold(
                ListTile(
                  leading: const Icon(Icons.save_alt_rounded),
                  title: const Text('导出为文件'),
                  subtitle: const Text('存到系统「下载」目录'),
                  onTap: () => Navigator.pop(sheet, 'file'),
                ),
                radius: 16,
              ),
              iosHold(
                ListTile(
                  leading: const Icon(Icons.content_copy_rounded),
                  title: const Text('复制 JSON'),
                  onTap: () => Navigator.pop(sheet, 'copy'),
                ),
                radius: 16,
              ),
              if (!bank.builtin)
                iosHold(
                  ListTile(
                    leading: Icon(
                      Icons.delete_outline_rounded,
                      color: scheme.error,
                    ),
                    title: Text(
                      '删除这个词库',
                      style: TextStyle(color: scheme.error),
                    ),
                    onTap: () => Navigator.pop(sheet, 'delete'),
                  ),
                  radius: 16,
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case 'file':
        await _exportBankFile(context, bank);
      case 'copy':
        await _copyBankJson(context, bank);
      case 'delete':
        await _deleteBank(context, bank);
    }
  }

  Future<void> _exportBankFile(BuildContext context, BankSummary bank) async {
    final json = await _busy(context, () => state.exportBankJson(bank.id));
    if (!context.mounted) return;
    final r = await ExportService.saveText(
      'langobei-bank-${bank.id}.json',
      json,
    );
    if (!context.mounted) return;
    _toast(context, r.ok ? '已导出到 ${r.message}' : '导出失败：${r.message}');
  }

  Future<void> _copyBankJson(BuildContext context, BankSummary bank) async {
    final json = await _busy(context, () => state.exportBankJson(bank.id));
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    _toast(
      context,
      '已复制「${bank.name}」的 JSON（${(json.length / 1024).toStringAsFixed(0)} KB）',
    );
  }

  Future<void> _deleteBank(BuildContext context, BankSummary bank) async {
    final action = await showGlassDialog(
      context: context,
      title: '删除词库',
      message: '删掉「${bank.name}」？词库文件会一并删除，学习进度不受影响。',
      actions: const [
        (id: 'cancel', label: '取消', destructive: false),
        (id: 'delete', label: '删除', destructive: true),
      ],
    );
    if (action != 'delete' || !context.mounted) return;
    try {
      await state.removeBank(bank.id);
      if (!context.mounted) return;
      _toast(context, '已删除「${bank.name}」');
    } catch (e) {
      if (context.mounted) _toast(context, '删除失败：$e');
    }
  }

  Future<T> _busy<T>(BuildContext context, Future<T> Function() task) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    final entry = OverlayEntry(
      builder: (_) => const AbsorbPointer(
        child: ColoredBox(
          color: Color(0x30000000),
          child: Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                child: Text('处理中…'),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      return await task();
    } finally {
      entry.remove();
    }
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
}

class _PasteBankDialog extends StatefulWidget {
  const _PasteBankDialog();

  @override
  State<_PasteBankDialog> createState() => _PasteBankDialogState();
}

class _PasteBankDialogState extends State<_PasteBankDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '粘贴词库 JSON',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          const Text('有一段 {"words": [...]} 就够，id 和 name 可以省略。'),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.32,
            ),
            child: TextField(
              controller: _controller,
              minLines: 3,
              maxLines: 7,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                hintText: '{"words": [{"word": "apple", "meaning": "苹果"}]}',
              ),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) =>
                constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.5
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      iosHold(
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('取消'),
                        ),
                      ),
                      iosHold(
                        FilledButton(
                          onPressed: () =>
                              Navigator.pop(context, _controller.text),
                          child: const Text('导入'),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: iosHold(
                          OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('取消'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: iosHold(
                          FilledButton(
                            onPressed: () =>
                                Navigator.pop(context, _controller.text),
                            child: const Text('导入'),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );

    if (!kNativeGlassAvailable) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppStyle.cardRadius),
        ),
        child: content,
      );
    }
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color:
                  (theme.brightness == Brightness.dark
                          ? theme.colorScheme.surface
                          : Colors.white)
                      .withValues(
                        alpha: theme.brightness == Brightness.dark
                            ? 0.62
                            : 0.82,
                      ),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.10 : 0.6,
                ),
                width: 0.5,
              ),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
