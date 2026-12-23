import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/src/motion/widgets/contest_scope.dart';
import 'package:apple_liquid_glass/src/motion/widgets/control_states.dart';
import 'package:apple_liquid_glass/src/motion/widgets/haptics.dart';
import 'package:apple_liquid_glass/src/motion/widgets/input_intents.dart';
import 'package:apple_liquid_glass/src/motion/widgets/input_target.dart';
import 'package:apple_liquid_glass/src/motion/widgets/keyboard_use.dart';
import 'package:apple_liquid_glass/src/motion/widgets/mouse_target.dart';
import 'package:apple_liquid_glass/src/motion/widgets/pointer_line.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/input.dart'
    show InputPort, PressReach;

/// Turns pointer, keyboard, hover and accessibility input into the input
/// of its [interactions].
///
/// UIKit: a control's touch tracking with its gesture recognizers. SwiftUI:
/// a view's gestures. Flutter: `RawGestureDetector` with `Focus`,
/// `MouseRegion` and `Semantics`.
///
/// Every event of a touch the region follows is stamped on the clock of the
/// nearest [MotionClockScope] at its own time stamp, the release included,
/// and the release carries the velocity UIKit's pan recognizer reports from
/// the touch's own moves ([PanVelocityTracker]), so a live drag ends as its
/// replay does. The region joins the gesture arena only for touches an
/// interaction accepts, so one that takes nothing never blocks a scroll,
/// and it holds or gives up a touch as its [InteractionSession] decides,
/// including the scroll delay of a control inside a scroll view. When an
/// interaction takes [InputKind.activation] (a press, a tap), the accessibility
/// tap and the `ActivateIntent` and `ButtonActivateIntent` of the app's
/// shortcuts activate it: Space and Enter under a `WidgetsApp`, as for
/// Flutter's own buttons. An app remaps the keys with `Shortcuts` and
/// replaces what activation does with an `Actions` above the region, since
/// the region's actions are `Action.overridable`. A region activates only
/// while its own focus node has the primary focus: in a region inside
/// another (a switch in a pressable row), the focused inner region handles
/// Space and Enter, and the outer one only when it is focused itself; an
/// override above both hears the inner region's activation. When an
/// interaction takes [InputKind.adjustment] (a slider, a stepper), the region
/// binds the keys of [AdjustValueIntent.defaultShortcuts] around its focus
/// and gives accessibility increase and decrease; both arrive as
/// [AdjustInput]s, and only those its [adjustRange] allows are offered. A
/// region registers an action only for what one of its interactions takes,
/// so a region that neither activates nor adjusts (a drag region around a
/// row of focusable items) leaves Space, Enter and the value keys to the
/// focus below it.
///
/// The other interactions hear each event of a touch on the pointer's
/// route, where Flutter's gesture recognizers hear it, so a recognizer
/// inside the region (a scroll view in a sheet) that passes its slop on
/// the same event as a drag of the region takes the touch, as it would
/// from a recognizer around it. An interaction of the
/// [InteractionRole.observer] role hears every touch it accepts at once
/// and to its end, outside the gesture arena, as the event reaches the
/// region, as a `Listener` does: before the recognizers inside hear it. A
/// control that must follow a finger another gesture may win (a hold that
/// opens a menu over a button) observes it.
///
/// A region none of whose interactions takes [InputKind.pointer] is
/// transparent to pointers, its child included, as under `IgnorePointer`,
/// and keeps its focus, keys and semantics.
///
/// Presses of the secondary button reach the interactions that accept them
/// (`SecondaryClickInteraction`). When an interaction
/// takes [InputKind.contextMenu], the region binds
/// [ContextMenuIntent.defaultShortcuts] around its focus and turns the
/// intent into a [ContextMenuInput] at its centre: when it is focused
/// itself, and when the focus is on a part inside it that has no context
/// menu of its own. The scroll wheel
/// reaches them as [PointerScrollInput]s when one takes [InputKind.wheel],
/// and the region then keeps it from the scroll views around it.
///
/// With a [port] it also hears the touches another region hands on to it
/// (`InputPort.forward`), mapped into its own coordinates. It publishes its
/// states to [statesController]: the [states] its control says, disabled
/// while it is not [enabled], and while it is the states input keeps
/// (pressed, hovered, dragged, and focused while the focus should show:
/// when the keyboard was used last, as `InkWell` does, so a tap that
/// focuses lights no ring).
///
/// See also:
///
///  * `InputZones`, for the many parts one render object paints.
///  * `InputCapture`, for touches where no region lies yet.
///  * [RawGestureDetector], the Flutter widget that runs recognizers.
class const InputRegion({
  /// The interactions; when two recognize on one input, the first wins.
  ///
  /// A list built anew at each build is fine. A rebuilt list (the same
  /// kinds in the same order, taking the same input) takes over once no
  /// touch or timed reaction runs, the list before finishing what it
  /// started; any other list ends the region's touches and takes over at
  /// once.
  required final List<Interaction> interactions,

  /// The widget the region covers.
  required final Widget child,

  /// Where the region publishes its states, or null.
  ///
  /// The region writes the states it keeps: disabled, pressed, hovered,
  /// focused, dragged and its [states]. A state another writer puts there,
  /// such as an app's selected or error, stays, as on Flutter's buttons; one
  /// of the region's own that another writer sets is written over at the
  /// next change.
  final WidgetStatesController? statesController,

  /// What the region's control says of itself, such as selected: never
  /// disabled, which is [enabled], nor a state input keeps.
  final Set<WidgetState> states = const {},

  /// Whether the focused state shows, for a control whose focus is not the
  /// region's, such as a text field's editor; null shows the region's own
  /// focus while the keyboard is in use.
  final bool? isFocused,

  /// The haptic for an event, or null for none.
  ///
  /// The region plays it as the event happens, only for an event a pointer
  /// raised ([InteractionEvent.source]), never for a key or an assistive
  /// action, and plays none under a [MotionHapticScope] that turns haptics
  /// off. A haptic for something that is not an event of the interactions
  /// goes through [MotionHapticPlay.play].
  final MotionHaptic? Function(InteractionEvent event)? feedback,

  /// Whether the region takes input; disabling it ends a touch.
  final bool enabled = true,

  /// The cursor over the region, or null for the default.
  ///
  /// A `WidgetStateMouseCursor` is resolved against the states on the
  /// [statesController]: its [states], disabled, pressed, hovered, focused and
  /// dragged, and any an app keeps there. The default is
  /// `WidgetStateMouseCursor.adaptiveClickable` when an interaction takes
  /// [InputKind.activation] or [InputKind.adjustment] (a button, a switch, a
  /// slider: the click cursor on the web, the basic arrow elsewhere, as
  /// native desktop controls keep it, and while disabled),
  /// `MouseCursor.defer` otherwise, which leaves the cursor to what lies
  /// under the region.
  final MouseCursor? mouseCursor,

  /// The region's focus node, or null for its own.
  ///
  /// The region's own node is skipped in focus traversal when no
  /// interaction activates or adjusts, since such a region is no control of
  /// its own (a context menu, a long press or a dismiss alone does not make
  /// one): Tab never stops on it. A given node keeps its own
  /// `FocusNode.skipTraversal`.
  final FocusNode? focusNode,

  /// Whether the region takes focus when it first appears.
  final bool autofocus = false,

  /// What accessibility reads for the region, or null for a node with only
  /// what the region does: the properties of a `Semantics` widget, written
  /// on the region's own node, whose rectangle is the region's hit area.
  ///
  /// ```dart
  /// InputRegion(
  ///   interactions: [press],
  ///   semantics: const SemanticsProperties(label: 'Play', button: true),
  ///   child: icon,
  /// )
  /// ```
  ///
  /// What the region does is its own and is written over what this says:
  /// whether it is enabled and focused, the tap of a region whose
  /// interaction takes [InputKind.activation], increase and decrease of one
  /// that takes [InputKind.adjustment]. A `Semantics` below the region joins
  /// the same node; one around a region that activates or adjusts is a node
  /// of its own, so a label put there is read apart from the region's
  /// actions.
  /// `InputZone.semantics` is the same for a zone.
  final SemanticsProperties? semantics,

  /// Where touches handed on from another region arrive, or null.
  final InputPort? port,

  /// Where the region takes pointers and where a press on it holds the
  /// finger, stamped on every touch's [PointerDownInput.reach].
  ///
  /// A region smaller than the reach's [PressReach.minimumHit] takes
  /// pointers in a rectangle of that size centred on its box, without
  /// changing its layout or its paint: a 28 point switch with a 44 by 44
  /// minimum is pressed by a finger up to 8 points above or below it, as
  /// UIKit's is. A pointer in the extension reaches the region's
  /// interactions at its real position; the child is hit at the nearest
  /// point of the box. The accessibility rectangle grows the same way when
  /// the region owns its semantics node: a control that adds its own
  /// `Semantics` puts it below the region, so its flags join the region's
  /// node.
  ///
  /// Flutter delivers a pointer only through ancestors whose own hit test
  /// contains it: where a parent clips or stops at its box, as a `Row`
  /// sized to the region does, the extension beyond the parent takes
  /// nothing. Give such a parent room, as Material's buttons do with their
  /// tap target padding.
  final PressReach reach = PressReach.box,

  /// Which ways the value of a region that adjusts can move now, or null
  /// when it always can.
  ///
  /// At the maximum the region offers no accessibility increase and takes
  /// none of the keys that raise the value (they reach what lies around
  /// the region), at the minimum the same for lowering it. The region
  /// follows the listenable without a rebuild, so a value that reaches its
  /// end by a drag or a glide updates its semantics in the same frame.
  final ValueListenable<AdjustRange>? adjustRange,

  /// Which way along the vertical the region's value grows, for its arrow
  /// keys: up, as a slider's, so the up arrow raises it; down, as a list's
  /// next row lies below, so the down arrow does.
  ///
  /// See [AdjustValueIntent.defaultShortcuts].
  final VerticalDirection adjustGrows = VerticalDirection.up,
  super.key,
}) extends StatefulWidget {
  /// Creates a region whose [interactions] answer input on [child].
  this;

  /// Whether [target], an entry of a hit test's path, is a control: the box
  /// of a region, or of a zone of an `InputZones`, whose interactions
  /// activate or adjust, as a button's or a slider's do.
  ///
  /// A surface that answers a tap of its own over its content (a sheet's
  /// drag handle band) leaves a touch on such a control to it.
  static bool actsAt(HitTestTarget target) =>
      target is MouseTarget && (target.mouseTarget?.acts ?? false);

  /// The type of a region's render object, which paints nothing of its own.
  ///
  /// For a renderer that asks the render objects what a picture holds, as
  /// the composer of `liquid_glass_renderer` does
  /// (`LiquidGlassUnderlay.registerRenderObjects`).
  static const Type renderObjectType = _RenderRegion;

  @override
  State<InputRegion> createState() => _InputRegionState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<Interaction>('interactions', interactions))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'))
      ..add(
        IterableProperty<WidgetState>(
          'states',
          states,
          defaultValue: const <WidgetState>{},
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
        DiagnosticsProperty<bool>('isFocused', isFocused, defaultValue: null),
      )
      ..add(
        ObjectFlagProperty<MotionHaptic? Function(InteractionEvent)>.has(
          'feedback',
          feedback,
        ),
      )
      ..add(
        DiagnosticsProperty<MouseCursor>(
          'mouseCursor',
          mouseCursor,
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
      ..add(
        DiagnosticsProperty<SemanticsProperties>(
          'semantics',
          semantics,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<InputPort>('port', port, defaultValue: null))
      ..add(
        DiagnosticsProperty<PressReach>(
          'reach',
          reach,
          defaultValue: PressReach.box,
        ),
      )
      ..add(
        DiagnosticsProperty<ValueListenable<AdjustRange>>(
          'adjustRange',
          adjustRange,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<VerticalDirection>(
          'adjustGrows',
          adjustGrows,
          defaultValue: VerticalDirection.up,
        ),
      );
  }
}

class _InputRegionState() extends State<InputRegion> {
  FocusNode? _ownFocus;
  WidgetStatesController? _ownStates;
  NavigationMode? _navigation;
  Set<WidgetState> _shown = const {};
  _RenderRegion? _box;
  late final _RegionTarget _target = _RegionTarget(this);
  late final _RegionLine _line = _RegionLine(this);

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  WidgetStatesController get _states =>
      widget.statesController ?? (_ownStates ??= WidgetStatesController());

  @override
  void initState() {
    super.initState();
    _publish();
    _states.addListener(_statesChanged);
    KeyboardUse.changes.addListener(_publish);
    _line.port = widget.port;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final navigation = MediaQuery.maybeNavigationModeOf(context);
    if (navigation == _navigation) return;
    _navigation = navigation;
    _publish();
  }

  @override
  void didUpdateWidget(InputRegion oldWidget) {
    super.didUpdateWidget(oldWidget);
    _target.update(
      interactions: widget.interactions,
      enabled: widget.enabled,
      adjustRange: widget.adjustRange,
    );
    _line.port = widget.port;
    if (oldWidget.statesController != widget.statesController) {
      (oldWidget.statesController ?? _ownStates)?.removeListener(
        _statesChanged,
      );
      if (widget.statesController != null) {
        _ownStates?.dispose();
        _ownStates = null;
      }
      _states.addListener(_statesChanged);
      _shown = const {};
    }
    _publish();
  }

  @override
  void dispose() {
    _line.dispose();
    _target.dispose();
    _states.removeListener(_statesChanged);
    KeyboardUse.changes.removeListener(_publish);
    _ownStates?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _focusChanged(bool focused) {
    _target.hasFocus = focused;
    _box?.markNeedsSemanticsUpdate();
  }

  void _publish() {
    final shown = shownStates(
      declared: widget.states,
      enabled: widget.enabled,
      inputStates: _target.inputStates,
      isFocused: widget.isFocused,
      navigation: _navigation,
    );
    final states = replaceShown(_states.value, before: _shown, shown: shown);
    _shown = shown;
    if (!setEquals(_states.value, states)) _states.value = states;
  }

  MouseCursor get _cursor => _target.cursor(widget.mouseCursor, _states.value);

  void _statesChanged() => _box?.cursorChanged();

  @override
  Widget build(BuildContext context) {
    final target = _target;
    return _Region(
      state: this,
      described: (
        reach: widget.reach,
        hit: target.takes.contains(InputKind.pointer),
        acts: target.acts,
      ),
      child: Actions(
        actions: target.actions,
        child: Shortcuts(
          shortcuts: target.shortcuts(
            Directionality.maybeOf(context) ?? TextDirection.ltr,
            grows: widget.adjustGrows,
          ),
          child: Focus(
            focusNode: _focus,
            autofocus: widget.autofocus,
            canRequestFocus: widget.enabled,
            // The region's box says whether it is focusable, in the frame
            // that disables it: Focus learns it a frame later.
            includeSemantics: false,
            skipTraversal: widget.focusNode == null
                ? target.skipsTraversal
                : null,
            onFocusChange: _focusChanged,
            child: ContestScope(
              contested: target.contestsBelow,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

final class _RegionTarget(final _InputRegionState state) extends InputTarget {
  this
    : super(
        state.widget.interactions,
        enabled: state.widget.enabled,
        adjustRange: state.widget.adjustRange,
      );

  @override
  BuildContext get context => state.context;

  @override
  bool get mounted => state.mounted;

  @override
  PointerLine<InputTarget> get line => state._line;

  @override
  void publish() => state._publish();

  @override
  MotionHaptic? feedback(InteractionEvent event) =>
      state.widget.feedback?.call(event);

  @override
  void describedChanged() => state._box?.markNeedsSemanticsUpdate();

  @override
  FocusNode get focusNode => state._focus;

  @override
  bool get focusable => enabled;

  @override
  NavigationMode? get navigation => state._navigation;
}

final class _RegionLine(final _InputRegionState state)
    extends PointerLine<InputTarget> {
  @override
  RenderBox? get box => state._box;

  @override
  PressReach get reach => state.widget.reach;

  @override
  InputTarget get base => state._target;
}

typedef _Described = ({
  PressReach reach,
  bool hit,
  // A region that acts is one node of its own, as a button is, disabled
  // too: otherwise its label and actions merge into what is around it.
  bool acts,
});

class const _Region({
  required final _InputRegionState state,
  required final _Described described,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  SemanticsProperties get _properties =>
      state.widget.semantics ?? const SemanticsProperties();

  @override
  _RenderRegion createRenderObject(BuildContext context) {
    final box = _RenderRegion(
      state,
      described,
      properties: _properties,
      textDirection: Directionality.maybeOf(context),
    );
    state._box = box;
    return box;
  }

  @override
  void updateRenderObject(BuildContext context, _RenderRegion renderObject) {
    renderObject.state = state;
    renderObject.described = described;
    renderObject.properties = _properties;
    renderObject.textDirection = Directionality.maybeOf(context);
    state._box = renderObject;
    renderObject.cursorChanged();
  }
}

class _RenderRegion(
  var _InputRegionState state,
  var _Described _described, {
  required SemanticsProperties properties,
  required TextDirection? textDirection,
}) extends RenderProxyBox with SemanticsAnnotationsMixin, MouseTarget {
  this {
    initSemanticsAnnotations(
      properties: properties,
      container: _described.acts,
      explicitChildNodes: false,
      excludeSemantics: false,
      blockUserActions: false,
      localeForSubtree: null,
      textDirection: textDirection,
    );
  }

  _Described get described => _described;
  set described(_Described value) {
    if (value == _described) return;
    // The accessibility rectangle is laid out with the box.
    if (value.reach != _described.reach) markNeedsLayout();
    _described = value;
    container = value.acts;
    markNeedsSemanticsUpdate();
  }

  Rect get hitArea => _described.reach.hitRect(Offset.zero & size);

  @override
  Rect get semanticBounds => hitArea;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!_described.hit) return false;
    if (size.contains(position)) {
      return super.hitTest(result, position: position);
    }
    final at = _described.reach.hitPoint(Offset.zero & size, position);
    if (at == null) return false;
    // The events keep their real position, since the transform to this box
    // is unchanged.
    hitTestChildren(result, position: at);
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  InputTarget? get mouseTarget => state.mounted ? state._target : null;

  @override
  MouseCursor get currentCursor => state._cursor;

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerHoverEvent) {
      state._target.hover(
        event.localPosition,
        inside: true,
        timeStamp: event.timeStamp,
      );
      return;
    }
    state._line.pointer(event);
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    state._target.describe(config);
  }
}
