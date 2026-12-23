import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassScrollIndicatorShade;
export 'package:apple_liquid_glass/motion/widgets.dart'
    show RenderMotionFollowMixin;
export 'package:apple_liquid_glass/motion_laws.dart' show ScrollIndicatorMotion;

/// iOS 27's scroll indicator over the scroll view [child]: hidden at rest, it
/// fades in as the content scrolls and out a second after it stops, and a
/// finger held on it while it shows grabs it and scrubs the content.
///
/// UIKit: a `UIScrollView`'s indicator (`showsVerticalScrollIndicator`,
/// `flashScrollIndicators()`). SwiftUI: `scrollIndicators(_:)` and
/// `scrollIndicatorsFlash(trigger:)`. Flutter: `RawScrollbar`.
///
/// `GlassContentScroll` puts one over each vertical scroll view it hosts, so
/// an app builds one itself only over a scroll view of its own. [controller]
/// is the scroll view's, attached to that one scroll view; the indicator
/// follows its position below build, so a frame of scroll repaints the
/// indicator and builds nothing, and a hidden indicator paints nothing.
///
/// The track keeps clear of the scroll view's adjusted [insets] and of the
/// display's [displayCorners] ([ScrollIndicatorMotion.thumbRect]). A press
/// on the indicator takes no touch unless the indicator shows whole and no
/// fade runs; then a press held [ScrollIndicatorMotion.grabDelay] widens it,
/// and once the finger moves it narrows again and the content follows, so
/// the indicator moves with the finger point for point. Anywhere else a touch
/// reaches the scroll view as if no indicator were there.
///
/// Measured on the iOS 27.2 simulator (scroll API passport, "Scroll
/// indicators"); measured (scroll indicator passport).
///
/// See also:
///
///  * [ScrollIndicatorMotion], its geometry, fades and springs.
///  * `GlassContentScroll.showsIndicators`, which turns it off over a page's
///    scroll views.
class const GlassScrollIndicator({
  /// The controller of the scroll view the indicator shows over.
  required final ScrollController controller,

  /// The scroll view.
  required final Widget child,

  /// Scroll axis (`Axis.vertical` draws on the trailing edge;
  /// `Axis.horizontal` draws on the bottom edge).
  final Axis axis = Axis.vertical,

  /// The scroll view's adjusted insets, which the track keeps clear of: the
  /// bars over it and the home indicator.
  final EdgeInsets insets = EdgeInsets.zero,

  /// The corner radii of the display, which the track keeps clear of at the
  /// edge the indicator runs along; zero for a scroll view away from the
  /// display's corners.
  final BorderRadius displayCorners = BorderRadius.zero,

  /// Standard indicator shade when [luma] is null.
  final GlassScrollIndicatorShade shade = GlassScrollIndicatorShade.automatic,

  /// Optional backdrop luma (`0...1`); when non-null, drives UIKit's
  /// continuous luma-reactive color law instead of [shade].
  final ValueListenable<double>? luma,

  /// A value that flashes the indicator each time it changes, as SwiftUI's
  /// `scrollIndicatorsFlash(trigger:)` does: it fades in, shows for a moment
  /// and fades out, as UIKit's `flashScrollIndicators()` does, when the
  /// content does not fit.
  final ValueListenable<Object?>? flashTrigger,
  super.key,
}) extends StatefulWidget {
  /// Creates a scroll indicator over the scroll view [child] that
  /// [controller] scrolls.
  this;

  @override
  State<GlassScrollIndicator> createState() => _GlassScrollIndicatorState();
}

class _GlassScrollIndicatorState() extends State<GlassScrollIndicator> {
  late final ScrollIndicatorMotion _motion;
  late List<Interaction> _interactions = _grabAlong(widget.axis);
  Drag? _drag;
  ScrollPosition? _scrubs;
  double _ratio = 0;
  double _travel = 0;

  @override
  void initState() {
    super.initState();
    _motion = ScrollIndicatorMotion(clock: MotionClockScope.of(context));
  }

  @override
  void didUpdateWidget(GlassScrollIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.axis != widget.axis) _interactions = _grabAlong(widget.axis);
  }

  @override
  void dispose() {
    _dropDrag();
    super.dispose();
  }

  List<Interaction> _grabAlong(Axis axis) => [
    _Grab(
      _grabbableAt,
      LongPressInteraction(
        duration: ScrollIndicatorMotion.grabDelay,
        onStart: _held,
        onCommit: _let,
        onCancel: _let,
      ).sequenced(
        DragInteraction(
          axis: axis,
          slop: 0,
          onStart: _scrubStarted,
          onUpdate: _scrubbed,
          onEnd: _scrubEnded,
          onCancel: _scrubCancelled,
        ),
      ),
    ),
  ];

  RenderGlassScrollIndicator? get _box =>
      context.findRenderObject() as RenderGlassScrollIndicator?;

  bool _grabbableAt(Offset position) => _box?.grabbableAt(position) ?? false;

  void _held(double t) => _motion
    ..show(t)
    ..setExpanded(t, expanded: true);

  void _let(double t) => _motion
    ..setExpanded(t, expanded: false)
    ..flash(t);

  void _scrubStarted(DragInteractionDetails details) {
    final box = _box;
    final position = box?.position;
    if (box == null || position == null) return;
    _motion
      ..show(details.time, animated: false)
      ..setExpanded(details.time, expanded: false);
    _ratio = box.scrubRatio;
    _travel = 0;
    _scrubs = position;
    _drag = position.drag(DragStartDetails(), _dragGone);
    _scrubbed(details);
  }

  void _scrubbed(DragInteractionDetails details) {
    final drag = _drag;
    if (drag == null) return;
    final along = switch (widget.axis) {
      Axis.vertical => details.translation.dy,
      Axis.horizontal => details.translation.dx,
    };
    final moved = (along - _travel) * _ratio;
    _travel = along;
    if (moved == 0) return;
    drag.update(
      DragUpdateDetails(
        globalPosition: Offset.zero,
        delta: switch (widget.axis) {
          Axis.vertical => Offset(0, -moved),
          Axis.horizontal => Offset(-moved, 0),
        },
        primaryDelta: -moved,
      ),
    );
  }

  void _scrubEnded(DragInteractionDetails details) =>
      _drag?.end(DragEndDetails(primaryVelocity: 0));

  void _scrubCancelled(double t) => _dropDrag();

  // A page that goes while a finger scrubs takes its scroll view along, which
  // can no longer tell of the drag's end.
  void _dropDrag() {
    if (_scrubs?.context.notificationContext != null) _drag?.cancel();
  }

  void _dragGone() => _drag = null;

  @override
  Widget build(BuildContext context) => _IndicatorBox(
    controller: widget.controller,
    motion: _motion,
    axis: widget.axis,
    insets: widget.insets,
    displayCorners: widget.displayCorners,
    shade: widget.shade,
    luma: widget.luma,
    flashTrigger: widget.flashTrigger,
    scrollable: context.findAncestorStateOfType<ScrollableState>(),
    child: InputRegion(interactions: _interactions, child: widget.child),
  );
}

final class _Grab(
  final bool Function(Offset position) _grabbable,
  final Interaction _hold,
) extends Interaction {
  this;

  @override
  Set<InputKind> get takes => const {InputKind.pointer};

  @override
  bool get dragged => _hold.dragged;

  @override
  bool accepts(PointerDownInput down) =>
      super.accepts(down) && _grabbable(down.position);

  @override
  InteractionUpdate handle(InteractionInput input) {
    if (input is PointerDownInput && !accepts(input)) {
      return InteractionUpdate.none;
    }
    return _hold.handle(input);
  }

  @override
  double? get nextDue => _hold.nextDue;

  @override
  InteractionUpdate advance(double time) => _hold.advance(time);
}

class const _IndicatorBox({
  required final ScrollController controller,
  required final ScrollIndicatorMotion motion,
  required final Axis axis,
  required final EdgeInsets insets,
  required final BorderRadius displayCorners,
  required final GlassScrollIndicatorShade shade,
  required final ValueListenable<double>? luma,
  required final ValueListenable<Object?>? flashTrigger,
  required final ScrollContext? scrollable,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderGlassScrollIndicator createRenderObject(BuildContext context) =>
      RenderGlassScrollIndicator(
          controller: controller,
          motion: motion,
          axis: axis,
          insets: insets,
          displayCorners: displayCorners,
          shade: shade,
          brightness: GlassTraits.of(context).brightness,
          textDirection: Directionality.of(context),
          luma: luma,
          flashTrigger: flashTrigger,
        )
        ..following = followsMotion(context)
        .._follow(scrollable);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderGlassScrollIndicator renderObject,
  ) {
    renderObject
      ..controller = controller
      ..motion = motion
      ..axis = axis
      ..insets = insets
      ..displayCorners = displayCorners
      ..shade = shade
      ..brightness = GlassTraits.of(context).brightness
      ..textDirection = Directionality.of(context)
      ..luma = luma
      ..flashTrigger = flashTrigger
      .._follow(scrollable)
      ..following = followsMotion(context);
  }
}

/// Render object for [GlassScrollIndicator]: the scroll view as its child,
/// the indicator painted over it.
///
/// It is never hit itself: a touch reaches the scroll view under it, and the
/// widget's input region takes the touches that grab the indicator.
class RenderGlassScrollIndicator({
  required var ScrollController _controller,
  required var ScrollIndicatorMotion _motion,
  required var Axis _axis,
  required var EdgeInsets _insets,
  required var BorderRadius _displayCorners,
  required var GlassScrollIndicatorShade _shade,
  required var Brightness _brightness,
  required var TextDirection _textDirection,
  required var ValueListenable<double>? _luma,
  required var ValueListenable<Object?>? _flashTrigger,
}) extends RenderProxyBox with RenderMotionFollowMixin {
  /// Creates the scroll indicator render object.
  this {
    _flashed = _flashTrigger?.value;
    _hear();
  }

  late MotionSelection<(double, double)> _selection = _select(_motion);
  ScrollContext? _owner;
  ScrollPosition? _position;
  bool _scrolling = false;
  Object? _flashed;

  static MotionSelection<(double, double)> _select(ScrollIndicatorMotion m) =>
      m.select((s) => (s.opacity, s.expansion));

  // A controller several scroll views share, as a route's primary one is,
  // holds a position for each: the indicator follows the scroll view that
  // built it, or the controller's one position.
  ScrollPosition? _positionOf(ScrollController controller) {
    final positions = controller.positions;
    for (final position in positions) {
      if (identical(position.context, _owner)) return position;
    }
    return positions.length == 1 ? positions.first : null;
  }

  void _follow(ScrollContext? value) {
    if (identical(_owner, value)) return;
    _owner = value;
    _hear();
    markNeedsPaint();
  }

  /// The controller of the scroll view ([GlassScrollIndicator.controller]).
  ///
  /// Setting it again reads the controller's position again, which the
  /// scroll view replaces when its physics change.
  ScrollController get controller => _controller;
  set controller(ScrollController value) {
    if (identical(_controller, value) &&
        identical(_positionOf(value), _position)) {
      return;
    }
    _controller = value;
    _hear();
    markNeedsPaint();
  }

  /// The opacity and expansion motion.
  ScrollIndicatorMotion get motion => _motion;
  set motion(ScrollIndicatorMotion value) {
    if (identical(_motion, value)) return;
    _motion = value;
    _selection = _select(value);
    _hear();
    markNeedsPaint();
  }

  /// The scroll axis ([GlassScrollIndicator.axis]).
  Axis get axis => _axis;
  set axis(Axis value) {
    if (_axis == value) return;
    _axis = value;
    markNeedsPaint();
  }

  /// The adjusted insets ([GlassScrollIndicator.insets]).
  EdgeInsets get insets => _insets;
  set insets(EdgeInsets value) {
    if (_insets == value) return;
    _insets = value;
    markNeedsPaint();
  }

  /// The display's corner radii ([GlassScrollIndicator.displayCorners]).
  BorderRadius get displayCorners => _displayCorners;
  set displayCorners(BorderRadius value) {
    if (_displayCorners == value) return;
    _displayCorners = value;
    markNeedsPaint();
  }

  /// The standard shade when [luma] is null ([GlassScrollIndicator.shade]).
  GlassScrollIndicatorShade get shade => _shade;
  set shade(GlassScrollIndicatorShade value) {
    if (_shade == value) return;
    _shade = value;
    markNeedsPaint();
  }

  /// The brightness of the surrounding `GlassTraits`.
  Brightness get brightness => _brightness;
  set brightness(Brightness value) {
    if (_brightness == value) return;
    _brightness = value;
    markNeedsPaint();
  }

  /// The ambient text direction.
  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsPaint();
  }

  /// The backdrop luma, or null ([GlassScrollIndicator.luma]).
  ValueListenable<double>? get luma => _luma;
  set luma(ValueListenable<double>? value) {
    if (identical(_luma, value)) return;
    _luma = value;
    _hear();
    markNeedsPaint();
  }

  /// The value that flashes the indicator as it changes
  /// ([GlassScrollIndicator.flashTrigger]).
  ValueListenable<Object?>? get flashTrigger => _flashTrigger;
  set flashTrigger(ValueListenable<Object?>? value) {
    if (identical(_flashTrigger, value)) return;
    _flashTrigger = value;
    _flashed = value?.value;
    _hear();
  }

  /// The scroll position the indicator follows, or null while the
  /// controller holds none or several.
  ScrollPosition? get position => _position;

  void _hear() {
    final position = _positionOf(_controller);
    if (!identical(position, _position)) {
      _position = position;
      _scrolling = position?.isScrollingNotifier.value ?? false;
    }
    motionFollow.hear([
      (_selection, markNeedsPaint),
      (_controller, _scrolled),
      if (position != null) (position.isScrollingNotifier, _scrollingChanged),
      if (_luma case final luma?) (luma, markNeedsPaint),
      if (_flashTrigger case final trigger?) (trigger, _triggered),
    ]);
  }

  void _scrolled() {
    if (!identical(_positionOf(_controller), _position)) _hear();
    markNeedsPaint();
  }

  bool get _overflows {
    final position = _position;
    return position != null &&
        position.hasContentDimensions &&
        position.maxScrollExtent > position.minScrollExtent;
  }

  void _scrollingChanged() {
    final scrolling = _position?.isScrollingNotifier.value ?? false;
    if (scrolling == _scrolling) return;
    _scrolling = scrolling;
    if (!_overflows) return;
    final t = _motion.clock.now;
    if (scrolling) {
      _motion.show(t);
    } else {
      _motion.flash(t);
    }
  }

  void _triggered() {
    final value = _flashTrigger?.value;
    if (value == _flashed) return;
    _flashed = value;
    if (_overflows) _motion.flash(_motion.clock.now);
  }

  /// The indicator's rectangle now, or null while it has none: no position,
  /// content that fits, no room for a track.
  Rect? get thumb {
    final position = _position;
    if (position == null ||
        !position.hasContentDimensions ||
        !position.hasPixels) {
      return null;
    }
    return ScrollIndicatorMotion.thumbRect(
      box: size,
      axis: _axis,
      offset: position.pixels - position.minScrollExtent,
      range: position.maxScrollExtent - position.minScrollExtent,
      thickness: _motion.thickness,
      insets: _insets,
      corners: _displayCorners,
      reversed: axisDirectionIsReversed(position.axisDirection),
      textDirection: _textDirection,
    );
  }

  /// How far the content moves for each point the grabbed indicator moves
  /// ([ScrollIndicatorMotion.scrubRatio]).
  double get scrubRatio {
    final position = _position;
    if (position == null || !position.hasContentDimensions) return 0;
    return ScrollIndicatorMotion.scrubRatio(
      box: size,
      axis: _axis,
      range: position.maxScrollExtent - position.minScrollExtent,
      insets: _insets,
      corners: _displayCorners,
      textDirection: _textDirection,
    );
  }

  /// Whether a press at [point] grabs the indicator: it shows whole, no fade
  /// runs, and [point] lies within its hit outsets
  /// ([ScrollIndicatorMotion.hitHorizontalOutset]).
  bool grabbableAt(Offset point) {
    if (!_motion.grabbableAt(_motion.clock.now)) return false;
    final rect = thumb;
    return rect != null &&
        Rect.fromLTRB(
          rect.left - ScrollIndicatorMotion.hitHorizontalOutset,
          rect.top - ScrollIndicatorMotion.hitVerticalOutset,
          rect.right + ScrollIndicatorMotion.hitHorizontalOutset,
          rect.bottom + ScrollIndicatorMotion.hitVerticalOutset,
        ).contains(point);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final opacity = _motion.opacity;
    if (opacity <= 0) return;
    final rect = thumb;
    if (rect == null) return;
    final base = switch (_luma) {
      final luma? => ScrollIndicatorMotion.lumaColor(luma.value),
      null => ScrollIndicatorMotion.colorForShade(_shade, _brightness),
    };
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.shift(offset),
        Radius.circular(_motion.cornerRadius),
      ),
      Paint()..color = base.withValues(alpha: base.a * opacity),
    );
  }
}
