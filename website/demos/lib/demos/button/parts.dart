import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FillTank({super.key}) extends StatefulWidget {
  @override
  State<FillTank> createState() => _FillTankState();
}

class _FillTankState() extends State<FillTank> {
  final _level = MotionValue<double>(1 / 3);
  var _pours = 1;

  void _pour() {
    _pours++;
    withSpring(Spring.bouncy, () => _level.target = (_pours % 4) / 3);
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassButton(
    onPressed: _pour,
    style: GlassButtonStyle(
      controlSize: GlassControlSize.large,
      builder: (context, details) => GlassSurface.live(
        frame: details.body,
        states: details.statesListenable,
        child: CustomPaint(
          painter: _Water(_level),
          child: GlassButtonLabel(
            foregroundColor: GlassDynamicColor.resolve(
              GlassColors.label,
              context,
            ),
            controlSize: GlassControlSize.large,
            child: details.label,
          ),
        ),
      ),
    ),
    child: const Text('Fill the tank'),
  );
  // #enddocregion look
}

class _Water(final MotionValue<double> level) extends CustomPainter {
  this : super(repaint: level);

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height * (1 - level.value.clamp(0.0, 1.0));
    canvas.drawRect(
      Rect.fromLTRB(0, top, size.width, size.height),
      Paint()..color = const Color(0xB31E9BF0),
    );
  }

  @override
  bool shouldRepaint(_Water old) => old.level != level;
}
// #enddocregion

const demo = Demo(
  child: FillTank(),
  backdrop: Backdrop.coast,
  height: 280,
  zoom: 2.4,
);
