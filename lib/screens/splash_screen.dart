import 'package:flutter/material.dart';

import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';

/// 打开软件时的加载页：显示高考倒计时
class SplashScreen extends StatefulWidget {
  final AppState state;

  const SplashScreen({super.key, required this.state});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _disableAnimations = false;
  bool _hasReadMotionPreference = false;

  @override
  void initState() {
    super.initState();
    // MediaQuery is inherited and must not be read in initState. Start at the
    // animation's final frame; didChangeDependencies applies the real duration
    // before the first frame, respecting reduced motion on initial startup.
    _c = AnimationController(vsync: this, duration: Motion.splash, value: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotionPreference();
  }

  @override
  void didUpdateWidget(covariant SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateMotionPreference();
  }

  void _updateMotionPreference() {
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (_hasReadMotionPreference && disabled == _disableAnimations) return;

    final isInitialPreference = !_hasReadMotionPreference;
    _hasReadMotionPreference = true;
    _disableAnimations = disabled;
    _c.duration = Motion.duration(context, Motion.splash);

    if (disabled) {
      _c.value = 1;
    } else if (isInitialPreference) {
      _c.value = 0;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = widget.state.daysToExam;

    final compact = MediaQuery.sizeOf(context).height < 680;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.surfaceContainerLow,
              theme.scaffoldBackgroundColor,
              theme.colorScheme.surfaceContainerLow,
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _c, curve: Motion.standard),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final small =
                    compact ||
                    constraints.maxHeight < 600 ||
                    MediaQuery.textScalerOf(context).scale(16) > 22;
                return SingleChildScrollView(
                  primary: false,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      children: [
                        SizedBox(height: small ? 20 : 48),
                        ScaleTransition(
                          scale: Tween<double>(begin: 0.85, end: 1).animate(
                            CurvedAnimation(
                              parent: _c,
                              curve: Motion.overshoot,
                            ),
                          ),
                          child: Container(
                            width: small ? 68 : 84,
                            height: small ? 68 : 84,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Icon(
                              Icons.auto_stories_rounded,
                              color: Colors.white,
                              size: small ? 36 : 44,
                            ),
                          ),
                        ),
                        SizedBox(height: small ? 12 : 20),
                        Text(
                          'LangoBei',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '把单词变成你的',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        SizedBox(height: small ? 20 : 40),
                        if (days != null) ...[
                          Text(
                            '距离高考仅有',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '$days',
                                  style:
                                      (small
                                              ? theme.textTheme.displayMedium
                                              : theme.textTheme.displayLarge)
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: theme.colorScheme.primary,
                                            height: 1,
                                          ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '天',
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                        color: theme.colorScheme.primary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${widget.state.settings.examYear} 年 6 月 7 日',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ] else
                          Text(
                            '今天也要背单词',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        SizedBox(height: small ? 20 : 48),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              size: 12,
                              color: kAccent.withValues(alpha: 0.9),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '——高三生 Ligret',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: small ? 12 : 24),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
