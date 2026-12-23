import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/own_control/face.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion motion
final class KnobMotion() extends Motion {
  late final _turn = own(MotionValue<double>(3));
  late final _press = own(MotionValue<double>(0));
  var _finger = 0.0;

  double get shown => _turn.valueAt(now);
  double get pressed => _press.valueAt(now);

  void grab(double t, Offset arm) {
    advance(t);
    _finger = arm.direction;
    _press.retarget(t, 1, spring: Spring.snappy);
  }

  void follow(double t, Offset arm) {
    advance(t);
    final turned = 10 * _wrapped(arm.direction - _finger) / KnobFace.sweep;
    _finger = arm.direction;
    _turn.snap(t, (_turn.valueAt(t) + turned).clamp(0, 10));
  }

  void release(double t) {
    advance(t);
    _press.retarget(t, 0, spring: Spring.smooth);
  }

  static double _wrapped(double angle) =>
      (angle + math.pi) % (2 * math.pi) - math.pi;
}
// #enddocregion motion

// #docregion interaction
final class KnobInteraction({required final KnobMotion knob})
    extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _center = input.regionSize.center(Offset.zero);
        knob.grab(input.time, input.position - _center);
        return const InteractionUpdate(verdict: InteractionVerdict.claimed);
      case PointerMoveInput():
        knob.follow(input.time, input.position - _center);
      case PointerUpInput() || PointerCancelInput():
        knob.release(input.time);
      default:
    }
    return InteractionUpdate.none;
  }
}
// #enddocregion interaction

// #docregion widget
class const VolumeKnob({super.key}) extends StatefulWidget {
  @override
  State<VolumeKnob> createState() => _VolumeKnobState();
}

class _VolumeKnobState() extends State<VolumeKnob> {
  final _motion = KnobMotion();
  late final _interactions = <Interaction>[KnobInteraction(knob: _motion)];
  late final _volume = _motion.select((knob) => knob.shown);
  late final _scale = _motion.select((knob) => 1 + 0.06 * knob.pressed);

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _motion,
    child: InputRegion(
      interactions: _interactions,
      child: KnobFace(volume: _volume, scale: _scale),
    ),
  );
}
// #enddocregion widget
// #enddocregion

const demo = Demo(
  child: VolumeKnob(),
  backdrop: Backdrop.aurora,
  height: 280,
  zoom: 1.3,
);
