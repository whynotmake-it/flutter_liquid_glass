import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/raw/source.dart';
import 'package:apple_liquid_glass/src/raw/tooltip_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassFrame;

/// Builds a glass button from [details]; it runs when the button builds,
/// such as when its states change, never on a frame of its motion.
typedef GlassButtonBuilder = Widget Function(
  BuildContext context,
  GlassButtonDetails details,
);

/// What a glass button does in its group, as UIKit's `UIButton.Role`.
///
/// UIKit draws only [primary] differently on a configured button; its cancel
/// and destructive roles change nothing there, and a destructive action
/// lives in menus and alerts.
///
/// Measured on the iOS 27.2 simulator (button passport, "Roles").
///
/// See also:
///
///  * [RawGlassButton.role], which hands it to a builder.
///  * `GlassButton.role`, which draws it.
enum GlassButtonRole() {
  /// A button with no special role.
  normal,

  /// The button of the main action, such as Done: `GlassButton` draws its
  /// title semibold.
  primary,
}

/// What a [GlassButtonBuilder] builds a button from.
///
/// See also:
///
///  * [RawGlassButton], which describes its look with these.
///  * `GlassButtonLabel` and `GlassButtonFill`, parts a builder may keep.
@immutable
final class const GlassButtonDetails({
  /// The frames of the button's body: the measured lift, lean and touch glow,
  /// in the button's own box.
  ///
  /// A builder hands it to a `GlassSurface.live` that fills the button. The
  /// press moves on the clock only while something listens to it, so a body
  /// that never reads it costs no frame after a touch.
  required final MotionSelection<GlassFrame> body,

  /// The states the button is in.
  required final Set<WidgetState> states,

  /// The button's label.
  required final Widget label,

  /// The button's states as they change, or null for a body that shows
  /// neither focus nor hover: a builder hands it to the `GlassSurface`
  /// of its body, whose renderer then draws the focus ring and the hover
  /// response.
  final ValueListenable<Set<WidgetState>>? statesListenable,

  /// The button's role ([RawGlassButton.role]).
  final GlassButtonRole role = GlassButtonRole.normal,
}) {
  /// Describes a button.
  this;
}

/// Anything pressable with the measured press of an iOS 27 glass button and
/// no look of its own: [builder] decides how it looks.
///
/// UIKit: `UIButton` with a glass configuration. SwiftUI: `Button` with
/// `.buttonStyle(.glass)`. Flutter: `RawMaterialButton`.
///
/// A touch lifts the body, a finger that drags leans and stretches it
/// toward itself, and a glow follows the finger; a release within 70
/// points of the button presses it. All of that reaches the look through
/// [GlassButtonDetails.body], so the builder never runs while the button
/// moves, and the press moves on the clock only while the look listens to
/// that body: a look that never reads it, such as a label alone, costs no
/// frame after a touch. The app's `ActivateIntent` (Space and Enter under a
/// `WidgetsApp`) and the accessibility tap press it too. A finger takes it
/// within a 44 by 44 point area around a smaller body, where the button's
/// parent leaves that room; the body does not grow. Under Reduce Motion
/// (`MotionTraits`) the body glows but never lifts or leans (an
/// approximation, not measured).
///
/// Inside a `GlassMenuAnchor` (under a [GlassSourceScope] that
/// [GlassSourceScope.presses]) the button keeps its touches, keys, focus,
/// states and semantics, and its body stays at rest: the anchor presses the
/// whole button by the menu's measured press as it watches the same
/// touch. Its label, [GlassButtonDetails.label],
/// is then a [GlassSourceContent], which rides the menu's glass live. Inside
/// a `GlassZoomSource`, whose scope does not press, the button presses as
/// it always does, and its label rides a sheet's glass the same way.
///
/// A look of its own: a tinted glass capsule around the label, which keeps
/// the measured press.
///
/// ```dart
/// RawGlassButton(
///   onPressed: save,
///   builder: (context, details) => GlassSurface.live(
///     frame: details.body,
///     states: details.statesListenable,
///     glass: const Glass.regular(tint: brand),
///     child: Padding(
///       padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
///       child: details.label,
///     ),
///   ),
///   child: const Text('Save'),
/// )
/// ```
///
/// Fidelity. Measured on an iPhone 16 Pro with iOS 27.0.1: the release bound of
/// 70 points (glass button passport, "Spec").
///
/// See also:
///
///  * `GlassButton`, the glass button built on it.
///  * `GlassButtonStyle`, the look of that button.
///  * [GlassPressMotion], the press its body moves by.
class const RawGlassButton({
  /// Called when the button is pressed; null disables it.
  required final VoidCallback? onPressed,

  /// Builds the button's look.
  required final GlassButtonBuilder builder,

  /// The button's label.
  required final Widget child,

  /// Whether a held button presses again 0.5 s after the touch and on UIKit's
  /// autorepeat clock after, while the finger stays on it, as SwiftUI's
  /// `buttonRepeatBehavior(.enabled)`; a release after a repeat presses nothing
  /// more.
  ///
  /// Measured: the stepper's clock (stepper passport, "The repeat clock").
  final bool autorepeat = false,

  /// The outline of the button's body.
  final LiquidShape shape = LiquidRoundedSuperellipse.capsule,

  /// Where the button publishes its states, or null for its own.
  ///
  /// The button writes the states it keeps: disabled, pressed, hovered,
  /// focused and dragged. A state another writer puts there, such as an
  /// app's selected or error, stays, as on Flutter's buttons; one of the
  /// button's own that another writer sets is written over at the next
  /// change.
  final WidgetStatesController? statesController,

  /// What the button does in its group, handed to [builder] as
  /// [GlassButtonDetails.role].
  final GlassButtonRole role = GlassButtonRole.normal,

  /// Whether the button is a toggle that is on, as UIKit's `isSelected`; null
  /// for a button that is not a toggle.
  ///
  /// A toggle that is on keeps [WidgetState.selected] among its states and
  /// tells accessibility it is selected, as Flutter's `IconButton.isSelected`;
  /// one that is off tells it is not. The button does not flip it: its
  /// [onPressed] does.
  final bool? isSelected,

  /// The button's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the button takes focus when it first appears.
  final bool autofocus = false,

  /// What accessibility reads for the button; null lets its label speak.
  final String? semanticLabel,
  super.key,
}) extends StatefulWidget {
  /// Creates a button labeled [child] whose look [builder] builds.
  this;

  @override
  State<RawGlassButton> createState() => _RawGlassButtonState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ObjectFlagProperty<VoidCallback>.has('onPressed', onPressed))
      ..add(FlagProperty('autorepeat', value: autorepeat, ifTrue: 'autorepeat'))
      ..add(
        DiagnosticsProperty<LiquidShape>(
          'shape',
          shape,
          defaultValue: LiquidRoundedSuperellipse.capsule,
        ),
      )
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<GlassButtonRole>(
          'role',
          role,
          defaultValue: GlassButtonRole.normal,
        ),
      )
      ..add(
        FlagProperty(
          'isSelected',
          value: isSelected,
          ifTrue: 'selected',
          ifFalse: 'not selected',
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
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _RawGlassButtonState()
    extends State<RawGlassButton>
    with ControlStates<RawGlassButton>, RawTooltipClaim<RawGlassButton> {
  late final GlassPressMotion _press = GlassPressMotion(
    clock: MotionClockScope.of(context),
  );
  late final _repeat = _HoldRepeat(
    repeats: () => widget.autorepeat,
    onRepeat: () => widget.onPressed?.call(),
  );
  late final _tap = PressInteraction(
    onHighlightChanged: (t, {required highlighted}) =>
        _repeat.inside = highlighted,
    onTap: (t) {
      if (!_repeat.repeated) widget.onPressed?.call();
    },
  );
  late final List<Interaction> _interactions = [
    _tap,
    _repeat,
    FollowInteraction(_press),
  ];
  late final List<Interaction> _sourceInteractions = [_tap];
  late MotionSelection<GlassFrame> _body = _bodyOf(widget.shape);

  MotionSelection<GlassFrame> _bodyOf(LiquidShape shape) =>
      _press.select((press) => press.pressing(GlassFrame(shape: shape)));

  late MotionSelection<GlassFrame> _resting = _restingOf(widget.shape);

  MotionSelection<GlassFrame> _restingOf(LiquidShape shape) =>
      MotionSelection(() => GlassFrame(shape: shape), clock: _press.clock);

  @override
  WidgetStatesController? get statesController => widget.statesController;

  // The press is held only by a body that listens to it, so the button gives
  // it the preferences of its place, as a host without a MotionScope does.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _press.traits = MotionTraitsOverride.of(context);
  }

  @override
  void didUpdateWidget(RawGlassButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shape != oldWidget.shape) {
      _body = _bodyOf(widget.shape);
      _resting = _restingOf(widget.shape);
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = GlassSource.isSourceAt(context);
    final pressed = GlassSource.isPressedAt(context);
    return InputRegion(
      interactions: pressed ? _sourceInteractions : _interactions,
      enabled: widget.onPressed != null,
      statesController: widgetStates,
      states: {if (widget.isSelected ?? false) WidgetState.selected},
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      semantics: SemanticsProperties(
        label: widget.semanticLabel,
        tooltip: tooltip,
        button: true,
        selected: widget.isSelected,
      ),
      reach: glassButtonReach,
      child: ExcludeSemantics(
        excluding: widget.semanticLabel != null,
        child: _described(
          source,
          withStates(
            (context, states) => widget.builder(
              context,
              GlassButtonDetails(
                body: pressed ? _resting : _body,
                states: states,
                statesListenable: widgetStates,
                role: widget.role,
                label: source
                    ? GlassSourceContent(child: widget.child)
                    : widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _described(bool source, Widget body) => source
      ? GlassSource(
          description: GlassSourceDescription(
            shape: widget.shape,
            semanticLabel: widget.semanticLabel,
          ),
          child: body,
        )
      : body;
}

/// A held button's repeats: [onRepeat] on UIKit's autorepeat clock
/// ([HoldRepeat]) while the finger stays on the button, as SwiftUI's
/// `buttonRepeatBehavior(.enabled)`; a release after a repeat presses nothing
/// more.
final class _HoldRepeat({
  required final bool Function() repeats,
  required final VoidCallback onRepeat,
}) extends Interaction {
  this : super(role: InteractionRole.content);

  /// Whether the finger is on the button, from its press's highlight.
  bool inside = false;

  final _clock = HoldRepeat();

  /// Whether the current touch has repeated.
  bool get repeated => _clock.repeated;

  @override
  Set<InputKind> get takes => const {InputKind.pointer};

  @override
  double? get nextDue => _clock.due;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input) && repeats():
        _clock.start(input.time);
      case PointerUpInput() || PointerCancelInput():
        _clock.reset();
      default:
    }
    return InteractionUpdate.none;
  }

  @override
  InteractionUpdate advance(double time) {
    if (_clock.advance(time, fires: inside)) onRepeat();
    return InteractionUpdate.none;
  }
}
