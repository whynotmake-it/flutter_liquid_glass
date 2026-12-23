import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tooltip/_mouse.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Rainfall({super.key}) extends StatelessWidget {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _rain = [72, 58, 61, 44, 38, 29, 18, 24, 47, 83, 96, 88];
  static const _size = Size(312, 130);

  // #docregion look
  static Rect _barOf(int month) {
    const slot = 26.0;
    final height = _size.height * _rain[month] / 100;
    return Rect.fromLTWH(
      month * slot + 3,
      _size.height - height,
      slot - 6,
      height,
    );
  }

  @override
  Widget build(BuildContext context) => GlassTooltip(
    message: 'Rain by month',
    configurationAt: (position) {
      final month = position.dx ~/ 26;
      final bar = _barOf(month);
      if (position.dy < bar.top) return null;
      return GlassTooltipConfiguration(
        '${_months[month]}, ${_rain[month]} mm',
        rect: bar,
      );
    },
    child: const CustomPaint(size: _size, painter: _Chart(_barOf)),
  );
  // #enddocregion look
}

class const _Chart(final Rect Function(int month) barOf) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var month = 0; month < 12; month++) {
      final bar = barOf(month);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar, const Radius.circular(5)),
        Paint()
          ..color = Color.lerp(
            const Color(0xFF8FD3FF),
            const Color(0xFF1C5BD8),
            bar.height / size.height,
          )!,
      );
    }
  }

  @override
  bool shouldRepaint(_Chart oldDelegate) => barOf != oldDelegate.barOf;
}
// #enddocregion

const demo = Demo(
  child: MouseArrow(child: Rainfall()),
  height: 360,
  zoom: 1.6,
);
