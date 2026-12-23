import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion_laws.dart' show GlassSwipeSide;

part 'package:apple_liquid_glass/src/raw/swipe_actions_render.dart';

/// Builds one action of a swiped row from [details]; it runs when the row
/// builds, not when the action's states change.
typedef GlassSwipeActionBuilder = Widget Function(
  BuildContext context,
  GlassSwipeActionDetails details,
);

/// One swipe action of a row.
///
/// UIKit: `UIContextualAction`. SwiftUI: a `Button` in `swipeActions`.
/// Flutter: `SlidableAction` of flutter_slidable.
///
/// A [RawGlassSwipeActions] reads its [title], [destructive], [onPressed]
/// and [confirm]; the rest is the look's, which `GlassSwipeActions` draws.
///
/// See also:
///
///  * [RawGlassSwipeActions], the row that shows it.
///  * `GlassSwipeActions`, the row of the iOS look.
@immutable
final class const GlassSwipeAction({
  /// What the action is called: its label, after its [icon] when it has
  /// one unless [showsTitle] is false, and what accessibility reads.
  required final String title,

  /// Called when the action is pressed, performed by a full swipe or by
  /// accessibility, once [confirm] answers true where there is one.
  required final VoidCallback onPressed,

  /// Asked before the action runs, or null to run it at once.
  ///
  /// While the answer is pending the row stands where the action left it,
  /// open or swept off by a full swipe, and takes no swipe, tap or close.
  /// True runs [onPressed]: a tapped row then closes, a row swept off by a
  /// [destructive] action stays off for the app to remove. False brings the
  /// row back closed, and so does an error, which goes to
  /// [FlutterError.reportError]. A drag another finger has in flight as it
  /// starts ends there, and the row settles as a release with no speed leaves
  /// it.
  ///
  /// Flutter: `Dismissible.confirmDismiss`. UIKit: the handler's
  /// `completionHandler(actionPerformed)`. NEAR: how UIKit's list returns a
  /// row on `completion(false)` is not measured; the row closes as a tap on
  /// it closes it.
  final Future<bool> Function()? confirm,

  /// Shown before [title], usually an [Icon]: the button is then a capsule 12 +
  /// 20 + 4 + the title's width + 12 points wide, the icon centered in a 20
  /// point room, as UIKit draws an action with an image and a title.
  ///
  /// Measured on the iOS 27.2 simulator (swipe actions passport, "Geometry").
  final Widget? icon,

  /// Whether an action with an [icon] shows its [title] beside it; false draws
  /// the icon alone in a capsule 60 points wide, as UIKit draws an action with
  /// an image and no title.
  ///
  /// Measured on the iOS 27.2 simulator (swipe actions passport, "Geometry").
  final bool showsTitle = true,

  /// Whether the action destroys, as a delete does (UIKit `.destructive`): a
  /// full swipe of a side whose first action destroys commits nearer the
  /// row's far edge (`SwipeActionsMotion.commitDistance`), and the iOS look
  /// fills it with systemRed.
  final bool destructive = false,

  /// The action's fill, over the look's: systemRed for a destructive action,
  /// systemGray3 otherwise, by default.
  final Color? backgroundColor,

  /// The color of the action's label, over the look's: by default white on
  /// the system fills, as UIKit draws it, and on a [backgroundColor] of the
  /// app's white or black, whichever reads on it (the prominent glass
  /// button's rule, not measured on an action).
  final Color? foregroundColor,
}) {
  /// Creates an action titled [title].
  this;
}

/// What a [GlassSwipeActionBuilder] builds an action from.
///
/// See also:
///
///  * [RawGlassSwipeActions], which builds its actions with these.
///  * `GlassSwipeActionButton`, the action of the iOS look.
@immutable
final class const GlassSwipeActionDetails({
  /// The action to build.
  required final GlassSwipeAction action,

  /// The actions of [action]'s side, the first outermost, which a look sizes
  /// its buttons by.
  required final List<GlassSwipeAction> actions,

  /// Which of [actions] this is: 0 is the first, outermost at the row's edge.
  required final int index,

  /// The side the action stands on.
  required final GlassSwipeSide side,

  /// The action's states as they change: pressed, hovered and focused.
  ///
  /// A look hands it to what draws the focus ring and the hover response, which
  /// follow it without a rebuild.
  required final ValueListenable<Set<WidgetState>> states,

  /// Whether a full swipe stretches the action past the others: the first of
  /// its side, once the swipe passes the commit and while the release performs
  /// it, as long as the row stands past the side's strip.
  ///
  /// Measured: UIKit then stands a destructive action's content at its edge
  /// toward the row, 16 points in (32 for an image alone).
  required final ValueListenable<bool> fullSwiped,

  /// Whether the row is too narrow for the actions of this side at their own
  /// widths, so each stands as narrow as it goes: its least intrinsic width.
  ///
  /// UIKit then draws an action with an image and a title without its title. It
  /// changes as the row lays out, before the actions do, so a look that reads
  /// it in its own layout follows it in the same frame.
  required final ValueListenable<bool> compact,
}) {
  /// Describes the action at [index] of a side.
  this;
}

/// Opens and closes a swiped row from code, and tells which of its sides is
/// open.
///
/// Flutter: `MenuController`, `ExpansibleController`. SwiftUI reports the
/// state through `swipeActions(onPresentationChanged:)`; UIKit has no door
/// that opens a row.
///
/// It notifies its listeners as [openSide] changes: when a swipe starts to
/// open the row or [open] runs, and when a close begins (a tap away, a
/// scroll, another row of its [SwipeGroup], [close], a release that closes)
/// or a full swipe performs. A row taking the controller or letting go of
/// it changes [openSide] too; as that happens while the tree builds or
/// unmounts, the controller notifies after the frame.
///
/// The newest row given the controller holds it, and a row lets go of it
/// only while it still holds it, as `MenuController` does with its anchors;
/// its listeners stay with the controller.
///
/// See also:
///
///  * [RawGlassSwipeActions] and `GlassSwipeActions`, which take one.
class GlassSwipeActionsController() extends ChangeNotifier {
  /// Creates a controller no row has taken yet.
  this;

  _RawGlassSwipeActionsState? _row;

  // The side the listeners last heard.
  GlassSwipeSide? _heard;

  bool _scheduled = false;

  bool _disposed = false;

  /// The side whose actions show, or null while the row is closed or
  /// closing, or while no row holds the controller.
  GlassSwipeSide? get openSide => _row?._side;

  /// Opens the row on [side]'s actions, as a list row's delete control does.
  ///
  /// Nothing happens while the side has no actions or an action's confirm
  /// is pending.
  void open([GlassSwipeSide side = GlassSwipeSide.trailing]) {
    assert(
      _row != null,
      'GlassSwipeActionsController.open needs a row: give the controller to '
      'a RawGlassSwipeActions or a GlassSwipeActions first.',
    );
    _row?._openTo(side);
  }

  /// Settles the row closed; nothing happens while no row holds the
  /// controller or an action's confirm is pending.
  void close() => _row?._close();

  void _hold(_RawGlassSwipeActionsState row) {
    _row = row;
    _changedAfterFrame();
  }

  void _detach(_RawGlassSwipeActionsState row) {
    if (!identical(_row, row)) return;
    _row = null;
    _changedAfterFrame();
  }

  void _sideChanged() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      _changedAfterFrame();
    } else {
      _changed();
    }
  }

  void _changedAfterFrame() {
    if (_scheduled || openSide == _heard) return;
    _scheduled = true;
    final binding = WidgetsBinding.instance;
    // After the frame: a report; rows take and let go of the controller while
    // the tree builds or unmounts, where a listener's setState throws.
    binding.addPostFrameCallback((_) {
      _scheduled = false;
      if (!_disposed && openSide != _heard) _changed();
    });
    binding.ensureVisualUpdate();
  }

  void _changed() {
    _heard = openSide;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// A row that a finger swipes sideways to show its actions, with the
/// behavior of iOS 27's swipe actions and no look of its own beyond the
/// colors it is given: [actionBuilder] draws each action.
///
/// UIKit: `trailingSwipeActionsConfigurationForRowAt` and
/// `leadingSwipeActionsConfigurationForRowAt`. SwiftUI: `swipeActions`.
/// Flutter: `Slidable` of flutter_slidable.
///
/// A swipe toward the leading edge shows the [trailing] actions at the
/// trailing edge, one toward the trailing edge the [leading] actions at the
/// leading edge, each side's first action outermost; a side without actions
/// does not move. The row follows the finger once it has gone 25 points.
/// Released faster than 50 points a second it settles open when the finger
/// moved it open and closed when it moved it back; slower, open when it
/// stands more than half its actions' width open, else closed. With
/// [trailingFullSwipe] (or [leadingFullSwipe]) the row follows the finger
/// past its actions, and a move that takes it far enough commits with
/// UIKit's step (trailing) or resistance (leading): released there it
/// performs the first action, as UIKit's `performsFirstActionWithFullSwipe`:
/// a destructive trailing one with the row swept off, any other with the row
/// on its way home. Brought back under the commit it goes by the release rule
/// above. A release never commits, so a quick flick that ends short only opens
/// the row ([SwipeActionsMotion]).
/// Crossing into the commit plays a light impact and
/// leaving it a selection tick, the nearest Flutter has to the "confirm in"
/// and "confirm out" patterns UIKit plays there; a `MotionHapticScope` turns
/// them off. An action with a [GlassSwipeAction.confirm] holds the row where
/// it stands until the confirm answers.
///
/// The actions stand where UIKit's buttons do: each in a room 8 points
/// shorter than the strip under the row (44 in a 53 point row), centered
/// on it, 10 points apart and 10 from the row's edge; the whole room takes
/// the action's input, also where its look draws a shorter button. A
/// side's actions are all as wide as the widest's maximum intrinsic width
/// where the row holds them so, else each as wide as its own, and where
/// the row does not hold even that, each as narrow as its minimum
/// intrinsic width, which [GlassSwipeActionDetails.compact] tells. While a
/// finger pulls, each grows from nothing as its place opens; with a full
/// swipe the first stretches past the others; after a release they stand
/// whole and scale in on a bouncy spring, and out when the row closes.
/// While the row is moved it is drawn on [swipedColor] (UIKit's
/// systemGray5) with a round end toward the actions, and the strip behind
/// the actions shows [revealColor] (the page's background: UIKit cuts the
/// card there). In a right-to-left context the sides swap.
///
/// A tap on the open row away from its actions closes it, and the row's
/// content does not hear it; so does a scroll of the scroll view around
/// the row, or a swipe of another row of the same [SwipeGroup]. A
/// [controller] opens and closes the row from code and hears which side is
/// open. Accessibility offers the actions as custom actions of the row, as
/// UIKit does, which is also how iOS's Full Keyboard Access reaches them. A
/// closed row's actions take no input and are no Tab stops; an open row's
/// actions are buttons with their labels, one Tab stop each, before the
/// row, and Space and Enter press the focused one.
///
/// Fidelity. Measured: the 25 point start, the release rule and the full
/// swipe's commit (swipe actions passport, "The swipe handler's rules").
/// Measured on the iOS 27.2 simulator: the actions' rooms, gaps and colors
/// (swipe actions passport, "Geometry" and "Look").
///
/// See also:
///
///  * `GlassSwipeActions`, the row of the iOS look built on it.
///  * [GlassSwipeAction], one of its actions.
///  * [SwipeActionsMotion], how the row and its actions move.
///  * [SwipeGroup], which keeps one row of a list open.
///  * [Dismissible], which asks for a key as this does in a list whose rows
///    come and go: without one the row after a removed one takes its place
///    swept off.
class const RawGlassSwipeActions({
  /// The trailing actions, the first at the trailing edge.
  required final List<GlassSwipeAction> trailing,

  /// Builds each action, of either side, at the size the row gives it: the
  /// action's room, as wide as the action stands at the moment.
  required final GlassSwipeActionBuilder actionBuilder,

  /// The row.
  required final Widget child,

  /// The leading actions, the first at the leading edge.
  final List<GlassSwipeAction> leading = const [],

  /// Whether a full swipe performs the first trailing action: a
  /// [GlassSwipeAction.destructive] one sweeps the row off, for the app to
  /// remove, and any other sends it home.
  final bool trailingFullSwipe = true,

  /// Whether a full swipe performs the first leading action.
  final bool leadingFullSwipe = true,

  /// What the moved row is drawn on, or null for nothing.
  final Color? swipedColor,

  /// What shows behind the open strip, or null for what lies under the
  /// row.
  final Color? revealColor,

  /// Opens and closes the row from code and hears which side is open, or
  /// null.
  final GlassSwipeActionsController? controller,

  /// Where the row publishes its states, or null.
  ///
  /// The row writes the states it keeps: dragged, and disabled while it has
  /// no actions; a state another writer puts there, such as an app's
  /// selected, stays, as on Flutter's buttons.
  final WidgetStatesController? statesController,
  super.key,
}) extends StatefulWidget {
  /// Creates a row that shows [trailing] and [leading] when swiped.
  this;

  @override
  State<RawGlassSwipeActions> createState() => _RawGlassSwipeActionsState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<GlassSwipeAction>('trailing', trailing))
      ..add(IterableProperty<GlassSwipeAction>('leading', leading))
      ..add(
        DiagnosticsProperty<bool>(
          'trailingFullSwipe',
          trailingFullSwipe,
          defaultValue: true,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'leadingFullSwipe',
          leadingFullSwipe,
          defaultValue: true,
        ),
      )
      ..add(ColorProperty('swipedColor', swipedColor, defaultValue: null))
      ..add(ColorProperty('revealColor', revealColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<GlassSwipeActionsController>(
          'controller',
          controller,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      );
  }
}

/// The swiped rows of one list section, of which one is open at a time: a
/// [RawGlassSwipeActions] in [child] that starts to open closes the one
/// open before it.
///
/// `GlassListSection` and `GlassSliverListSection` group their rows this
/// way; a list of an app's own groups its rows with one.
///
/// See also:
///
///  * [RawGlassSwipeActions], the rows it groups.
///  * `GlassListSection`, which groups its rows with one.
class const SwipeGroup({
  /// The subtree holding the rows.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Groups the swiped rows in [child].
  this;

  @override
  State<SwipeGroup> createState() => _SwipeGroupState();
}

class _SwipeGroupState() extends State<SwipeGroup> {
  final _open = _OpenRow();

  @override
  Widget build(BuildContext context) =>
      _OpenRowScope(open: _open, child: widget.child);
}

class const _OpenRowScope({required final _OpenRow open, required super.child})
    extends InheritedWidget {
  static _OpenRow? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_OpenRowScope>()?.open;

  @override
  bool updateShouldNotify(_OpenRowScope oldWidget) => false;
}

final class _OpenRow() {
  _RawGlassSwipeActionsState? _row;

  void opened(_RawGlassSwipeActionsState row) {
    final open = _row;
    if (open != null && !identical(open, row)) open._close();
    _row = row;
  }

  void closed(_RawGlassSwipeActionsState row) {
    if (identical(_row, row)) _row = null;
  }
}

class _RawGlassSwipeActionsState() extends State<RawGlassSwipeActions> {
  late final _motion = SwipeActionsMotion(clock: MotionClockScope.of(context));
  late final _offset = _motion.select((m) => m.offset.valueAt(m.now));
  late final _appear = _motion.select((m) => m.appear.valueAt(m.now));
  late final _fullSwiped = [
    for (final leading in [false, true])
      _motion.select(
        (m) => m.fullSwipeStretches && (m.offset.valueAt(m.now) > 0) == leading,
      ),
  ];
  final _unstretched = ValueNotifier(false);
  final _compact = (
    trailing: ValueNotifier(false),
    leading: ValueNotifier(false),
  );
  late final DragInteraction _drag = DragInteraction(
    axis: Axis.horizontal,
    slop: SwipeActionsMotion.slop,
    followsTextDirection: true,
    onStart: _start,
    onUpdate: _update,
    onEnd: _end,
    onCancel: _cancel,
  );
  late final List<Interaction> _interactions = [
    _drag,
    _CloseTap(closesAt: _closesAt, onTap: _close),
  ];
  final Map<_ActionId, List<Interaction>> _presses = {};
  final _swipeKey = GlobalKey(debugLabel: 'swipe');
  final _zones = InputZonesController<_ActionId>();
  _OpenRow? _group;
  ScrollPosition? _scroll;

  // The open side as the controller reports it.
  GlassSwipeSide? _side;

  // Whether a drag that started with no confirm pending moves the row.
  bool _dragging = false;

  // Whether an action's confirm is pending, which holds the row.
  bool _pending = false;

  List<GlassSwipeAction> _actionsOf({required bool leading}) =>
      leading ? widget.leading : widget.trailing;

  @override
  void initState() {
    super.initState();
    widget.controller?._hold(this);
  }

  @override
  void didUpdateWidget(RawGlassSwipeActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.controller, oldWidget.controller)) {
      oldWidget.controller?._detach(this);
      widget.controller?._hold(this);
    }
    if (_side case final side?
        when _actionsOf(leading: side == GlassSwipeSide.leading).isEmpty) {
      _close();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _group = _OpenRowScope.maybeOf(context);
    final scroll = Scrollable.maybeOf(context)?.position;
    if (!identical(scroll, _scroll)) {
      _scroll?.isScrollingNotifier.removeListener(_scrolled);
      _scroll = scroll;
      scroll?.isScrollingNotifier.addListener(_scrolled);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _scroll?.isScrollingNotifier.removeListener(_scrolled);
    _group?.closed(this);
    _zones.dispose();
    _unstretched.dispose();
    _compact.trailing.dispose();
    _compact.leading.dispose();
    super.dispose();
  }

  void _report(GlassSwipeSide? side) {
    if (side == _side) return;
    _side = side;
    final controller = widget.controller;
    if (controller != null && identical(controller._row, this)) {
      controller._sideChanged();
    }
  }

  void _scrolled() {
    if (_scroll?.isScrollingNotifier.value ?? false) _close();
  }

  void _close() {
    if (_pending) return;
    _group?.closed(this);
    _motion.moveTo(_motion.clock.now, 0);
    _report(null);
  }

  void _openTo(GlassSwipeSide side) {
    if (_pending ||
        _actionsOf(leading: side == GlassSwipeSide.leading).isEmpty) {
      return;
    }
    _group?.opened(this);
    _motion.open(_motion.clock.now, side: side);
    _report(side);
  }

  void _start(DragInteractionDetails details) {
    if (_pending) return;
    _dragging = true;
    _group?.opened(this);
    _motion.grab(details.time);
    _update(details);
  }

  void _update(DragInteractionDetails details) {
    if (!_dragging) return;
    final committed = _motion.isCommitted;
    _motion.drag(details.time, details.translation.dx);
    if (_motion.isCommitted != committed) {
      (_motion.isCommitted ? MotionHaptic.lightImpact : MotionHaptic.selection)
          .play(context);
    }
    final value = _motion.offset.valueAt(details.time);
    if (value != 0) {
      _report(value > 0 ? GlassSwipeSide.leading : GlassSwipeSide.trailing);
    }
  }

  void _end(DragInteractionDetails details) {
    if (!_dragging) return;
    _dragging = false;
    final actions = _actionsOf(
      leading: _motion.offset.valueAt(details.time) > 0,
    );
    final result = _motion.release(
      details.time,
      details.velocity.dx,
      canPerform: actions.isNotEmpty,
    );
    switch (result.release) {
      case SwipeRelease.performs:
        if (_motion.offset.target == 0) {
          _group?.closed(this);
          _report(null);
        }
        _act(actions.first, swept: true);
      case SwipeRelease.closes:
        _group?.closed(this);
        _report(null);
      case SwipeRelease.opens:
    }
  }

  void _cancel(double t) {
    if (!_dragging) return;
    _dragging = false;
    _motion.moveTo(t, 0);
    _report(null);
  }

  // Runs [action], asking its confirm first: a [swept] row stays where its
  // full swipe sent it, another closes.
  void _act(GlassSwipeAction action, {required bool swept}) {
    if (_pending) return;
    final confirm = action.confirm;
    if (confirm == null) {
      _performed(action, swept: swept);
      return;
    }
    _pending = true;
    _letGo();
    unawaited(_confirmed(action, confirm, swept: swept));
  }

  // A pending confirm holds the row: another finger's drag in flight ends,
  // and the row settles as a release with no speed and no commit leaves it.
  void _letGo() {
    if (!_dragging) return;
    _dragging = false;
    final t = _motion.clock.now;
    _motion.grab(t);
    final result = _motion.release(t, 0, canPerform: false);
    if (result.release == SwipeRelease.closes) {
      _group?.closed(this);
      _report(null);
    }
  }

  Future<void> _confirmed(
    GlassSwipeAction action,
    Future<bool> Function() confirm, {
    required bool swept,
  }) async {
    var yes = false;
    try {
      yes = await confirm();
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'apple_liquid_glass',
          context: ErrorDescription(
            "while asking a GlassSwipeAction's confirm",
          ),
        ),
      );
    } finally {
      _pending = false;
    }
    if (!mounted) {
      if (yes) action.onPressed();
      return;
    }
    if (yes) {
      _performed(action, swept: swept);
    } else {
      _close();
    }
  }

  void _performed(GlassSwipeAction action, {required bool swept}) {
    if (swept) {
      _group?.closed(this);
      _report(null);
    } else {
      _close();
    }
    action.onPressed();
  }

  bool _closesAt(Offset position) {
    final swipe = _swipeKey.currentContext?.findRenderObject();
    return swipe is _RenderSwipe && swipe.closesAt(position);
  }

  // A press on an action yields to the row's drag once the finger moves.
  List<Interaction> _pressOf(_ActionId id) => _presses.putIfAbsent(
    id,
    () => [
      PressInteraction(
        role: InteractionRole.content,
        onTap: (t) {
          final actions = _actionsOf(leading: id.leading);
          if (id.index < actions.length) {
            _act(actions[id.index], swept: false);
          }
        },
      ),
    ],
  );

  // Where an action is drawn now, cut to the row: nowhere while the row is
  // closed or the action stands on the other side, so a closed row's
  // actions take no input and no focus.
  InputZoneFrame? _frameOf(_ActionId zone) {
    final swipe = _swipeKey.currentContext?.findRenderObject();
    if (swipe is! _RenderSwipe || !swipe.hasSize) return null;
    final rect = swipe.actionRect(zone.index, leading: zone.leading);
    if (rect == null) return null;
    return InputZoneFrame(rect.intersect(Offset.zero & swipe.size));
  }

  @override
  Widget build(BuildContext context) {
    final rtl = context.isRightToLeft;
    final trailing = widget.trailing;
    final leading = widget.leading;
    _motion
      ..trailingFullSwipe = widget.trailingFullSwipe
      ..leadingFullSwipe = widget.leadingFullSwipe
      ..trailingDestructive = trailing.firstOrNull?.destructive ?? false
      ..leadingDestructive = leading.firstOrNull?.destructive ?? false
      ..trailingCount = trailing.length
      ..leadingCount = leading.length;
    Widget action(int i, {required bool leading}) => ExcludeSemantics(
      child: widget.actionBuilder(
        context,
        GlassSwipeActionDetails(
          action: _actionsOf(leading: leading)[i],
          actions: _actionsOf(leading: leading),
          index: i,
          side: leading ? GlassSwipeSide.leading : GlassSwipeSide.trailing,
          states: _zones.states((index: i, leading: leading)),
          fullSwiped: i == 0 ? _fullSwiped[leading ? 1 : 0] : _unstretched,
          compact: leading ? _compact.leading : _compact.trailing,
        ),
      ),
    );
    final swipe = _Swipe(
      key: _swipeKey,
      motion: _motion,
      offset: _offset,
      appear: _appear,
      rtl: rtl,
      trailingCount: trailing.length,
      compact: _compact,
      swipedColor: widget.swipedColor,
      revealColor: widget.revealColor,
      children: [
        widget.child,
        for (var i = 0; i < trailing.length; i++) action(i, leading: false),
        for (var i = 0; i < leading.length; i++) action(i, leading: true),
      ],
    );
    InputZone<_ActionId> zone(int i, GlassSwipeAction action, bool leading) =>
        InputZone<_ActionId>(
          id: (index: i, leading: leading),
          interactions: _pressOf((index: i, leading: leading)),
          semantics: SemanticsProperties(label: action.title, button: true),
        );
    final actions = [...trailing, ...leading];
    // The row's region neither activates nor adjusts, so the actions'
    // zones inside it keep their Space and Enter. A row with no actions
    // takes no swipe, focus or action, as UIKit's table view leaves a row
    // that returns no swipe configuration.
    return MotionScope(
      motion: _motion,
      child: InputRegion(
        enabled: actions.isNotEmpty,
        interactions: _interactions,
        statesController: widget.statesController,
        semantics: SemanticsProperties(
          customSemanticsActions: actions.isEmpty
              ? null
              : {
                  for (final action in actions)
                    CustomSemanticsAction(label: action.title): () =>
                        _act(action, swept: false),
                },
        ),
        child: InputZones<_ActionId>(
          zones: [
            for (final (i, action) in trailing.indexed) zone(i, action, false),
            for (final (i, action) in leading.indexed) zone(i, action, true),
          ],
          frameOf: _frameOf,
          frames: _offset,
          controller: _zones,
          excludeChildSemantics: false,
          // A touch outside the open row closes it as it comes down.
          child: TapRegion(
            onTapOutside: (_) {
              if (_offset.value != 0) _close();
            },
            child: swipe,
          ),
        ),
      ),
    );
  }
}

/// A tap on an open row away from its actions: it closes the row. The row
/// takes such a touch from its content, which it does not hit-test while
/// open, so the content does not hear it.
final class _CloseTap({
  required final bool Function(Offset position) closesAt,
  required final VoidCallback onTap,
}) extends Interaction {
  this : super(role: InteractionRole.content);

  bool _touching = false;

  @override
  bool accepts(PointerDownInput down) =>
      super.accepts(down) && closesAt(down.position);

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _touching = true;
      case PointerUpInput() when _touching:
        _touching = false;
        onTap();
        return const InteractionUpdate(verdict: .recognized);
      case PointerCancelInput() when _touching:
        _touching = false;
        return const InteractionUpdate(fails: true);
      default:
    }
    return InteractionUpdate.none;
  }
}

/// A swipe action's zone: its index among the actions of its side.
typedef _ActionId = ({int index, bool leading});

/// Whether each side's actions stand as narrow as they go.
typedef _CompactSides = ({
  ValueNotifier<bool> trailing,
  ValueNotifier<bool> leading,
});
