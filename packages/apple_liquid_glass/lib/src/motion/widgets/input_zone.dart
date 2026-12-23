import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/src/motion/widgets/input_intents.dart';
import 'package:apple_liquid_glass/src/motion/widgets/input_zones.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Where an [InputZone] lies in one frame, as its control reads it from the
/// motion it paints with.
///
/// [InputZones.frameOf] answers one per zone whenever input or
/// accessibility asks: at hit testing, at the pointer events of a touch,
/// for the focus rectangle and the semantics rectangle. The host keeps an
/// answer only until `InputZones.frames` notifies, so a zone is hit where it
/// is painted in the frame the finger lands in.
///
/// See also:
///
///  * [InputZone], whose place it is.
///  * [InputZones.frameOf], which answers it.
@immutable
final class const InputZoneFrame(
  /// The zone's box as painted, in the coordinates of the [InputZones]
  /// host, which are those of its child.
  final Rect rect, {

  /// How opaque the zone is painted, from 0 to 1.
  final double opacity = 1,

  /// Whether the control lets the zone take input in this frame: false
  /// for a zone that is leaving, covered or not yet shown.
  final bool interactive = true,

  /// The corners of the zone as painted: the shape a presentation that
  /// grows out of the zone starts from.
  final BorderRadius borderRadius = BorderRadius.zero,

  /// What cuts the zone, such as the box its control scrolls it in, in the
  /// host's coordinates, or null for nothing.
  ///
  /// A pointer finds only what lies in it. The keyboard and a screen reader
  /// reach a zone past it too, and the control then brings it into view
  /// (`InputZones.onReveal`).
  final Rect? clip,
}) {
  /// Places a zone at [rect] with [borderRadius] corners, painted at [opacity]
  /// as far as [clip] lets it, taking input while [interactive] holds.
  this;

  /// The part of [rect] in [clip]: empty for a zone past it.
  Rect get visibleRect {
    final clip = this.clip;
    if (clip == null) return rect;
    return clip.overlaps(rect) ? clip.intersect(rect) : Rect.zero;
  }

  bool get _painted => opacity >= PressReach.minimumOpacity && !rect.isEmpty;

  /// Whether the zone is painted enough to be seen: at
  /// [PressReach.minimumOpacity] or more, with an area in [clip].
  ///
  /// A presentation may grow out of a shown zone that is no longer
  /// [interactive], such as an item being dismissed. A control that wants a
  /// zone to stop taking input before it fades below the threshold, such as
  /// an item that is leaving while its replacement fades in over it, says so
  /// with [interactive].
  bool get shown => _painted && !visibleRect.isEmpty;

  /// Whether the zone is there for input and accessibility in this frame:
  /// it is [interactive] and [shown], or would be but for its [clip].
  bool get live => interactive && _painted;

  @override
  bool operator ==(Object other) =>
      other is InputZoneFrame &&
      other.rect == rect &&
      other.opacity == opacity &&
      other.interactive == interactive &&
      other.borderRadius == borderRadius &&
      other.clip == clip;

  @override
  int get hashCode =>
      Object.hash(rect, opacity, interactive, borderRadius, clip);

  @override
  String toString() =>
      'InputZoneFrame($rect, opacity: $opacity, interactive: $interactive, '
      'borderRadius: $borderRadius, clip: $clip)';
}

/// One interactive part of a control that paints many parts in one render
/// object: a bar item, an alert action, a segment, a menu row, a day.
///
/// A zone is what a lone `InputRegion` is, without a widget of its own: its
/// [interactions] hear the touches that land on it, in its own
/// coordinates (its rect's top left is the origin), and the keyboard and
/// accessibility commands sent to it; it has a focus node, a mouse cursor,
/// hover, a state set and a semantics node. Its geometry comes from
/// [InputZones.frameOf].
///
/// See also:
///
///  * [InputZones], the host of zones.
///  * [InputZoneFrame], where a zone lies in a frame.
///  * `InputRegion`, the same for a box.
@immutable
class const InputZone<T extends Object>({
  /// What the zone stands for; unique among the host's zones.
  ///
  /// The host keeps the zone's focus node, session and states across rebuilds
  /// by this id.
  required final T id,

  /// The zone's interactions; when two recognize on one input, the first wins.
  ///
  /// One list per zone, rebuilt or replaced at a build as
  /// `InputRegion.interactions` says.
  ///
  /// A press with [InteractionRole.content] lets a gesture around the host
  /// (a row that slides, a selector's drag) take the touch once it moves.
  final List<Interaction> interactions = const [],

  /// Whether the zone takes input.
  ///
  /// A disabled zone is still hit, so it keeps a touch from what lies below it,
  /// shows its cursor and is read by accessibility as disabled; disabling it
  /// ends its touch.
  final bool enabled = true,

  /// What the zone's control says of it, such as selected: never disabled,
  /// which is [enabled], nor a state input keeps.
  ///
  /// The zone publishes them with its other states
  /// (`InputZonesController.states`).
  final Set<WidgetState> states = const {},

  /// The cursor over the zone, or null for the default.
  ///
  /// A `WidgetStateMouseCursor` resolves against the zone's states. The
  /// default is `WidgetStateMouseCursor.adaptiveClickable` when an
  /// interaction takes [InputKind.activation] or takes [InputKind.adjustment],
  /// `MouseCursor.defer` otherwise, as for `InputRegion.mouseCursor`.
  final MouseCursor? mouseCursor,

  /// Where the zone takes pointers and where a press on it holds the finger, as
  /// `InputRegion.reach`.
  ///
  /// A zone whose own rect holds the pointer wins over one whose extension
  /// does. The semantics rectangle grows the same way.
  final PressReach reach = PressReach.box,

  /// Whether the zone takes focus when it first appears.
  final bool autofocus = false,

  /// The focus node the zone takes focus with, or null for one of its own.
  ///
  /// The zone writes whether the node can take focus and stops at it in
  /// traversal, as it would its own, and never disposes it: the node is
  /// its owner's, as a `TextField`'s given node is.
  final FocusNode? focusNode,

  /// Whether the zone is a focus target of its own.
  ///
  /// A zone that is not takes touch, mouse and accessibility as any other
  /// (its semantics node, its tap, its hit area) but no focus and no key:
  /// the halves of a stepper, whose control is one value control with one
  /// stop and its value commands, and whose halves are just targets with a
  /// 44 point area and a semantic button each. The focus and the keys then
  /// belong to a region around the host.
  final bool focusable = true,

  /// What accessibility reads for the zone, or null for a node with only
  /// what the zone does: Flutter's description of a rectangle that has no
  /// widget, as `CustomPainterSemantics.properties` and `Semantics`.
  ///
  /// ```dart
  /// InputZone(
  ///   id: day,
  ///   interactions: [press],
  ///   semantics: SemanticsProperties(
  ///     label: 'Thursday, 1 October',
  ///     button: true,
  ///     selected: picked == day,
  ///   ),
  /// )
  /// ```
  ///
  /// Every property means what it means on a `Semantics` widget. What the
  /// zone does is its own and is written over what this says: whether it is
  /// enabled and focused, the tap of a zone whose interaction takes
  /// [InputKind.activation], increase and decrease of one that takes
  /// [InputKind.adjustment]. A zone that adjusts and has a value also says its
  /// increased and decreased values, as Flutter requires.
  final SemanticsProperties? semantics,

  /// Which ways the value of a zone that adjusts can move now, or null when
  /// it always can; as `InputRegion.adjustRange`, followed without a
  /// rebuild.
  final ValueListenable<AdjustRange>? adjustRange,
}) {
  /// Describes the zone [id].
  this;
}

/// Where Tab stops among the zones of an [InputZones] host.
///
/// WAI-ARIA: the tab sequence of a composite widget, every item or one
/// roving stop. Flutter: a `FocusTraversalGroup` whose items are all in
/// traversal, or a `RadioGroup`, whose radios Tab treats as one.
enum InputZoneStops() {
  /// Every zone that takes a key is a stop of its own: the buttons of a
  /// dialog, the items of a toolbar.
  each,

  /// The host is one stop: Tab enters at [InputZones.current] (the selected
  /// item), else at the zone focused last, else at the first, and the next Tab
  /// leaves the group; the arrows, Home and End move among the zones.
  ///
  /// A segmented control, a tab bar, a radio-like group.
  one,
}

/// How the arrow keys move focus among the zones of an [InputZones].
enum InputZoneArrows() {
  /// Left and right move along the zones in their order, mirrored in
  /// right-to-left: a toolbar, a segmented control.
  horizontal,

  /// Up and down move along the zones in their order: a menu, a list.
  vertical,

  /// Every arrow moves to the nearest zone it points at in the same row or
  /// column, one that overlaps the focused zone across the arrow by more than
  /// half.
  ///
  /// With none there (the blank cells before the first day of a month) the
  /// arrow asks [InputZones.onEdge], which is where a grid carries on in
  /// reading order.
  grid,
}
