import 'package:flutter/widgets.dart';

/// Round logical layout dimensions to the device-pixel grid without reducing
/// accessibility text scaling. Text rasterization may land between pixels;
/// preserving the user's nonlinear TextScaler takes precedence over rounding.
class CrispPixels extends StatelessWidget {
  final Widget child;

  const CrispPixels({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final dpr = mq.devicePixelRatio;
    if (dpr <= 0) return child;

    final size = Size(
      (mq.size.width * dpr).ceilToDouble() / dpr,
      (mq.size.height * dpr).ceilToDouble() / dpr,
    );
    return MediaQuery(
      data: mq.copyWith(size: size),
      child: child,
    );
  }
}

/// Retained for callers that need to normalize a scale without changing it.
/// The step is ignored intentionally: accessibility scaling must remain exact.
class PixelSnappingTextScaler extends TextScaler {
  final TextScaler _inner;
  const PixelSnappingTextScaler(this._inner, double step);

  @override
  double scale(double fontSize) => _inner.scale(fontSize);

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => _inner.textScaleFactor;

  @override
  bool operator ==(Object other) =>
      other is PixelSnappingTextScaler && other._inner == _inner;

  @override
  int get hashCode => _inner.hashCode;
}
