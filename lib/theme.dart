import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/word.dart';
import 'widgets/hold_light.dart';

const Color kAccent = Color(0xFFFF8A3D);
const Color kActionPrimary = Color(0xFF535D98);
const Color kGood = Color(0xFF30A46C);
const Color kWarn = Color(0xFFF5A524);
const Color kBad = Color(0xFFE5484D);

const Color kLevelEasy = Color(0xFF2FA36B);
const Color kLevelNormal = Color(0xFFD9A400);
const Color kLevelHard = Color(0xFFF07C1E);
const Color kLevelExtra = Color(0xFFE5484D);

const Color kLevelEasyDark = Color(0xFF4CC38A);
const Color kLevelNormalDark = Color(0xFFE9C24B);
const Color kLevelHardDark = Color(0xFFFF9E4D);
const Color kLevelExtraDark = Color(0xFFFF6B70);

const double kMaxContentWidth = 560;

abstract final class AppStyle {
  static const gutter = 20.0;
  static const cardRadius = 24.0;
  static const itemRadius = 18.0;
  static const pageTitle = TextStyle(
    fontSize: 25,
    fontWeight: FontWeight.w800,
    letterSpacing: -.55,
    height: 1.25,
  );
  static const subTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -.3,
    height: 1.3,
  );
  static const action = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: .1,
  );
}

Color levelColor(String level, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (level) {
    'easy' => dark ? kLevelEasyDark : kLevelEasy,
    'normal' => dark ? kLevelNormalDark : kLevelNormal,
    'hard' => dark ? kLevelHardDark : kLevelHard,
    'extra' => dark ? kLevelExtraDark : kLevelExtra,
    _ => dark ? kLevelNormalDark : kLevelNormal,
  };
}

Color seedColorFrom(double hue, double saturation, double lightness) {
  return HSLColor.fromAHSL(
    1,
    hue.clamp(0.0, 360.0),
    saturation.clamp(0.0, 1.0),
    lightness.clamp(0.15, 0.85),
  ).toColor();
}

Color get defaultSeedColor =>
    seedColorFrom(kBaseHue, kBaseSaturation, kBaseLightness);

const Color kLightScaffold = Color(0xFFF3F4F6);
const Color kLightSurface = Colors.white;
const Color kLightOnSurface = Color(0xFF1B1C1F);
const Color kLightOnSurfaceVariant = Color(0xFF60646F);
const Color kLightSurfaceLow = Color(0xFFFAFAFB);
const Color kLightSurfaceHigh = Color(0xFFF0F1F3);
const Color kLightOutline = Color(0xFFD6D8DE);

const Color kDarkScaffold = Color(0xFF0F1013);
const Color kDarkSurface = Color(0xFF191A1D);
const Color kDarkOnSurface = Color(0xFFE9EAEC);
const Color kDarkOnSurfaceVariant = Color(0xFFA7A9AF);
const Color kDarkSurfaceLow = Color(0xFF141518);
const Color kDarkSurfaceHigh = Color(0xFF232428);
const Color kDarkOutline = Color(0xFF3A3C42);

const Color kNeutralSeed = Color(0xFF7C7D82);

ThemeData buildTheme(Brightness brightness, Color seed) {
  final isDark = brightness == Brightness.dark;

  final accent = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    secondary: kAccent,
  );
  final neutral = ColorScheme.fromSeed(
    seedColor: kNeutralSeed,
    brightness: brightness,
  );

  final surface = isDark ? kDarkSurface : kLightSurface;

  final scheme = neutral.copyWith(
    primary: accent.primary,
    onPrimary: accent.onPrimary,
    primaryContainer: accent.primaryContainer,
    onPrimaryContainer: accent.onPrimaryContainer,
    inversePrimary: accent.inversePrimary,
    tertiary: accent.tertiary,
    onTertiary: accent.onTertiary,
    secondary: kAccent,
    onSecondary: Colors.white,
    surface: surface,
    onSurface: isDark ? kDarkOnSurface : kLightOnSurface,
    onSurfaceVariant: isDark ? kDarkOnSurfaceVariant : kLightOnSurfaceVariant,
    surfaceContainerLowest: isDark ? const Color(0xFF0C0D0F) : Colors.white,
    surfaceContainerLow: isDark ? kDarkSurfaceLow : kLightSurfaceLow,
    surfaceContainer: isDark ? kDarkSurface : kLightSurface,
    surfaceContainerHigh: isDark ? kDarkSurfaceHigh : kLightSurfaceHigh,
    surfaceContainerHighest: isDark
        ? const Color(0xFF2A2B30)
        : const Color(0xFFE9EAEE),
    surfaceDim: isDark ? kDarkScaffold : const Color(0xFFE6E7EB),
    surfaceBright: isDark ? const Color(0xFF33353A) : Colors.white,
    outline: isDark ? kDarkOutline : kLightOutline,
    outlineVariant: isDark ? const Color(0xFF2C2E33) : const Color(0xFFE4E6EA),
    scrim: Colors.black,
    shadow: Colors.black,
  );

  return ThemeData(
    colorScheme: scheme,
    textTheme: const TextTheme(
      headlineSmall: AppStyle.pageTitle,
      bodyMedium: TextStyle(height: 1.45),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        letterSpacing: .1,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.onSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      textStyle: TextStyle(color: scheme.surface, fontSize: 13),
    ),
    scaffoldBackgroundColor: isDark ? kDarkScaffold : kLightScaffold,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      titleTextStyle: AppStyle.subTitle.copyWith(color: scheme.primary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: AppStyle.action,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: surface,
      indicatorColor: scheme.primary.withValues(alpha: 0.14),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 24,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: scheme.onSurface,
      contentTextStyle: TextStyle(
        color: scheme.surface,
        fontWeight: FontWeight.w500,
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
    sliderTheme: SliderThemeData(
      activeTrackColor: scheme.primary,
      thumbColor: scheme.primary,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedForegroundColor: scheme.onPrimaryContainer,
        selectedBackgroundColor: scheme.primaryContainer,
      ),
    ),
  );
}

String formatPhonetic(String phonetic) {
  final t = phonetic.trim().replaceAll(RegExp(r'^/+|/+$'), '');
  return t.isEmpty ? '' : '/$t/';
}

class SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final shadowTint = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: dark ? 0.025 : 0.018),
      Colors.black.withValues(alpha: dark ? 0.22 : 0.036),
    );
    final card = iosHold(
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppStyle.cardRadius),
          border: Border.all(
            color: dark
                ? theme.colorScheme.outlineVariant.withValues(alpha: 0.35)
                : Colors.white,
            width: dark ? 1 : 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: shadowTint,
              blurRadius: 22,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: child,
      ),
      radius: AppStyle.cardRadius,
      card: true,
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppStyle.cardRadius),
      child: card,
    );
  }
}

class GridBackground extends StatelessWidget {
  final Widget child;

  const GridBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final line = (dark ? Colors.white : Colors.black).withValues(
      alpha: dark ? 0.052 : 0.035,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _GridPainter(
              color: line,
              accent: theme.colorScheme.primary.withValues(
                alpha: dark ? 0.068 : 0.045,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color color;
  final Color accent;

  _GridPainter({required this.color, required this.accent});

  static const double _step = 28;

  @override
  void paint(Canvas canvas, Size size) {
    final fine = Paint()
      ..color = color
      ..strokeWidth = 0.6
      ..isAntiAlias = false;
    final bold = Paint()
      ..color = accent
      ..strokeWidth = 0.9
      ..isAntiAlias = false;

    var i = 0;
    for (double x = 0; x <= size.width; x += _step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 4 == 0 ? bold : fine,
      );
      i++;
    }
    i = 0;
    for (double y = 0; y <= size.height; y += _step) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 4 == 0 ? bold : fine,
      );
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.accent != accent;
}

class TagChip extends StatelessWidget {
  final String text;
  final Color? color;

  final double strength;

  const TagChip(this.text, {super.key, this.color, this.strength = 0.10});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: strength),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: c,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
