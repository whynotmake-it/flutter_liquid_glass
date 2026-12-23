import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/own_control/face.dart';
import 'package:glass_docs_demos/demos/own_control/knob.dart' show KnobMotion;

/// The knob's input at the third step of the page, before it tells the app.
// #docregion interaction
final class KnobInteraction({required final KnobMotion knob})
    extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;
  var _arm = Offset.zero;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _center = input.regionSize.center(Offset.zero);
        _arm = input.position - _center;
        knob.grab(input.time, _arm);
        return const InteractionUpdate(verdict: InteractionVerdict.claimed);
      case PointerMoveInput():
        _arm = input.position - _center;
        knob.follow(input.time, _arm);
      case PointerUpInput():
        knob.release(input.time, _speed(input.velocity));
      case PointerCancelInput():
        knob.release(input.time, 0);
      default:
    }
    return InteractionUpdate.none;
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
