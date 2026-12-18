import 'dart:async';

import 'package:flutter/material.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart';

import '../app_state.dart';
import '../models/word.dart';
import '../widgets/card_switch.dart';
import '../widgets/glass.dart';
import '../theme.dart';
import '../widgets/flip_card.dart';
import 'search_screen.dart';
import 'wrong_book_screen.dart';

/// 知新：按队列过词，选「不认识」进错题本；每答 5 个词实时插一张错题卡
class StudyScreen extends StatefulWidget {
  final AppState state;

  const StudyScreen({super.key, required this.state});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  List<Word> _base = const [];
  int _baseIndex = 0;
  Word? _reviewWord;
  int _sinceReview = 0;
  final Set<String> _reviewedIds = {};

  int _answered = 0;
  bool _revealed = false;
  bool _finished = true;
  DateTime _shownAt = DateTime.now();

  /// 换词期间临时抑制原生玻璃：页面/卡片在动的时候每帧都重新采样，
  /// 底栏和玻璃按钮会跟着闪。0.45s 后恢复（比卡片切换动画的 280ms 略长）。
  ///
  /// 用 `_glassSuppressed` 记住「已经抑制过」：连点多次时只 suppress 一次、
  /// 只 unsuppress 一次（这两个 API 是引用计数的，漏一次配对会让玻璃永远隐藏）。
  Timer? _glassRestoreTimer;
  bool _glassSuppressed = false;

  AppState get _state => widget.state;

  void _suppressGlassBriefly() {
    if (!kNativeGlassAvailable) return;
    if (!_glassSuppressed) {
      _glassSuppressed = true;
      NativeLiquidGlassLifecycle.suppressGlassEffects();
    }
    _glassRestoreTimer?.cancel();
    _glassRestoreTimer = Timer(const Duration(milliseconds: 450), () {
      _glassRestoreTimer = null;
      if (!_glassSuppressed) return;
      _glassSuppressed = false;
      NativeLiquidGlassLifecycle.unsuppressGlassEffects();
    });
  }

  @override
  void dispose() {
    if (_glassRestoreTimer != null) {
      _glassRestoreTimer!.cancel();
      _glassRestoreTimer = null;
    }
    if (_glassSuppressed) {
      _glassSuppressed = false;
      NativeLiquidGlassLifecycle.unsuppressGlassEffects();
    }
    super.dispose();
  }

  StudyItem? get _current {
    final r = _reviewWord;
    if (r != null) return StudyItem(r, fromWrongBook: true);
    if (_baseIndex < _base.length) return StudyItem(_base[_baseIndex]);
    return null;
  }

  @override
  void initState() {
    super.initState();
    _regenerate();
  }

  void _regenerate() {
    _base = _state.pickStudyWords();
    _baseIndex = 0;
    _reviewWord = null;
    _sinceReview = 0;
    _reviewedIds.clear();
    _answered = 0;
    _revealed = false;
    _shownAt = DateTime.now();
    _finished = _current == null;
  }

  void _reveal() {
    if (!_revealed) setState(() => _revealed = true);
  }

  void _answer(Rating choice) {
    final item = _current;
    if (item == null || _finished) return;
    // 换词时卡片在滑入滑出；这期间让原生玻璃先隐一下，避免底栏/按钮跟着闪。
    _suppressGlassBriefly();
    final elapsed = DateTime.now().difference(_shownAt).inMilliseconds;

    _state.answer(
      item.word,
      choice,
      elapsedMs: elapsed,
      fromReflect: false,
      isReviewCard: item.fromWrongBook,
    );

    setState(() {
      _answered++;
      if (item.fromWrongBook) {
        _reviewWord = null;
      } else {
        _baseIndex++;
        _sinceReview++;
      }

      // 每 5 个基础词插一张错题；错题本是空的就等下次再试
      if (_reviewWord == null && _sinceReview >= 5) {
        final w = _state.pickWrongBookWord(exclude: _reviewedIds);
        if (w != null) {
          _reviewWord = w;
          _reviewedIds.add(w.id);
          _sinceReview = 0;
        }
      }

      _finished = _current == null;
      if (!_finished) {
        _revealed = false;
        _shownAt = DateTime.now();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            _header(theme),
            Expanded(child: _finished ? _finishedView(theme) : _cardArea(theme)),
            if (!_finished) _options(theme),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SearchScreen(state: _state)),
    );
  }

  void _openWrongBook() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WrongBookScreen(state: _state)),
    );
  }

  Widget _header(ThemeData theme) {
    final stat = _state.todayStat;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('知新',
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.primary)),
              const SizedBox(width: 10),
              TagChip(_state.settings.bank == 'ext' ? '高分词库' : '保底词库'),
              const Spacer(),
              Text('今日 ${stat.choices} 次',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(width: 6),
              _GlassSearchButton(onTap: _openSearch),
            ],
          ),
          // 错题本 / 已掌握 / 第 N 张 合成一行，节省纵向空间给卡片
          const SizedBox(height: 4),
          Row(
            children: [
              InkWell(
                onTap: _openWrongBook,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: _MiniStat(label: '错题本', value: '${_state.wrongCount}'),
                ),
              ),
              const SizedBox(width: 14),
              _MiniStat(label: '已掌握', value: '${_state.masteredCount}'),
              const Spacer(),
              if (!_finished)
                Text('第 ${_answered + 1} 张',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _base.isEmpty ? 0 : (_baseIndex / _base.length).clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardArea(ThemeData theme) {
    final item = _current!;
    return GestureDetector(
      onTap: _reveal,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Center(
          child: CardSwitch(
            child: FlipWordCard(
              key: ValueKey('${item.word.id}-$_answered'),
              word: item.word,
              revealed: _revealed,
              isReview: item.fromWrongBook,
            ),
          ),
        ),
      ),
    );
  }

  Widget _options(ThemeData theme) {
    final item = _current!;
    final isFresh = _state.progress[item.word.id] == null;
    final inBook = _state.isInWrongBook(item.word.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 20, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 单独一个按钮：不表态也能把词收进错题本
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                if (inBook) {
                  await _state.removeFromWrongBook(item.word.id);
                } else {
                  await _state.addToWrongBook(item.word);
                }
                if (mounted) setState(() {});
              },
              icon: Icon(inBook ? Icons.bookmark_added : Icons.bookmark_add_outlined,
                  size: 18),
              label: Text(inBook ? '已在错题本（点一下移出）' : '加入错题本'),
              style: TextButton.styleFrom(
                foregroundColor: inBook ? kWarn : theme.colorScheme.primary,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          if (!_revealed)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: SizedBox(
                height: 46,
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _reveal,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('点击卡片 / 显示释义'),
                ),
              ),
            )
          else ...[
            if (isFresh) ...[
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _answer(Rating.confirm),
                    icon: const Icon(Icons.verified_outlined, size: 18),
                    label: const Text('确定认识（直接加入已掌握）'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      foregroundColor: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // 三个按钮严格等宽：把可用宽度三等分算成固定像素，
                  // 再传给原生玻璃按钮，玻璃胶囊就不会按文字长短各自缩放了。
                  final gap = 10.0;
                  final w = ((constraints.maxWidth - gap * 2) / 3).floorToDouble();
                  return Row(
                    children: [
                      _RateButton(
                        label: '不认识',
                        color: kBad,
                        width: w,
                        onTap: () => _answer(Rating.unknown),
                      ),
                      SizedBox(width: gap),
                      _RateButton(
                        label: '模糊',
                        color: kWarn,
                        width: w,
                        onTap: () => _answer(Rating.fuzzy),
                      ),
                      SizedBox(width: gap),
                      _RateButton(
                        label: '认识',
                        color: kGood,
                        width: w,
                        onTap: () => _answer(Rating.know),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _finishedView(ThemeData theme) {
    final empty = _base.isEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: (empty ? kWarn : kGood).withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(empty ? Icons.emoji_events_outlined : Icons.check_rounded,
                  size: 44, color: empty ? kWarn : kGood),
            ),
            const SizedBox(height: 20),
            Text(empty ? '这一轮没有待学的词' : '这一组学完了',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.primary)),
            const SizedBox(height: 8),
            Text(
              empty ? '待复习的词都在错题本里，去「反思」清一清' : '本轮做了 $_answered 次选择',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => setState(_regenerate),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(empty ? '重新生成一组' : '再来一组'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 右上角查词按钮：iOS 26+ 原生玻璃图标按钮，其它平台是普通圆形 Material 按钮。
class _GlassSearchButton extends StatelessWidget {
  final VoidCallback onTap;

  const _GlassSearchButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (kNativeGlassAvailable) {
      // 用 LiquidGlassContainer + Flutter 图标，而不是 LiquidGlassButton.icon：
      // 后者在 iOS 27 模拟器上玻璃出来了但 SF Symbol 不显示（空白圆）。
      return Semantics(
        button: true,
        label: '查词',
        child: LiquidGlassContainer(
          width: 44,
          height: 44,
          onTap: onTap,
          config: const LiquidGlassConfig(
            effect: LiquidGlassEffect.regular,
            shape: LiquidGlassEffectShape.circle,
            tint: null,
            interactive: true,
          ),
          child: Center(
            child: Icon(Icons.search_rounded,
                size: 20, color: theme.colorScheme.primary),
          ),
        ),
      );
    }
    return IconButton(
      onPressed: onTap,
      icon: const Icon(Icons.search_rounded, size: 22),
      visualDensity: VisualDensity.compact,
      tooltip: '查词',
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RichText(
      text: TextSpan(
        style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        children: [
          TextSpan(text: '$label '),
          TextSpan(
            text: value,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RateButton extends StatelessWidget {
  final String label;
  final Color color;
  final double width;
  final VoidCallback onTap;

  const _RateButton({
    required this.label,
    required this.color,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // iOS 26+ 用原生 UIKit 玻璃按钮：语义色（红=不认识 / 黄=模糊 / 绿=认识）由
    // 前景文字 + 极淡 tint 表达，玻璃本身保持通透；其余平台保留普通 Material 按钮。
    if (kNativeGlassAvailable) {
      return SizedBox(
        height: 52,
        width: width,
        child: LiquidGlassButton(
          label: label,
          onPressed: onTap,
          width: width,
          height: 52,
          tint: color.withValues(alpha: 0.35),
          foregroundColor: color,
          labelColor: color,
          labelTextStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          maxLines: 1,
          style: LiquidGlassButtonStyle.glass,
          glassEffectUnionId: 'langobei-rating',
        ),
      );
    }
    return SizedBox(
      height: 52,
      width: width,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.14),
          foregroundColor: color,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
