library;

import 'dart:math';

import 'models/word.dart';

Map<String, List<Word>> bucketByLevel(Iterable<Word> words) {
  final buckets = <String, List<Word>>{for (final l in kLevels) l: <Word>[]};
  for (final w in words) {
    final level = buckets.containsKey(w.level) ? w.level : 'normal';
    buckets[level]!.add(w);
  }
  return buckets;
}

List<Word> buildBalancedQueue(Map<String, List<Word>> buckets, {Random? rng}) {
  final random = rng ?? Random();
  final sizes = <String, int>{};
  final cursor = <String, int>{};
  var total = 0;
  for (final level in kLevels) {
    final n = buckets[level]?.length ?? 0;
    sizes[level] = n;
    cursor[level] = 0;
    total += n;
  }

  final out = <Word>[];
  while (out.length < total) {
    String? pick;
    var best = double.negativeInfinity;
    var tied = <String>[];
    for (final level in kLevels) {
      final n = sizes[level]!;
      final used = cursor[level]!;
      if (n == 0 || used >= n) continue;
      final due = (out.length + 1) * n / total - used;
      if (due > best + 1e-9) {
        best = due;
        tied = [level];
      } else if ((due - best).abs() <= 1e-9) {
        tied.add(level);
      }
    }
    if (tied.isEmpty) break;

    var choices = tied;
    if (tied.length > 1 && out.isNotEmpty) {
      final previous = out.last.level;
      final others = tied.where((l) => l != previous).toList();
      if (others.isNotEmpty) choices = others;
    }
    pick = choices.length == 1
        ? choices.first
        : choices[random.nextInt(choices.length)];
    out.add(buckets[pick]![cursor[pick]!]);
    cursor[pick] = cursor[pick]! + 1;
  }
  return out;
}
