import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/own_control/face.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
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
  // #docregion range
  late final _range = _motion.select(
    (knob) => AdjustRange.of(knob.step.toDouble(), min: 0, max: 10),
  );
  // #enddocregion range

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

  // #docregion build
  @override
  Widget buildControl(BuildContext context) => MotionScope(
    motion: _motion,
    child: InputRegion(
      interactions: _interactions,
      // #docregion feedback
      feedback: (event) => event is StepEvent ? MotionHaptic.selection : null,
      // #enddocregion feedback
      adjustRange: _range,
      semantics: SemanticsProperties(
        label: 'Volume',
        slider: true,
        value: '${widget.value}',
        increasedValue: '${math.min(widget.value + 1, KnobMotion.steps)}',
        decreasedValue: '${math.max(widget.value - 1, 0)}',
      ),
      child: KnobFace(volume: _volume, scale: _scale),
    ),
  );
  // #enddocregion build
}

// #docregion motion
final class KnobMotion(final int _start) extends Motion {
  static const steps = 10;
  static const _band = RubberBand(0, 10, dimension: 1.6);

  late final _turn = own(MotionValue<double>(_start.toDouble()));
  late final _press = own(MotionValue<double>(0));
  var _raw = 0.0;
  var _finger = 0.0;
  bool isHeld = false;

  double get shown => _turn.valueAt(now);
  double get pressed => _press.valueAt(now);

  /// The step it shows under a finger, and where it is heading otherwise.
  int get step => _turn.target.round().clamp(0, steps);

  void grab(double t, Offset arm) {
    advance(t);
    isHeld = true;
    _finger = arm.direction;
    _raw = _band.invert(_turn.valueAt(t));
    _turn.snap(t, _turn.valueAt(t));
    _press.retarget(t, 1, spring: Spring.snappy);
  }

  void follow(double t, Offset arm) {
    advance(t);
    _raw += steps * _wrapped(arm.direction - _finger) / KnobFace.sweep;
    _finger = arm.direction;
    _turn.snap(t, _band.apply(_raw));
  }

  void release(double t, double speed) {
    advance(t);
    isHeld = false;
    final lands = Projection.fast.landing(_turn.valueAt(t), speed);
    _turn
      ..setVelocity(t, speed)
      ..retarget(t, _stepAt(lands), spring: Spring.bouncy);
    _press.retarget(t, 0, spring: Spring.smooth);
  }

  void turnTo(double t, int step) {
    advance(t);
    _turn.retarget(t, _stepAt(step.toDouble()), spring: Spring.snappy);
  }

  static double _stepAt(double volume) =>
      volume.roundToDouble().clamp(0, steps.toDouble());

  static double _wrapped(double angle) =>
      (angle + math.pi) % (2 * math.pi) - math.pi;
}
// #enddocregion motion

// #docregion event
final class const StepEvent({required super.time, required super.source})
    extends InteractionEvent {}
// #enddocregion event

final class KnobInteraction({
  required final KnobMotion knob,
  required final ValueChanged<int> onStep,
}) extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;
  var _arm = Offset.zero;

  // #docregion takes
  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.adjustment};
  // #enddocregion takes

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
      // #docregion adjust
      case AdjustInput(:final command):
        knob.turnTo(input.time, switch (command) {
          ValueCommand.increase => before + 1,
          ValueCommand.decrease => before - 1,
          ValueCommand.increaseLarge => before + 3,
          ValueCommand.decreaseLarge => before - 3,
          ValueCommand.toMinimum => 0,
          ValueCommand.toMaximum => KnobMotion.steps,
        });
      // #enddocregion adjust
      default:
    }
    // #docregion report
    if (knob.step == before) return InteractionUpdate(verdict: verdict);
    onStep(knob.step);
    return InteractionUpdate(
      verdict: verdict,
      events: [StepEvent(time: input.time, source: input.source)],
    );
    // #enddocregion report
  }

  double _speed(Offset velocity) {
    final around = _arm.dx * velocity.dy - _arm.dy * velocity.dx;
    return KnobMotion.steps *
        around /
        math.max(_arm.distanceSquared, 400) /
        KnobFace.sweep;
  }
}
// #enddocregion

class const Player({super.key}) extends StatefulWidget {
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState() extends State<Player> {
  var _volume = 3;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: VolumeKnob(
          value: _volume,
          onChanged: (volume) => setState(() => _volume = volume),
        ),
      ),
      Text(
        '$_volume',
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 28,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

const demo = Demo(
  child: Player(),
  backdrop: Backdrop.aurora,
  height: 420,
  zoom: 1.7,
);
