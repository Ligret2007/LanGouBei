import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/word.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/year_wheel.dart';

/// 首次启动的四页引导
class OnboardingScreen extends StatefulWidget {
  final AppState state;

  const OnboardingScreen({super.key, required this.state});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();

  /// 年份滚轮（2027-2040）的控制器，初值停在第一年
  final FixedExtentScrollController _yearController =
      FixedExtentScrollController(initialItem: 0);
  int _page = 0;

  String _bank = kBankCore;
  int _examYear = kExamYearMin;

  static const int _pages = 4;

  bool _advancing = false;

  String get _selectedTitle {
    for (final bank in kOtherBanks) {
      if (bank.id == _bank) return bank.title;
    }
    return bankTitle(_bank);
  }

  @override
  void dispose() {
    _controller.dispose();
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_advancing) return;
    if (_page == _pages - 1) {
      widget.state.completeOnboarding(bank: _bank, examYear: _examYear);
      return;
    }
    final duration = Motion.duration(context, Motion.page);
    if (duration == Duration.zero) {
      _controller.jumpToPage(_page + 1);
      return;
    }
    _advancing = true;
    try {
      await _controller.nextPage(duration: duration, curve: Motion.standard);
    } finally {
      _advancing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Semantics(
                label: '第 ${_page + 1} 步，共 $_pages 步',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages, (i) {
                    final active = i == _page;
                    return AnimatedContainer(
                      duration: Motion.duration(context, Motion.fade),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: active
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withValues(
                                alpha: .18,
                              ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _introPage(theme),
                  _bankPage(theme),
                  _examPage(theme),
                  _readyPage(theme),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: GlassAction(
                  onPressed: _next,
                  color: theme.colorScheme.primary,
                  child: Text(
                    _page == _pages - 1 ? '开始背单词' : '下一步',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 内容在常规高度居中；大字号或短屏时可以滚动，底部操作固定可见。
  Widget _centeredPage({required Widget child}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          primary: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Align(
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------- 第 1 页：介绍 ----------------
  Widget _introPage(ThemeData theme) {
    return _centeredPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.auto_stories_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(height: 28),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'LangoBei',
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '源于世界上最负责的英语老师\n催促我背单词',
            style: theme.textTheme.titleLarge?.copyWith(
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '开源地址：github.com/Ligret2007/LanGouBei',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            '——高三生 Ligret',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- 第 2 页：选词库 ----------------
  Widget _bankPage(ThemeData theme) {
    final scheme = theme.colorScheme;
    return SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '选一个词库',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '之后可以在「更多」里随时切换，已经背过的词不会丢',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),

          // 全部词库：高考两套之外，四级/六级/雅思也已经做进词库包里
          Text(
            '高考词库',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final bank in const [kBankCore, kBankExt]) ...[
            _OnboardingBankCard(
              title: bankTitle(bank),
              subtitle: bankSubtitle(bank),
              icon: bank == kBankCore
                  ? Icons.flag_rounded
                  : Icons.rocket_launch_rounded,
              selected: _bank == bank,
              onTap: () => setState(() => _bank = bank),
            ),
            const SizedBox(height: 10),
          ],

          const SizedBox(height: 8),
          Text(
            '其他词库',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final bank in kOtherBanks) ...[
            _OnboardingBankCard(
              title: bank.title,
              subtitle: bank.subtitle,
              icon: switch (bank.id) {
                'cet4' => Icons.school_rounded,
                'cet6' => Icons.workspace_premium_rounded,
                'ielts' => Icons.public_rounded,
                _ => Icons.menu_book_rounded,
              },
              selected: _bank == bank.id,
              onTap: () => setState(() => _bank = bank.id),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  // ---------------- 第 3 页：高考年份（滚动选择） ----------------
  Widget _examPage(ThemeData theme) {
    final today = DateTime.now();
    final days = DateTime(
      _examYear,
      6,
      7,
    ).difference(DateTime(today.year, today.month, today.day)).inDays;

    return _centeredPage(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '哪一年参加高考？',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '上下滚动选年份，加载页会按它显示倒计时',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          YearWheel(
            controller: _yearController,
            value: _examYear,
            onChanged: (y) => setState(() => _examYear = y),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.event_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '距离 $_examYear 年高考还有 ${days < 0 ? 0 : days} 天',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- 第 4 页：就绪 ----------------
  Widget _readyPage(ThemeData theme) {
    return _centeredPage(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: kGood.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.rocket_launch_rounded,
              color: kGood,
              size: 48,
            ),
          ),
          const SizedBox(height: 26),
          Text(
            '一切准备就绪',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '祝你好运',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 26),
          Text(
            '$_examYear 年高考 · $_selectedTitle',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 引导页的词库卡片：比 BankOption 更有引导感——图标 + 选中勾 + 明确的选中描边
class _OnboardingBankCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _OnboardingBankCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final compact =
        MediaQuery.textScalerOf(context).scale(16) > 22 ||
        MediaQuery.sizeOf(context).width < 350;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: Motion.duration(context, Motion.fade),
          curve: Motion.standard,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? scheme.primary
                  : scheme.outlineVariant.withValues(alpha: 0.7),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              if (!compact) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(
                      alpha: selected ? 0.16 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 22, color: scheme.primary),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 22,
                color: selected ? scheme.primary : scheme.outlineVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
