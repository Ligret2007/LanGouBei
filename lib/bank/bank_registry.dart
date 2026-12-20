import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'bank_source.dart';
import 'bank_storage.dart';
import 'word_bank.dart';

const String kBankManifestAsset = 'assets/banks/index.json';

class BankSummary {
  final WordBankMeta meta;

  final int wordCount;

  const BankSummary({required this.meta, required this.wordCount});

  String get id => meta.id;
  String get name => meta.name;
  bool get builtin => meta.builtin;

  String get detail {
    final count = wordCount > 0 ? '$wordCount 词' : '';
    final sub = meta.subtitle.trim();
    if (count.isEmpty) return sub;
    if (sub.isEmpty) return count;
    if (sub.startsWith(count)) {
      final rest = sub
          .substring(count.length)
          .replaceFirst(RegExp(r'^\s*[·•]\s*'), '');
      return rest.isEmpty ? count : '$count · $rest';
    }
    return '$count · $sub';
  }
}

class WordBankRegistry {
  final BankStorage storage;
  final List<BankSummary> builtins;
  final Map<String, BankSummary> _imported = {};

  final Map<String, WordBankSource> sources;

  WordBankRegistry({
    required this.storage,
    required this.builtins,
    this.sources = const {},
  });

  static Future<WordBankRegistry> fromAssets({
    BankStorage storage = const PlatformBankStorage(),
  }) async {
    final raw = await rootBundle.loadString(kBankManifestAsset);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final builtins = <BankSummary>[];
    for (final item in (data['banks'] as List<dynamic>? ?? const [])) {
      if (item is! Map<String, dynamic>) continue;
      final id = (item['id'] as String?)?.trim();
      final asset = (item['asset'] as String?)?.trim();
      if (id == null || id.isEmpty || asset == null || asset.isEmpty) continue;
      builtins.add(
        BankSummary(
          meta: WordBankMeta(
            id: id,
            name: (item['name'] as String?)?.trim() ?? id,
            subtitle: (item['subtitle'] as String?)?.trim() ?? '',
            description: (item['description'] as String?)?.trim() ?? '',
            author: (item['author'] as String?)?.trim() ?? '',
            version: (item['version'] as String?)?.trim() ?? '1.0.0',
            builtin: true,
            assetPath: asset,
            tierFilter: (item['tier'] as String?)?.trim(),
          ),
          wordCount: (item['wordCount'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    final registry = WordBankRegistry(storage: storage, builtins: builtins);
    await registry.reloadIndex();
    return registry;
  }

  Future<void> reloadIndex() async {
    _imported.clear();
    final raw = await storage.readIndex();
    if (raw == null || raw.isEmpty) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final item in (data['banks'] as List<dynamic>? ?? const [])) {
        if (item is! Map<String, dynamic>) continue;
        final id = (item['id'] as String?)?.trim();
        if (id == null || id.isEmpty) continue;
        _imported[id] = BankSummary(
          meta: WordBankMeta(
            id: id,
            name: (item['name'] as String?)?.trim() ?? id,
            subtitle: (item['subtitle'] as String?)?.trim() ?? '',
            description: (item['description'] as String?)?.trim() ?? '',
            author: (item['author'] as String?)?.trim() ?? '',
            version: (item['version'] as String?)?.trim() ?? '1.0.0',
          ),
          wordCount: (item['wordCount'] as num?)?.toInt() ?? 0,
        );
      }
    } catch (_) {
      _imported.clear();
    }
  }

  List<BankSummary> get all => [...builtins, ..._imported.values];

  List<BankSummary> get imported => _imported.values.toList();

  BankSummary? byId(String id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }

  WordBankSource? sourceOf(String id) {
    final injected = sources[id];
    if (injected != null) return injected;
    final summary = byId(id);
    if (summary == null) return null;
    if (summary.builtin) return AssetBankSource(summary.meta);
    return ImportedBankSource(
      meta: summary.meta,
      readRaw: () => storage.read(id),
    );
  }

  Future<BankParseResult> import(String raw, {String? filename}) async {
    final base = _filenameBase(filename);
    final result = parseWordBank(
      raw,
      fallbackId: _uniqueId(base ?? 'imported'),
      fallbackName: base,
    );

    var id = _sanitizeId(result.bank.id);
    if (byId(id) != null) id = _uniqueId(id);

    final bank = WordBank(
      meta: WordBankMeta(
        id: id,
        name: result.bank.name,
        subtitle: result.bank.meta.subtitle,
        description: result.bank.meta.description,
        author: result.bank.meta.author,
        version: result.bank.meta.version,
      ),
      words: result.bank.words,
    );

    await storage.write(id, bank.encode(pretty: false));
    _imported[id] = BankSummary(meta: bank.meta, wordCount: bank.wordCount);
    await _saveIndex();
    return BankParseResult(bank, result.warnings);
  }

  Future<void> remove(String id) async {
    if (!_imported.containsKey(id)) {
      throw StateError('内置词库不能删除');
    }
    await storage.delete(id);
    _imported.remove(id);
    await _saveIndex();
  }

  Future<void> _saveIndex() async {
    final data = <String, dynamic>{
      'format': 'langobei-bank-index',
      'formatVersion': 1,
      'banks': [
        for (final b in _imported.values)
          {
            'id': b.id,
            'name': b.name,
            'subtitle': b.meta.subtitle,
            'description': b.meta.description,
            'author': b.meta.author,
            'version': b.meta.version,
            'wordCount': b.wordCount,
          },
      ],
    };
    await storage.writeIndex(jsonEncode(data));
  }

  static String _sanitizeId(String id) {
    final s = id
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9_-]+'), '-')
        .replaceAll(RegExp('^-+|-+\$'), '');
    return s.isEmpty ? 'imported' : s;
  }

  String _uniqueId(String base) {
    final clean = _sanitizeId(base);
    var candidate = clean;
    var n = 2;
    while (byId(candidate) != null) {
      candidate = '$clean-$n';
      n++;
    }
    return candidate;
  }

  static String? _filenameBase(String? filename) {
    if (filename == null) return null;
    final name = filename.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    final base = (dot > 0 ? name.substring(0, dot) : name).trim();
    return base.isEmpty ? null : base;
  }
}
