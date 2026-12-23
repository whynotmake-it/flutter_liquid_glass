import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/switch_metrics.dart';
import 'package:apple_liquid_glass/src/motion_laws/small_lens_motion.dart';
import 'package:meta/meta.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassSwitchMetrics;

/// The springs of an iOS 27 switch.
@internal
abstract final class SwitchTuning() {
  /// The spring that carries the thumb, near critically damped.
  ///
  /// Fitted to recorded taps (switch passport, "Spec").
  static const thumbSpring = Spring.response(0.3, dampingRatio: 0.99);

  /// The spring of the track color turning on, critically damped.
  ///
  /// Fitted to the simulator's track color (switch passport, "Spec").
  static const onColorSpring = Spring.response(0.68);

  /// The spring of the track color turning off, critically damped.
  ///
  /// Fitted to the simulator's track color (switch passport, "Spec").
  static const offColorSpring = Spring.response(0.4);
}

/// The motion of an iOS 27 switch: thumb, track color and thumb lens.
///
/// A touch lifts the thumb lens. A tap toggles on release: the thumb
/// travels on a critically damped spring while the lens may still be
/// lifted, and the track color fades on its own spring, slower toward on
/// than toward off. A drag moves the thumb with the finger, with a rubber
/// band past each end; a drag that starts moving within [deadZoneWindow]
/// of the touch first crosses a [deadZone]. The drag flips the state the
/// switch shows each time the finger has travelled more than
/// [flipDistance] toward the other state since the touch or the last
/// flip; the track color follows each flip after [colorDelay]. The
/// release keeps the shown state if the drag ever flipped it and toggles
/// like a tap otherwise.
///
/// Under Reduce Motion (the motion's [Motion.traits]) the thumb never lifts or
/// grows and a drag holds it between the ends without the rubber band; its
/// travel and the track color move as usual. UISwitch lifts its thumb only
/// while pressed without Reduce Motion, keeps the 37 x 24 thumb size for a
/// press under it, and clamps a dragged thumb instead of rubber-banding it.
///
/// Times are seconds and positions pixels along the track.
///
/// Every part rests within [MotionRest]: invisible, NEAR. Each event goes
/// to [onEvent] as the command that raises it runs.
///
/// Measured, with the springs fitted to device recordings: the drag and release
/// (switch passport, "Spec").
///
/// See also:
///
///  * [SwitchEvent], what it tells its host.
///  * [GlassSwitchMetrics], the geometry it moves over.
///  * `GlassSwitch`, the widget that runs it.
final class SwitchMotion({
  required var bool _value,
  var GlassSwitchMetrics _metrics = GlassSwitchMetrics.ios,

  /// Hears each event the switch raises.
  final void Function(SwitchEvent event)? onEvent,
  super.clock,
}) extends Motion {
  /// Creates a switch resting at [value], stepped by [clock]
  /// ([MotionClock.instance] when null) on screen; its thumb lens filters
  /// its motion once per frame of that clock.
  this {
    _thumb = own(
      MotionValue<double>(
        _value ? _metrics.travel : 0,
        spring: SwitchTuning.thumbSpring,
        converter: MotionConverter.length,
      ),
    );
    _color = own(
      MotionValue<double>(
        _value ? 1 : 0,
        spring: SwitchTuning.onColorSpring,
        converter: MotionConverter.opacity,
      ),
    );
    lens = own(
      SmallLensMotion(
        restSize: _metrics.thumbSize,
        liftedSize: _metrics.liftedThumbSize,
        position: _thumb.valueAt,
      ),
    );
  }

  /// The switch's geometry; a new one takes effect at once, the thumb at
  /// the end of its state.
  GlassSwitchMetrics get metrics => _metrics;
  set metrics(GlassSwitchMetrics value) {
    if (value == _metrics) return;
    _metrics = value;
    lens
      ..restSize = value.thumbSize
      ..liftedSize = value.liftedThumbSize;
    _thumb.snap(now, _value ? value.travel : 0);
    lens
      ..resetFlex(now, _thumb.valueAt(now))
      ..follow(now);
    changed();
  }

  /// How far the thumb travels between off and on.
  double get travel => metrics.travel;

  /// The drag distance before the thumb starts to follow, for a drag that
  /// starts moving within [deadZoneWindow] of the touch.
  ///
  /// Fitted to device drags (switch passport, "Spec").
  static const double deadZone = 5;

  /// Seconds after the touch within which a starting drag crosses
  /// [deadZone] first; a finger held still that long drags the thumb
  /// directly.
  ///
  /// Fitted to device drags (switch passport, "Spec").
  static const double deadZoneWindow = 0.1;

  /// Seconds between a drag's flip and the start of the track color's change.
  ///
  /// Measured on a device (switch passport, "Spec").
  static const double colorDelay = 0.09;

  /// How far, in pixels, a dragging finger travels toward the other state
  /// since the touch or the last flip before the shown state flips: UISwitch
  /// measures its pan's translation from the touch, flips past this toward the
  /// state not shown and measures again from there.
  ///
  /// Measured in device drags (switch passport, "Spec").
  static const double flipDistance = 25;

  /// How far past each end the thumb can ever show, in points at a scale
  /// of 1 ([RubberBand.dimension]).
  ///
  /// Fitted to device drags (switch passport, "Spec").
  static const double overdragDimension = 12;

  /// The slope of the rubber band at each end ([RubberBand.coefficient]).
  ///
  /// Fitted to device drags (switch passport, "Spec").
  static const double overdragCoefficient = 0.54;

  late final MotionValue<double> _thumb;
  late final MotionValue<double> _color;

  /// The thumb's lens; it follows the thumb.
  late final SmallLensMotion lens;

  static const _colorSlot = #color;
  double? _downX;
  double _anchor = 0;
  double _downT = 0;
  double _downThumb = 0;
  double? _slop;
  bool _committed = false;
  bool _everCommitted = false;

  /// Whether the switch is on.
  bool get value => _value;

  /// Whether a finger is on the switch.
  bool get isTouched => _downX != null;

  /// The thumb position from the off end, rubber band included.
  double get thumb => _thumb.valueAt(now);

  /// How far the track color has turned toward on, 0 to 1.
  double get color => _color.valueAt(now).clamp(0.0, 1.0);

  /// A finger touched the switch at [x].
  void pointerDown(double t, double x) {
    advance(t);
    _downX = x;
    changed();
    _anchor = x;
    _downT = t;
    _downThumb = _thumb.target;
    _slop = null;
    _committed = false;
    _everCommitted = false;
    lens.lift(t);
  }

  /// The finger moved to [x].
  void pointerMove(double t, double x) {
    advance(t);
    final downX = _downX;
    if (downX == null) return;
    final shown = _committed != _value;
    if ((shown ? _anchor - x : x - _anchor) > flipDistance * metrics.scale) {
      _anchor = x;
      _committed = !_committed;
      _everCommitted = true;
      _colorLater(t, on: !shown);
      _emit(SwitchShown(on: !shown));
    }
    final slop = _slop ??= t - _downT < deadZoneWindow
        ? deadZone * metrics.scale
        : 0;
    final dx = x - downX;
    if (dx.abs() <= slop) return;
    final position = _downThumb + dx - slop * dx.sign;
    _thumbTo(
      t,
      traits.reduceMotion ? position.clamp(0.0, travel) : _band(position),
    );
  }

  /// The finger left the switch at [x].
  void pointerUp(double t, double x) {
    advance(t);
    if (_downX == null) return;
    _downX = null;
    changed();
    final shown = _committed != _value;
    final next = _everCommitted ? shown : !_value;
    unschedule(_colorSlot);
    _settle(t, next: next);
    lens.unlift(t);
    if (next != shown) _emit(SwitchShown(on: next));
  }

  /// The touch was cancelled; the switch keeps its value.
  void pointerCancel(double t) {
    advance(t);
    if (_downX == null) return;
    _downX = null;
    changed();
    unschedule(_colorSlot);
    _thumbTo(t, _value ? travel : 0);
    _colorTo(t, on: _value);
    lens.unlift(t);
  }

  /// Sets the value without a touch, on a tap release's transitions; a
  /// finger dragging the thumb keeps its flex and goes on from the new value.
  void setValue(double t, {required bool value}) {
    advance(t);
    if (value == _value) return;
    unschedule(_colorSlot);
    _value = value;
    _thumbTo(t, value ? travel : 0);
    _colorTo(t, on: value);
  }

  void _settle(double t, {required bool next}) {
    final changed = next != _value;
    _value = next;
    _thumbTo(t, next ? travel : 0);
    _colorTo(t, on: next);
    if (changed) _emit(SwitchChanged(on: next));
  }

  void _thumbTo(double t, double position) {
    _thumb.retarget(t, position);
    lens.follow(t);
  }

  void _emit(SwitchEvent event) => onEvent?.call(event);

  void _colorLater(double t, {required bool on}) {
    at(t + colorDelay, (s) => _colorTo(s, on: on), slot: _colorSlot);
  }

  void _colorTo(double t, {required bool on}) {
    final target = on ? 1.0 : 0.0;
    if (_color.target == target) return;
    _color.retarget(
      t,
      target,
      spring: on ? SwitchTuning.onColorSpring : SwitchTuning.offColorSpring,
    );
  }

  double _band(double position) {
    return RubberBand(
      0,
      travel,
      dimension: overdragDimension * metrics.scale,
      coefficient: overdragCoefficient,
    ).apply(position);
  }
}

/// What a [SwitchMotion] tells its host.
///
/// See also:
///
///  * [SwitchMotion], which raises them.
sealed class const SwitchEvent();

/// The user toggled the switch to [on].
final class const SwitchChanged({
  /// The new value.
  required final bool on,
}) extends SwitchEvent {
  /// Creates the event.
  this;
}

/// A touch changed the state the switch shows to [on]: a drag committing or
/// uncommitting, or a release that toggles.
///
/// This is the moment UIKit plays the switch's haptic.
final class const SwitchShown({
  /// The state the switch shows.
  required final bool on,
}) extends SwitchEvent {
  /// Creates the event.
  this;
}
