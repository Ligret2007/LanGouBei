library;

const List<String> kLevels = ['easy', 'normal', 'hard', 'extra'];

const String kBankCore = 'core';
const String kBankExt = 'ext';

const int kExamYearMin = 2027;
const int kExamYearMax = 2040;

List<int> get kExamYears => [
  for (var y = kExamYearMin; y <= kExamYearMax; y++) y,
];

String bankTitle(String bank) => bank == kBankExt ? '高考：我是大神' : '高考：我是菜鸟';

String bankSubtitle(String bank) =>
    bank == kBankExt ? '3540 词 · 在菜鸟的基础上增加低频词' : '3014 词 · 基础到进阶，覆盖高考高频';

const List<({String id, String title, String subtitle})> kOtherBanks = [
  (id: 'cet4', title: '四级词汇', subtitle: '3849 词 · 四级大纲词 · 词库来自 ECDICT'),
  (id: 'cet6', title: '六级词汇', subtitle: '5407 词 · 六级大纲词 · 词库来自 ECDICT'),
  (id: 'ielts', title: '雅思词汇', subtitle: '5040 词 · 雅思高频 · 词库来自 ECDICT'),
  (id: 'ky', title: '考研词汇', subtitle: '4801 词 · 考研大纲词 · 词库来自 ECDICT'),
];

int clampExamYear(int? year) {
  if (year == null) return kExamYearMin;
  if (year < kExamYearMin) return kExamYearMin;
  if (year > kExamYearMax) return kExamYearMax;
  return year;
}

class Word {
  final String id;
  final String word;
  final String phonetic;
  final String pos;
  final String meaning;
  final String level;
  final String tier; // core = 保底 3000，ext = 高分词汇

  const Word({
    required this.id,
    required this.word,
    required this.phonetic,
    required this.pos,
    required this.meaning,
    required this.level,
    required this.tier,
  });

  String get levelLabel => level.isEmpty ? 'normal' : level;

  Map<String, dynamic> toJson() => {
    'id': id,
    'word': word,
    if (phonetic.isNotEmpty) 'phonetic': phonetic,
    if (pos.isNotEmpty) 'pos': pos,
    if (meaning.isNotEmpty) 'meaning': meaning,
    'level': level,
    'tier': tier,
  };

  factory Word.fromJson(Map<String, dynamic> j) => Word(
    id: j['id'] as String,
    word: j['word'] as String,
    phonetic: j['phonetic'] as String? ?? '',
    pos: j['pos'] as String? ?? '',
    meaning: j['meaning'] as String? ?? '',
    level: j['level'] as String? ?? 'normal',
    tier: j['tier'] as String? ?? 'core',
  );

  List<WordSense> get senses => parseWordSenses(meaning, fallbackPos: pos);
}

class WordSense {
  final String partOfSpeech;
  final String meaning;

  const WordSense(this.partOfSpeech, this.meaning);
}

List<WordSense> parseWordSenses(String raw, {String fallbackPos = ''}) {
  final normalized = raw
      .replaceAll(r'\n', '\n')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final posPattern =
      r'(?:interj|modal|pron|conj|prep|ad|adv|adj|aux|abbr|pref|suf|art|num|int|vt|vi|v|n|a)\.';
  final senseStart = RegExp('^($posPattern)\\s*(.*)\$', caseSensitive: false);
  final inlineStart = RegExp(
    '(?<!^)(?<![A-Za-z])($posPattern)\\s*',
    caseSensitive: false,
  );
  final senses = <WordSense>[];
  String? currentPos;
  final currentMeaning = StringBuffer();

  String withPeriod(String value) =>
      '${value.trim().replaceAll(RegExp(r'\.+$'), '')}.';

  void flush() {
    if (currentPos == null) return;
    final text = currentMeaning.toString().trim();
    if (text.isNotEmpty) senses.add(WordSense(currentPos, text));
    currentMeaning.clear();
  }

  final segments = normalized.split(RegExp(r'[;；\n]+'));
  for (final rawSegment in segments) {
    var segment = rawSegment.trim();
    if (segment.isEmpty) continue;

    final inline = inlineStart.firstMatch(segment);
    final first = senseStart.firstMatch(segment);
    if (first == null &&
        inline == null &&
        currentPos == null &&
        fallbackPos.trim().isNotEmpty) {
      currentPos = withPeriod(fallbackPos);
      currentMeaning.write(segment);
      continue;
    }

    final match = senseStart.firstMatch(segment);
    if (match != null) {
      flush();
      currentPos = match.group(1)!;
      if (!currentPos.endsWith('.')) currentPos = '$currentPos.';
      segment = match.group(2)?.trim() ?? '';
      if (segment.isNotEmpty) currentMeaning.write(segment);
      continue;
    }

    if (inline != null) {
      final before = segment.substring(0, inline.start).trim();
      if (before.isNotEmpty) {
        if (currentPos == null && fallbackPos.trim().isNotEmpty) {
          currentPos = withPeriod(fallbackPos);
          currentMeaning.write(before);
        } else if (currentPos != null) {
          if (currentMeaning.isNotEmpty) currentMeaning.write('\n');
          currentMeaning.write(before);
        }
      }
      flush();
      final tail = segment.substring(inline.start);
      final next = senseStart.firstMatch(tail);
      if (next != null) {
        currentPos = next.group(1)!;
        if (!currentPos.endsWith('.')) currentPos = '$currentPos.';
        final text = next.group(2)?.trim() ?? '';
        if (text.isNotEmpty) currentMeaning.write(text);
      }
    } else if (currentPos != null) {
      if (currentMeaning.isNotEmpty) currentMeaning.write('\n');
      currentMeaning.write(segment);
    }
  }
  flush();
  return senses;
}

enum Rating { unknown, fuzzy, know, confirm }

extension RatingX on Rating {
  int get code => switch (this) {
    Rating.unknown => 0,
    Rating.fuzzy => 1,
    Rating.know => 2,
    Rating.confirm => 2,
  };
}

class WordProgress {
  int knowCount;
  int fuzzyCount;
  int unknownCount;

  List<int> recent;

  bool inWrongBook;

  int lastSeenMs;

  WordProgress({
    this.knowCount = 0,
    this.fuzzyCount = 0,
    this.unknownCount = 0,
    List<int>? recent,
    this.inWrongBook = false,
    this.lastSeenMs = 0,
  }) : recent = recent ?? <int>[];

  bool get mastered => recent.length >= 3 && recent.every((c) => c == 2);

  bool get seen => knowCount + fuzzyCount + unknownCount > 0;

  bool get isFresh => !seen && recent.isEmpty;

  void push(int code) {
    recent.add(code);
    if (recent.length > 3) recent.removeAt(0);
  }

  void forceMastered() {
    recent = [2, 2, 2];
  }

  Map<String, dynamic> toJson() => {
    'k': knowCount,
    'f': fuzzyCount,
    'u': unknownCount,
    'r': recent,
    'w': inWrongBook,
    't': lastSeenMs,
  };

  factory WordProgress.fromJson(Map<String, dynamic> j) => WordProgress(
    knowCount: (j['k'] as num?)?.toInt() ?? 0,
    fuzzyCount: (j['f'] as num?)?.toInt() ?? 0,
    unknownCount: (j['u'] as num?)?.toInt() ?? 0,
    recent: ((j['r'] as List?) ?? const [])
        .map((e) => (e as num).toInt())
        .toList(),
    inWrongBook: j['w'] as bool? ?? false,
    lastSeenMs: (j['t'] as num?)?.toInt() ?? 0,
  );
}

class DayStat {
  int choices; // 今天一共做了多少次选择
  int correct; // 其中选「认识 / 确定认识」的次数

  DayStat({this.choices = 0, this.correct = 0});

  double get accuracy => choices == 0 ? 0 : correct / choices;

  Map<String, dynamic> toJson() => {'c': choices, 'r': correct};

  factory DayStat.fromJson(Map<String, dynamic> j) => DayStat(
    choices: (j['c'] as num?)?.toInt() ?? 0,
    correct: (j['r'] as num?)?.toInt() ?? 0,
  );
}

enum ThemeModeSetting { system, light, dark }

const double kBaseHue = 229;
const double kBaseSaturation = 1.00;
const double kBaseLightness = 0.55;

class Settings {
  bool onboarded;
  String bank; // core / ext
  int? examYear; // 参加高考的年份，null 表示不参加

  ThemeModeSetting themeMode;

  Settings({
    this.onboarded = false,
    this.bank = 'core',
    this.examYear,
    this.themeMode = ThemeModeSetting.system,
  });

  Map<String, dynamic> toJson() => {
    'onboarded': onboarded,
    'bank': bank,
    'examYear': examYear,
    'themeMode': themeMode.name,
  };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    onboarded: j['onboarded'] as bool? ?? false,
    bank: j['bank'] as String? ?? 'core',
    examYear: (j['examYear'] as num?)?.toInt(),
    themeMode: ThemeModeSetting.values.firstWhere(
      (m) => m.name == j['themeMode'],
      orElse: () => ThemeModeSetting.system,
    ),
  );
}
