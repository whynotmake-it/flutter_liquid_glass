import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show LayoutPlanner;

/// The rows of a list by id in a sliver: a change of [ids] inside
/// `withSpring` slides the rows that stay to their new places, fades new
/// rows in and gone rows out where they were, and moves reordered rows;
/// outside one it jumps.
///
/// UIKit: `UITableView` `performBatchUpdates` with `insertRows`,
/// `deleteRows` and `moveRow`, and its reorder control. SwiftUI: `ForEach`
/// in a `List`, with `onMove`. Flutter: `SliverAnimatedList`, and
/// `SliverReorderableList`.
///
/// It has no look of its own: `GlassSliverListSection` gives rows its
/// card. Rows are built lazily by id ([SliverMotionList]). By default a
/// change moves the rows as UIKit's table does ([ListRowPlanner]): on one
/// critically damped spring of response 0.3 whatever the transaction's
/// spring, a deleted row staying while the rows below slide over it and an
/// inserted one coming down from one row up.
///
/// With [onReorderItem], a [RawGlassReorderHandle] inside a row drags it:
/// the row lifts at the touch, before any movement, and follows the finger
/// up and down, drawn above the others ([liftOf] says how lifted it is);
/// a row gives way, on a critically damped spring of response 0.3, once the
/// held row's center passes the edge between the two as they will stand
/// after the swap. On release the row heads to its place on a critically
/// damped spring whose response is 0.0085 s for each point it has to go, at
/// most 0.3 s, and [onReorderItem] hears where it went, as Flutter's
/// `onReorderItem` does: the index the row had and the index it has once
/// moved. A cancel, or [ids] changed by the app during the drag, puts the
/// rows back without a call. Held at an end of what the scroll view around the
/// list shows between the bars, the row scrolls it, as Flutter's
/// `SliverReorderableList` does ([EdgeDraggingAutoScroller]).
///
/// Fidelity. Fitted to the iOS 27.2 simulator's frames: the lift, the swap rule
/// and the swap and release springs ([ListReorder]; list API passport, "Reorder
/// drag"). Measured: the table's spring of response 0.3 for a change of the
/// rows (list API passport, "Table animations"). Upward swaps mirror the
/// downward ones, which were the ones captured. The scroll at the list's ends
/// has Flutter's speed: UIKit's was not measured.
///
/// See also:
///
///  * `GlassListSection` and `GlassSliverListSection`, which draw its rows on
///    a card.
///  * [ListRowPlanner], how a change of its rows moves.
///  * [RawGlassReorderHandle], which drags its row.
///  * [SliverAnimatedList], the Flutter sliver for animated rows.
class const RawGlassList({
  /// What identifies each row, in order.
  required final List<Object> ids,

  /// Builds the row of an id.
  required final Widget Function(BuildContext context, Object id) itemBuilder,

  /// How a change of the rows animates.
  final LayoutPlanner planner = const ListRowPlanner(),

  /// Called when a dragged row is dropped somewhere else, with the index it
  /// had and the index it takes once moved; null for a list whose rows do
  /// not reorder.
  final void Function(int fromIndex, int toIndex)? onReorderItem,
  super.key,
}) extends StatefulWidget {
  /// Creates a list of the rows [itemBuilder] builds for [ids].
  this;

  /// How lifted the row around [context] is, for a widget inside a row
  /// [itemBuilder] built: 1 while a finger holds it, falling to 0 as it
  /// lands, as UIKit fades its shadow; null for a row at rest.
  static ValueListenable<double>? liftOf(BuildContext context) =>
      _ReorderItem.maybeOf(context)?.lift;

  /// Where the row around [context] stands in its list, for a widget
  /// inside a row [itemBuilder] built: a dragged row's new place counted;
  /// null outside a [RawGlassList].
  static int? positionOf(BuildContext context) =>
      _ReorderItem.maybeOf(context)?.position;

  /// Whether the rows of the list around [context] reorder.
  static bool reordersOf(BuildContext context) =>
      _ReorderItem.maybeOf(context)?.reorders ?? false;

  /// The id of the row around [context], for a widget inside a row
  /// [itemBuilder] built; null outside a [RawGlassList].
  static Object? maybeIdOf(BuildContext context) =>
      _ReorderItem.maybeOf(context)?.id;

  /// The outline level the list's [ListRowPlanner] gives the row around
  /// [context] ([ListRowPlanner.levelOf]), for a widget inside a row
  /// [itemBuilder] built: -1 for a row that heads its section without being
  /// a level of it; null for a row that takes no part in an outline, in a
  /// list that plans no outline, or outside a [RawGlassList].
  static int? levelOf(BuildContext context) =>
      _ReorderItem.maybeOf(context)?.level;

  @override
  State<RawGlassList> createState() => _RawGlassListState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<Object>('ids', ids))
      ..add(DiagnosticsProperty<LayoutPlanner>('planner', planner))
      ..add(
        ObjectFlagProperty<void Function(int fromIndex, int toIndex)>.has(
          'onReorderItem',
          onReorderItem,
        ),
      );
  }
}

class _RawGlassListState() extends State<RawGlassList> {
  late final LayoutMotion _motion = LayoutMotion(
    planner: widget.planner,
    clock: MotionClockScope.of(context),
  );
  late final MotionSelection<double> _lift = _motion.select(
    (_) => _liftNow(),
  );
  late final MotionSelection<bool> _landed = _motion.select(
    (_) => _landing != null && _motion.itemRests(_landing!),
  );
  late final MotionSelection<bool> _settled = _motion.select(
    (m) => m.isSettled,
  );

  // Rows that arrived in the change that runs: drawn below the others, so
  // a row coming down from one row up slides out from under its neighbour.
  Set<Object> _arriving = const {};

  Object? _held;
  Object? _landing;
  List<Object>? _order;
  double _fingerStart = 0;
  double _rowStart = 0;
  double _slotTop = 0;
  double _dropDistance = 0;
  bool _listening = false;

  // The scroll view a held row scrolls at its ends, and where it stood as the
  // row was picked up.
  EdgeDraggingAutoScroller? _scroller;
  ScrollPosition? _scrolls;
  double _scrolledFrom = 0;
  double _finger = 0;

  // The default of Flutter's reorderable lists.
  static const double _scrollPerPoint = 50;

  List<Object> get _shown => _order ?? widget.ids;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_listening) return;
    _listening = true;
    _landed.addListener(_endLanding);
    _settled.addListener(_endArriving);
  }

  void _endArriving() {
    if (!_motion.isSettled || !mounted) return;
    if (_arriving.isEmpty) return;
    setState(() => _arriving = const {});
  }

  @override
  void didUpdateWidget(RawGlassList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.ids.toSet();
    final arrived = [
      for (final id in widget.ids)
        if (!before.contains(id)) id,
    ];
    if (arrived.isNotEmpty) {
      _arriving = {..._arriving, ...arrived};
      // A change that jumped settles in the frame it is laid out in.
      _motion.clock.schedulePublish(_endArriving);
    }
    _motion.planner = widget.planner;
    if (_held != null &&
        (!listEquals(oldWidget.ids, widget.ids) ||
            widget.onReorderItem == null)) {
      _cancel(_motion.clock.now);
    }
  }

  @override
  void dispose() {
    _stopScrolling();
    _landed.removeListener(_endLanding);
    _settled.removeListener(_endArriving);
    super.dispose();
  }

  double _liftNow() {
    if (_held != null) return 1;
    final id = _landing;
    if (id == null || _dropDistance <= 0) return 0;
    final laid = _motion.laidOut(id);
    if (laid == null) return 0;
    final drawn = _motion.item(id).rect;
    return ((drawn.top - laid.top).abs() / _dropDistance).clamp(0.0, 1.0);
  }

  void _endLanding() {
    if (!_landed.value || !mounted) return;
    setState(() => _landing = null);
  }

  bool _pickUp(Object id, double t, double y) {
    if (widget.onReorderItem == null || _held != null) return false;
    final laid = _motion.laidOut(id);
    if (laid == null) return false;
    if (_landing case final landing?) _motion.releaseItem(t, landing);
    setState(() {
      _held = id;
      _landing = null;
      _order = List.of(widget.ids);
      _fingerStart = y;
      _rowStart = laid.top;
      _slotTop = laid.top;
    });
    _motion.holdItem(t, id, laid);
    _finger = y;
    final scrollable = Scrollable.maybeOf(context, axis: Axis.vertical);
    if (scrollable != null && scrollable.axisDirection == AxisDirection.down) {
      _scroller = EdgeDraggingAutoScroller(
        scrollable,
        velocityScalar: _scrollPerPoint,
      );
      _scrolledFrom = scrollable.position.pixels;
      _scrolls = scrollable.position..addListener(_scrolled);
    }
    return true;
  }

  void _stopScrolling() {
    _scroller?.stopAutoScroll();
    _scroller = null;
    _scrolls?.removeListener(_scrolled);
    _scrolls = null;
  }

  // The row stays under the finger as the content passes below it.
  void _scrolled() => _move(_motion.clock.now, _finger);

  // The finger, with the held row's [height] around it, scrolls once that
  // passes what shows between the bars.
  void _scrollAt(double y, double height) {
    final scroller = _scroller;
    final box = scroller?.scrollable.context.findRenderObject();
    if (scroller == null || box is! RenderBox || !box.hasSize) return;
    final bars = MediaQuery.paddingOf(scroller.scrollable.context);
    if (height + bars.vertical > box.size.height) return;
    scroller.startAutoScrollIfNecessary(
      Rect.fromLTRB(
        0,
        y - height / 2 - bars.top,
        0,
        y + height / 2 + bars.bottom,
      ),
    );
  }

  void _move(double t, double y) {
    _finger = y;
    final id = _held;
    final laid = id == null ? null : _motion.laidOut(id);
    if (id == null || laid == null) return;
    _scrollAt(y, laid.height);
    final scrolled = (_scrolls?.pixels ?? 0) - _scrolledFrom;
    final top = _rowStart + y - _fingerStart + scrolled;
    _motion.holdItem(
      t,
      id,
      Rect.fromLTWH(laid.left, top, laid.width, laid.height),
    );
    final order = List.of(_shown);
    final at = order.indexOf(id);
    final place = ListReorder.place(
      order.length,
      (i) =>
          _motion.contains(order[i]) ? _motion.laidOut(order[i])?.height : null,
      at: at,
      slotTop: _slotTop,
      center: top + laid.height / 2,
    );
    if (place.at == at) return;
    _slotTop = place.slotTop;
    order
      ..removeAt(at)
      ..insert(place.at, id);
    ListReorder.giveWay(() => setState(() => _order = order));
  }

  void _drop(double t, {required bool moves}) {
    final id = _held;
    if (id == null) return;
    _stopScrolling();
    final from = widget.ids.indexOf(id);
    final to = _shown.indexOf(id);
    final drawn = _motion.item(id).rect.top;
    final distance = (drawn - _slotTop).abs();
    ListReorder.land(_motion, t, id, distance: distance);
    _change(() {
      _held = null;
      _landing = id;
      _dropDistance = distance;
      _order = null;
    });
    if (moves && from != to && from >= 0) widget.onReorderItem?.call(from, to);
  }

  // A drop the tree's teardown sends, as a handle leaving with the editing,
  // changes the rows after the frame.
  void _change(VoidCallback change) {
    void apply() => ListReorder.giveWay(() => setState(change));
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      apply();
      return;
    }
    change();
    // After the frame: the teardown that sent the drop locked the tree in a
    // frame already laid out with the held order; the rows go back from the
    // next one.
    binding.addPostFrameCallback((_) {
      if (mounted) apply();
    });
  }

  void _cancel(double t) => _drop(t, moves: false);

  void _step(Object id, int by) {
    final from = widget.ids.indexOf(id);
    final to = from + by;
    if (from < 0 || to < 0 || to >= widget.ids.length) return;
    ListReorder.giveWay(() => widget.onReorderItem?.call(from, to));
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final position = {for (final (i, id) in shown.indexed) id: i};
    final raised = _held ?? _landing;
    final levelOf = switch (widget.planner) {
      final ListRowPlanner planner => planner.levelOf,
      _ => null,
    };
    return SliverMotionList(
      ids: shown,
      motion: _motion,
      raised: raised,
      lowered: _arriving,
      itemBuilder: (context, id) => _ReorderItem(
        state: this,
        id: id,
        level: levelOf?.call(id),
        position: position[id],
        lift: id == raised ? _lift : null,
        reorders: widget.onReorderItem != null,
        child: widget.itemBuilder(context, id),
      ),
    );
  }
}

class const _ReorderItem({
  required final _RawGlassListState state,
  required final Object id,
  required final int? level,
  required final int? position,
  required final ValueListenable<double>? lift,
  required final bool reorders,
  required super.child,
}) extends InheritedWidget {
  static _ReorderItem? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ReorderItem>();

  @override
  bool updateShouldNotify(_ReorderItem oldWidget) =>
      id != oldWidget.id ||
      level != oldWidget.level ||
      position != oldWidget.position ||
      lift != oldWidget.lift ||
      reorders != oldWidget.reorders;
}

/// What drags its row of a [RawGlassList] that reorders: a touch on it
/// lifts the row at once and moves it with the finger, held against the
/// scroll around the list.
///
/// UIKit: `UITableViewCell`'s reorder control. SwiftUI: a row of a `List`
/// with `onMove` in editing. Flutter: `ReorderableDragStartListener`.
///
/// Outside a list that reorders it is its [child] alone. A screen reader
/// reads it as [semanticLabel] (the localized "Reorder" when null) with a
/// move up and a move down action, which move the row one place.
///
/// See also:
///
///  * [RawGlassList], the list whose rows it drags.
///  * `GlassListAccessory.reorder`, the iOS reorder control.
///  * [ListReorder], the motion of the drag.
class const RawGlassReorderHandle({
  /// What shows the handle, such as the three lines of UIKit's grip.
  required final Widget child,

  /// What a screen reader reads for the handle.
  final String? semanticLabel,

  /// Whether the handle drags its row; turned off while a finger drags,
  /// the drag is cancelled and the rows go back.
  final bool enabled = true,
  super.key,
}) extends StatefulWidget {
  /// Makes [child] drag its row.
  this;

  @override
  State<RawGlassReorderHandle> createState() => _RawGlassReorderHandleState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('enabled', enabled, defaultValue: true));
  }
}

class _RawGlassReorderHandleState() extends State<RawGlassReorderHandle> {
  late final _input = _HandleInput(this);
  late final List<Interaction> _interactions = [_input];
  _ReorderItem? _item;

  @override
  void dispose() {
    if (_input.holding) _item?.state._cancel(_item!.state._motion.clock.now);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = _item = _ReorderItem.maybeOf(context);
    if (item == null || !item.reorders || !widget.enabled) return widget.child;
    final strings = GlassLocalizations.of(context);
    final position = item.position ?? 0;
    final count = item.state.widget.ids.length;
    return InputRegion(
      interactions: _interactions,
      semantics: SemanticsProperties(
        label: widget.semanticLabel ?? strings.reorderLabel,
        customSemanticsActions: {
          if (position > 0)
            CustomSemanticsAction(label: strings.moveUpLabel): () =>
                item.state._step(item.id, -1),
          if (position < count - 1)
            CustomSemanticsAction(label: strings.moveDownLabel): () =>
                item.state._step(item.id, 1),
        },
      ),
      child: widget.child,
    );
  }
}

/// A touch on a reorder handle: it takes the touch at once, so the scroll
/// around the list never moves under it, and drives the drag in global
/// coordinates, as the row it moves carries the handle along.
final class _HandleInput(final _RawGlassReorderHandleState owner)
    extends Interaction {
  int? _pointer;
  bool holding = false;

  @override
  bool get dragged => holding;

  @override
  Set<InputKind> get takes => const {InputKind.pointer};

  @override
  InteractionUpdate handle(InteractionInput input) {
    final item = owner._item;
    if (item == null) return InteractionUpdate.none;
    final state = item.state;
    switch (input) {
      case PointerDownInput() when _pointer == null && accepts(input):
        if (!state._pickUp(item.id, input.time, input.globalPosition.dy)) {
          return InteractionUpdate.none;
        }
        _pointer = input.pointer;
        holding = true;
        return const InteractionUpdate(verdict: .recognized);
      case PointerMoveInput() when input.pointer == _pointer:
        state._move(input.time, input.globalPosition.dy);
      case PointerUpInput() when input.pointer == _pointer:
        _pointer = null;
        holding = false;
        state._drop(input.time, moves: true);
      case PointerCancelInput() when input.pointer == _pointer:
        _pointer = null;
        holding = false;
        state._cancel(input.time);
        return const InteractionUpdate(fails: true);
      default:
    }
    return InteractionUpdate.none;
  }
}
