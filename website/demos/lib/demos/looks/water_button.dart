import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/water_button.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WaterTheBed({super.key}) extends StatefulWidget {
  @override
  State<WaterTheBed> createState() => _WaterTheBedState();
}

class _WaterTheBedState() extends State<WaterTheBed> {
  static const _full = 3;

  final _tank = MotionValue<double>(1 / _full);
  var _cans = 1;

  // #docregion look
  void _pour() {
    setState(() => _cans = _cans == _full ? 0 : _cans + 1);
    withSpring(Spring.bouncy, () => _tank.target = _cans / _full);
  }

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: GlassButton(
      onPressed: _pour,
      style: GlassButtonStyle(
        builder: (context, details) => WaterBody(
          details: details,
          level: _tank,
          controlSize: GlassControlSize.large,
        ),
      ),
      child: SizedBox(
        width: 128,
        child: Text(
          _cans == _full ? 'Bed is full' : 'Water the bed',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: WaterTheBed(),
  backdrop: Backdrop.bloom,
  height: 320,
  zoom: 2.8,
);
