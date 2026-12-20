import 'package:flutter/material.dart';

class BookMark extends StatelessWidget {
  const BookMark({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(size * .235);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          BoxShadow(
            color: const Color(0xff303453).withValues(alpha: .22),
            blurRadius: size * .23,
            offset: Offset(0, size * .11),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: Image.asset(
          'assets/book.png',
          width: size,
          height: size,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

class NapOrbit extends StatelessWidget {
  const NapOrbit({super.key, required this.approach, required this.drift});
  final double approach, drift;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: 342,
      height: 224,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          for (final side in [-1.0, 1.0])
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .0018)
                ..translateByDouble(
                  side * (109 + drift * 5 + 140 * (1 - approach)),
                  side * (30 + 8 * drift),
                  0,
                  1,
                )
                ..rotateZ(side * (.32 + drift * .05))
                ..rotateY(side * (.34 + .85 * (1 - approach))),
              child: Container(
                width: 106,
                height: 134,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(19),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: side < 0
                        ? [const Color(0xffedf3ff), const Color(0xffb2c6f2)]
                        : [const Color(0xfff4efff), const Color(0xffc8beec)],
                  ),
                  border: Border.all(color: Colors.white70),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x30252b50),
                      blurRadius: 18,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      side < 0 ? 'nap' : 'dream',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                        letterSpacing: -.9,
                        color: Color(0xff31365a),
                      ),
                    ),
                    Text(
                      side < 0 ? '小睡' : '做梦',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xff535d88),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .003)
              ..translateByDouble(0, -8 + drift * 6, 0, 1)
              ..rotateZ(-.09 + .055 * drift)
              ..rotateY((1 - approach) * 1.25)
              ..rotateX(.14 * drift),
            child: const BookMark(size: 136),
          ),
        ],
      ),
    ),
  );
}
