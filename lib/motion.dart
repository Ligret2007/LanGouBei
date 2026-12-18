import 'package:flutter/widgets.dart';

/// 指尖拖动直接映射到位移；只在松手、点按和内容替换时插值。
abstract final class Motion {
  static const flip = Duration(milliseconds: 380);
  static const content = Duration(milliseconds: 260);
  static const page = Duration(milliseconds: 330);
  static const settle = Duration(milliseconds: 210);
  static const fade = Duration(milliseconds: 180);
  static const press = Duration(milliseconds: 115);
  static const splash = Duration(milliseconds: 740);

  static const standard = Cubic(.22, .68, .28, 1);
  static const emphasized = Cubic(.26, .08, .16, 1);
  static const snap = Cubic(.16, .76, .22, 1);
  static const compress = Cubic(.32, .02, .58, 1);
  static const flipCurve = Cubic(.38, .02, .32, 1);
  static const enter = Cubic(.18, .72, .24, 1);
  // AnimatedSwitcher 退场时从 1 反向读这条曲线。
  static const exit = Cubic(.42, 0, .78, .48);
  static const overshoot = Cubic(.24, .92, .38, 1.10);

  static Duration duration(BuildContext context, Duration normal) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;
}
