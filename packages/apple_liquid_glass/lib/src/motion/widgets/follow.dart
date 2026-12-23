import 'package:apple_liquid_glass/src/motion/animation/listen.dart';
import 'package:apple_liquid_glass/src/motion/animation/part.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Whether what is built at [context] follows its motion: false under a
/// muted `TickerMode`, where a host stops hearing its motion so that
/// nothing it shows keeps the clock stepping, and reads it again when the
/// ticker runs again.
///
/// Flutter: `TickerMode.valuesOf(context).enabled`.
///
/// See also:
///
///  * [MotionFollow], which a host hears through.
///  * [TickerMode], what mutes a subtree.
bool followsMotion(BuildContext context) =>
    TickerMode.valuesOf(context).enabled;

/// What a host hears of its motion: each listenable of its heard list by
/// its callback, while the host is attached and [following].
///
/// When [following] turns on while the host is attached, each distinct
/// callback of the heard list runs once, so the host catches up with
/// whatever moved while it did not hear. Nothing runs at [attach]: a host
/// detaches and attaches again within one build or one layout, where no
/// motion moves.
///
/// A render object takes it from [RenderMotionFollowMixin], which attaches
/// and detaches it with the render object; an element or a `State` holds
/// one of its own.
///
/// ```dart
/// class RenderFade(var ValueListenable<double> _opacity)
///     extends RenderProxyBox
///     with RenderMotionFollowMixin {
///   set opacity(ValueListenable<double> value) {
///     _opacity = value;
///     motionFollow.hear([(_opacity, markNeedsPaint)]);
///     markNeedsPaint();
///   }
/// }
///
/// // updateRenderObject: renderObject.following = followsMotion(context);
/// ```
///
/// See also:
///
///  * [RenderMotionFollowMixin], which a render object takes it from.
///  * [followsMotion], which says whether a host follows.
///  * `RenderListenable`, what hears the render phase.
final class MotionFollow {
  /// A follow for a render object or an element: it hears in the frame's
  /// render phase (`Listenable.addRenderListener`), as the frame lays out
  /// and paints.
  MotionFollow.render({
    required this._following,
    this._heard = const [],
  }) : _render = true;

  /// A follow for a `State` whose callbacks set its state: it hears as a
  /// plain listener, which the clock calls outside the frame's build.
  MotionFollow.widget({
    required this._following,
    this._heard = const [],
  }) : _render = false;

  final bool _render;
  bool _following;
  bool _attached = false;
  bool _hearing = false;
  List<(Listenable, VoidCallback)> _heard;

  /// Whether the host follows its motion ([followsMotion]).
  bool get following => _following;
  set following(bool value) {
    if (value == _following) return;
    _stop();
    _following = value;
    _start();
    if (!_hearing) return;
    final run = <VoidCallback>{};
    for (final (_, callback) in _heard) {
      if (run.add(callback)) callback();
    }
  }

  /// Hears [heard], each listenable by its callback, instead of what it heard
  /// before.
  ///
  /// Nothing runs: a host that swaps what it hears marks itself.
  void hear(List<(Listenable, VoidCallback)> heard) {
    _stop();
    _heard = heard;
    _start();
  }

  /// Starts hearing as the host attaches.
  void attach() {
    _attached = true;
    _start();
  }

  /// Stops hearing as the host detaches.
  void detach() {
    _stop();
    _attached = false;
  }

  void _start() {
    if (!_attached || !_following || _hearing) return;
    _hearing = true;
    for (final (listenable, callback) in _heard) {
      if (_render) {
        listenable.addRenderListener(callback);
      } else {
        listenable.addListener(callback);
      }
    }
  }

  void _stop() {
    if (!_hearing) return;
    _hearing = false;
    for (final (listenable, callback) in _heard) {
      if (_render) {
        listenable.removeRenderListener(callback);
      } else {
        listenable.removeListener(callback);
      }
    }
  }
}

/// A render object that hears its motion through [motionFollow] while it
/// is attached and [following]: the follow attaches after the render
/// object and detaches before it.
///
/// It follows from the start; a widget sets [following] after it creates the
/// render object, as it does on each update, and the follow starts as the
/// render object attaches.
///
/// ```dart
/// class RenderFade(final ValueListenable<double> _opacity)
///     extends RenderProxyBox
///     with RenderMotionFollowMixin {
///   this {
///     motionFollow.hear([(_opacity, markNeedsPaint)]);
///   }
/// }
///
/// // createRenderObject: RenderFade(opacity)..following = followsMotion(context);
/// ```
///
/// Paint reads motion and never moves it: in a debug build, once the first of
/// these render objects has attached, a motion that changes while a render
/// object paints throws.
///
/// See also:
///
///  * [MotionFollow], what it holds.
///  * `MotionResolveHost`, for a render object that places from its layout.
mixin RenderMotionFollowMixin on RenderObject {
  /// What the render object hears of its motion.
  @protected
  final MotionFollow motionFollow = MotionFollow.render(following: true);

  /// Whether it follows its motion ([followsMotion]).
  bool get following => motionFollow.following;
  set following(bool value) => motionFollow.following = value;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    assert(() {
      debugCheckMotionChange ??= _debugRefuseChangeInPaint;
      return true;
    }(), 'refuses a change in paint in debug only');
    motionFollow.attach();
  }

  @override
  void detach() {
    motionFollow.detach();
    super.detach();
  }
}

void _debugRefuseChangeInPaint(MotionPart part) {
  final painter = RenderObject.debugActivePaint;
  if (painter == null) return;
  throw FlutterError.fromParts([
    ErrorSummary(
      'A ${part.runtimeType} changed while a render object painted.',
    ),
    ErrorDescription('It changed while this render object painted: $painter'),
    ErrorHint(
      'Paint reads motion and never moves it, or what painted before the '
      'change and what paints after it disagree within one frame. Move it '
      'in build or layout, or defer it with MotionClock.runOutsideBuild.',
    ),
  ]);
}
