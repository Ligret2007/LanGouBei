import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langobei/crisp.dart';

void main() {
  group('PixelSnappingTextScaler', () {
    test('保留辅助功能字号缩放（不得吸附或减小）', () {
      final s = PixelSnappingTextScaler(const TextScaler.linear(1.15), .5);
      expect(s.scale(12), closeTo(13.8, 1e-9));
      expect(s.scale(16), closeTo(18.4, 1e-9));
      expect(s.scale(12), greaterThanOrEqualTo(12));
    });

    test('2.0 像素比 + 1.15 系统字号：保留用户缩放', () {
      const dpr = 2.0;
      final s = PixelSnappingTextScaler(const TextScaler.linear(1.15), 1 / dpr);

      // 像素对齐不应把辅助功能字号往上或往下修改。
      for (final size in [
        10.0,
        11.0,
        12.0,
        13.0,
        14.0,
        16.0,
        18.0,
        20.0,
        22.0,
        28.0,
        36.0,
      ]) {
        expect(s.scale(size), closeTo(size * 1.15, 1e-9));
      }
    });

    test('1.0 缩放 + 整数字号：原样返回', () {
      final s = PixelSnappingTextScaler(TextScaler.noScaling, 1 / 2.0);
      expect(s.scale(16), 16.0);
      expect(s.scale(12), 12.0);
    });

    test('非整数设备像素比下仍保留原始字号', () {
      const dpr = 1.5;
      final s = PixelSnappingTextScaler(TextScaler.noScaling, 1 / dpr);
      for (final size in [13.0, 15.0, 17.0]) {
        expect(s.scale(size), size);
      }
    });

    test('字号为 0 时不炸', () {
      final s = PixelSnappingTextScaler(const TextScaler.linear(1.15), 0.5);
      expect(s.scale(0), 0.0);
    });

    test('相同文本缩放的实例相等（MediaQuery 不会因它反复重建）', () {
      final a = PixelSnappingTextScaler(const TextScaler.linear(1.15), 0.5);
      final b = PixelSnappingTextScaler(const TextScaler.linear(1.15), 0.5);
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });
  });
}
