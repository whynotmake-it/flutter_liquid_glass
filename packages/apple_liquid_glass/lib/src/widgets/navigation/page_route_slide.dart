part of 'page_route.dart';

class const _Slide({
  required final GlassPageRoute<Object?> route,
  required final PageSlideMotion motion,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_Slide> createState() => _SlideState();
}

/// The page's slide, its cross-fade for Prefer Cross-Fade Transitions and its
/// interactive pop.
class _SlideState() extends State<_Slide> {
  late final _input = _SwipePop(this);
  late final List<Interaction> _interactions = [_input];
  bool _phone = true;
  double _portraitWidth = 402;

  GlassPageRoute<Object?> get route => widget.route;
  PageSlideMotion get motion => widget.motion;

  VoidCallback? _cancelStart;

  @override
  void initState() {
    super.initState();
    motion.onReturned = route.endInteraction;
    // A page added without a push, as a navigator's first, stands in place.
    if (route.animation?.status == AnimationStatus.completed) {
      motion.showInPlace(motion.clock.now);
      return;
    }
    _cancelStart = route._startAfterFirstFrame();
  }

  @override
  void dispose() {
    _cancelStart?.call();
    motion.onReturned = null;
    super.dispose();
  }

  bool get _canPop =>
      motion.takesSwipe &&
      route.isCurrent &&
      route.canDismiss(DismissTrigger.interaction);

  // Returns the share of its width the page is already out.
  double _dragStarted(double t) {
    final from = motion.hold(t);
    route.beginInteraction();
    return from;
  }

  void _released(double t, {required bool pops, required double velocity}) {
    motion.release(t, pops: pops, velocity: velocity);
    if (!pops && motion.isShown) return;
    if (motion.isShown) {
      route._lifted = t;
      route.dismiss(DismissTrigger.interaction);
    }
    route.endInteraction();
    if (motion.isShown) {
      // A PopScope vetoed the pop: the page returns.
      motion.stay(t);
      route.beginInteraction();
    }
  }

  // The page builds in the build phase, never under a LayoutBuilder: what
  // it declares to the shared bar is in place before any layout.
  @override
  Widget build(BuildContext context) {
    motion.width = MediaQuery.sizeOf(context).width;
    _phone = GlassEnvironment.of(context).formFactor == GlassFormFactor.phone;
    _portraitWidth = MediaQuery.sizeOf(context).shortestSide;
    return InputRegion(
      interactions: _interactions,
      child: _Card(
        presence: route._progress,
        fade: route._fade,
        top: true,
        child: _Covered(
          cover: route._cover,
          child: RepaintBoundary(child: widget.child),
        ),
      ),
    );
  }
}

/// The share of the page the page underneath keeps on screen: it moves by the
/// width less 0.7 of it, rounded.
const double _underneathKeeps = 0.7;

/// The opacity of the black over the page underneath when the page on top
/// covers it fully; it follows the top page's progress linearly (iPhone 16 Pro
/// held edge samples).
const double _underDimOpacity = 0.1;

/// The shadow of a sliding card: black at 4 percent, radius 12, offset
/// (0, -3).
///
/// Not measured: the navigation pages passport films the card's corners and
/// the dim, not its shadow.
const double _cardShadowOpacity = 0.04;
const double _cardShadowRadius = 12;
const double _cardShadowOffset = -3;

BorderRadius _cardRadius(BuildContext context) =>
    MediaQuery.maybeDisplayCornerRadiiOf(context) ??
    const BorderRadius.all(Radius.circular(SheetMotion.fallbackDisplayRadius));

/// The interactive pop: a touch on the page that moves along it toward
/// the trailing side drags the page, and its release pops or returns the
/// page as UIKit predicts. A touch on the leading edge begins after
/// [NavigationPopMotion.edgeHysteresis] inward unless it first drifts
/// along the edge past [NavigationPopMotion.edgeDrift]; one elsewhere,
/// UIKit's content swipe, after [NavigationPopMotion.contentHysteresis]
/// inside its funnel, so the page's own drags and scrolls take the touches
/// they claim first.
final class _SwipePop(final _SlideState _slide) extends Interaction {
  this : super(role: InteractionRole.gesture);

  double _width = 400;
  bool _touching = false;
  ReadingMirror _mirror = ReadingMirror.none;
  Offset _start = Offset.zero;
  Offset _last = Offset.zero;
  double _downTime = 0;
  bool _fromEdge = false;
  bool _dragging = false;
  double _out = 0;
  late NavigationPopMotion _predictor;

  @override
  bool get dragged => _dragging;

  @override
  bool accepts(PointerDownInput down) => super.accepts(down) && _slide._canPop;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _width = input.regionSize.width;
        _touching = true;
        _mirror = input.readingMirror;
        final position = _mirror.map(input).position;
        _start = position;
        _last = position;
        _downTime = input.time;
        _fromEdge =
            position.dx <=
            NavigationPopMotion.edgeWidth(
              _slide._portraitWidth,
              phone: _slide._phone,
            );
        _dragging = false;
        _predictor = NavigationPopMotion(_width);
        _predictor.addPosition(input.time, position.dx);
      case PointerMoveInput() when _touching:
        final position = _mirror.map(input).position;
        final last = _last;
        _last = position;
        final predictor = _predictor;
        predictor.addPosition(input.time, position.dx);
        final travel = position.dx - _start.dx;
        if (!_dragging) {
          if (_fromEdge) {
            if (travel <= NavigationPopMotion.edgeHysteresis) {
              final drift = (position.dy - _start.dy).abs();
              if (drift >
                  NavigationPopMotion.edgeDrift(input.time - _downTime)) {
                _touching = false;
                return const InteractionUpdate(fails: true);
              }
              break;
            }
          } else {
            final across = (position.dy - _start.dy).abs();
            if (across >= NavigationPopMotion.contentFunnel(travel) ||
                travel <= -NavigationPopMotion.contentHysteresis) {
              _touching = false;
              return const InteractionUpdate(fails: true);
            }
            if (travel < NavigationPopMotion.contentHysteresis) break;
          }
          _dragging = true;
          // UIKit's edge pan takes its hysteresis out of the travel at the
          // touch before the one that begins it, so the page starts a
          // step along; its content swipe starts from where it begins.
          _start = _fromEdge ? last : position;
          _out = _slide._dragStarted(input.time);
          predictor.begin(input.time, progress: _out);
          if (_fromEdge) {
            final progress = _out + (position.dx - _start.dx) / _width;
            _slide.motion.drag(input.time, progress);
            predictor.update(input.time, progress);
          }
          return const InteractionUpdate(verdict: .recognized);
        }
        final progress = _out + travel / _width;
        _slide.motion.drag(input.time, progress);
        predictor.update(input.time, progress);
      case PointerUpInput() when _touching:
        _touching = false;
        if (!_dragging) return const InteractionUpdate(fails: true);
        _dragging = false;
        final predictor = _predictor;
        final progress =
            _out + (_mirror.map(input).position.dx - _start.dx) / _width;
        predictor.update(input.time, progress, ending: true);
        _slide._released(
          input.time,
          pops: predictor.shouldPop(progress),
          velocity: predictor.settleVelocity,
        );
      case PointerCancelInput() when _touching:
        _touching = false;
        if (_dragging) {
          _dragging = false;
          _slide._released(input.time, pops: false, velocity: 0);
        }
        return const InteractionUpdate(fails: true);
      default:
    }
    return InteractionUpdate.none;
  }
}
