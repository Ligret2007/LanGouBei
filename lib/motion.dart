import 'package:flutter/widgets.dart';

abstract final class Motion {
  static const flip = Duration(milliseconds: 380);
  static const content = Duration(milliseconds: 285);
  static const wordChange = Duration(milliseconds: 320);
  static const page = Duration(milliseconds: 365);
  static const settle = Duration(milliseconds: 245);
  static const fade = Duration(milliseconds: 180);
  static const press = Duration(milliseconds: 90);
  static const splash = Duration(milliseconds: 1100);

  static const standard = Cubic(.22, .72, .26, 1);
  static const emphasized = Cubic(.28, .08, .18, 1);
  static const snap = Cubic(.17, .84, .23, 1);
  static const compress = Cubic(.18, .54, .32, 1);
  static const flipCurve = Cubic(.32, .02, .21, 1.085);
  static const enter = Cubic(.18, .76, .24, 1);
  static const exit = Cubic(.48, .04, .78, .52);
  static const overshoot = Cubic(.22, .88, .32, 1.18);

  static Duration duration(BuildContext context, Duration normal) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;
}
