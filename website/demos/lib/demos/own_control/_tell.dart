import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/own_control/face.dart';
import 'package:glass_docs_demos/demos/own_control/knob.dart' show KnobMotion;

// The knob at the fourth step of the page: it tells the app, and knows no
// haptics and no keys yet.

// #docregion interaction
final class KnobInteraction({
  required final KnobMotion knob,
  required final ValueChanged<int> onStep,
}) extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;
  var _arm = Offset.zero;

  @override
  InteractionUpdate handle(InteractionInput input) {
    final before = knob.step;
    var verdict = InteractionVerdict.none;
    switch (input) {
      case PointerDownInput() when accepts(input):
        _center = input.regionSize.center(Offset.zero);
        _arm = input.position - _center;
        knob.grab(input.time, _arm);
        verdict = InteractionVerdict.claimed;
      case PointerMoveInput():
        _arm = input.position - _center;
        knob.follow(input.time, _arm);
      case PointerUpInput():
        knob.release(input.time, _speed(input.velocity));
      case PointerCancelInput():
        knob.release(input.time, 0);
      default:
    }
    if (knob.step != before) onStep(knob.step);
    return InteractionUpdate(verdict: verdict);
  }

  double _speed(Offset velocity) {
    final around = _arm.dx * velocity.dy - _arm.dy * velocity.dx;
    return KnobMotion.steps *
        around /
        math.max(_arm.distanceSquared, 400) /
        KnobFace.sweep;
  }
}
// #enddocregion interaction

// #docregion widget
class const VolumeKnob({
  /// From 0 to 10.
  required final int value,
  required final ValueChanged<int> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<VolumeKnob> createState() => _VolumeKnobState();
}

class _VolumeKnobState()
    extends State<VolumeKnob>
    with ControlledValue<VolumeKnob> {
  late final _motion = KnobMotion(widget.value);
  late final _interactions = <Interaction>[
    KnobInteraction(
      knob: _motion,
      onStep: (step) => notifyChanged(() => widget.onChanged(step)),
    ),
  ];
  late final _volume = _motion.select((knob) => knob.shown);
  late final _scale = _motion.select((knob) => 1 + 0.06 * knob.pressed);

  @override
  MotionClock get valueClock => _motion.clock;

  @override
  late final ValueListenable<bool> userDriving = _motion.select(
    (knob) => knob.isHeld,
  );

  @override
  void syncFromWidget() {
    if (_motion.step == widget.value) return;
    _motion.turnTo(_motion.clock.now, widget.value);
  }

  @override
  Widget buildControl(BuildContext context) => MotionScope(
    motion: _motion,
    child: InputRegion(
      interactions: _interactions,
      child: KnobFace(volume: _volume, scale: _scale),
    ),
  );
}
// #enddocregion widget
