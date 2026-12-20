import 'dart:convert';

import 'package:flutter/services.dart';

import 'app_state.dart';
import 'models/word.dart';

class ExportResult {
  final bool ok;

  final String message;

  const ExportResult(this.ok, this.message);
}

class ExportService {
  static const MethodChannel _channel = MethodChannel('langobei/export');

  static const int format = 1;

  static String fileName([DateTime? now]) {
    final t = now ?? DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'langobei-${t.year}${two(t.month)}${two(t.day)}-'
        '${two(t.hour)}${two(t.minute)}${two(t.second)}.json';
  }

  static Map<String, dynamic> payload(AppState state, {DateTime? now}) {
    final t = now ?? DateTime.now();
    final todayKey = AppState.dayKey(t);
    final todayStat = state.daily[todayKey];
    final p = state.progress.values;
    int sum(int Function(WordProgress) f) => p.fold<int>(0, (s, e) => s + f(e));

    return {
      'app': 'LangoBei',
      'format': format,
      'exportedAt': t.toIso8601String(),
      'utcOffsetMinutes': t.timeZoneOffset.inMinutes,
      'summary': {
        'bank': state.settings.bank,
        'examYear': state.settings.examYear,
        'bankTotal': state.bankTotal,
        'studied': state.studiedCount,
        'mastered': state.masteredCount,
        'wrong': state.wrongCount,
        'accuracy': double.parse(state.overallAccuracy.toStringAsFixed(4)),
        'know': sum((e) => e.knowCount),
        'fuzzy': sum((e) => e.fuzzyCount),
        'unknown': sum((e) => e.unknownCount),
        'streak': state.streak,
        'levelCounts': state.levelCounts,
        'themeMode': state.settings.themeMode.name,
        'today': {
          'date': todayKey,
          'choices': todayStat?.choices ?? 0,
          'correct': todayStat?.correct ?? 0,
        },
      },
      'data': state.toSnapshot(),
    };
  }

  static String json(AppState state, {DateTime? now}) =>
      const JsonEncoder.withIndent('  ').convert(payload(state, now: now));

  static Future<ExportResult> saveText(String filename, String content) async {
    try {
      final location = await _channel.invokeMethod<String>('saveToDownloads', {
        'filename': filename,
        'content': content,
      });
      return ExportResult(true, location ?? filename);
    } on PlatformException catch (e) {
      return ExportResult(false, e.message ?? '写入失败');
    } on MissingPluginException {
      return const ExportResult(false, '当前平台不支持写入文件');
    }
  }

  static Future<ExportResult> exportToFile(
    AppState state, {
    DateTime? now,
  }) async {
    final name = fileName(now);
    final content = json(state, now: now);
    try {
      final location = await _channel.invokeMethod<String>('saveToDownloads', {
        'filename': name,
        'content': content,
      });
      return ExportResult(true, location ?? name);
    } on PlatformException catch (e) {
      return ExportResult(false, e.message ?? '导出失败');
    } on MissingPluginException {
      return const ExportResult(false, '当前平台不支持导出到文件');
    }
  }

  static Future<ExportResult> share(AppState state, {DateTime? now}) async {
    try {
      await _channel.invokeMethod<void>('shareText', {
        'subject': 'LangoBei 学习数据',
        'text': json(state, now: now),
      });
      return const ExportResult(true, '已打开分享面板');
    } on PlatformException catch (e) {
      return ExportResult(false, e.message ?? '分享失败');
    } on MissingPluginException {
      return const ExportResult(false, '当前平台不支持分享');
    }
  }

  static Future<void> copyToClipboard(AppState state, {DateTime? now}) async {
    await Clipboard.setData(ClipboardData(text: json(state, now: now)));
  }
}
