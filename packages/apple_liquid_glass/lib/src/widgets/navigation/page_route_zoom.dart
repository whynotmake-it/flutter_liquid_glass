part of 'page_route.dart';

class const _Zoom({
  required final GlassZoomHost host,
  required final ZoomPageMotion motion,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_Zoom> createState() => _ZoomState();
}

/// The page's zoom out of its source and back, and its drag to dismiss.
class _ZoomState() extends State<_Zoom> {
  late final _input = _ZoomDrag(this);
  late final _pinch = _ZoomPinch(this);
  final _finger = _ZoomFinger();
  late final List<Interaction> _interactions = [_input, _pinch, _finger];
  late final _handoff = _ZoomHandoff(this);
  late final _scroll = ScrollHandoffController(_handoff);
  bool _phone = true;
  double _portraitWidth = 402;
  late final _pose = motion.select(
    (m) => (
      rect: m.rect,
      radius: m.radius,
      fade: m.fade,
      look: m.lookOpacity,
      content: m.contentPlacement,
      lookAt: m.lookPlacement,
      dimming: m.dimming,
      covers: m.coversBackdrop,
      rests: m.isShown && m.isSettled,
    ),
  );
  late final _lookSize = motion.select((m) => m.source.size);

  bool _begun = false;
  VoidCallback? _cancelStart;

  GlassZoomHost get host => widget.host;
  PresentationRouteMixin<Object?> get route => host.route;
  ZoomPageMotion get motion => widget.motion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resize();
    if (_begun) return;
    _begun = true;
    // A page added without a push, as a navigator's first, stands in place.
    if (route.animation?.status == AnimationStatus.completed) {
      motion.showInPlace(motion.clock.now);
      return;
    }
    _cancelStart = _startOnFirstFrame(motion, host.presented);
  }

  @override
  void dispose() {
    _cancelStart?.call();
    _scroll.dispose();
    super.dispose();
  }

  // Whether a scroll view that [kind] may drag lies under [position], in
  // the region's coordinates, along each axis: there the scroll view takes
  // a swipe along its axis first, and hands a vertical one that begins at
  // its top on to the page ([_handoff]).
  ({bool vertical, bool horizontal}) _scrollsAt(
    Offset position,
    PointerDeviceKind kind,
  ) {
    final box = context.findRenderObject();
    var vertical = false;
    var horizontal = false;
    if (box is! RenderBox || !box.hasSize) {
      return (vertical: vertical, horizontal: horizontal);
    }
    final result = BoxHitTestResult();
    box.hitTest(result, position: position);
    for (final entry in result.path) {
      final target = entry.target;
      if (target is! RenderViewportBase) continue;
      final offset = target.offset;
      if (offset is! ScrollPosition ||
          !offset.hasContentDimensions ||
          !offset.physics.shouldAcceptUserOffset(offset)) {
        continue;
      }
      if (offset.context case final ScrollableState scrollable) {
        final behavior =
            scrollable.widget.scrollBehavior ??
            ScrollConfiguration.of(scrollable.context);
        if (!behavior.dragDevices.contains(kind)) continue;
      }
      switch (axisDirectionToAxis(offset.axisDirection)) {
        case Axis.vertical:
          vertical = true;
        case Axis.horizontal:
          horizontal = true;
      }
    }
    return (vertical: vertical, horizontal: horizontal);
  }

  void _resize() {
    motion.displayRadius = _cardRadius(context).topLeft.x;
    motion.resize(motion.clock.now, MediaQuery.sizeOf(context));
  }

  bool get _canPop =>
      motion.takesDrag &&
      route.isCurrent &&
      route.canDismiss(DismissTrigger.interaction);

  void _dragStarted(double t, Offset from) {
    route.beginInteraction();
    motion.dragStart(t, from);
  }

  void _edgePanStarted(
    double t,
    Offset position, {
    required Offset from,
    required TextDirection textDirection,
  }) {
    route.beginInteraction();
    motion.edgePanStart(t, position, from: from, textDirection: textDirection);
  }

  void _pinchStarted(double t, Offset focal) {
    route.beginInteraction();
    motion.pinchStart(t, focal);
  }

  void _released(double t) {
    final dismisses = motion.dragEnd(t);
    route.endInteraction();
    if (!dismisses) return;
    host.released?.call(t);
    route.dismiss(DismissTrigger.interaction);
    // A PopScope vetoed the pop: the page returns.
    if (motion.isDragging) motion.stay(t);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    _phone = GlassEnvironment.of(context).formFactor == GlassFormFactor.phone;
    _portraitWidth = size.shortestSide;
    final look = zoomSourceOf(host.source)?.child;
    return InputRegion(
      interactions: _interactions,
      child: _ZoomBox(
        pose: _pose,
        lookSize: _lookSize,
        page: size,
        dimColor:
            host.dimmingColor() ??
            const Color.fromRGBO(0, 0, 0, _ZoomLook.dimmingOpacity),
        coverColor: GlassDynamicColor.resolve(
          GlassColors.systemBackground,
          context,
        ),
        children: [
          RepaintBoundary(
            child: PrimaryScrollController(
              controller: _scroll,
              child: widget.child,
            ),
          ),
          if (look != null) IgnorePointer(child: look),
        ],
      ),
    );
  }
}

/// Where the zoom draws its container and what it shows in it, as the
/// motion has it this frame.
typedef _ZoomPose = ({
  Rect rect,
  double radius,
  double fade,
  double look,
  ZoomPlacement content,
  ZoomPlacement lookAt,
  double dimming,
  bool covers,
  bool rests,
});

/// The zoom's container over the page underneath: the page, and the source's
/// look over it, placed, clipped and faded by the [pose], with the dimming
/// or the commit's cover and the container's shadow under them.
class const _ZoomBox({
  required final ValueListenable<_ZoomPose> pose,
  required final ValueListenable<Size> lookSize,
  required final Size page,
  required final Color dimColor,
  required final Color coverColor,
  super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderZoom createRenderObject(BuildContext context) => _RenderZoom(
    pose: pose,
    lookSize: lookSize,
    page: page,
    dimColor: dimColor,
    coverColor: coverColor,
  )..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, _RenderZoom renderObject) {
    renderObject.pose = pose;
    renderObject.lookSize = lookSize;
    renderObject.page = page;
    renderObject.dimColor = dimColor;
    renderObject.coverColor = coverColor;
    renderObject.following = followsMotion(context);
  }
}

class _ZoomParentData() extends ContainerBoxParentData<RenderBox> {}

/// Paints the zoom from its pose without building or laying out: the page
/// is laid out once at the page's size and the look at the source's, and
/// each frame only places, clips and fades them. At rest the page paints
/// as it is, with nothing of the zoom around it.
class _RenderZoom({
  required var ValueListenable<_ZoomPose> _pose,
  required var ValueListenable<Size> _lookSize,
  required var Size _page,
  required var Color _dimColor,
  required var Color _coverColor,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ZoomParentData>,
        RenderMotionFollowMixin {
  this {
    _hear();
  }

  final _clip = LayerHandle<ClipRRectLayer>();
  final _contentFade = LayerHandle<OpacityLayer>();
  final _contentPlace = LayerHandle<TransformLayer>();
  final _lookFade = LayerHandle<OpacityLayer>();
  final _lookPlace = LayerHandle<TransformLayer>();
  bool _rested = false;

  ValueListenable<_ZoomPose> get pose => _pose;
  set pose(ValueListenable<_ZoomPose> value) {
    if (identical(value, _pose)) return;
    _pose = value;
    _hear();
    markNeedsPaint();
  }

  ValueListenable<Size> get lookSize => _lookSize;
  set lookSize(ValueListenable<Size> value) {
    if (identical(value, _lookSize)) return;
    _lookSize = value;
    _hear();
    markNeedsLayout();
  }

  Size get page => _page;
  set page(Size value) {
    if (value == _page) return;
    _page = value;
    markNeedsLayout();
  }

  Color get dimColor => _dimColor;
  set dimColor(Color value) {
    if (value == _dimColor) return;
    _dimColor = value;
    markNeedsPaint();
  }

  Color get coverColor => _coverColor;
  set coverColor(Color value) {
    if (value == _coverColor) return;
    _coverColor = value;
    markNeedsPaint();
  }

  void _hear() => motionFollow.hear([
    (_pose, _posed),
    (_lookSize, _sourceResized),
  ]);

  // The source recedes with the page underneath it, a scale the look takes
  // in paint: only a source of another shape lays the look out again.
  void _sourceResized() {
    final look = _look;
    if (look != null && _fits(look)) return;
    markNeedsLayout();
  }

  // The look as last laid out, and the size it was laid out at.
  RenderBox? _laidLook;
  Size _laidLookSize = Size.zero;

  bool _fits(RenderBox look) {
    if (!identical(look, _laidLook)) return false;
    final laid = _laidLookSize;
    final source = _lookSize.value;
    if (laid.isEmpty || source.isEmpty) return laid == source;
    return (laid.aspectRatio - source.aspectRatio).abs() <=
        1e-3 * source.aspectRatio;
  }

  // The page's semantics move with it once it rests or leaves its rest, as
  // a screen reader reads a page that stands still.
  void _posed() {
    markNeedsPaint();
    final rests = _pose.value.rests;
    if (rests == _rested) return;
    _rested = rests;
    markNeedsSemanticsUpdate();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ZoomParentData) {
      child.parentData = _ZoomParentData();
    }
  }

  RenderBox? get _look => firstChild == null ? null : childAfter(firstChild!);

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    firstChild?.layout(BoxConstraints.tight(_page));
    final look = _look;
    if (look != null && !_fits(look)) {
      final source = _lookSize.value;
      look.layout(BoxConstraints.tight(source));
      _laidLook = look;
      _laidLookSize = source;
    }
  }

  static Matrix4 _placed(Rect rect, ZoomPlacement placement) {
    final ZoomPlacement(:scale, :shift) = placement;
    final at = rect.topLeft + shift;
    final transform = Matrix4.translationValues(at.dx, at.dy, 0);
    transform.scaleByDouble(scale, scale, 1, 1);
    return transform;
  }

  // The look as the pose places it, scaled from the size it was laid out
  // at to the source's size now.
  Matrix4 _lookPlaced(_ZoomPose pose) {
    final ZoomPlacement(:scale, :shift) = pose.lookAt;
    final laid = _laidLookSize.width;
    final source = _lookSize.value.width;
    return _placed(
      pose.rect,
      ZoomPlacement(scale: laid > 0 ? scale * source / laid : 0, shift: shift),
    );
  }

  RRect _container(_ZoomPose pose) =>
      RRect.fromRectAndRadius(pose.rect, Radius.circular(pose.radius));

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final pose = _pose.value;
    if (pose.rests) return;
    transform.multiply(
      identical(child, firstChild)
          ? _placed(pose.rect, pose.content)
          : _lookPlaced(pose),
    );
  }

  // The look is a copy of the source, which screen readers find where it
  // is.
  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (firstChild case final page?) visitor(page);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final page = firstChild;
    if (page == null) return false;
    final pose = _pose.value;
    if (pose.rests) return page.hitTest(result, position: position);
    if (!_container(pose).contains(position)) return false;
    return result.addWithPaintTransform(
      transform: _placed(pose.rect, pose.content),
      position: position,
      hitTest: (result, local) => page.hitTest(result, position: local),
    );
  }

  void _drop() {
    _clip.layer = null;
    _contentFade.layer = null;
    _contentPlace.layer = null;
    _lookFade.layer = null;
    _lookPlace.layer = null;
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final page = firstChild;
    if (page == null) return;
    final pose = _pose.value;
    if (pose.rests) {
      _drop();
      context.paintChild(page, offset);
      return;
    }
    final dimming = pose.dimming;
    if (dimming > 0) {
      final canvas = context.canvas;
      final under = pose.covers ? _coverColor : _dimColor;
      final paint = Paint();
      paint.color = under.withValues(alpha: under.a * dimming);
      canvas.drawRect(offset & size, paint);
      if (!pose.covers) {
        final shadow = Paint();
        shadow.color = const Color(
          0xFF000000,
        ).withValues(alpha: _ZoomLook.shadowOpacity * dimming);
        shadow.maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          _ZoomLook.shadowSigma,
        );
        canvas.drawRRect(
          _container(
            pose,
          ).shift(offset + const Offset(0, _ZoomLook.shadowOffset)),
          shadow,
        );
      }
    }
    _clip.layer = context.pushClipRRect(
      needsCompositing,
      offset,
      pose.rect,
      _container(pose),
      (context, offset) {
        _paintFaded(
          context,
          offset,
          page,
          pose.fade,
          _placed(pose.rect, pose.content),
          _contentFade,
          _contentPlace,
        );
        if (_look case final look?) {
          _paintFaded(
            context,
            offset,
            look,
            pose.look,
            _lookPlaced(pose),
            _lookFade,
            _lookPlace,
          );
        } else {
          _lookFade.layer = null;
          _lookPlace.layer = null;
        }
      },
      oldLayer: _clip.layer,
    );
  }

  void _paintFaded(
    PaintingContext context,
    Offset offset,
    RenderBox child,
    double opacity,
    Matrix4 placement,
    LayerHandle<OpacityLayer> fade,
    LayerHandle<TransformLayer> place,
  ) {
    final alpha = Color.getAlphaFromOpacity(opacity.clamp(0.0, 1.0));
    if (alpha == 0) {
      fade.layer = null;
      place.layer = null;
      return;
    }
    void placed(PaintingContext context, Offset offset) {
      place.layer = context.pushTransform(
        needsCompositing,
        offset,
        placement,
        (context, offset) => context.paintChild(child, offset),
        oldLayer: place.layer,
      );
    }

    if (alpha == 255) {
      fade.layer = null;
      placed(context, offset);
      return;
    }
    fade.layer = context.pushOpacity(
      offset,
      alpha,
      placed,
      oldLayer: fade.layer,
    );
  }
}

/// The drag that dismisses a zoomed page: a touch that moves down or
/// toward the trailing side past UIKit's slop takes the page, and so does
/// one on the leading edge that moves inward as the navigation's edge pan
/// does ([NavigationPopMotion.edgeHysteresis], no cones); the page follows
/// the finger and, on release, pops into its source or returns.
final class _ZoomDrag(final _ZoomState _zoom) extends Interaction {
  this : super(role: InteractionRole.gesture);

  bool _touching = false;
  TextDirection _textDirection = TextDirection.ltr;
  Offset _start = Offset.zero;
  Offset _last = Offset.zero;
  double _downTime = 0;
  bool _fromEdge = false;
  bool _dragging = false;
  ({bool vertical, bool horizontal}) _scrolls = (
    vertical: false,
    horizontal: false,
  );

  @override
  bool get dragged => _dragging;

  @override
  bool accepts(PointerDownInput down) => super.accepts(down) && _zoom._canPop;

  InteractionUpdate _fail() {
    _touching = false;
    return const InteractionUpdate(fails: true);
  }

  /// A pinch took the page: the finger no longer drags it, even once the
  /// pinch ends.
  void yieldToPinch() => _touching = false;

  bool get _mayBegin => _zoom.host.dismissShouldBegin();

  @override
  InteractionUpdate handle(InteractionInput input) {
    final motion = _zoom.motion;
    switch (input) {
      case PointerDownInput() when accepts(input):
        _touching = true;
        _textDirection = input.textDirection;
        _start = input.position;
        _last = input.position;
        _downTime = input.time;
        _scrolls = _zoom._scrollsAt(input.position, input.kind);
        final x = input.readingMirror.map(input).position.dx;
        _fromEdge =
            x <=
            NavigationPopMotion.edgeWidth(
              _zoom._portraitWidth,
              phone: _zoom._phone,
            );
        _dragging = false;
      case PointerMoveInput() when _touching:
        final last = _last;
        _last = input.position;
        final delta = input.position - _start;
        if (!_dragging) {
          if (_fromEdge) {
            final travel = _textDirection == TextDirection.rtl
                ? -delta.dx
                : delta.dx;
            if (travel > NavigationPopMotion.edgeHysteresis) {
              if (!_mayBegin) return _fail();
              _dragging = true;
              _zoom._edgePanStarted(
                input.time,
                _start,
                from: last,
                textDirection: _textDirection,
              );
              motion.dragUpdate(input.time, input.position);
              return const InteractionUpdate(verdict: .recognized);
            }
            final drift = NavigationPopMotion.edgeDrift(input.time - _downTime);
            if (delta.dy.abs() > drift) {
              _fromEdge = false;
            } else if (delta.dy.abs() < delta.dx.abs() ||
                motion.allowsDrag(delta, textDirection: _textDirection) !=
                    true) {
              // The edge pan still waits; a swipe down may take the touch.
              break;
            }
          }
          final allowed = motion.allowsDrag(
            delta,
            textDirection: _textDirection,
          );
          if (allowed == null) break;
          final scrolls = delta.dy.abs() >= delta.dx.abs()
              ? _scrolls.vertical
              : _scrolls.horizontal;
          if (!allowed || scrolls || !_mayBegin) return _fail();
          _dragging = true;
          _zoom._dragStarted(input.time, _start);
          motion.dragUpdate(input.time, input.position);
          return const InteractionUpdate(verdict: .recognized);
        }
        motion.dragUpdate(input.time, input.position);
      case PointerUpInput() when _touching:
        _touching = false;
        if (!_dragging) return const InteractionUpdate(fails: true);
        _dragging = false;
        motion.dragUpdate(input.time, input.position);
        _zoom._released(input.time);
      case PointerCancelInput() when _touching:
        _touching = false;
        if (_dragging) {
          _dragging = false;
          _zoom._released(input.time);
        }
        return const InteractionUpdate(fails: true);
      default:
    }
    return InteractionUpdate.none;
  }
}

/// The pinch that dismisses a zoomed page: two fingers on the page that
/// draw together take it once they stand closer than they began, and the
/// page shrinks with them about the point between them, as UIKit's pinch
/// does; on release it pops into its source or returns. It hears every
/// finger beside the page's other input, which hears only the first.
final class _ZoomPinch(final _ZoomState _zoom) extends Interaction {
  this : super(role: InteractionRole.observer);

  final Map<int, Offset> _fingers = {};
  double _span = 0;
  Offset _focal = Offset.zero;
  bool _refused = false;
  bool pinching = false;

  @override
  bool accepts(PointerDownInput down) =>
      super.accepts(down) && (_fingers.isNotEmpty || _zoom._canPop);

  (double, Offset)? get _pair {
    if (_fingers.length < 2) return null;
    final [a, b, ...] = _fingers.values.toList();
    return ((a - b).distance, (a + b) / 2);
  }

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput(:final pointer, :final position):
        if (_fingers.length >= 2) break;
        if (_fingers.isEmpty) _refused = false;
        _fingers[pointer] = position;
        if (_pair case (final span, final focal)) {
          _span = span;
          _focal = focal;
        }
      case PointerMoveInput(:final pointer, :final position)
          when _fingers.containsKey(pointer):
        _fingers[pointer] = position;
        final (span, focal) = _pair ?? (0.0, Offset.zero);
        if (_span <= 0 || span <= 0) break;
        final scale = span / _span;
        if (!pinching) {
          if (scale >= 1 ||
              _refused ||
              _zoom._input.dragged ||
              _zoom._handoff.holds) {
            break;
          }
          if (!_zoom._canPop || !_zoom.host.dismissShouldBegin()) {
            _refused = true;
            break;
          }
          pinching = true;
          _zoom._input.yieldToPinch();
          _zoom._pinchStarted(input.time, _focal);
        }
        _zoom.motion.pinchUpdate(input.time, scale, focal);
      case PointerUpInput(:final pointer) || PointerCancelInput(:final pointer)
          when _fingers.containsKey(pointer):
        _fingers.remove(pointer);
        _span = 0;
        if (pinching) {
          pinching = false;
          _zoom._released(input.time);
        }
      default:
    }
    return InteractionUpdate.none;
  }
}

/// Where the finger that touched the page first stands, and stood one
/// input before, for a drag its scroll view hands on to the page.
final class _ZoomFinger() extends Interaction {
  this : super(role: InteractionRole.observer);

  int? _pointer;

  /// Whether a finger is down: a drag of a scroll view without one, as a
  /// trackpad's pan, is no touch the page could follow.
  bool get tracks => _pointer != null;

  Offset at = Offset.zero;
  double time = 0;
  Offset before = Offset.zero;
  double timeBefore = 0;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput(:final pointer, :final position)
          when _pointer == null:
        _pointer = pointer;
        before = at = position;
        timeBefore = time = input.time;
      case PointerMoveInput(:final pointer, :final position)
          when pointer == _pointer:
        before = at;
        timeBefore = time;
        at = position;
        time = input.time;
      case PointerUpInput(:final pointer) || PointerCancelInput(:final pointer)
          when pointer == _pointer:
        _pointer = null;
        time = input.time;
      default:
    }
    return InteractionUpdate.none;
  }
}

/// The page's part in a drag of the scroll view inside it: a swipe down
/// that begins with the scroll view at its top shrinks the page, as UIKit
/// gives the zoom's swipe a tracked scroll view's drag when it cannot
/// scroll toward its top; a drag that began anywhere else stays the scroll
/// view's to its end.
final class _ZoomHandoff(final _ZoomState _zoom) implements ScrollHandoff {
  bool holds = false;

  @override
  bool get takesShortContent => false;

  @override
  bool takes(ScrollPosition position, double delta, {required bool begins}) {
    if (!begins ||
        !_zoom._finger.tracks ||
        !_zoom._canPop ||
        _zoom._pinch.pinching ||
        !_zoom.host.dismissShouldBegin()) {
      return false;
    }
    return switch (position.axisDirection) {
      AxisDirection.down =>
        delta > 0 && position.pixels <= position.minScrollExtent,
      AxisDirection.up =>
        delta < 0 && position.pixels >= position.maxScrollExtent,
      _ => false,
    };
  }

  @override
  bool keeps(double delta) => true;

  @override
  bool dragBy(double delta) {
    final finger = _zoom._finger;
    final motion = _zoom.motion;
    if (!holds) {
      holds = true;
      _zoom._dragStarted(finger.timeBefore, finger.before);
      motion.dragUpdate(finger.timeBefore, finger.before, begin: true);
    }
    motion.dragUpdate(finger.time, finger.at);
    return true;
  }

  @override
  void release(double velocity) {
    if (!holds) return;
    holds = false;
    _zoom._released(_zoom._finger.time);
  }
}

// The zoom's dimming and the container's shadow (navigation passport).
abstract final class _ZoomLook() {
  /// The opacity of the black dimming over the page underneath (a 50
  /// percent grey reads 128 -> 109 on the device, whatever the drag).
  static const double dimmingOpacity = 0.15;

  /// The opacity of the container's black shadow (the grey page darkens
  /// from 109 to 89 at the container's edge).
  static const double shadowOpacity = 0.36;

  /// The Gaussian sigma of the container's shadow in points (the
  /// darkening falls to a third 20 points out and to nothing by 60).
  static const double shadowSigma = 30;

  /// How far below the container its shadow sits, in points.
  static const double shadowOffset = 4;
}
