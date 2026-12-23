import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Puck({super.key}) extends StatefulWidget {
  @override
  State<Puck> createState() => _PuckState();
}

class _PuckState() extends State<Puck> {
  final _offset = MotionValue(Offset.zero);
  var _from = Offset.zero;

  // #docregion drag
  late final List<Interaction> _interactions = [
    DragInteraction(
      onStart: (drag) => _from = _offset.value,
      onUpdate: (drag) => _offset.target = _from + drag.translation,
      onEnd: (drag) => _home(drag.velocity),
      onCancel: (t) => _home(Offset.zero),
    ),
  ];

  void _home(Offset velocity) {
    _offset.velocity = velocity;
    withSpring(Spring.bouncy, () => _offset.target = Offset.zero);
  }
  // #enddocregion drag

  @override
  Widget build(BuildContext context) => MotionTransition(
    offset: _offset,
    child: InputRegion(
      interactions: _interactions,
      child: const GlassSurface(
        glass: Glass.clear(),
        child: SizedBox.square(dimension: 112),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: Puck(), backdrop: Backdrop.bloom, height: 340);
