import 'package:flutter/services.dart' show rootBundle;

import '../models/word.dart';
import 'word_bank.dart';

abstract class WordBankSource {
  String get id;

  WordBankMeta get meta;

  Future<WordBank> load();
}

class AssetBankSource implements WordBankSource {
  @override
  final WordBankMeta meta;

  const AssetBankSource(this.meta);

  @override
  String get id => meta.id;

  @override
  Future<WordBank> load() async {
    final path = meta.assetPath;
    if (path == null || path.isEmpty) {
      throw BankFormatException('内置词库 ${meta.name} 没有配置资源路径');
    }
    final raw = await rootBundle.loadString(path);
    final result = parseWordBank(
      raw,
      fallbackId: meta.id,
      fallbackName: meta.name,
    );
    final filter = meta.tierFilter;
    final words = filter == null
        ? result.bank.words
        : [
            for (final w in result.bank.words)
              if (w.tier == filter) w,
          ];
    if (words.isEmpty) {
      throw BankFormatException('词库 ${meta.name} 里没有单词');
    }
    return WordBank(meta: meta, words: words);
  }
}

class ImportedBankSource implements WordBankSource {
  @override
  final WordBankMeta meta;

  final Future<String?> Function() readRaw;

  ImportedBankSource({required this.meta, required this.readRaw});

  @override
  String get id => meta.id;

  @override
  Future<WordBank> load() async {
    final raw = await readRaw();
    if (raw == null || raw.isEmpty) {
      throw BankFormatException('词库 ${meta.name} 的文件已经不在了');
    }
    final result = parseWordBank(
      raw,
      fallbackId: meta.id,
      fallbackName: meta.name,
    );
    return WordBank(meta: meta, words: result.bank.words);
  }
}

class MemoryBankSource implements WordBankSource {
  @override
  final WordBankMeta meta;

  final List<Word> words;

  MemoryBankSource({required this.meta, required this.words});

  @override
  String get id => meta.id;

  @override
  Future<WordBank> load() async => WordBank(meta: meta, words: words);
}
