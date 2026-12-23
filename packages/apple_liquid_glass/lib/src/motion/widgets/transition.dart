import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/selection.dart'
    show restOf, settledNow;
import 'package:apple_liquid_glass/src/motion/widgets/drawn.dart';
import 'package:apple_liquid_glass/src/motion/widgets/follow.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Moves, scales, rotates, fades, blurs, clips and sizes its child from
/// listenable values without building, laying out or repainting the child.
///
/// UIKit: a view's layer properties animated by `UIView.animate`. SwiftUI:
/// the `offset`, `scaleEffect`, `rotationEffect`, `opacity`, `blur` and
/// `frame` modifiers. Flutter: `FadeTransition` for many properties at once.
///
/// A change of the offset, scale, rotation, opacity or blur updates the
/// child's composited layer: no build, layout or repaint. Each of the
/// transform, clip, opacity and blur costs an engine layer only while it is
/// not identity, so an opacity of 1 costs no opacity layer. Scale and
/// rotation pivot on [alignment].
///
/// [pose] carries a whole look in one value, such as a
/// `SymbolEffectMotion`'s, and adds to the single values: moves and turns
/// add, scales and opacities multiply, blurs combine.
///
/// [width] and [height] take part in the parent's layout at their presented
/// value, so siblings follow them; the child is laid out at the model size
/// (a `MotionValue`'s target) and clipped to the presented one, with
/// [borderRadius]. A moving width or height lays out the parent and repaints
/// this widget every frame. Discrete layout changes belong to
/// `MotionLayout`.
///
/// While its values move, the child takes touches where [hitPolicy] says,
/// by default where it is drawn, inside the clip, and accessibility reads
/// it as [semanticsPolicy] says, by default once they come to rest. As with
/// `FadeTransition`'s render object, a child whose presented opacity rounds
/// to 0 is left out of semantics, without a build; below input's opacity
/// threshold (`PressReach.minimumOpacity`) it takes no hits. Under a
/// muted `TickerMode` it stops following its values.
///
/// See also:
///
///  * `MotionDriven`, for render objects of your own.
///  * `MotionLayout`, for discrete layout changes.
///  * [FadeTransition], the Flutter widget for one property.
class const MotionTransition({
  super.key,

  /// The translation of the child.
  final ValueListenable<Offset>? offset,

  /// A horizontal translation added to [offset].
  final ValueListenable<double>? translateX,

  /// A vertical translation added to [offset].
  final ValueListenable<double>? translateY,

  /// A uniform scale about [alignment].
  final ValueListenable<double>? scale,

  /// A horizontal scale about [alignment], on top of [scale].
  final ValueListenable<double>? scaleX,

  /// A vertical scale about [alignment], on top of [scale].
  final ValueListenable<double>? scaleY,

  /// A rotation about [alignment], in radians.
  final ValueListenable<double>? rotation,

  /// The pivot point for [scale], [scaleX], [scaleY], and [rotation].
  final AlignmentGeometry alignment = Alignment.center,

  /// The opacity, from 0 to 1.
  final ValueListenable<double>? opacity,

  /// The blur sigma, in logical pixels.
  final ValueListenable<double>? blur,

  /// A whole look, worn on top of the single values; its pivot is
  /// [alignment] and its `offsetFraction` is of this widget's size.
  final ValueListenable<MotionPose>? pose,

  /// The width this widget takes in its parent's layout.
  final ValueListenable<double>? width,

  /// The height this widget takes in its parent's layout.
  final ValueListenable<double>? height,

  /// The corners of the clip, which applies when this is set or when
  /// [width] or [height] size the widget.
  final BorderRadius? borderRadius,

  /// Where the child takes touches while its values move: by default where
  /// it is drawn, as `RenderTransform` hits its child. Under
  /// [MotionHitPolicy.model] a `MotionValue` counts at its target; any other
  /// listenable, a selection of one included, counts where it is drawn.
  final MotionHitPolicy hitPolicy = MotionHitPolicy.drawn,

  /// When accessibility reads the child while its values move: by default
  /// once they rest.
  final MotionSemanticsPolicy semanticsPolicy = MotionSemanticsPolicy.atRest,
  super.child,
}) extends SingleChildRenderObjectWidget {
  /// Creates a transition of [child] driven by the given values.
  this;

  TransitionInputs get _inputs => TransitionInputs(
    offset: offset,
    translateX: translateX,
    translateY: translateY,
    scale: scale,
    scaleX: scaleX,
    scaleY: scaleY,
    rotation: rotation,
    opacity: opacity,
    blur: blur,
    pose: pose,
    width: width,
    height: height,
  );

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMotionTransition(
          inputs: _inputs,
          alignment: alignment,
          textDirection: Directionality.maybeOf(context),
          borderRadius: borderRadius,
        )
        ..following = followsMotion(context)
        ..hitPolicy = hitPolicy
        ..semanticsPolicy = semanticsPolicy;

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as RenderMotionTransition)
      ..inputs = _inputs
      ..alignment = alignment
      ..textDirection = Directionality.maybeOf(context)
      ..borderRadius = borderRadius
      ..following = followsMotion(context)
      ..hitPolicy = hitPolicy
      ..semanticsPolicy = semanticsPolicy;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    for (final (name, value) in <(String, ValueListenable<Object?>?)>[
      ('offset', offset),
      ('translateX', translateX),
      ('translateY', translateY),
      ('scale', scale),
      ('scaleX', scaleX),
      ('scaleY', scaleY),
      ('rotation', rotation),
      ('opacity', opacity),
      ('blur', blur),
      ('pose', pose),
      ('width', width),
      ('height', height),
    ]) {
      properties.add(
        DiagnosticsProperty<ValueListenable<Object?>>(
          name,
          value,
          defaultValue: null,
        ),
      );
    }
    properties
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'alignment',
          alignment,
          defaultValue: Alignment.center,
        ),
      )
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'borderRadius',
          borderRadius,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<MotionHitPolicy>(
          'hitPolicy',
          hitPolicy,
          defaultValue: MotionHitPolicy.drawn,
        ),
      )
      ..add(
        EnumProperty<MotionSemanticsPolicy>(
          'semanticsPolicy',
          semanticsPolicy,
          defaultValue: MotionSemanticsPolicy.atRest,
        ),
      );
  }
}

/// The values a [MotionTransition] follows.
@internal
@immutable
final class const TransitionInputs({
  final ValueListenable<Offset>? offset,
  final ValueListenable<double>? translateX,
  final ValueListenable<double>? translateY,
  final ValueListenable<double>? scale,
  final ValueListenable<double>? scaleX,
  final ValueListenable<double>? scaleY,
  final ValueListenable<double>? rotation,
  final ValueListenable<double>? opacity,
  final ValueListenable<double>? blur,
  final ValueListenable<MotionPose>? pose,
  final ValueListenable<double>? width,
  final ValueListenable<double>? height,
}) {
  /// Collects the values a [MotionTransition] follows.
  this;

  List<Listenable> get look => [
    ?offset,
    ?translateX,
    ?translateY,
    ?scale,
    ?scaleX,
    ?scaleY,
    ?rotation,
    ?opacity,
    ?blur,
    ?pose,
  ];

  List<Listenable> get size => [?width, ?height];

  bool get sized => width != null || height != null;

  @override
  bool operator ==(Object other) =>
      other is TransitionInputs &&
      identical(other.offset, offset) &&
      identical(other.translateX, translateX) &&
      identical(other.translateY, translateY) &&
      identical(other.scale, scale) &&
      identical(other.scaleX, scaleX) &&
      identical(other.scaleY, scaleY) &&
      identical(other.rotation, rotation) &&
      identical(other.opacity, opacity) &&
      identical(other.blur, blur) &&
      identical(other.pose, pose) &&
      identical(other.width, width) &&
      identical(other.height, height);

  @override
  int get hashCode => Object.hash(
    offset,
    translateX,
    translateY,
    scale,
    scaleX,
    scaleY,
    rotation,
    opacity,
    blur,
    pose,
    width,
    height,
  );
}

/// The render object of a [MotionTransition].
@internal
class RenderMotionTransition({
  required var TransitionInputs _inputs,
  var AlignmentGeometry _alignment = Alignment.center,
  var TextDirection? _textDirection,
  var BorderRadius? _borderRadius,
}) extends RenderProxyBox with RenderMotionFollowMixin, RenderMotionDrawnMixin {
  /// Creates the render object of a [MotionTransition].
  this {
    _hear();
  }

  /// The pivot point for scale and rotation.
  AlignmentGeometry get alignment => _alignment;
  set alignment(AlignmentGeometry value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsCompositedLayerUpdate();
  }

  /// The text direction used to resolve directional [alignment].
  TextDirection? get textDirection => _textDirection;
  set textDirection(TextDirection? value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsCompositedLayerUpdate();
  }

  late List<Listenable> _look;
  late List<Listenable> _size;

  void _hear() {
    _look = _inputs.look;
    _size = _inputs.size;
    motionFollow.hear([
      for (final listenable in _look) (listenable, _lookChanged),
      for (final listenable in _size) (listenable, _sizeChanged),
      for (final listenable in _look.followedBy(_size))
        if (restOf(listenable) case final rest?) (rest, _cameToRest),
    ]);
  }

  /// The values the transition follows.
  TransitionInputs get inputs => _inputs;
  set inputs(TransitionInputs value) {
    if (value == _inputs) return;
    _inputs = value;
    _hear();
    markNeedsLayout();
    drawnChanged();
  }

  /// The corners of the clip.
  BorderRadius? get borderRadius => _borderRadius;
  set borderRadius(BorderRadius? value) {
    if (value == _borderRadius) return;
    _borderRadius = value;
    markNeedsCompositedLayerUpdate();
  }

  static T? _model<T>(ValueListenable<T>? listenable) => switch (listenable) {
    null => null,
    final MotionValue<T> value => value.target,
    _ => listenable.value,
  };

  static T? _drawn<T>(ValueListenable<T>? listenable) => listenable?.value;

  MotionPose _poseAt(T? Function<T>(ValueListenable<T>?) read) =>
      read(_inputs.pose) ?? MotionPose.identity;

  double _opacityAt(T? Function<T>(ValueListenable<T>?) read) =>
      (read(_inputs.opacity) ?? 1) * _poseAt(read).opacity;

  void _lookChanged() => drawnChanged();

  void _sizeChanged() => markNeedsLayout();

  void _cameToRest() {
    if (!moving) markNeedsSemanticsUpdate();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  bool get moving => !(_look.every(settledNow) && _size.every(settledNow));

  @override
  Iterable<MotionClock> get drawnClocks => clocksOf([..._look, ..._size]);

  @override
  Matrix4? get drawnTransform => _transformAt(_drawn);

  @override
  Matrix4? get modelTransform => _transformAt(_model);

  @override
  RRect? get drawnClip => _clip;

  @override
  double get drawnOpacity => _opacityAt(_drawn);

  @override
  double get modelOpacity => _opacityAt(_model);

  @override
  double get drawnBlur {
    final own = math.max(0, _inputs.blur?.value ?? 0);
    final worn = _poseAt(_drawn).blur;
    return worn == 0 ? own.toDouble() : math.sqrt(own * own + worn * worn);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    if (!_inputs.sized) return super.computeDryLayout(constraints);
    return _sizeFor(constraints, ChildLayoutHelper.dryLayoutChild);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _inputs.width?.value ?? super.computeMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _inputs.width?.value ?? super.computeMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _inputs.height?.value ?? super.computeMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _inputs.height?.value ?? super.computeMaxIntrinsicHeight(width);

  @override
  void performLayout() {
    if (!_inputs.sized) {
      super.performLayout();
      return;
    }
    size = _sizeFor(constraints, ChildLayoutHelper.layoutChild);
    markNeedsCompositedLayerUpdate();
  }

  Size _sizeFor(BoxConstraints constraints, ChildLayouter layoutChild) {
    final child = this.child;
    final laidOut = child == null
        ? Size.zero
        : layoutChild(
            child,
            constraints.tighten(
              width: _model(_inputs.width),
              height: _model(_inputs.height),
            ),
          );
    return constraints.constrain(
      Size(
        _inputs.width?.value ?? laidOut.width,
        _inputs.height?.value ?? laidOut.height,
      ),
    );
  }

  // The move, scale and rotation of the child the values read by [read]
  // give, or null at identity.
  Matrix4? _transformAt(T? Function<T>(ValueListenable<T>?) read) =>
      poseTransform(
        _poseAt(read),
        size,
        pivot: _alignment,
        textDirection: _textDirection,
        shift: (read(_inputs.offset) ?? Offset.zero).translate(
          read(_inputs.translateX) ?? 0,
          read(_inputs.translateY) ?? 0,
        ),
        scale: read(_inputs.scale) ?? 1,
        scaleX: read(_inputs.scaleX) ?? 1,
        scaleY: read(_inputs.scaleY) ?? 1,
        rotation: read(_inputs.rotation) ?? 0,
      );

  RRect? get _clip {
    final radius = _borderRadius;
    if (radius == null && !_inputs.sized) return null;
    return (radius ?? BorderRadius.zero).toRRect(Offset.zero & size);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<AlignmentGeometry>('alignment', _alignment))
      ..add(
        EnumProperty<TextDirection>(
          'textDirection',
          _textDirection,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'borderRadius',
          _borderRadius,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('sized', value: _inputs.sized, ifTrue: 'sized'))
      ..add(FlagProperty('moving', value: moving, ifTrue: 'moving'));
  }
}
