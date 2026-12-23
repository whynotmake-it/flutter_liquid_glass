import 'dart:collection';
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/widgets/contest_scope.dart';
import 'package:apple_liquid_glass/src/motion/widgets/control_states.dart';
import 'package:apple_liquid_glass/src/motion/widgets/haptics.dart';
import 'package:apple_liquid_glass/src/motion/widgets/input_target.dart';
import 'package:apple_liquid_glass/src/motion/widgets/input_zone.dart';
import 'package:apple_liquid_glass/src/motion/widgets/keyboard_use.dart';
import 'package:apple_liquid_glass/src/motion/widgets/mouse_target.dart';
import 'package:apple_liquid_glass/src/motion/widgets/pointer_line.dart';
import 'package:apple_liquid_glass/src/motion/widgets/source.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/motion/widgets/input_zones_focus.dart';
part 'package:apple_liquid_glass/src/motion/widgets/input_zones_render.dart';
part 'package:apple_liquid_glass/src/motion/widgets/input_zones_targets.dart';
part 'package:apple_liquid_glass/src/motion/widgets/input_zones_zone.dart';

/// The states of an [InputZones] host's zones, and its focus.
///
/// UIKit: each control's `state`. Flutter: one `WidgetStatesController`
/// per zone.
///
/// The controller is the one place a zone's states live, by the zone's
/// id: a zone that rebuilds keeps them, and a zone that leaves the host
/// drops them. The host that holds the controller is their only writer,
/// through its zones: it writes what each zone says ([InputZone.states]),
/// disabled while it is not enabled, and while it is the states input
/// keeps (pressed, dragged, hovered, and focused while focus should show,
/// as `InputRegion` does). What a zone says is
/// written before the host's child builds, so a look below the host reads
/// it in the build that says it, and notifies nobody; the controller
/// notifies its listeners, and those of the zone's [states], on every
/// change input makes.
///
/// A controller serves one host at a time. While two hosts hold it, as when
/// a date picker builds the next month's grid before the old one leaves,
/// the newest host wins: it drives [zoneAt], [requestFocus] and [sourceOf]
/// and alone writes the states and the focus, and the host that leaves
/// afterwards changes nothing.
///
/// See also:
///
///  * [InputZones], the host it reads.
///  * `ControlStates`, the same states for a box.
class InputZonesController<T extends Object>() extends ChangeNotifier {
  /// Creates a controller with no states.
  this;

  final Map<T, Set<WidgetState>> _states = {};
  final Map<T, List<VoidCallback>> _zoneListeners = {};
  final Map<T, _ZoneSource<T>> _sources = {};
  _InputZonesState<T>? _host;
  T? _focused;

  /// The states of [zone] as they change: empty while the host holds no such
  /// zone.
  ///
  /// It notifies when input changes that zone's states alone, and keeps nothing
  /// once nobody listens.
  ///
  /// What the zone says changes them without a notification, so each call
  /// answers a listenable unequal to the others: a `ValueListenableBuilder`
  /// below the host that asks for it as it builds reads them again in the
  /// build that changes them.
  ValueListenable<Set<WidgetState>> states(T zone) =>
      _ZoneStates<T>(this, zone);

  /// Builds a look of [zone] with its [states], as a child of the host: its
  /// first build and each build of the host show what the zone says, and a
  /// change made by input rebuilds only the look.
  ///
  /// The zones' form of `ControlStates.withStates`.
  Widget withStates(
    T zone,
    Widget Function(BuildContext context, Set<WidgetState> states) builder,
  ) => ValueListenableBuilder(
    valueListenable: states(zone),
    builder: (context, states, _) => builder(context, {...states}),
  );

  Set<WidgetState> _statesOf(T zone) {
    final states = _states[zone];
    return states == null ? const {} : UnmodifiableSetView(states);
  }

  /// The zone that has the primary focus, or null.
  T? get focusedZone => _focused;

  /// Whether the zone with the primary focus shows it: its states hold
  /// [WidgetState.focused], as they do while the keyboard is in use.
  bool get showsFocus =>
      _states[_focused]?.contains(WidgetState.focused) ?? false;

  /// The zone that takes input under [position], in the host's
  /// coordinates, as a touch landing there finds it (the control's
  /// `InputZones.zoneAt`, else the zone's rect, else its hit extension);
  /// null between and beyond the zones, on a disabled zone, and while no
  /// host holds the controller.
  ///
  /// A host interaction (`InputZones.interactions`) asks it as the finger
  /// moves.
  T? zoneAt(Offset position) => _host?._inputZoneAt(position)?.id;

  /// Moves focus to [zone]; false when the host holds no such zone or it
  /// cannot take focus now.
  bool requestFocus(T zone) {
    final state = _host?._zones[zone];
    if (state == null || !state.node.canRequestFocus) return false;
    state.node.requestFocus();
    return true;
  }

  /// What a presentation grows out of when it grows out of [zone]: a menu from
  /// a bar item, a popover from a segment.
  ///
  /// Pass it as the presentation's `source`.
  ///
  /// The same source is answered for a zone every time. Its geometry is
  /// the zone's frame where the host paints it now, in global coordinates
  /// (`InputZones.frameOf`, read again in every frame the presentation
  /// shows), and null while no host holds the controller or the zone is
  /// not painted. While a presentation leases it, [MotionSource.isHidden]
  /// is true ([isSourceHidden]), and the controller notifies as each lease
  /// begins and ends while the host's box is attached, so the control
  /// paints the zone hidden, as a `MotionSourceBox` does.
  MotionSource sourceOf(T zone) => _sources.putIfAbsent(zone, () {
    final source = _ZoneSource<T>(
      this,
      zone,
      source: MotionSource(debugLabel: 'zone $zone'),
    );
    if (_boxAttached) source.join();
    return source;
  }).source;

  /// Whether a presentation leases the source of [zone] ([sourceOf]), so
  /// the control paints the zone hidden: false for a zone no source was
  /// asked for, without making one.
  bool isSourceHidden(T zone) => _sources[zone]?.source.isHidden ?? false;

  // The zones' sources show while the host's box is attached.
  bool _boxAttached = false;

  void _place() {
    final box = _host?._box;
    final attached = box != null && box.attached;
    if (attached == _boxAttached) return;
    _boxAttached = attached;
    for (final source in _sources.values) {
      if (attached) {
        source.join();
      } else {
        source.leave();
      }
    }
  }

  // A lease change tells a copy of its source's views, so a listener told
  // for an earlier view may have disposed of this controller.
  bool _disposed = false;

  void _sourceHiddenChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final source in _sources.values) {
      source.leave();
    }
    _sources.clear();
    super.dispose();
  }

  void _release(_InputZonesState<T> host) {
    if (!identical(_host, host)) return;
    _host = null;
    _place();
  }

  void _publish(
    _InputZonesState<T> host,
    T zone,
    Set<WidgetState> states, {
    required bool notify,
  }) {
    if (!identical(host, _host) || setEquals(_states[zone], states)) return;
    _states[zone] = states;
    if (!notify) return;
    notifyListeners();
    final listeners = _zoneListeners[zone];
    if (listeners == null) return;
    for (final listener in List.of(listeners)) {
      listener();
    }
  }

  void _forget(_InputZonesState<T> host, T zone) {
    if (identical(host, _host)) _states.remove(zone);
  }

  void _focus(_InputZonesState<T> host, T zone, {required bool focused}) {
    if (!identical(host, _host)) return;
    final now = focused ? zone : (_focused == zone ? null : _focused);
    if (now == _focused) return;
    _focused = now;
    notifyListeners();
  }
}

final class _ZoneStates<T extends Object>(
  final InputZonesController<T> _controller,
  final T _zone,
) implements ValueListenable<Set<WidgetState>> {
  @override
  Set<WidgetState> get value => _controller._statesOf(_zone);

  @override
  void addListener(VoidCallback listener) =>
      _controller._zoneListeners.putIfAbsent(_zone, () => []).add(listener);

  @override
  void removeListener(VoidCallback listener) {
    final listeners = _controller._zoneListeners[_zone];
    if (listeners == null || !listeners.remove(listener)) return;
    if (listeners.isEmpty) _controller._zoneListeners.remove(_zone);
  }
}

/// Shows a zone's [MotionSource]: the zone's frame where its host paints
/// it now.
final class _ZoneSource<T extends Object>(
  final InputZonesController<T> controller,
  final T zone, {
  required super.source,
}) extends MotionSourceView {
  @override
  SourceGeometry? get geometry {
    final host = controller._host;
    final box = host?._box;
    if (host == null || box == null || !box.attached || !box.hasSize) {
      return null;
    }
    final frame = host._frameOf(zone);
    if (frame == null || !frame.shown) return null;
    return sourceGeometryOf(box, frame.rect, frame.borderRadius);
  }

  @override
  void leaseChanged() => controller._sourceHiddenChanged();
}

/// Gives each of the interactive [zones] a control paints inside [child]
/// what an `InputRegion` gives a box: touch, mouse, focus, keys,
/// semantics, states and haptics, while the zones move every frame.
///
/// UIKit: the controls and gesture recognizers of a view's subviews, hit
/// tested where their layers are. Flutter: no equivalent; a widget per
/// part with its own `InputRegion` comes closest, but its box only moves
/// with a relayout.
///
/// For the author of a control whose parts live in one render object that
/// moves them without rebuilding (a bar's items, an alert's actions, a
/// selector's segments, a menu's rows, a calendar's days, a row's swipe
/// buttons). The control names its parts once as [zones] and answers
/// [frameOf] from the same motion it paints with; [frames] notifies when
/// that motion moves, and the host then only refreshes the semantics and
/// focus rectangles: a frame of motion rebuilds no widget and lays out
/// nothing.
///
/// ```dart
/// InputZones<int>(
///   zones: [
///     for (final (i, item) in items.indexed)
///       InputZone(
///         id: i,
///         interactions: presses[i],
///         semantics: SemanticsProperties(label: item.label, button: true),
///         reach: const PressReach(minimumHit: Size.square(44)),
///       ),
///   ],
///   frameOf: (i) => InputZoneFrame(
///     motion.rectOf(i),
///     opacity: motion.alphaOf(i),
///   ),
///   frames: motion,
///   controller: zones,
///   child: CustomPaint(painter: ItemsPainter(motion, zones)),
/// )
/// ```
///
/// Touch: a pointer that lands on a zone (its rect, or its extension to
/// [InputZone.reach]) goes to that zone's interactions, mapped
/// into the zone's coordinates with the zone's rect at each event, so a
/// finger that rests on a moving zone stays inside it. Touches are stamped,
/// heard and taken to the gesture arena exactly as an `InputRegion`'s are:
/// one mechanism serves both. With [slides], a finger moves its touch from
/// zone to zone, as an alert's actions and a menu's rows are scrubbed, and
/// [feedback] hears a `ScrubChangeEvent` each time it slides onto one. With a
/// [port], touches handed on from another region arrive the same way, onto
/// the zone under the finger or onto none at first. The host's own
/// [interactions] hear each touch on the host whole, from down to up,
/// wherever the finger goes, and ask [InputZonesController.zoneAt] what
/// lies under it.
///
/// Mouse: each zone has its own cursor and hovered state, and hears hover
/// as `PointerHoverInput`s; a zone that moves under a resting mouse is
/// entered and left with the next frame. The secondary button and the
/// scroll wheel reach a zone's interactions that take them.
///
/// Focus: each zone has a focus node, made and disposed with the zone. A
/// zone can take focus while it is [InputZone.focusable] and takes input
/// now, and is a focus target for the keys while an interaction also
/// activates or adjusts. With [stops] at [InputZoneStops.each], Tab visits
/// the targets in the order of [zones] (other focusable widgets inside
/// [child] come after them); at [InputZoneStops.one] the host is a single
/// stop that Tab enters at [current] or at the zone focused last. Assistive
/// technology reaches every zone that can take focus either way. The arrows
/// move between targets as [arrows] says: along the order of [zones], or
/// to the nearest zone on screen in a grid; Home and End reach the first
/// and the last target. With [activatesOnMove], the zone an arrow, Home or
/// End moves to is also activated, as a keyboard activation: a selection
/// that follows focus. An arrow with no zone in its direction (past the
/// last one, or across the line the arrows move along) asks [onEdge], then
/// moves focus as Flutter's directional focus does, which may leave the
/// host. A printable character typed while a zone has the focus, with no
/// Control, Command or Option held and no `Shortcuts` above the zone
/// binding the key, goes to [onType]. A zone whose interaction adjusts keeps
/// the arrows, Home and End for its value
/// (`AdjustValueIntent.defaultShortcuts`). Space and Enter activate the
/// focused zone through `ActivateIntent`, and the keys of
/// `ContextMenuIntent.defaultShortcuts` open the context menu of a focused
/// zone that has a secondary click (at the zone's centre), which an app
/// overrides with `Actions` above the host, as for `InputRegion`; from a
/// focused zone without one, they open the context menu of a region
/// around the host.
///
/// Semantics: each zone that is [InputZoneFrame.live] is one semantics
/// node over its hit rectangle, which follows [frameOf], with its label,
/// value, flags, enabled state, tap, increase and decrease, and focus. The
/// semantics of [child] are dropped unless [excludeChildSemantics] is
/// false, since the zones describe what the child paints.
///
/// Each zone is a render box of its hit rectangle's size, placed on the
/// zone by the host's paint transform: tests and tools find a zone where it
/// is painted (`tester.tap(find.bySemanticsLabel('Edit'))` taps it), and
/// its focus node reports its rectangle. A frame in which the zones only
/// move rebuilds and lays out nothing: the host refreshes the zones'
/// semantics and focus state, and the transform is read when a hit test,
/// the semantics or the focus ask. A zone that appears or changes size
/// lays out its own box alone (each is its own relayout boundary) at the
/// start of the next frame; until then the transform scales the box to the
/// zone, and a box still empty reports the zone's bounds to semantics and
/// focus.
///
/// A zone that is disabled takes nothing; a zone whose frame is null or
/// not [InputZoneFrame.live] is not hit, not focusable and not in the
/// semantics tree.
///
/// Scrolling: a control that scrolls its parts below the host says what cuts
/// them ([InputZoneFrame.clip]). A zone past the cut takes no pointer, as it
/// is not seen, but stays a focus target and a semantics node, hidden as a
/// scroll view's own children past its edge are, and [onReveal] asks the
/// control to scroll to it.
///
/// See also:
///
///  * `InputRegion`, for a box.
///  * [InputZone], one of its parts.
///  * [InputZonesController], its states and focus.
class const InputZones<T extends Object>({
  /// The zones, in their reading order.
  required final List<InputZone<T>> zones,

  /// Where a zone lies now, in the host's coordinates, or null when it is not
  /// shown.
  ///
  /// Read at hit testing, for pointer events, and for the focus and semantics
  /// rectangles.
  ///
  /// The host reads each zone's frame once and keeps it until [frames]
  /// notifies or the host is built again, so a pointer event asks for a
  /// zone's frame at most once; while a frame lays out, paints and builds
  /// the semantics, it reads afresh at every use.
  required final InputZoneFrame? Function(T zone) frameOf,

  /// Notifies when what [frameOf] answers changes: the motion the control
  /// paints with.
  required final Listenable frames,

  /// What paints the zones.
  required final Widget child,

  /// Where the host writes the zones' states and keeps their focus, or
  /// null for one of its own.
  final InputZonesController<T>? controller,

  /// How the arrow keys move focus among the zones.
  final InputZoneArrows arrows = InputZoneArrows.horizontal,

  /// Whether every zone that takes a key is a Tab stop, or the host is one.
  final InputZoneStops stops = InputZoneStops.each,

  /// The zone Tab enters a host of [InputZoneStops.one] at, such as the
  /// selected item; null, or a zone that cannot take focus now, enters at
  /// the zone focused last, else at the first.
  final T? current,

  /// A node that stands for the host as a whole, such as the control's own
  /// `focusNode`, or null.
  ///
  /// The host sets its `FocusNode.skipTraversal`, where `InputRegion` keeps a
  /// given node's own: it is no Tab stop and describes no semantics, and
  /// when it takes the primary focus, it hands it on to the zone Tab enters
  /// at ([current]).
  final FocusNode? focusNode,

  /// Whether the zone an arrow, Home or End moves focus to is activated
  /// too, as a keyboard activation: a selection that follows focus, as in
  /// a radio group or a segmented control.
  final bool activatesOnMove = false,

  /// Whether a finger moves its touch onto the zone it slides onto.
  ///
  /// A touch that lands on a zone, where [slidesFrom] says, or arrives
  /// through [port] slides: the zone it leaves hears a cancel and the zone
  /// it comes over a down, a fresh contact there, and a finger over no
  /// zone is on none until it comes over one again. A zone whose
  /// interactions another list replaces under the finger (not a rebuilt
  /// one, as `InputRegion.interactions` says) ends its touch, and the
  /// finger comes onto it afresh with its next move. The host alone decides
  /// where the finger is: a zone's interactions hold the finger for as long
  /// as they hear it, whatever their [InputZone.reach]. One touch at a time
  /// slides; another finger reaches no zone.
  ///
  /// A control whose finger drags one thing across its parts leaves this
  /// off: a tab bar's lens follows the finger as one drag on a region
  /// around the zones, and its release selects the segment under it.
  final bool slides = false,

  /// Where a touch that lands on no zone still slides, in the host's
  /// coordinates, when [slides]; null for nowhere.
  ///
  /// A menu's section header and the gap between its sections are part of
  /// the list a finger slides over, where an alert's title is not.
  final bool Function(Offset position)? slidesFrom,

  /// Which zone lies at a position in the host's coordinates, when the
  /// control answers that itself; null finds it from the zones' frames.
  ///
  /// For a control that hit tests its parts as it paints them, such as a
  /// menu that maps the finger back through its stretch: one answer per
  /// event instead of reading every zone's frame. Hit testing, touches, the
  /// mouse and [InputZonesController.zoneAt] take the answer, which names
  /// a zone of [zones] whose frame is live, or null between and beyond
  /// them.
  final T? Function(Offset position)? zoneAt,

  /// The haptic for an event of a zone, or null for none.
  ///
  /// As `InputRegion.feedback`: played as the event happens, only for an
  /// event a pointer raised, and not below a `MotionHapticScope` that turns
  /// haptics off.
  final MotionHaptic? Function(T zone, InteractionEvent event)? feedback,

  /// Called when an arrow finds no zone in its direction, with the focused
  /// zone; true when the control handled it (a calendar turning its
  /// month), false to let Flutter's directional focus move on.
  final bool Function(T zone, TraversalDirection direction)? onEdge,

  /// Called with a zone its [InputZoneFrame.clip] cuts, to scroll it into
  /// view: as it takes the focus while the keyboard is in use, other than by
  /// its [InputZone.autofocus], and as a screen reader comes to it.
  final ValueChanged<T>? onReveal,

  /// Called with the focused zone, a printable `character` typed there and
  /// the key's time in seconds on the motion clock; true when the control
  /// handled it (a menu moving the focus to the row the letters start, as
  /// UIKit's type select).
  final bool Function(T zone, String character, double time)? onType,

  /// Where touches handed on from another region arrive, or null.
  final InputPort? port,

  /// Whether the semantics of [child] are dropped, leaving the zones'.
  final bool excludeChildSemantics = true,

  /// What hears the touches on the host as a whole, in the host's
  /// coordinates; when two recognize on one input, the first wins. A
  /// rebuilt list takes over as `InputRegion.interactions` says.
  ///
  /// They hear a touch that lands anywhere on the host, on a zone or
  /// between the zones, or arrives through [port], from its down to its
  /// release wherever the finger goes, beyond the host too, beside the
  /// zone the touch lands on. They hold or give up the touch in the gesture
  /// arena as an `InputRegion`'s interactions do, and hear the arena give
  /// it to the host ([PointerAcceptedInput]); an observer
  /// ([InteractionRole.observer]) stays out of it. A host interaction asks
  /// [InputZonesController.zoneAt] which zone lies under the finger. They
  /// also hear the mouse moving over the
  /// host, as `PointerHoverInput`s with `inside` true. When one
  /// [Interaction.contendsWithControls], the controls inside [child] start
  /// their touches contested, as below an `InputRegion`. Keys and
  /// accessibility stay the zones', and the events of the host's
  /// interactions play no haptic.
  final List<Interaction> interactions = const [],
  super.key,
}) extends StatefulWidget {
  /// Hosts [zones] over [child].
  this;

  @override
  State<InputZones<T>> createState() => _InputZonesState<T>();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<InputZone<T>>('zones', zones))
      ..add(
        ObjectFlagProperty<InputZoneFrame? Function(T)>.has('frameOf', frameOf),
      )
      ..add(DiagnosticsProperty<Listenable>('frames', frames))
      ..add(
        DiagnosticsProperty<InputZonesController<T>>(
          'controller',
          controller,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<InputZoneArrows>(
          'arrows',
          arrows,
          defaultValue: InputZoneArrows.horizontal,
        ),
      )
      ..add(
        EnumProperty<InputZoneStops>(
          'stops',
          stops,
          defaultValue: InputZoneStops.each,
        ),
      )
      ..add(DiagnosticsProperty<T>('current', current, defaultValue: null))
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(
        FlagProperty(
          'activatesOnMove',
          value: activatesOnMove,
          ifTrue: 'activates on move',
        ),
      )
      ..add(FlagProperty('slides', value: slides, ifTrue: 'slides'))
      ..add(
        ObjectFlagProperty<bool Function(Offset)>.has('slidesFrom', slidesFrom),
      )
      ..add(ObjectFlagProperty<T? Function(Offset)>.has('zoneAt', zoneAt))
      ..add(
        ObjectFlagProperty<MotionHaptic? Function(T, InteractionEvent)>.has(
          'feedback',
          feedback,
        ),
      )
      ..add(
        ObjectFlagProperty<bool Function(T, TraversalDirection)>.has(
          'onEdge',
          onEdge,
        ),
      )
      ..add(ObjectFlagProperty<ValueChanged<T>>.has('onReveal', onReveal))
      ..add(
        ObjectFlagProperty<bool Function(T, String, double)>.has(
          'onType',
          onType,
        ),
      )
      ..add(DiagnosticsProperty<InputPort>('port', port, defaultValue: null))
      ..add(
        FlagProperty(
          'excludeChildSemantics',
          value: excludeChildSemantics,
          ifFalse: 'keeps child semantics',
        ),
      )
      ..add(
        IterableProperty<Interaction>(
          'interactions',
          interactions,
          defaultValue: const <Interaction>[],
        ),
      );
  }
}

class _InputZonesState<T extends Object>() extends State<InputZones<T>> {
  InputZonesController<T>? _ownController;
  final Map<T, _ZoneState<T>> _zones = {};
  _RenderZones<T>? _box;
  late final _HostTarget<T> _base = _HostTarget<T>(this);
  late final _ZonesLine<T> _line = _ZonesLine<T>(this);
  late final FocusTraversalPolicy _policy = _ZonesTraversal<T>(this);
  NavigationMode? _navigation;
  T? _lastFocused;

  InputZonesController<T> get controller =>
      widget.controller ?? (_ownController ??= InputZonesController<T>());

  @override
  void initState() {
    super.initState();
    assert(_idsUnique(), _idsUniqueMessage);
    controller._host = this;
    _declare();
    widget.frames.addListener(_framesChanged);
    KeyboardUse.changes.addListener(_publish);
    _line.port = widget.port;
    _scheduleResize();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final navigation = MediaQuery.maybeNavigationModeOf(context);
    if (navigation == _navigation) return;
    _navigation = navigation;
    _declare();
  }

  @override
  void didUpdateWidget(InputZones<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _frames.clear();
    _scheduleResize();
    if (oldWidget.frames != widget.frames) {
      oldWidget.frames.removeListener(_framesChanged);
      widget.frames.addListener(_framesChanged);
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?._release(this);
      if (widget.controller != null) {
        _ownController?.dispose();
        _ownController = null;
      }
      controller
        .._host = this
        .._place();
    }
    _declare();
    _line.port = widget.port;
    _base.update(interactions: widget.interactions);
    assert(_idsUnique(), _idsUniqueMessage);
  }

  static const _idsUniqueMessage =
      'Every zone of an InputZones has its own id.';

  bool _idsUnique() =>
      widget.zones.map((zone) => zone.id).toSet().length == widget.zones.length;

  @override
  void dispose() {
    _line.dispose();
    _base.dispose();
    widget.frames.removeListener(_framesChanged);
    KeyboardUse.changes.removeListener(_publish);
    if (_resize case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    controller._release(this);
    _ownController?.dispose();
    super.dispose();
  }

  void _framesChanged() {
    _frames.clear();
    // The frames may change inside a layout (a bar measures its items in
    // its own), where a control's frames cannot be read: they are compared
    // at the start of the next frame instead.
    final laying =
        SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks;
    var resized = laying;
    for (final zone in _zones.values) {
      zone._syncNode();
      final anchor = zone._anchor;
      if (anchor == null || !anchor.attached) continue;
      resized = resized || anchor.wanted != zone.bounds.size;
      // An absent zone is out of the semantics tree; the host's update
      // drops a zone that leaves, and one that appears is described anew.
      final live = zone.live;
      if (live || zone._described) anchor.markNeedsSemanticsUpdate();
      zone._described = live;
    }
    _box?.markNeedsSemanticsUpdate();
    if (resized) _scheduleResize();
  }

  // A pointer event asks for the frames many times over (its hit test, the
  // zone under the finger, the zone's coordinates): a hundred calls for a
  // calendar's 42 days. A frame's layout may still move what a control
  // reads its frames from, so the phases of the frame are never served
  // from what was kept.
  final Map<T, InputZoneFrame?> _frames = {};

  InputZoneFrame? _frameOf(T zone) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      return widget.frameOf(zone);
    }
    if (_frames.containsKey(zone)) return _frames[zone];
    return _frames[zone] = widget.frameOf(zone);
  }

  int? _resize;

  // An anchor is laid out to the size its zone had when the frame began: a
  // control reads its frames from its own boxes, which nothing may read
  // while the frame lays out. The host's transform scales an anchor to its
  // zone until then.
  void _scheduleResize() {
    _resize ??= SchedulerBinding.instance.scheduleFrameCallback((_) {
      _resize = null;
      if (!mounted) return;
      for (final zone in _zones.values) {
        final anchor = zone._anchor;
        if (anchor == null || !anchor.attached) continue;
        final wanted = zone.bounds.size;
        if (anchor.wanted == wanted) continue;
        anchor.wanted = wanted;
        anchor.markNeedsLayout();
      }
    });
  }

  void _publish() {
    for (final zone in _zones.values) {
      zone.target.publish();
    }
  }

  void _declare() {
    for (final zone in widget.zones) {
      _write(
        zone,
        inputStates: _zones[zone.id]?.target.inputStates ?? const {},
        notify: false,
      );
    }
  }

  void _write(
    InputZone<T> zone, {
    required Set<WidgetState> inputStates,
    required bool notify,
  }) => controller._publish(
    this,
    zone.id,
    shownStates(
      declared: zone.states,
      enabled: zone.enabled,
      inputStates: inputStates,
      navigation: _navigation,
    ),
    notify: notify,
  );

  void _reveal(_ZoneState<T> zone) {
    final frame = zone.frame;
    if (frame == null || frame.visibleRect == frame.rect) return;
    widget.onReveal?.call(zone.id);
  }

  /// The zone at [position]: the control's answer ([InputZones.zoneAt]),
  /// else the last zone in [InputZones.zones] whose rect holds it, else
  /// the last whose hit extension does. Disabled zones count, so they keep
  /// a touch from what lies below.
  _ZoneState<T>? _zoneAt(Offset position) {
    if (widget.zoneAt case final answer?) {
      final zone = switch (answer(position)) {
        final id? => _zones[id],
        null => null,
      };
      return zone != null && zone.live ? zone : null;
    }
    _ZoneState<T>? extended;
    for (final zone in widget.zones.reversed) {
      final state = _zones[zone.id];
      final frame = _frameOf(zone.id);
      if (state == null || frame == null || !frame.live || !frame.shown) {
        continue;
      }
      final rect = frame.visibleRect;
      if (rect.contains(position)) return state;
      if (extended == null && zone.reach.hitRect(rect).contains(position)) {
        extended = state;
      }
    }
    return extended;
  }

  /// The zone at [position] when it takes input now.
  _ZoneState<T>? _inputZoneAt(Offset position) {
    final zone = _zoneAt(position);
    return zone != null && zone.takesInput ? zone : null;
  }

  void _pointer(PointerEvent event) {
    if (event is! PointerHoverEvent) return _line.pointer(event);
    if (_base.takes.contains(InputKind.pointer)) {
      _base.hover(
        event.localPosition,
        inside: true,
        timeStamp: event.timeStamp,
      );
    }
    _zoneAt(event.localPosition)?.target.hover(
      event.localPosition,
      inside: true,
      timeStamp: event.timeStamp,
    );
  }

  @override
  Widget build(BuildContext context) {
    final host = FocusTraversalGroup(
      policy: _policy,
      child: _ZonesHost<T>(
        state: this,
        excludeChildSemantics: widget.excludeChildSemantics,
        children: [
          ContestScope(
            contested: _base.contestsBelow,
            child: widget.child,
          ),
          for (final (order, zone) in widget.zones.indexed)
            _Zone<T>(
              key: ValueKey<T>(zone.id),
              host: this,
              zone: zone,
              order: order,
            ),
        ],
      ),
    );
    final node = widget.focusNode;
    if (node == null) return host;
    return Focus(
      focusNode: node,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: _hostFocused,
      child: host,
    );
  }
}
