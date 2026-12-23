import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_overview/_trail.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Interrupted({super.key}) extends StatefulWidget {
  @override
  State<Interrupted> createState() => _InterruptedState();
}

class _InterruptedState()
    extends State<Interrupted>
    with SingleTickerProviderStateMixin {
  // #docregion look
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  final _value = MotionValue<double>(0);

  void _toggle() {
    _controller.toggle();
    withSpring(
      const Spring(duration: 0.7, bounce: 0.3),
      () => _value.target = 1 - _value.target,
    );
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }
  // #enddocregion look

  final _taps = ValueNotifier(0);

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      _taps.value++;
      _toggle();
    },
    child: Column(
      spacing: 18,
      children: [
        Expanded(
          child: Trail(
            label: 'AnimationController',
            taps: _taps,
            place: _curved,
            color: GlassColors.systemOrange,
          ),
        ),
        Expanded(
          child: Trail(
            label: 'MotionValue',
            taps: _taps,
            place: _value.asAnimation,
            color: GlassColors.systemBlue,
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Interrupted(),
  height: 440,
  zoom: 1.1,
  padding: EdgeInsets.fromLTRB(24, 18, 24, 18),
);
