import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/hold_light.dart';
import '../models/word.dart';
import '../widgets/rating_ribbon.dart';
import '../theme.dart';
import '../widgets/flip_card.dart';

class ReflectScreen extends StatefulWidget {
  final AppState state;

  const ReflectScreen({super.key, required this.state});

  @override
  State<ReflectScreen> createState() => ReflectScreenState();
}

class ReflectScreenState extends State<ReflectScreen> {
  List<StudyItem> _queue = const [];
  int _index = 0;
  bool _revealed = false;
  bool _finished = false;
  int _answered = 0;
  int _removed = 0;
  DateTime _shownAt = DateTime.now();

  AppState get _state => widget.state;

  @override
  void initState() {
    super.initState();
    _regenerate();
  }

  void _regenerate() {
    _queue = _state.buildReflectQueue();
    _index = 0;
    _answered = 0;
    _removed = 0;
    _revealed = false;
    _finished = _queue.isEmpty;
    _shownAt = DateTime.now();
  }

  void refreshIfStale() {
    final stale = _queue.isEmpty
        ? _state.wrongCount > 0
        : _queue.any(
            (i) => !(_state.progress[i.word.id]?.inWrongBook ?? false),
          );
    if (stale) setState(_regenerate);
  }

  void _reveal() {
    if (!_revealed) setState(() => _revealed = true);
  }

  void _answer(Rating choice) {
    if (_finished || _queue.isEmpty) return;
    final item = _queue[_index];
    final elapsed = DateTime.now().difference(_shownAt).inMilliseconds;

    _state.answer(
      item.word,
      choice,
      elapsedMs: elapsed,
      fromReflect: true,
      isReviewCard: true,
    );

    setState(() {
      _answered++;
      if (choice == Rating.know) _removed++;
      if (_index + 1 >= _queue.length) {
        _finished = true;
      } else {
        _index++;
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
                if (!_finished) _options(compact: compact),
                SizedBox(height: compact ? 4 : 8),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(ThemeData theme, {required bool compact}) {
    final style = theme.textTheme.labelMedium?.copyWith(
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
              Text(
                '反思',
                style: AppStyle.pageTitle.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '错题本 ${_state.wrongCount}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style?.copyWith(color: kWarn),
                ),
              ),
              if (!_finished)
                Text('${_index + 1} / ${_queue.length}', style: style),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '认出来就移出错题本，认不出就留着',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: compact ? 5 : 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _queue.isEmpty
                  ? 0
                  : (_index + (_finished ? 1 : 0)) / _queue.length,
              minHeight: 4,
              backgroundColor: kWarn.withValues(alpha: 0.10),
              valueColor: const AlwaysStoppedAnimation(kWarn),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardArea(ThemeData theme, {required bool compact}) {
    final item = _queue[_index];
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth < 360 ? 12.0 : 20.0;
        final vertical = compact ? 6.0 : 12.0;
        final cardHeight = (constraints.maxHeight - vertical * 2)
            .clamp(0.0, 280.0)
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
                child: FlipWordCard(
                  word: item.word,
                  revealed: _revealed,
                  isReview: true,
                  compact: compact,
                  textScale: MediaQuery.textScalerOf(context).scale(1),
                  onTap: _reveal,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _options({required bool compact}) => Padding(
    padding: EdgeInsets.fromLTRB(12, 0, 12, compact ? 2 : 4),
    child: RatingRibbon(
      revealed: _revealed,
      review: true,
      onReveal: _reveal,
      onRate: _answer,
    ),
  );

  Widget _finishedView(ThemeData theme) {
    final empty = _queue.isEmpty;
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
                color: (empty ? theme.colorScheme.primary : kGood).withValues(
                  alpha: 0.10,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                empty ? Icons.inbox_outlined : Icons.cleaning_services_rounded,
                size: 42,
                color: empty ? theme.colorScheme.primary : kGood,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              empty ? '错题本是空的' : '这一轮反思完成',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              empty
                  ? '先去「知新」学几个词，选「不认识」就会进这里'
                  : '移出错题本 $_removed 个 · 作答 $_answered 次',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            iosHold(
              FilledButton.icon(
                onPressed: () => setState(_regenerate),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('再刷一轮'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
