import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const RangePicker({super.key}) extends StatefulWidget {
  @override
  State<RangePicker> createState() => _RangePickerState();
}

class _RangePickerState()
    extends State<RangePicker>
    with SingleTickerProviderStateMixin {
  static const _box = Size(440, 84);
  static const _shape = LiquidRoundedSuperellipse(radius: 34);

  final _lens = ValueNotifier(_at(0));
  final _glass = ValueNotifier(_lifted(0));
  late final _lift = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..addListener(_write);
  var _x = 0.0;

  // #docregion look
  static LiquidGlassLayerFrame _lifted(double lift) => LiquidGlassLayerFrame(
    settings: LiquidGlassSettings.ios27Lens(lift: lift),
  );

  static LiquidGlassShapeFrame _at(double x, {double lift = 0}) =>
      LiquidGlassShapeFrame(
        shape: _shape,
        rect: Rect.fromLTWH(x + 8, 8, 100, 68).inflate(6 * lift),
      );

  void _write() {
    _lens.value = _at(_x, lift: _lift.value);
    _glass.value = _lifted(_lift.value);
  }
  // #enddocregion look

  void _move(DragUpdateDetails drag) {
    _x = (_x + drag.delta.dx).clamp(0, 330);
    _write();
  }

  @override
  void dispose() {
    _lift.dispose();
    _lens.dispose();
    _glass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragDown: (_) => _lift.forward(),
    onHorizontalDragUpdate: _move,
    onHorizontalDragEnd: (_) => _lift.reverse(),
    onHorizontalDragCancel: _lift.reverse,
    child: SizedBox.fromSize(
      size: _box,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Track(),
          CustomPaint(painter: _Plate(_lens, _lift)),
          const Ranges(),
          LiquidGlassLayer.live(
            frame: _glass,
            child: LiquidGlass.live(
              frame: _lens,
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

class const Track({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: ShapeDecoration(
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(42)),
      ),
      color: Color(0xFFD3E2DA),
    ),
  );
}

class _Plate(
  final ValueListenable<LiquidGlassShapeFrame> lens,
  final Animation<double> lift,
) extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRSuperellipse(
    RSuperellipse.fromRectAndRadius(
      lens.value.rect!,
      const Radius.circular(34),
    ),
    Paint()..color = Color.fromRGBO(255, 255, 255, 1 - lift.value),
  );

  @override
  bool shouldRepaint(_Plate oldDelegate) => false;
}

class const Ranges({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      children: [
        for (final range in ['Day', 'Week', 'Month', 'Year'])
          Expanded(
            child: Center(
              child: Text(
                range,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0E2A20),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

const demo = Demo(
  child: RangePicker(),
  height: 220,
  zoom: 1.4,
  brightness: Brightness.light,
);
