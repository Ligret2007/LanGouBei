import 'package:flutter/animation.dart';

/// 全站动效节奏。
///
/// 时长和曲线都集中在这里：想整体调慢、调柔和，只改这一个文件，
/// 不用去各页面里翻 `Duration(milliseconds: ...)` 和 `Curves.xxx`。
///
/// 取值按 iOS 26/27 液态玻璃这一代的手感校准（与 Material 默认差别很大）：
/// - 面板/卡片出现与收起 220–280ms，按压反馈 100–140ms；
/// - 曲线用「先快后稳」的缓出（easeOut 系），不是 Android 那套慢淡入；
/// - 大块位移（整页切换）略长，但也不过 360ms，翻完不会给人“等动画”的感觉。
class Motion {
  Motion._();

  // ———————————————————— 时长 ————————————————————

  /// 卡片翻面：600ms 太长，420ms 刚好能看清翻过去
  static const Duration flip = Duration(milliseconds: 420);

  /// 卡片区内换内容（换题、空状态、列表刷新）
  static const Duration content = Duration(milliseconds: 280);

  /// 整页切换（底部板块、引导翻页）
  static const Duration page = Duration(milliseconds: 360);

  /// 小元素淡入 / 尺寸变化（指示点、提示条）
  static const Duration fade = Duration(milliseconds: 200);

  /// 按压反馈：按钮/图标按下到回弹的时长上限
  static const Duration press = Duration(milliseconds: 140);

  /// 启动页
  static const Duration splash = Duration(milliseconds: 900);

  // ———————————————————— 曲线 ————————————————————

  /// 默认曲线：先快后稳，起步快，收尾长
  static const Curve standard = Cubic(0.20, 0.90, 0.25, 1.0);

  /// 强调曲线：大块位移（切页）用它，起步略缓、落位更稳
  static const Curve emphasized = Cubic(0.25, 0.85, 0.25, 1.0);

  /// 翻面专用：两头缓、中间快，翻到一半时像“停一下”
  static const Curve flipCurve = Cubic(0.45, 0.05, 0.20, 1.0);

  /// 进入（淡入 + 轻微位移）
  static const Curve enter = Cubic(0.22, 0.90, 0.26, 1.0);

  /// 离开：比进入快，避免退场拖沓
  static const Curve exit = Cubic(0.30, 0.00, 0.22, 1.0);

  /// 轻微回弹（启动页图标落位）：只冲过头 24%，克制
  static const Curve overshoot = Cubic(0.34, 1.24, 0.64, 1.0);
}
