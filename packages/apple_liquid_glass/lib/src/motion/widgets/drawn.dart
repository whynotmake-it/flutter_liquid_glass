import 'dart:ui' as ui;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Where content that moves takes touches while it moves.
///
/// At rest all three hit it where it is drawn. Content fainter than
/// [PressReach.minimumOpacity] takes no touch: under [drawn] the opacity it
/// is drawn at, under [model] the one its values head for.
///
/// See also:
///
///  * [MotionSemanticsPolicy], when accessibility reads it.
///  * `MotionTransition`, `Matched`, `MotionLayout`, `SliverMotionList` and
///    `MotionContentTransition`, which take one.
enum MotionHitPolicy() {
  /// Where it is drawn, as `RenderTransform` hits its child: a press lands
  /// on what is under the finger.
  drawn,

  /// Where its values head: the place and look it rests at once they
  /// arrive, as UIKit hit-tests a view's model layer while it animates. A
  /// value with no target of its own, such as a selection, counts where it
  /// is drawn.
  model,

  /// Nowhere until it rests, and a press where it is drawn reaches nothing
  /// under it either, as UIKit drops a touch on a view that animates
  /// without `allowUserInteraction`. Its ancestors still hear it, as they
  /// hear a press an `AbsorbPointer` takes.
  none,
}

/// When accessibility reads content that moves.
///
/// Content drawn fully transparent is not read either way.
///
/// See also:
///
///  * [MotionHitPolicy], where it takes touches.
enum MotionSemanticsPolicy() {
  /// Where it rests: read again once it rests and whenever it turns
  /// invisible or visible, so a screen reader's focus does not chase it.
  atRest,

  /// Where it is drawn, read again in every frame it moves.
  everyFrame,
}

/// A box that draws its child where a motion puts it: moved, clipped, faded
/// and blurred on one [MotionTransitionLayer] while it is a repaint
/// boundary, hit as its [hitPolicy] says and read as its [semanticsPolicy]
/// says.
///
/// A box answers what it draws now, where its values head, whether it moves
/// and whether its child is gone, and calls [drawnChanged] when any of it
/// changes.
@internal
mixin RenderMotionDrawnMixin on RenderProxyBox {
  /// The move, scale and turn the child is drawn with, or null at identity.
  @protected
  Matrix4? get drawnTransform;

  /// The rounded clip the child is drawn in, or null.
  @protected
  RRect? get drawnClip => null;

  /// The opacity the child is drawn at.
  @protected
  double get drawnOpacity => 1;

  /// The blur sigma the child is drawn with.
  @protected
  double get drawnBlur => 0;

  /// The move the child heads for, or null at identity.
  @protected
  Matrix4? get modelTransform => null;

  /// The clip the child heads for, or null.
  @protected
  RRect? get modelClip => drawnClip;

  /// The opacity the child heads for.
  @protected
  double get modelOpacity => 1;

  /// Whether the child is on its way: what it heads for is not where it is
  /// drawn yet.
  @protected
  bool get moving;

  /// Whether the child is gone from here, leaving or displaced: it takes no
  /// touch and is not read.
  @protected
  bool get absent => false;

  /// The clocks of the motions that move, clip, fade or blur the child
  /// now.
  @protected
  Iterable<MotionClock> get drawnClocks;

  /// Where the child takes touches while it moves.
  MotionHitPolicy get hitPolicy => _hitPolicy;
  MotionHitPolicy _hitPolicy = MotionHitPolicy.drawn;
  set hitPolicy(MotionHitPolicy value) => _hitPolicy = value;

  /// When accessibility reads the child while it moves.
  MotionSemanticsPolicy get semanticsPolicy => _semanticsPolicy;
  MotionSemanticsPolicy _semanticsPolicy = MotionSemanticsPolicy.atRest;
  set semanticsPolicy(MotionSemanticsPolicy value) {
    if (value == _semanticsPolicy) return;
    _semanticsPolicy = value;
    markNeedsSemanticsUpdate();
  }

  bool? _wasRead;

  bool get _read => !absent && _alphaOf(drawnOpacity) != 0;

  /// Marks what a change of the look needs: the layer, or the paint while
  /// the box is no repaint boundary; and the semantics when the child turns
  /// invisible or visible, when it rests, or in every frame under
  /// [MotionSemanticsPolicy.everyFrame].
  @protected
  void drawnChanged() {
    markNeedsCompositedLayerUpdate();
    final read = _read;
    if (read != _wasRead ||
        !moving ||
        _semanticsPolicy == MotionSemanticsPolicy.everyFrame) {
      _wasRead = read;
      markNeedsSemanticsUpdate();
    }
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<MotionHitPolicy>('hitPolicy', _hitPolicy))
      ..add(
        EnumProperty<MotionSemanticsPolicy>(
          'semanticsPolicy',
          _semanticsPolicy,
        ),
      );
  }

  @override
  OffsetLayer updateCompositedLayer({
    required covariant MotionTransitionLayer? oldLayer,
  }) {
    final layer = oldLayer ?? MotionTransitionLayer();
    layer.update(
      transform: drawnTransform,
      clip: drawnClip,
      opacity: drawnOpacity,
      blur: drawnBlur,
    );
    return layer;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    if (drawnTransform case final move?) transform.multiply(move);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_read) super.visitChildrenForSemantics(visitor);
  }

  // Where the child is hit now, or null where it takes no touch; a place
  // the child does not take presses at swallows them.
  ({Matrix4? move, RRect? clip, bool takes})? get _hitPlace {
    if (absent) return null;
    final moving = this.moving;
    if (moving && _hitPolicy == MotionHitPolicy.model) {
      if (modelOpacity < PressReach.minimumOpacity) return null;
      return (move: modelTransform, clip: modelClip, takes: true);
    }
    if (drawnOpacity < PressReach.minimumOpacity) return null;
    return (
      move: drawnTransform,
      clip: drawnClip,
      takes: !moving || _hitPolicy != MotionHitPolicy.none,
    );
  }

  // As RenderTransform does, a moved child is hit where it is placed, not
  // within this box's own untransformed size.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final place = _hitPlace;
    if (place == null) return false;
    if (place.move == null) return super.hitTest(result, position: position);
    return hitTestChildren(result, position: position);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final place = _hitPlace;
    if (place == null) return false;
    bool inside(BoxHitTestResult result, Offset position) {
      final clip = place.clip;
      if (clip != null && !clip.contains(position)) return false;
      if (!place.takes) return size.contains(position);
      return super.hitTestChildren(result, position: position);
    }

    final move = place.move;
    if (move == null) return inside(result, position);
    return result.addWithPaintTransform(
      transform: move,
      position: position,
      hitTest: inside,
    );
  }
}

/// The clocks of the motions [box] draws its child from now, when it draws
/// its child where a motion puts it: a `MotionTransition`, a child of a
/// `MotionContentTransition`, an item of a `MotionLayout` or a
/// `SliverMotionList`, or a `Matched` while the identity flies into it or
/// cross-fades into or out of it. Any other render object answers none, as
/// does every one in a release build.
///
/// For a test that checks what a tree moves on.
Iterable<MotionClock> debugDrawnClocks(RenderObject box) {
  if (!kDebugMode || box is! RenderMotionDrawnMixin) return const [];
  return box.drawnClocks;
}

/// The clocks that publish [inputs], one per input a clock publishes.
@internal
Iterable<MotionClock> clocksOf(Iterable<Listenable> inputs) => [
  for (final input in inputs)
    if (input case RenderListenable(:final clock)) clock,
];

/// The transform that wears [pose] on content of [size]: its move plus
/// [shift], its scale times [scale] and then [scaleX] and [scaleY], and its
/// turn plus [rotation], about [pivot]; null at identity.
@internal
Matrix4? poseTransform(
  MotionPose pose,
  Size size, {
  AlignmentGeometry pivot = Alignment.center,
  TextDirection? textDirection,
  Offset shift = Offset.zero,
  double scale = 1,
  double scaleX = 1,
  double scaleY = 1,
  double rotation = 0,
}) {
  final offset = shift + pose.offsetFor(size);
  final scaled = scale * pose.scale;
  final x = scaled * scaleX;
  final y = scaled * scaleY;
  final turn = rotation + pose.rotation;
  if (offset == Offset.zero && x == 1 && y == 1 && turn == 0) return null;
  final at = pivot.resolve(textDirection).alongSize(size);
  final transform = Matrix4.translationValues(
    offset.dx + at.dx,
    offset.dy + at.dy,
    0,
  );
  if (turn != 0) transform.rotateZ(turn);
  return transform
    ..scaleByDouble(x, y, 1, 1)
    ..translateByDouble(-at.dx, -at.dy, 0, 1);
}

/// The composited layer of a box that draws its child where a motion puts
/// it: one layer that adds a transform, a clip, an opacity and a blur to the
/// scene, each only while it is not identity, and keeps each engine layer for
/// retained rendering.
///
/// While fully transparent it adds nothing, children included.
///
/// See also:
///
///  * `MotionTransition`, a widget drawn on it.
///  * [MotionPose], a look it can wear.
class MotionTransitionLayer() extends OffsetLayer {
  /// Creates a layer that neither moves, clips nor fades its children.
  this;

  Matrix4? _transform;
  RRect? _clip;
  int? _alpha;
  double _blur = 0;

  ui.ClipRRectEngineLayer? _clipLayer;
  ui.OpacityEngineLayer? _opacityLayer;
  ui.ImageFilterEngineLayer? _blurLayer;

  /// Sets what the layer adds, marking it to be added again on a change.
  ///
  /// The opacity becomes an alpha as `RenderOpacity` turns it into one, so
  /// an opacity that rounds to an alpha of 255 adds no opacity, and one
  /// that rounds to the alpha already added changes nothing.
  void update({
    required Matrix4? transform,
    required RRect? clip,
    required double opacity,
    required double blur,
  }) {
    final rounded = _alphaOf(opacity);
    final alpha = rounded == 255 ? null : rounded;
    if (MatrixUtils.matrixEquals(transform, _transform) &&
        clip == _clip &&
        alpha == _alpha &&
        blur == _blur) {
      return;
    }
    _transform = transform;
    _clip = clip;
    _alpha = alpha;
    _blur = blur;
    markNeedsAddToScene();
  }

  /// The transform the layer adds, its offset included.
  Matrix4 get total {
    final total = Matrix4.translationValues(offset.dx, offset.dy, 0);
    final transform = _transform;
    if (transform != null) total.multiply(transform);
    return total;
  }

  /// The rounded clip the layer adds inside [total], or null.
  RRect? get clip => _clip;

  /// The opacity the layer adds inside the clip, or null.
  int? get alpha => _alpha;

  /// The blur sigma the layer adds innermost; zero adds none.
  double get blur => _blur;

  bool get _inScene => engineLayer != null;

  @override
  void addToScene(ui.SceneBuilder builder) {
    // A transparent subtree shows nothing, as RenderOpacity paints nothing
    // at zero; added, it would still pay for its blur.
    if (_alpha == 0) {
      engineLayer = null;
      _dropEngineLayers();
      return;
    }
    var pushed = 1;
    if (_transform == null) {
      final old = engineLayer;
      engineLayer = builder.pushOffset(
        offset.dx,
        offset.dy,
        oldLayer: old is ui.OffsetEngineLayer ? old : null,
      );
    } else {
      final old = engineLayer;
      engineLayer = builder.pushTransform(
        total.storage,
        oldLayer: old is ui.TransformEngineLayer ? old : null,
      );
    }
    final clip = _clip;
    _clipLayer = clip == null
        ? _drop(_clipLayer)
        : _keep(
            _clipLayer,
            builder.pushClipRRect(
              clip,
              clipBehavior: _roundedClip,
              oldLayer: _clipLayer,
            ),
          );
    if (clip != null) pushed++;
    final alpha = _alpha;
    _opacityLayer = alpha == null
        ? _drop(_opacityLayer)
        : _keep(
            _opacityLayer,
            builder.pushOpacity(alpha, oldLayer: _opacityLayer),
          );
    if (alpha != null) pushed++;
    if (_blur > 0) {
      _blurLayer = _keep(
        _blurLayer,
        builder.pushImageFilter(
          ui.ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
          oldLayer: _blurLayer,
        ),
      );
      pushed++;
    } else {
      _blurLayer = _drop(_blurLayer);
    }
    addChildrenToScene(builder);
    for (var i = 0; i < pushed; i++) {
      builder.pop();
    }
  }

  static T _keep<T extends ui.EngineLayer>(T? old, T next) {
    if (!identical(old, next)) old?.dispose();
    return next;
  }

  static T? _drop<T extends ui.EngineLayer>(T? old) {
    old?.dispose();
    return null;
  }

  void _dropEngineLayers() {
    _clipLayer = _drop(_clipLayer);
    _opacityLayer = _drop(_opacityLayer);
    _blurLayer = _drop(_blurLayer);
  }

  @override
  bool findAnnotations<S extends Object>(
    AnnotationResult<S> result,
    Offset localPosition, {
    required bool onlyFirst,
  }) {
    final inverse = Matrix4.tryInvert(total);
    if (inverse == null) return false;
    final inside = MatrixUtils.transformPoint(inverse, localPosition);
    return super.findAnnotations(
      result,
      inside + offset,
      onlyFirst: onlyFirst,
    );
  }

  @override
  void applyTransform(Layer? child, Matrix4 transform) {
    transform.multiply(total);
  }

  @override
  void dispose() {
    _dropEngineLayers();
    super.dispose();
  }
}

int _alphaOf(double opacity) => ui.Color.getAlphaFromOpacity(opacity);

// The native scene builder's default. The web's has none and requires the
// argument, and a constant equal to the native default is reported as
// redundant, so it is not one.
Clip get _roundedClip => Clip.antiAlias;

/// What a test reads of a [MotionTransitionLayer] that its public API keeps
/// to itself.
@visibleForTesting
extension MotionTransitionLayerScene on MotionTransitionLayer {
  /// Whether the last scene the layer was asked into holds it: a
  /// transparent layer leaves its subtree out, blur and all.
  bool get debugInScene => _inScene;
}
