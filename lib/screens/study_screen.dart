import 'package:flutter/material.dart';
import 'package:liquid_glass_native/liquid_glass_native.dart' as native_glass;

import '../app_state.dart';
import '../widgets/hold_light.dart';
import '../widgets/home_arrival.dart';
import '../models/word.dart';
import '../widgets/glass.dart';
import '../theme.dart';
import '../widgets/flip_card.dart';
import '../widgets/rating_ribbon.dart';
import 'search_screen.dart';
import 'wrong_book_screen.dart';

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

  AppState get _state => widget.state;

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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxHeight < 620 ||
                MediaQuery.textScalerOf(context).scale(14) > 18;
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (!_finished && constraints.maxHeight < 260 + 180 * scale) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    _header(theme, compact: compact),
                    SizedBox(
                      height: (220 + 58 * scale).clamp(270.0, 440.0),
                      child: _cardArea(theme, compact: compact),
                    ),
                    _options(theme, compact: compact),
                    const SizedBox(height: 8),
                  ],
                ),
              );
            }
            return Column(
              children: [
                _header(theme, compact: compact),
                Expanded(
                  child: _finished
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: _finishedView(theme),
                        )
                      : _cardArea(theme, compact: compact),
                ),
                if (!_finished) _options(theme, compact: compact),
                SizedBox(height: compact ? 4 : 8),
              ],
            );
          },
        ),
      ),
    );
  }

  void _openSearch() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => SearchScreen(state: _state)));
  }

  void _openWrongBook() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => WrongBookScreen(state: _state)));
  }

  Widget _header(ThemeData theme, {required bool compact}) {
    final stat = _state.todayStat;
    final bankName = _state.activeBank?.name ?? bankTitle(_state.settings.bank);
    final titleStyle = AppStyle.pageTitle.copyWith(
      color: theme.colorScheme.primary,
    );
    final statsStyle = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppStyle.gutter,
        compact ? 4 : 10,
        AppStyle.gutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Arrive(EntryPart.title, child: Text('知新', style: titleStyle)),
              const Spacer(),
              Arrive(
                EntryPart.search,
                child: _GlassSearchButton(onTap: _openSearch),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Arrive(
              EntryPart.details,
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    bankName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text('今日 ${stat.choices} 次', style: statsStyle),
                  iosHold(
                    InkWell(
                      onTap: _openWrongBook,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: _MiniStat(
                          label: '错题本',
                          value: '${_state.wrongCount}',
                        ),
                      ),
                    ),
                    radius: 14,
                  ),
                  _MiniStat(label: '已掌握', value: '${_state.masteredCount}'),
                  if (!_finished)
                    Text('第 ${_answered + 1} 张', style: statsStyle),
                ],
              ),
            ),
          ),

          SizedBox(height: compact ? 5 : 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _base.isEmpty
                  ? 0
                  : (_baseIndex / _base.length).clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: theme.colorScheme.primary.withValues(
                alpha: 0.10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardArea(ThemeData theme, {required bool compact}) {
    final item = _current!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final horizontal = constraints.maxWidth < 360 ? 12.0 : 20.0;
        final vertical = compact ? 6.0 : 12.0;
        final cardHeight = (constraints.maxHeight - vertical * 2)
            .clamp(0.0, 520.0)
            .toDouble();
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontal,
            vertical: vertical,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: SizedBox(
                width: double.infinity,
                height: cardHeight,
                child: Arrive(
                  EntryPart.card,
                  child: FlipWordCard(
                    word: item.word,
                    revealed: _revealed,
                    isReview: item.fromWrongBook,
                    compact: compact,
                    textScale: scale,
                    onTap: _reveal,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _options(ThemeData theme, {required bool compact}) {
    final item = _current!;
    final isFresh = _state.progress[item.word.id] == null;
    final inBook = _state.isInWrongBook(item.word.id);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final controlHeight = (80 * textScale + 36).clamp(112, 280).toDouble();

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, compact ? 2 : 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Arrive(
            EntryPart.bookmark,
            child: Align(
              alignment: Alignment.centerLeft,
              child: IosHoldLight(
                child: TextButton.icon(
                  onPressed: () async {
                    if (inBook) {
                      await _state.removeFromWrongBook(item.word.id);
                    } else {
                      await _state.addToWrongBook(item.word);
                    }
                    if (mounted) setState(() {});
                  },
                  icon: Icon(
                    inBook ? Icons.bookmark_added : Icons.bookmark_add_outlined,
                    size: 18,
                  ),
                  label: Text(inBook ? '已在错题本（点一下移出）' : '加入错题本'),
                  style: TextButton.styleFrom(
                    backgroundColor: inBook
                        ? kWarn.withValues(alpha: .12)
                        : Colors.transparent,
                    foregroundColor: inBook
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            ),
          ),
          Arrive(
            EntryPart.controls,
            child: SizedBox(
              height: controlHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SingleChildScrollView(
                  reverse: true,
                  child: RatingRibbon(
                    revealed: _revealed,
                    confirm: isFresh,
                    onReveal: _reveal,
                    onRate: _answer,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _finishedView(ThemeData theme) {
    final empty = _base.isEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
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
              child: Icon(
                empty ? Icons.emoji_events_outlined : Icons.check_rounded,
                size: 44,
                color: empty ? kWarn : kGood,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              empty ? '这一轮没有待学的词' : '这一组学完了',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              empty ? '待复习的词都在错题本里，去「反思」清一清' : '本轮做了 $_answered 次选择',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            iosHold(
              FilledButton.icon(
                onPressed: () => setState(_regenerate),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(empty ? '重新生成一组' : '再来一组'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassSearchButton extends StatelessWidget {
  final VoidCallback onTap;

  const _GlassSearchButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (kNativeGlassAvailable) {
      return Semantics(
        button: true,
        label: '查词',
        child: IosHoldLight(
          child: native_glass.LiquidGlassIconButton(
            sfSymbol: 'magnifyingglass',
            fallbackIcon: Icons.search_rounded,
            onPressed: onTap,
            size: 44,
            iconSize: 20,
            tint: theme.colorScheme.primary.withValues(alpha: .18),
            iconColor: theme.colorScheme.primary,
          ),
        ),
      );
    }
    return Semantics(
      label: '查词',
      child: GlassAction(
        onPressed: onTap,
        minHeight: 44,
        padding: const EdgeInsets.all(10),
        child: Icon(
          Icons.search_rounded,
          size: 20,
          color: theme.colorScheme.primary,
        ),
      ),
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
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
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
