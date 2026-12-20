import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Builds a part of a glass list row from [details]; it runs when the part
/// builds, such as when its states change, never on a frame of the
/// highlight.
typedef GlassListRowBuilder = Widget Function(
  BuildContext context,
  GlassListRowDetails details,
);

/// What a [GlassListRowBuilder] builds a part of a list row from.
///
/// See also:
///
///  * [RawGlassListRow], which describes its parts with these.
///  * `GlassListRowMark`, the marks a builder may keep.
@immutable
final class const GlassListRowDetails({
  /// The states the part is in.
  required final Set<WidgetState> states,

  /// How strongly the row shows highlighted, 0 to 1, with the measured
  /// timing of `ListRowHighlightMotion`: a builder hands it to what paints the
  /// row's fill (`GlassHighlightPaint.pressed`), which follows it without a
  /// build.
  required final ValueListenable<double> highlight,

  /// The part's states as they change: a builder hands it to the highlight
  /// of the part, which then draws the focus ring and the hover response.
  required final ValueListenable<Set<WidgetState>> statesListenable,
}) {
  /// Describes a part of a list row.
  this;
}

/// A row of a list with the behavior of an iOS 27 table cell and no look of
/// its own: [builder] decides how the row looks and [infoBuilder] how its
/// info button looks.
///
/// UIKit: `UITableViewCell` with its accessory button. SwiftUI: a row of a
/// `List`. Flutter: `CupertinoListTile`.
///
/// With [onPressed] the row is a button: its highlight shows while a finger
/// is down on it, with UIKit's timing (`ListRowHighlightMotion`: inside a
/// scroll view after its 0.15 s touch delay, gone at once when a scroll takes
/// the touch, faded out over 0.5 s after a tap), and Space and Enter press it.
/// With [onLongPress], a finger held still on the row for 0.5 s calls it,
/// as a `UILongPressGestureRecognizer` on a cell does: the highlight goes at
/// once and the release presses nothing; a screen reader offers it as its
/// long press action. Without [onPressed] and [onLongPress] the row takes no
/// input and no focus, and a screen reader reads it as text. A row that is
/// not [enabled] ignores presses; either way its highlight clears and
/// [builder] sees [WidgetState.disabled]. A [highlighted] row keeps its
/// highlight at full strength whatever touches do, with or without
/// [onPressed].
///
/// With [infoBuilder] the row has an info button (UIKit's detail button),
/// centered [infoCenterInset] from the row's end edge and as tall as the
/// row. It is a target of its own beside the row, not inside it: a touch on
/// it does not press the row, it is a Tab stop of its own, takes a finger
/// in at least 44 by 44 points, and a screen reader reads it as a button
/// labeled [infoSemanticLabel]. It takes presses while the row is
/// [enabled] and [onInfoPressed] is set.
///
/// A look of its own: a row that grays as the measured highlight comes and
/// goes.
///
/// ```dart
/// RawGlassListRow(
///   onPressed: open,
///   builder: (context, details) => ValueListenableBuilder(
///     valueListenable: details.highlight,
///     builder: (context, highlight, child) => ColoredBox(
///       color: Color.lerp(white, gray, highlight)!,
///       child: child,
///     ),
///     child: const Padding(padding: EdgeInsets.all(12), child: Text('Wi-Fi')),
///   ),
/// )
/// ```
///
/// Fidelity. Measured: the highlight's touch delay of 0.15 s and its fade of
/// 0.5 s after a tap (lists passport, "Not reproduced / open").
///
/// See also:
///
///  * `GlassListRow`, the iOS row built on it.
///  * `GlassListStyle`, the look of that row.
///  * [ListRowHighlightMotion], the timing of its highlight.
///  * `RawGlassList`, whose rows it can be.
class const RawGlassListRow({
  /// Builds the row's look.
  required final GlassListRowBuilder builder,

  /// Called when the row is pressed; null, with [onLongPress] null too,
  /// makes the row inert.
  final VoidCallback? onPressed,

  /// Called when a finger holds the row for 0.5 s without moving more than 10
  /// points.
  ///
  /// Measured: the defaults of `UILongPressGestureRecognizer`.
  final VoidCallback? onLongPress,

  /// Whether the row and its info button take presses.
  final bool enabled = true,

  /// Whether a screen reader reads the row as selected, as a row with a
  /// checkmark is.
  final bool selected = false,

  /// Whether the row stays highlighted, as UIKit draws the selected row of a
  /// table that keeps its selection (`isSelected`, a sidebar's current row):
  /// the highlight shows at once and stays, and fades out over 0.5 s when
  /// this turns false, as after a tap.
  final bool highlighted = false,

  /// Builds the info button's look inside its target, or null for a row
  /// without one.
  final GlassListRowBuilder? infoBuilder,

  /// Called when the info button is pressed (UIKit
  /// `accessoryButtonTappedForRowWith`); null leaves it inert.
  final VoidCallback? onInfoPressed,

  /// How far the center of the info button lies from the row's end edge.
  final double infoCenterInset = 0,

  /// What accessibility reads for the info button; the localized
  /// [GlassLocalizations.moreInfoLabel] when null.
  final String? infoSemanticLabel,

  /// Where the info button publishes its states, or null for its own.
  final WidgetStatesController? infoStatesController,

  /// The info button's focus node, or null for its own.
  final FocusNode? infoFocusNode,

  /// Where the row publishes its states, or null for its own.
  ///
  /// The row is its only writer: what else writes to it is written over.
  final WidgetStatesController? statesController,

  /// The row's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the row takes focus when it first appears.
  final bool autofocus = false,
  super.key,
}) extends StatefulWidget {
  /// Creates a row whose look [builder] builds.
  this;

  @override
  State<RawGlassListRow> createState() => _RawGlassListRowState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ObjectFlagProperty<VoidCallback>.has('onPressed', onPressed))
      ..add(ObjectFlagProperty<VoidCallback>.has('onLongPress', onLongPress))
      ..add(DiagnosticsProperty<bool>('enabled', enabled, defaultValue: true))
      ..add(FlagProperty('selected', value: selected, ifTrue: 'selected'))
      ..add(
        FlagProperty('highlighted', value: highlighted, ifTrue: 'highlighted'),
      )
      ..add(
        ObjectFlagProperty<GlassListRowBuilder>.has('infoBuilder', infoBuilder),
      )
      ..add(
        ObjectFlagProperty<VoidCallback>.has('onInfoPressed', onInfoPressed),
      )
      ..add(DoubleProperty('infoCenterInset', infoCenterInset, defaultValue: 0))
      ..add(
        StringProperty(
          'infoSemanticLabel',
          infoSemanticLabel,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'infoStatesController',
          infoStatesController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'infoFocusNode',
          infoFocusNode,
          defaultValue: null,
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
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'));
  }
}

/// Package-internal members of [RawGlassListRow].
@internal
extension RawGlassListRowInternal on RawGlassListRow {
  /// Offers the rows below a held menu's items as custom [actions] and the
  /// [onLongPress] that opens it, for each row to carry on its own node.
  static Widget heldMenu({
    required Map<CustomSemanticsAction, VoidCallback>? actions,
    required VoidCallback? onLongPress,
    required Widget child,
  }) => _HeldMenu(actions: actions, onLongPress: onLongPress, child: child);
}

class _RawGlassListRowState()
    extends State<RawGlassListRow>
    with ControlStates<RawGlassListRow> {
  late final _highlight = ListRowHighlightMotion(
    clock: MotionClockScope.of(context),
  );
  late final _strength = _highlight.select((h) => h.opacity);
  late final _press = PressInteraction(
    role: InteractionRole.content,
    onTap: (t) => widget.onPressed?.call(),
  );
  late final _follow = FollowInteraction(
    _highlight,
    role: InteractionRole.content,
  );
  late final _longPress = LongPressInteraction(
    role: InteractionRole.content,
    onStart: (t) => widget.onLongPress?.call(),
  );
  late final _pressed = [_press, _follow];
  late final _held = [_longPress];
  late final _both = [_press, _follow, _longPress];

  // A recognized hold cancels the press and the highlight for the rest of
  // the touch.
  List<Interaction> get _interactions => widget.onLongPress == null
      ? _pressed
      : widget.onPressed == null
      ? _held
      : _both;

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  void initState() {
    super.initState();
    _hold();
  }

  @override
  void didUpdateWidget(RawGlassListRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!enabled) _highlight.clear(_highlight.clock.now);
    _hold();
  }

  void _hold() => _highlight.setSelected(
    _highlight.clock.now,
    selected: widget.highlighted,
  );

  bool get enabled =>
      (widget.onPressed != null || widget.onLongPress != null) &&
      widget.enabled;

  @override
  Widget build(BuildContext context) {
    Widget look(BuildContext context, Set<WidgetState> states) =>
        widget.builder(
          context,
          GlassListRowDetails(
            states: states,
            statesListenable: widgetStates,
            highlight: _strength,
          ),
        );
    final selected = widget.selected ? true : null;
    final menu = _HeldMenu.maybeOf(context);
    final longPress = widget.onLongPress == null ? menu?.onLongPress : null;
    final row = Semantics(
      container: true,
      child: widget.onPressed == null && widget.onLongPress == null
          ? Semantics(
              button: false,
              selected: selected,
              customSemanticsActions: menu?.actions,
              onLongPress: longPress,
              child: look(context, {
                if (!widget.enabled) WidgetState.disabled,
              }),
            )
          : InputRegion(
              interactions: _interactions,
              enabled: enabled,
              statesController: widgetStates,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              semantics: SemanticsProperties(
                button: widget.onPressed != null,
                selected: selected,
                onLongPress: enabled && widget.onLongPress == null
                    ? menu?.onLongPress
                    : null,
                customSemanticsActions: enabled ? menu?.actions : null,
              ),
              child: withStates(look),
            ),
    );
    final infoBuilder = widget.infoBuilder;
    if (infoBuilder == null) return row;
    const target = Size.square(glassMinimumTargetExtent);
    // The info button lies over the row, not inside its region, so a
    // pointer on it hovers the button alone.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Stack(
        children: [
          row,
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: widget.infoCenterInset - target.width / 2,
            width: target.width,
            child: Center(
              child: _InfoButton(
                builder: infoBuilder,
                highlight: _strength,
                enabled: widget.enabled && widget.onInfoPressed != null,
                onPressed: widget.onInfoPressed,
                statesController: widget.infoStatesController,
                focusNode: widget.infoFocusNode,
                label:
                    widget.infoSemanticLabel ??
                    GlassLocalizations.of(context).moreInfoLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The info button of a row: its own region, states and semantics.
class const _InfoButton({
  required final GlassListRowBuilder builder,
  required final ValueListenable<double> highlight,
  required final bool enabled,
  required final VoidCallback? onPressed,
  required final String label,
  required final WidgetStatesController? statesController,
  required final FocusNode? focusNode,
}) extends StatefulWidget {
  @override
  State<_InfoButton> createState() => _InfoButtonState();
}

class _InfoButtonState()
    extends State<_InfoButton>
    with ControlStates<_InfoButton> {
  late final List<Interaction> _interactions = [
    PressInteraction(onTap: (t) => widget.onPressed?.call()),
  ];

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    enabled: widget.enabled,
    statesController: widgetStates,
    focusNode: widget.focusNode,
    semantics: SemanticsProperties(label: widget.label, button: true),
    reach: glassTargetReach,
    child: withStates(
      (context, states) => widget.builder(
        context,
        GlassListRowDetails(
          states: states,
          statesListenable: widgetStates,
          highlight: widget.highlight,
        ),
      ),
    ),
  );
}

// What a held menu around a row offers screen readers: its items as custom
// actions and the long press that opens it. A row that is a node of its own
// carries them on that node, where a screen reader reads them, rather than
// on the menu's node around it.
class const _HeldMenu({
  required final Map<CustomSemanticsAction, VoidCallback>? actions,
  required final VoidCallback? onLongPress,
  required super.child,
}) extends InheritedWidget {
  static _HeldMenu? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_HeldMenu>();

  @override
  bool updateShouldNotify(_HeldMenu oldWidget) =>
      !mapEquals(actions, oldWidget.actions) ||
      onLongPress != oldWidget.onLongPress;
}
