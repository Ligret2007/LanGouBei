import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bank/bank_registry.dart';
import 'bank/word_bank.dart';
import 'models/word.dart';
import 'word_queue.dart';

class StudyItem {
  final Word word;

  final bool fromWrongBook;

  const StudyItem(this.word, {this.fromWrongBook = false});
}

class AppState extends ChangeNotifier {
  AppState();

  AppState.withRegistry(WordBankRegistry registry) : _registry = registry;

  static const String _key = 'langobei.state.v1';
  static const int dailyGoal = 20;

  List<Word> allWords = const [];

  WordBankRegistry? _registry;

  BankSummary? activeBank;

  bool get usesGaokaoCountdown =>
      settings.bank == kBankCore || settings.bank == kBankExt;

  List<BankSummary> get availableBanks => _registry?.all ?? const [];

  List<BankSummary> get importedBanks => _registry?.imported ?? const [];
  Map<String, WordProgress> progress = {};
  Map<String, DayStat> daily = {};

  Map<String, Word> extraWrong = {};
  Settings settings = Settings();
  int streak = 0;
  String? lastStudyDay;
  bool ready = false;

  SharedPreferences? _prefs;
  Timer? _saveTimer;
  final Random _random = Random();

  final Random _seedSource = Random();

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _registry ??= await WordBankRegistry.fromAssets();

    final saved = _prefs?.getString(_key);
    if (saved != null && saved.isNotEmpty) {
      try {
        final s = jsonDecode(saved) as Map<String, dynamic>;
        progress = (s['progress'] as Map<String, dynamic>? ?? {}).map(
          (k, v) =>
              MapEntry(k, WordProgress.fromJson(v as Map<String, dynamic>)),
        );
        daily = (s['daily'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, DayStat.fromJson(v as Map<String, dynamic>)),
        );
        settings = Settings.fromJson(
          s['settings'] as Map<String, dynamic>? ?? {},
        );
        extraWrong = (s['extra'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, Word.fromJson(v as Map<String, dynamic>)),
        );
        streak = (s['streak'] as num?)?.toInt() ?? 0;
        lastStudyDay = s['lastStudyDay'] as String?;
      } catch (_) {
        progress = {};
        daily = {};
        extraWrong = {};
      }
    }
    await _applyBank(settings.bank, persist: false);
    ready = true;
    notifyListeners();
  }

  Future<void> _applyBank(String id, {bool persist = true}) async {
    final registry = _registry;
    if (registry == null) return;
    final source = registry.sourceOf(id) ?? registry.sourceOf(kBankCore);
    if (source == null) {
      allWords = const [];
      activeBank = null;
      return;
    }
    final bank = await source.load();
    allWords = bank.words;
    activeBank = BankSummary(meta: bank.meta, wordCount: bank.wordCount);
    if (persist) {
      settings.bank = bank.id;
    }
  }

  Map<String, dynamic> toSnapshot() => {
    'progress': progress.map((k, v) => MapEntry(k, v.toJson())),
    'daily': daily.map((k, v) => MapEntry(k, v.toJson())),
    'extra': extraWrong.map((k, v) => MapEntry(k, v.toJson())),
    'settings': settings.toJson(),
    'streak': streak,
    'lastStudyDay': lastStudyDay,
  };

  Future<void> _saveNow() async {
    await _prefs?.setString(_key, jsonEncode(toSnapshot()));
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), _saveNow);
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    await _saveNow();
  }

  static String dayKey([DateTime? d]) {
    final t = d ?? DateTime.now();
    return '${t.year.toString().padLeft(4, '0')}-'
        '${t.month.toString().padLeft(2, '0')}-'
        '${t.day.toString().padLeft(2, '0')}';
  }

  String get todayKey => dayKey();
  DayStat get todayStat => daily[todayKey] ?? DayStat();

  int? get daysToExam {
    if (!usesGaokaoCountdown) return null;
    final y = settings.examYear;
    if (y == null) return null;
    final exam = DateTime(y, 6, 7);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = exam.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }

  List<Word> get bankWords => allWords;

  int get bankTotal => bankWords.length;

  List<Word> get wrongBookWords {
    final out = <Word>[];
    final seen = <String>{};
    for (final w in bankWords) {
      if (progress[w.id]?.inWrongBook ?? false) {
        out.add(w);
        seen.add(w.id);
      }
    }
    for (final w in extraWrong.values) {
      if (seen.contains(w.id)) continue;
      if (progress[w.id]?.inWrongBook ?? false) out.add(w);
    }
    return out;
  }

  bool isInWrongBook(String id) => progress[id]?.inWrongBook ?? false;

  Future<void> addToWrongBook(Word word) async {
    final p = progress[word.id] ?? WordProgress();
    if (p.inWrongBook) {
      notifyListeners();
      return;
    }
    p.inWrongBook = true;
    p.lastSeenMs = DateTime.now().millisecondsSinceEpoch;
    progress[word.id] = p;
    if (!bankWords.any((w) => w.id == word.id)) {
      extraWrong[word.id] = word;
    }
    notifyListeners();
    await _saveNow();
  }

  Future<void> removeFromWrongBook(String id) async {
    final p = progress[id];
    if (p == null || !p.inWrongBook) return;
    p.inWrongBook = false;
    extraWrong.remove(id);
    notifyListeners();
    await _saveNow();
  }

  int get wrongCount => wrongBookWords.length;

  int get masteredCount =>
      bankWords.where((w) => progress[w.id]?.mastered ?? false).length;

  double get masteredRatio => bankTotal == 0 ? 0 : masteredCount / bankTotal;

  int get studiedCount =>
      bankWords.where((w) => progress[w.id]?.seen ?? false).length;

  Map<String, int> get levelCounts {
    final counts = <String, int>{for (final l in kLevels) l: 0};
    for (final w in bankWords) {
      counts[w.level] = (counts[w.level] ?? 0) + 1;
    }
    return counts;
  }

  double get overallAccuracy {
    final total = progress.values.fold<int>(
      0,
      (s, p) => s + p.knowCount + p.fuzzyCount + p.unknownCount,
    );
    if (total == 0) return 0;
    final correct = progress.values.fold<int>(0, (s, p) => s + p.knowCount);
    return correct / total;
  }

  List<MapEntry<String, DayStat>> recentDays(int n) {
    final out = <MapEntry<String, DayStat>>[];
    final now = DateTime.now();
    for (var i = n - 1; i >= 0; i--) {
      final k = dayKey(now.subtract(Duration(days: i)));
      out.add(MapEntry(k, daily[k] ?? DayStat()));
    }
    return out;
  }

  List<Word> pickStudyWords({int size = 20, int? seed}) {
    final buckets = bucketByLevel(
      bankWords.where((w) {
        final p = progress[w.id];
        if (p == null) return true;
        return !p.mastered && !p.inWrongBook;
      }),
    );

    final rng = Random(seed ?? _seedSource.nextInt(1 << 31));
    for (final level in kLevels) {
      final fresh = <Word>[];
      final seen = <Word>[];
      for (final w in buckets[level]!) {
        (progress[w.id] == null ? fresh : seen).add(w);
      }
      fresh.shuffle(rng);
      seen.sort(
        (a, b) => (progress[a.id]?.lastSeenMs ?? 0).compareTo(
          progress[b.id]?.lastSeenMs ?? 0,
        ),
      );
      buckets[level] = [...fresh, ...seen];
    }

    return buildBalancedQueue(buckets, rng: rng).take(size).toList();
  }

  Word? pickWrongBookWord({Set<String> exclude = const {}}) {
    final pool = wrongBookWords.where((w) => !exclude.contains(w.id)).toList();
    if (pool.isEmpty) return null;
    return pool[_random.nextInt(pool.length)];
  }

  List<StudyItem> buildReflectQueue({int size = 20}) {
    final list = wrongBookWords.toList()..shuffle(_random);
    return list
        .take(size)
        .map((w) => StudyItem(w, fromWrongBook: true))
        .toList();
  }

  void answer(
    Word word,
    Rating choice, {
    required int elapsedMs,
    required bool fromReflect,
    bool isReviewCard = false,
  }) {
    final p = progress[word.id] ?? WordProgress();
    final effective = (!fromReflect && elapsedMs > 3000)
        ? Rating.fuzzy
        : choice;

    if (choice == Rating.confirm) {
      p.knowCount += 1;
      p.forceMastered();
      p.inWrongBook = false;
      extraWrong.remove(word.id);
    } else {
      switch (choice) {
        case Rating.know:
          p.knowCount += 1;
          break;
        case Rating.fuzzy:
          p.fuzzyCount += 1;
          break;
        case Rating.unknown:
          p.unknownCount += 1;
          break;
        case Rating.confirm:
          break;
      }
      p.push(effective.code);

      if (choice == Rating.unknown) {
        p.inWrongBook = true;
      } else if (choice == Rating.know) {
        if (fromReflect || isReviewCard) {
          p.inWrongBook = false;
          extraWrong.remove(word.id);
        }
      }
    }

    p.lastSeenMs = DateTime.now().millisecondsSinceEpoch;
    progress[word.id] = p;

    final stat = daily[todayKey] ?? DayStat();
    stat.choices += 1;
    if (effective.code == 2) stat.correct += 1;
    daily[todayKey] = stat;

    _touchStreak();
    notifyListeners();
    _scheduleSave();
  }

  void _touchStreak() {
    final today = todayKey;
    if (lastStudyDay == today) return;
    final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    streak = lastStudyDay == yesterday ? streak + 1 : 1;
    lastStudyDay = today;
  }

  Future<void> completeOnboarding({
    required String bank,
    required int? examYear,
  }) async {
    settings = Settings(onboarded: true, bank: bank, examYear: examYear);
    notifyListeners();
    await _saveNow();
  }

  Future<void> setThemeMode(ThemeModeSetting mode) async {
    settings.themeMode = mode;
    notifyListeners();
    await _saveNow();
  }

  Future<void> setBank(String bank) async {
    if (_registry == null) return;
    if (activeBank?.id == bank) return;
    await _applyBank(bank);
    notifyListeners();
    await _saveNow();
  }

  Future<BankParseResult> importBank(String raw, {String? filename}) async {
    final registry = _registry;
    if (registry == null) throw const BankFormatException('词库还没加载完');
    final result = await registry.import(raw, filename: filename);
    await setBank(result.bank.id);
    return result;
  }

  Future<void> removeBank(String id) async {
    final registry = _registry;
    if (registry == null) return;
    await registry.remove(id);
    if (activeBank?.id == id) {
      await _applyBank(kBankCore);
    }
    notifyListeners();
    await _saveNow();
  }

  Future<String> exportBankJson(String id) async {
    final registry = _registry;
    if (registry == null) throw const BankFormatException('词库还没加载完');
    final source = registry.sourceOf(id);
    if (source == null) throw BankFormatException('找不到词库 $id');
    final bank = await source.load();
    return bank.encode();
  }

  Future<void> setExamYear(int? year) async {
    if (settings.examYear == year) return;
    settings.examYear = year;
    notifyListeners();
    await _saveNow();
  }

  Future<void> resetAll() async {
    final mode = settings.themeMode;

    progress = {};
    daily = {};
    extraWrong = {};
    streak = 0;
    lastStudyDay = null;
    settings = Settings(themeMode: mode);
    await _applyBank(kBankCore);
    notifyListeners();
    await _saveNow();
  }
}
