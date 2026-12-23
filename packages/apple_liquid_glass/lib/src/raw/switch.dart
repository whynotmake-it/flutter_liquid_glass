import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/raw/tooltip_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassSwitchMetrics;

/// Builds a glass switch from [details].
///
/// {@macro apple_liquid_glass.raw_builder}
///
/// A switch's builder runs again whenever the switch builds, such as when
/// its states or value change.
typedef GlassSwitchBuilder = Widget Function(
  BuildContext context,
  GlassSwitchDetails details,
);

/// What a [GlassSwitchBuilder] builds a switch from.
///
/// See also:
///
///  * [RawGlassSwitch], which describes its look with these.
///  * `GlassSwitchTrack` and `GlassSwitchThumb`, parts a builder may keep.
@immutable
final class const GlassSwitchDetails({
  /// The frames of the thumb in the switch's box: where it sits, how it
  /// stretches, and how far a finger has lifted it into glass.
  required final MotionSelection<GlassFrame> thumb,

  /// How far the track has turned on, 0 off and 1 on.
  required final MotionSelection<double> progress,

  /// The states the switch is in; [WidgetState.selected] when it is on.
  required final Set<WidgetState> states,

  /// The switch's geometry: its box is [GlassSwitchMetrics.trackSize].
  final GlassSwitchMetrics metrics = GlassSwitchMetrics.ios,

  /// The switch's states as they change, or null for a look that shows
  /// neither focus nor hover: a builder hands it to the `GlassSurface` of
  /// the track, whose renderer then draws the focus ring and the hover
  /// response.
  final ValueListenable<Set<WidgetState>>? statesListenable,
}) {
  /// Describes a switch.
  this;
}

/// A switch with the measured motion of iOS 27's `UISwitch` and no look of
/// its own: [builder] decides how it looks.
///
/// UIKit: `UISwitch`. SwiftUI: `Toggle`. Flutter: `CupertinoSwitch`.
///
/// The thumb lifts into a clear lens under the finger, a tap toggles on
/// release, and a drag carries the thumb with a rubber band past the ends and
/// flips the shown state every 25 points toward the other one. In a
/// right-to-left context on is to the left. The app's `ActivateIntent` (Space
/// and Enter under a `WidgetsApp`) and the accessibility tap toggle it. A
/// finger takes it within a 44 by 44 point area around its box (63 by 28,
/// [metrics]), as UIKit's does, where the switch's parent leaves that room.
/// Under Reduce Motion the thumb travels
/// without lifting, growing or rubber-banding, as UIKit's does, and without
/// stretching, an approximation. A touch that changes the shown state plays a
/// light impact, as UIKit does; a key or an accessibility action plays none,
/// and a `MotionHapticScope` turns it off. Under a `GlassTooltip` the
/// switch's own node carries the tooltip.
///
/// A look of its own keeps what it likes of the default: this one keeps
/// iOS's glass thumb and draws a flat track of its own.
///
/// ```dart
/// RawGlassSwitch(
///   value: on,
///   onChanged: (value) => setState(() => on = value),
///   builder: (context, details) => Stack(
///     children: [
///       Positioned.fill(
///         child: ValueListenableBuilder(
///           valueListenable: details.progress,
///           builder: (context, progress, _) => DecoratedBox(
///             decoration: BoxDecoration(
///               color: Color.lerp(grey, brand, progress),
///               borderRadius: BorderRadius.circular(14),
///             ),
///           ),
///         ),
///       ),
///       Positioned.fill(child: GlassSwitchThumb(details: details)),
///     ],
///   ),
/// )
/// ```
///
/// Fidelity. Measured: the flip every 25 points of a drag and the thumb under
/// Reduce Motion (switch passport, "Spec" and "Not reproduced / open").
/// Measured on the iOS 27.2 simulator: the 63 by 28 box (switch passport,
/// "Recheck").
///
/// See also:
///
///  * `GlassSwitch`, the iOS switch built on it.
///  * `GlassSwitchStyle`, the look of that switch.
///  * [SwitchMotion], how its thumb and track move.
///  * [GlassSwitchMetrics], its geometry.
class const RawGlassSwitch({
  /// Whether the switch is on.
  required final bool value,

  /// Called with the new value when the user toggles the switch; null disables
  /// it.
  ///
  /// A switch whose [value] does not follow returns to it.
  required final ValueChanged<bool>? onChanged,

  /// Builds the switch's look.
  required final GlassSwitchBuilder builder,

  /// Where the switch publishes its states, or null for its own.
  ///
  /// The switch writes the states it keeps: disabled, the states of its
  /// touch, pointer and focus, and selected while it is on. A state another
  /// writer puts there, such as an app's error, stays, as on Flutter's
  /// buttons; one of the switch's own that another writer sets is written
  /// over at the next change.
  final WidgetStatesController? statesController,

  /// The switch's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the switch takes focus when it first appears.
  final bool autofocus = false,

  /// What accessibility reads for the switch.
  final String? semanticLabel,

  /// The switch's geometry, iOS's by default: a look of another size gives
  /// its own, and the thumb's travel and the drag's distances follow it.
  final GlassSwitchMetrics metrics = GlassSwitchMetrics.ios,
  super.key,
}) extends StatefulWidget {
  /// Creates a switch showing [value].
  this;

  @override
  State<RawGlassSwitch> createState() => _RawGlassSwitchState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty(
          'value',
          value: value,
          ifTrue: 'on',
          ifFalse: 'off',
          showName: true,
        ),
      )
      ..add(ObjectFlagProperty<ValueChanged<bool>>.has('onChanged', onChanged))
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(
        DiagnosticsProperty<GlassSwitchMetrics>(
          'metrics',
          metrics,
          defaultValue: GlassSwitchMetrics.ios,
        ),
      );
  }
}

class _RawGlassSwitchState()
    extends State<RawGlassSwitch>
    with
        ControlStates<RawGlassSwitch>,
        ControlledValue<RawGlassSwitch>,
        RawTooltipClaim<RawGlassSwitch> {
  late final SwitchMotion _motion = SwitchMotion(
    value: widget.value,
    metrics: widget.metrics,
    onEvent: _deliver,
    clock: MotionClockScope.of(context),
  );
  late final _SwitchInput _input = _SwitchInput(
    motion: _motion,
    toggle: () => widget.onChanged?.call(!widget.value),
  );
  late final List<Interaction> _interactions = [_input];
  bool _mirrored = false;
  late MotionSelection<GlassFrame> _thumb = _thumbOf(mirrored: false);
  late final MotionSelection<double> _progress = _motion.select(
    (motion) => motion.color,
  );
  late final MotionSelection<bool> _touched = _motion.select(
    (motion) => motion.isTouched,
  );

  MotionSelection<GlassFrame> _thumbOf({required bool mirrored}) =>
      _motion.select((motion) {
        final t = motion.now;
        final lens = motion.lens;
        final size = lens.size(t);
        final metrics = motion.metrics;
        var x =
            metrics.inset +
            metrics.thumbSize.width / 2 +
            motion.thumb +
            lens.shift(t);
        if (mirrored) x = metrics.trackSize.width - x;
        return GlassFrame(
          rect: Rect.fromCenter(
            center: Offset(x, metrics.trackSize.height / 2),
            width: size.width * lens.scaleX(t),
            height: size.height * lens.scaleY(t),
          ),
          lift: lens.progress(t).clamp(0.0, 1.0),
        );
      });

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  MotionClock get valueClock => _motion.clock;

  @override
  ValueListenable<bool> get userDriving => _touched;

  @override
  void didUpdateWidget(RawGlassSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _motion.metrics = widget.metrics;
  }

  @override
  void syncFromWidget() {
    if (widget.value == _motion.value) return;
    _motion.setValue(_motion.clock.now, value: widget.value);
  }

  void _deliver(SwitchEvent event) {
    switch (event) {
      case SwitchChanged(:final on):
        notifyChanged(() {
          if (on != widget.value) widget.onChanged?.call(on);
        });
      case SwitchShown():
        MotionHaptic.lightImpact.play(context);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mirrored = context.isRightToLeft;
    if (mirrored == _mirrored) return;
    _mirrored = mirrored;
    _thumb = _thumbOf(mirrored: mirrored);
  }

  @override
  Widget buildControl(BuildContext context) {
    return MotionScope(
      motion: _motion,
      child: _Centered(
        child: InputRegion(
          interactions: _interactions,
          enabled: widget.onChanged != null,
          states: {if (widget.value) WidgetState.selected},
          statesController: widgetStates,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          semantics: SemanticsProperties(
            label: widget.semanticLabel,
            tooltip: tooltip,
            toggled: widget.value,
          ),
          reach: glassTargetReach,
          child: SizedBox.fromSize(
            size: widget.metrics.trackSize,
            child: withStates(
              (context, states) => widget.builder(
                context,
                GlassSwitchDetails(
                  thumb: _thumb,
                  progress: _progress,
                  states: states,
                  metrics: widget.metrics,
                  statesListenable: widgetStates,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Centres the switch in a larger box, and lets through the pointers its
/// input region takes outside the switch's own box.
class const _Centered({required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderPositionedBox createRenderObject(BuildContext context) =>
      _RenderCentered();
}

class _RenderCentered() extends RenderPositionedBox {
  this : super(widthFactor: 1, heightFactor: 1);

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}

/// A switch's touch: the press tracks the highlight and holds the touch
/// against a scroll, the motion follows the finger, and an activation
/// toggles.
final class _SwitchInput({
  required final SwitchMotion motion,
  required final VoidCallback toggle,
}) extends PressInteraction {
  ReadingMirror _mirror = ReadingMirror.none;

  @override
  Set<Axis> get dragAxes => const {Axis.horizontal};

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case ActivateInput():
        toggle();
        return InteractionUpdate.activated(input);
      case PointerDownInput() when accepts(input):
        _mirror = input.readingMirror;
        motion.pointerDown(input.time, _mirror.map(input).position.dx);
      case PointerMoveInput() when input.pointer == pointer:
        motion.pointerMove(input.time, _mirror.map(input).position.dx);
      case PointerUpInput() when input.pointer == pointer:
        motion.pointerUp(input.time, _mirror.map(input).position.dx);
      case PointerCancelInput() when input.pointer == pointer:
        motion.pointerCancel(input.time);
      default:
    }
    return super.handle(input);
  }
}
