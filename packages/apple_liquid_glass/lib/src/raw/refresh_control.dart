import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Called when a refresh control starts to refresh; it refreshes until the
/// future completes.
typedef GlassRefreshCallback = Future<void> Function();

/// Builds a refresh control's spinner and title from [details]; it runs
/// again when the control starts or stops refreshing, or when the control
/// builds with a different builder, never while it is pulled or spins.
typedef GlassRefreshBuilder = Widget Function(
  BuildContext context,
  GlassRefreshDetails details,
);

/// What a [GlassRefreshBuilder] builds a refresh control from.
///
/// See also:
///
///  * [RawGlassSliverRefreshControl], which describes its look with these.
///  * [RefreshMotion], the motion the selections follow.
@immutable
final class const GlassRefreshDetails({
  /// How much of the control shows, 0 hidden to 1 whole: the opacity the
  /// pull reveals it at, whole while it refreshes, and 0 once it hides after
  /// its end ([RefreshMotion.opacity]).
  required final MotionSelection<double> reveal,

  /// The spinner as it moves: how far it has turned, how opaque each tick
  /// draws and whether it spins.
  required final MotionSelection<GlassRefreshSpin> spin,

  /// Whether the control refreshes ([GlassRefreshController.isRefreshing]).
  required final bool refreshing,
}) {
  /// Describes a refresh control.
  this;
}

/// A refresh control's spinner at one moment.
///
/// See also:
///
///  * [GlassRefreshDetails], which carries it as the control moves.
///  * [RefreshMotion], which moves the spinner.
@immutable
final class const GlassRefreshSpin({
  /// How far the ticks have turned clockwise, in turns
  /// ([RefreshMotion.rotation]).
  required final double turns,

  /// How opaque each of the [RefreshMotion.steps] ticks draws, of the
  /// control's reveal, clockwise from the tick the turn starts at
  /// ([RefreshMotion.tickOpacity]).
  required final List<double> ticks,

  /// Whether the ticks spin: from the start of a refresh until the control
  /// hides after its end, while UIKit draws them in the color of a refresh
  /// ([RefreshMotion.refreshing]).
  required final bool spinning,
}) {
  /// Describes the spinner.
  this;

  factory GlassRefreshSpin._of(RefreshMotion motion) => GlassRefreshSpin(
    turns: motion.rotation,
    ticks: [
      for (var i = 0; i < RefreshMotion.steps; i++) motion.tickOpacity(i),
    ],
    spinning: motion.refreshing,
  );

  @override
  bool operator ==(Object other) =>
      other is GlassRefreshSpin &&
      other.turns == turns &&
      other.spinning == spinning &&
      listEquals(other.ticks, ticks);

  @override
  int get hashCode => Object.hash(turns, spinning, Object.hashAll(ticks));

  @override
  String toString() => 'GlassRefreshSpin($turns, $ticks, $spinning)';
}

/// Starts, ends and reads the refresh of a refresh control from code.
///
/// UIKit: `UIRefreshControl` (`beginRefreshing()`, `endRefreshing()`,
/// `isRefreshing`). SwiftUI: none. Flutter: none.
///
/// Pass it to a [RawGlassSliverRefreshControl], or a
/// `GlassSliverRefreshControl`, as `controller`. As Flutter's
/// `MenuController`, it follows the newest control that takes it, and a
/// control lets it go only while it still holds it, so a control swapped
/// for another inside one scroll view hands it over. It tells its
/// listeners each time the control starts or stops refreshing: a refresh a
/// pull starts in the microtask that runs the control's `onRefresh`, one
/// begun or ended here at once. With no control attached it does not
/// refresh, and [beginRefreshing] and [endRefreshing] do nothing.
///
/// See also:
///
///  * [RawGlassSliverRefreshControl], the control it drives.
class GlassRefreshController() extends ChangeNotifier {
  /// Creates a controller no control has taken yet.
  this;

  _RawGlassSliverRefreshControlState? _control;

  /// Whether the control refreshes: from a pull that starts a refresh, or
  /// [beginRefreshing], until [endRefreshing] or the end of the control's
  /// `onRefresh`.
  bool get isRefreshing => _control?._refreshing ?? false;

  /// Starts a refresh, as UIKit's `beginRefreshing()` does: the control
  /// keeps its height in the content's inset and spins, and the content
  /// does not move, so the spinner stays above what shows until the user
  /// scrolls up to it. The control's `onRefresh` does not run and no haptic
  /// plays. Does nothing while the control refreshes.
  void beginRefreshing() => _control?._begin();

  /// Ends the refresh, as UIKit's `endRefreshing()` does: the spin stops,
  /// the ticks turn on to the next half turn, and the content scrolls back
  /// over the control in 0.33 s, ease in and out, or gives the control's
  /// height back at once where the content does not rest under it. A finger
  /// that holds the pull gets the height back at once and the spin goes on
  /// until the control hides. Does nothing while the control does not
  /// refresh.
  void endRefreshing() => _control?._end();

  void _detach(_RawGlassSliverRefreshControlState control) {
    if (identical(_control, control)) _control = null;
  }

  void _changed() => notifyListeners();
}

/// What a titled control holds around its title, 62 above and 5 below: its
/// height less this is the title's.
///
/// Measured (refresh control passport, "Trigger distance, reveal and wind-up").
const double _untitledAround = 67;

/// A refresh control with the measured pull, trigger, hold and end of iOS
/// 27's `UIRefreshControl` and no look of its own: [builder] draws the
/// spinner and the title.
///
/// UIKit: `UIRefreshControl`. SwiftUI: `refreshable(action:)`. Flutter:
/// `CupertinoSliverRefreshControl`.
///
/// It stands first in a `CustomScrollView` that scrolls past its top, as
/// iOS's scroll views do (`BouncingScrollPhysics`), and keeps the content
/// clear of what covers the top (`MediaQuery.paddingOf(context).top`), as
/// UIKit's adjusted content inset does. Its control is [extent] points tall,
/// pinned under that inset; what the pull reveals of it shows, and the
/// content covers the rest.
///
/// A pull of [RefreshMotion.triggerPullFor], about a fifth of the scroll
/// view's height and more with a title, the finger still down, starts a
/// refresh with a light impact: [onRefresh]
/// runs, the spinner spins, and the control keeps its height in the
/// content's inset, so the content comes to rest under it once the finger
/// lifts. When the future completes, or the [controller] ends the refresh,
/// the spin stops and the content scrolls back over the control in 0.33 s,
/// ease in and out; with the finger still down it gives the control's height
/// back at once and the spinner spins on. Either way the control hides once
/// 5 points of it or less still show. Content that springs back past the
/// trigger, or a fling that carries it there, starts no refresh. A screen
/// reader hears the control as loading while it refreshes.
///
/// ```dart
/// RawGlassSliverRefreshControl(
///   extent: 60,
///   onRefresh: mail.fetch,
///   builder: (context, details) => Center(
///     child: MotionTransition(
///       opacity: details.reveal,
///       child: Text(details.refreshing ? 'Fetching' : 'Pull to fetch'),
///     ),
///   ),
/// )
/// ```
///
/// Fidelity. Measured on the iOS 27.2 simulator with real drags: the pull,
/// the hold and the end (refresh control passport, "The pull" and "Wind-up,
/// end, tint, titles and other hosts"). Measured: the trigger and the heights
/// (refresh control passport, "Trigger distance, reveal and wind-up"). The
/// content's resistance is Flutter's `BouncingScrollPhysics`, not UIKit's.
///
/// See also:
///
///  * `GlassSliverRefreshControl`, the iOS refresh control built on it.
///  * [GlassRefreshController], which starts and ends a refresh from code.
///  * [RefreshMotion], how it pulls, spins and ends.
class const RawGlassSliverRefreshControl({
  /// Builds the spinner and the title in a box [extent] tall.
  required final GlassRefreshBuilder builder,

  /// The control's height, which it keeps in the content's inset while it
  /// refreshes: UIKit's is 60 without a title and the title's height plus
  /// 67 with one.
  ///
  /// A pull starts a refresh further down the taller the control's title
  /// ([RefreshMotion.triggerPullFor]).
  required final double extent,

  /// Refreshes the content; the control refreshes until the future
  /// completes.
  ///
  /// Null runs nothing: a pull only starts the refresh, which the
  /// [controller] hears and ends.
  final GlassRefreshCallback? onRefresh,

  /// Starts, ends and reads the refresh from code, or null.
  final GlassRefreshController? controller,
  super.key,
}) extends StatefulWidget {
  /// Creates a refresh control that [builder] draws.
  this
    : assert(
        onRefresh != null || controller != null,
        'A refresh control with neither onRefresh nor a controller never '
        'ends a refresh.',
      );

  @override
  State<RawGlassSliverRefreshControl> createState() =>
      _RawGlassSliverRefreshControlState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('extent', extent))
      ..add(
        ObjectFlagProperty<GlassRefreshCallback>.has('onRefresh', onRefresh),
      )
      ..add(
        DiagnosticsProperty<GlassRefreshController>(
          'controller',
          controller,
          defaultValue: null,
        ),
      );
  }
}

class _RawGlassSliverRefreshControlState()
    extends State<RawGlassSliverRefreshControl> {
  late final _motion = RefreshMotion(clock: MotionClockScope.of(context));
  late final _reveal = _motion.select((motion) => motion.opacity);
  late final _spin = _motion.select(GlassRefreshSpin._of);
  ScrollPosition? _position;
  final _finger = _Finger();
  InputCapture? _capture;
  bool _revealed = false;

  // Counts the refreshes, so the end of one that is over leaves a later one
  // alone.
  int _round = 0;

  _RenderRefreshSliver? get _sliver =>
      mounted ? context.findRenderObject() as _RenderRefreshSliver? : null;

  bool get _refreshing => _sliver?.refreshing ?? false;

  @override
  void initState() {
    super.initState();
    widget.controller?._control = this;
  }

  @override
  void didUpdateWidget(RawGlassSliverRefreshControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(widget.controller, oldWidget.controller)) return;
    oldWidget.controller?._detach(this);
    widget.controller?._control = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
    (_capture ??= InputCapture(
      context: context,
      interactions: [_finger],
    )).arm();
  }

  @override
  void activate() {
    super.activate();
    widget.controller?._control = this;
  }

  // An inactive control has no render object for the controller to read.
  @override
  void deactivate() {
    widget.controller?._detach(this);
    super.deactivate();
  }

  @override
  void dispose() {
    _capture?.dispose();
    super.dispose();
  }

  // The sliver sits inside the scrollable, below where its scroll
  // notifications travel, so the finger is heard through a capture.
  bool _dragging() =>
      _finger.down && (_position?.isScrollingNotifier.value ?? false);

  // Called from the sliver's layout: the motion only takes the pull, and
  // the app's refresh runs once the frame is through, outside layout.
  void _pulled(
    double pull, {
    required bool triggered,
    required double full,
  }) {
    _motion.pull(pull, full: full);
    // iOS readies the refresh's generator as a finger's pull reveals it.
    final revealing = pull > 0 && _dragging();
    if (revealing && !_revealed && mounted) {
      MotionHaptic.lightImpact.prepare(context);
    }
    _revealed = pull > 0 && (_revealed || revealing);
    if (!triggered) return;
    _started();
    scheduleMicrotask(_refresh);
  }

  void _started() {
    _round++;
    _motion.trigger(_motion.clock.now);
  }

  void _changed() {
    setState(() {});
    final controller = widget.controller;
    if (identical(controller?._control, this)) controller!._changed();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    MotionHaptic.lightImpact.play(context);
    final round = _round;
    _changed();
    final onRefresh = widget.onRefresh;
    if (onRefresh == null) return;
    try {
      await onRefresh();
    } finally {
      if (mounted && round == _round) await _end();
    }
  }

  void _begin() {
    final sliver = _sliver;
    if (sliver == null || sliver.refreshing) return;
    sliver.begin();
    _started();
    _changed();
  }

  Future<void> _end() async {
    final sliver = _sliver;
    if (sliver == null || !sliver.refreshing) return;
    final round = _round;
    final held = _dragging();
    sliver.end();
    _motion.end(_motion.clock.now, held: held);
    _changed();
    final position = _position;
    final extent = widget.extent;
    if (position != null &&
        !held &&
        position.pixels < extent - 0.5 &&
        position.pixels >= 0) {
      await position.animateTo(
        extent,
        duration: const Duration(milliseconds: 330),
        curve: Curves.easeInOut,
      );
    }
    if (round == _round) _sliver?.release();
  }

  // Called from the sliver's layout with how much of the control shows,
  // while it does not refresh: an ended control hides once no more than
  // RefreshMotion.revealFrom of it shows.
  void _opened(double open) {
    if (!_motion.refreshing || open > RefreshMotion.revealFrom) return;
    _motion.reset();
  }

  @override
  Widget build(BuildContext context) {
    final refreshing = _refreshing;
    return _RefreshSliver(
      inset: MediaQuery.paddingOf(context).top,
      extent: widget.extent,
      dragging: _dragging,
      onPull: _pulled,
      onOpen: _opened,
      child: Semantics(
        label: refreshing ? GlassLocalizations.of(context).loadingLabel : null,
        liveRegion: refreshing,
        // Its layer lets glass over the list hold what it drew while the
        // control spins clear of it.
        child: VisibleTickerMode(
          child: MotionScope(
            motion: _motion,
            child: widget.builder(
              context,
              GlassRefreshDetails(
                reveal: _reveal,
                spin: _spin,
                refreshing: refreshing,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Whether a finger is down, for the control's capture.
final class _Finger() extends Interaction {
  this : super(role: InteractionRole.observer);

  bool down = false;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        down = true;
      case PointerUpInput() || PointerCancelInput():
        down = false;
      default:
    }
    return InteractionUpdate.none;
  }
}

class const _RefreshSliver({
  required final double inset,
  required final double extent,
  required final bool Function() dragging,
  required final void Function(
    double pull, {
    required bool triggered,
    required double full,
  })
  onPull,
  required final ValueChanged<double> onOpen,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderRefreshSliver createRenderObject(BuildContext context) =>
      _RenderRefreshSliver(
        inset: inset,
        extent: extent,
        dragging: dragging,
        onPull: onPull,
        onOpen: onOpen,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderRefreshSliver renderObject,
  ) {
    renderObject
      ..inset = inset
      ..extent = extent
      ..dragging = dragging
      ..onPull = onPull
      ..onOpen = onOpen;
  }
}

/// The control's sliver, the one owner of whether it refreshes and whether
/// it holds its height: the inset over the content, the control's height in
/// it while it holds, and the control painted pinned under the inset, cut
/// where the content starts.
class _RenderRefreshSliver({
  required var double _inset,
  required var double _extent,
  required var bool Function() dragging,
  required var void Function(
    double pull, {
    required bool triggered,
    required double full,
  })
  onPull,
  required var ValueChanged<double> onOpen,
}) extends RenderSliver with RenderObjectWithChildMixin<RenderBox> {
  double get inset => _inset;
  set inset(double value) {
    if (value == _inset) return;
    _inset = value;
    markNeedsLayout();
  }

  double get extent => _extent;
  set extent(double value) {
    if (value == _extent) return;
    _extent = value;
    markNeedsLayout();
  }

  // From a pull that starts a refresh, or a begin, until the end.
  bool _refreshing = false;

  // From the start of a refresh until the content went back over the
  // control after its end.
  bool _holds = false;

  // The control's height the scroll offset was last corrected for, so a
  // change of it leaves the content where it shows.
  double _held = 0;
  double _pull = -1;
  // A pull triggers once the control was at rest since the last refresh,
  // as UIKit arms its control only by a pull that reveals it: content that
  // springs back past the trigger once the refresh ends starts no other.
  bool _armed = true;

  bool get refreshing => _refreshing;

  /// Starts a refresh from code: the control holds its height.
  void begin() {
    _start();
    markNeedsLayout();
  }

  /// Ends the refresh; the control holds its height until [release].
  void end() => _refreshing = false;

  /// Gives the control's height back.
  void release() {
    if (!_holds) return;
    _holds = false;
    markNeedsLayout();
  }

  void _start() {
    _refreshing = true;
    _holds = true;
    _armed = false;
  }

  @override
  void performLayout() {
    final constraints = this.constraints;
    final over = constraints.overlap < 0 ? -constraints.overlap : 0.0;
    final pull = _holds ? 0.0 : over;
    if (!_holds && over <= 0) _armed = true;
    final height = constraints.viewportMainAxisExtent;
    final title = math.max<double>(0, _extent - _untitledAround);
    final triggered =
        _armed &&
        !_holds &&
        over >= RefreshMotion.triggerPullFor(height, title: title) &&
        dragging();
    if (triggered) _start();
    if (pull != _pull || triggered) {
      _pull = pull;
      onPull(
        pull,
        triggered: triggered,
        full: RefreshMotion.fullPullFor(height, title: title),
      );
    }
    final held = _holds ? _extent : 0.0;
    if (held != _held) {
      geometry = SliverGeometry(scrollOffsetCorrection: held - _held);
      _held = held;
      return;
    }
    child!.layout(
      BoxConstraints.tightFor(
        width: constraints.crossAxisExtent,
        height: _extent,
      ),
    );
    final extent = _inset + held;
    final shown = math.max<double>(0, extent - constraints.scrollOffset);
    final painted = shown + over;
    if (!_refreshing) onOpen(math.max(0, painted - _inset));
    geometry = SliverGeometry(
      scrollExtent: extent,
      paintOrigin: -over,
      paintExtent: math.min(painted, constraints.remainingPaintExtent + over),
      maxPaintExtent: painted,
      layoutExtent: math.min(shown, constraints.remainingPaintExtent),
      hasVisualOverflow: true,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final open = geometry!.paintExtent - _inset;
    if (open <= 0) return;
    final top = offset + Offset(0, _inset);
    context.pushClipRect(
      needsCompositing,
      top,
      Offset.zero & Size(constraints.crossAxisExtent, open),
      (context, offset) => context.paintChild(child!, offset),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty('refreshing', value: _refreshing, ifTrue: 'refreshing'),
      )
      ..add(FlagProperty('holds', value: _holds, ifTrue: 'holds its height'));
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(0, _inset, 0, 1);

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) => false;
}
