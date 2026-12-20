import 'dart:math' as math;

import '../bank/word_bank.dart';
import '../models/word.dart';

class DictEntry {
  final String word;
  final String translation;
  final String phonetic;
  final String pos;
  final String exchange;
  final bool oxford;
  final int collins;
  final int frq;
  final int bnc;
  final List<String> tags;

  const DictEntry({
    required this.word,
    required this.translation,
    this.phonetic = '',
    this.pos = '',
    this.exchange = '',
    this.oxford = false,
    this.collins = 0,
    this.frq = 0,
    this.bnc = 0,
    this.tags = const [],
  });

  factory DictEntry.fromJson(Map<String, dynamic> j) => DictEntry(
    word: j['w'] as String? ?? '',
    translation: j['t'] as String? ?? '',
    phonetic: j['p'] as String? ?? '',
    pos: j['o'] as String? ?? '',
    exchange: j['e'] as String? ?? '',
    oxford: (j['x'] as num?)?.toInt() == 1,
    collins: (j['c'] as num?)?.toInt() ?? 0,
    frq: (j['f'] as num?)?.toInt() ?? 0,
    bnc: (j['b'] as num?)?.toInt() ?? 0,
    tags: ((j['g'] as List?) ?? const []).map((e) => e as String).toList(),
  );

  int get rank {
    final f = frq > 0 ? frq : 1 << 30;
    final b = bnc > 0 ? bnc : 1 << 30;
    return math.min(f, b);
  }

  String get level {
    if (tags.contains('gk') || tags.contains('zk')) return 'easy';
    final r = rank;
    if (r <= 3000) return 'easy';
    if (r <= 8000) return 'normal';
    if (r <= 20000) return 'hard';
    return 'extra';
  }

  List<String> get tagLabels {
    final out = <String>[];
    for (final t in tags) {
      final label = switch (t) {
        'zk' => '中考',
        'gk' => '高考',
        'cet4' => '四级',
        'cet6' => '六级',
        'ky' => '考研',
        'toefl' => '托福',
        'ielts' => '雅思',
        'gre' => 'GRE',
        _ => null,
      };
      if (label != null) out.add(label);
    }
    return out;
  }

  List<({String label, String form})> get forms {
    if (exchange.isEmpty) return const [];
    final out = <({String label, String form})>[];
    for (final item in exchange.split('/')) {
      final i = item.indexOf(':');
      if (i <= 0) continue;
      final kind = item.substring(0, i);
      final form = item.substring(i + 1).trim();
      if (form.isEmpty) continue;
      final label = switch (kind) {
        'p' => '过去式',
        'd' => '过去分词',
        'i' => '现在分词',
        '3' => '第三人称',
        'r' => '比较级',
        't' => '最高级',
        's' => '复数',
        '0' => '原形',
        '1' => '原形变形',
        _ => null,
      };
      if (label != null) out.add((label: label, form: form));
    }
    return out;
  }

  Word toWord() => Word(
    id: dictWordId(word),
    word: word,
    phonetic: phonetic,
    pos: pos,
    meaning: translation,
    level: level,
    tier: 'core',
  );
}

String dictWordId(String word) => deriveWordId(word);
