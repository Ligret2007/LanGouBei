import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'crisp.dart';
import 'models/word.dart';
import 'screens/onboarding_screen.dart';
import 'screens/shell.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';
import 'widgets/glass.dart';
import 'widgets/home_arrival.dart';
import 'motion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  final state = AppState();
  await state.load();
  runApp(LangoBeiApp(state: state));
}

class LangoBeiApp extends StatelessWidget {
  final AppState state;

  const LangoBeiApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = state.settings;
        return MaterialApp(
          title: 'LangoBei',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light, defaultSeedColor),
          darkTheme: buildTheme(Brightness.dark, defaultSeedColor),
          themeMode: switch (s.themeMode) {
            ThemeModeSetting.system => ThemeMode.system,
            ThemeModeSetting.light => ThemeMode.light,
            ThemeModeSetting.dark => ThemeMode.dark,
          },
          themeAnimationCurve: Motion.standard,
          themeAnimationDuration: Motion.fade,
          home: RootGate(state: state),
          builder: (context, child) {
            final content = Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                child: child ?? const SizedBox.shrink(),
              ),
            );
            return CrispPixels(
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: kLiquidGlass && !MediaQuery.highContrastOf(context)
                    ? GridBackground(child: content)
                    : content,
              ),
            );
          },
        );
      },
    );
  }
}

class RootGate extends StatefulWidget {
  final AppState state;

  const RootGate({super.key, required this.state});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> with WidgetsBindingObserver {
  bool _splashDone = false;
  bool _wasOnboarded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _wasOnboarded = widget.state.settings.onboarded;
    if (_wasOnboarded) _startSplashTimer();
  }

  void _startSplashTimer() {
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.detached) {
      widget.state.flush();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    if (!state.settings.onboarded) return OnboardingScreen(state: state);

    if (!_wasOnboarded) {
      _wasOnboarded = true;
      _startSplashTimer();
    }

    if (!_splashDone) return SplashScreen(state: state);
    return HomeArrival(child: Shell(state: state));
  }
}
