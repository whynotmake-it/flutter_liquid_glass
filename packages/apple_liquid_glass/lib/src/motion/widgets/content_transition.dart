import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/changes.dart';
import 'package:apple_liquid_glass/src/motion/widgets/drawn.dart';
import 'package:apple_liquid_glass/src/motion/widgets/follow.dart';
import 'package:apple_liquid_glass/src/motion/widgets/resolve.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart'
    show MotionAnimation, MotionPose;

/// How content of a [MotionContentTransition] looks while it comes in or
/// goes out.
///
/// SwiftUI: a `ContentTransition` or a view `Transition`. Subclass it for a
/// look of your own: [poseAt] answers a [MotionPose] for any progress, and
/// the content wears it about [alignment] on its own composited layer.
///
/// See also:
///
///  * [MotionContentTransition], which wears it.
///  * [MotionPose], what it answers.
///  * `NumericTextTransition`, the same for the glyphs of a number.
@immutable
abstract class const ContentTransition() {
  /// Allows subclasses to have const constructors.
  this;

  /// Cross-fade: SwiftUI `.opacity`.
  const factory ContentTransition.fade() = _FadeContentTransition;

  /// SwiftUI `.blurReplace`: outgoing content fades, blurs up to [blur]
  /// sigma and gently scales to [scale], while incoming content sharpens and
  /// scales in from them.
  ///
  /// The default parameters are approximated, not measured.
  const factory ContentTransition.blurReplace({double blur, double scale}) =
      _BlurReplaceContentTransition;

  /// Scale and cross-fade about [alignment]: content out of place is drawn
  /// at [scale].
  const factory ContentTransition.scale({
    double scale,
    AlignmentGeometry alignment,
  }) = _ScaleContentTransition;

  /// Directional slide and cross-fade by [offset].
  const factory ContentTransition.slide({Offset offset}) =
      _SlideContentTransition;

  /// The pose of content [progress] of the way in when [incoming], or of
  /// the way out otherwise; a spring carries [progress] past 1 as it
  /// overshoots.
  ///
  /// Its `offsetFraction` is of the content's own size. The pose at
  /// progress 1 coming in and at progress 0 going out should be identity,
  /// which is how the content shows at rest.
  MotionPose poseAt(double progress, {required bool incoming});

  /// The point content scales and turns about.
  AlignmentGeometry get alignment => Alignment.center;
}

final class const _FadeContentTransition() extends ContentTransition {
  @override
  MotionPose poseAt(double progress, {required bool incoming}) =>
      MotionPose(opacity: standInChange(progress, incoming: incoming).shown);

  @override
  bool operator ==(Object other) => other is _FadeContentTransition;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'ContentTransition.fade()';
}

final class const _BlurReplaceContentTransition({
  final double blur = 6,
  final double scale = 0.92,
}) extends ContentTransition {
  @override
  MotionPose poseAt(double progress, {required bool incoming}) {
    final (:away, :shown) = standInChange(progress, incoming: incoming);
    return MotionPose(
      opacity: shown,
      scale: 1 - (1 - scale) * away,
      blur: (1 - shown) * blur,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _BlurReplaceContentTransition &&
      other.blur == blur &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(blur, scale);

  @override
  String toString() =>
      'ContentTransition.blurReplace(blur: $blur, scale: $scale)';
}

final class const _ScaleContentTransition({
  final double scale = 0.85,
  @override final AlignmentGeometry alignment = Alignment.center,
}) extends ContentTransition {
  @override
  MotionPose poseAt(double progress, {required bool incoming}) {
    final (:away, :shown) = standInChange(progress, incoming: incoming);
    return MotionPose(opacity: shown, scale: 1 - (1 - scale) * away);
  }

  @override
  bool operator ==(Object other) =>
      other is _ScaleContentTransition &&
      other.scale == scale &&
      other.alignment == alignment;

  @override
  int get hashCode => Object.hash(scale, alignment);

  @override
  String toString() =>
      'ContentTransition.scale(scale: $scale, alignment: $alignment)';
}

final class const _SlideContentTransition({
  final Offset offset = const Offset(0, 12),
}) extends ContentTransition {
  @override
  MotionPose poseAt(double progress, {required bool incoming}) {
    final (:away, :shown) = standInChange(progress, incoming: incoming);
    return MotionPose(
      opacity: shown,
      offset: offset * (incoming ? away : -away),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _SlideContentTransition && other.offset == offset;

  @override
  int get hashCode => offset.hashCode;

  @override
  String toString() => 'ContentTransition.slide(offset: $offset)';
}

/// Transitions whenever [child] changes identity (`Widget.canUpdate` is
/// false, as with different `ValueKey`s): the old child leaves and the new
/// one arrives through [transition], each on a composited layer of its own,
/// with no rebuild per frame.
///
/// A change runs on the frame's transaction, as a `MotionLayout` does: on
/// the animation of a `withAnimation` or `withSpring` it was made in, not at
/// all inside `withoutAnimation` (the new child shows at once), and on
/// [animation] outside one. The size slides from the leaving child's to the
/// arriving one's with it, so what sits around this widget moves rather than
/// jumps. A change during a change carries on from what shows: a child
/// still arriving keeps arriving while it leaves. A few changes run at
/// once; a further one ends the oldest.
///
/// Each child keeps its `State` from when it arrives until it has left, and
/// lays out under the constraints this widget gets. An arriving child
/// takes touches where [hitPolicy] says and is read as [semanticsPolicy]
/// says; a leaving child takes no hits and has no semantics. A child that
/// comes back while it still leaves arrives anew beside the leaving one, as
/// in SwiftUI; one with a `GlobalKey` takes the leaving one's place
/// instead, `State` and all.
///
/// Under Reduce Motion (`MotionTraits.reduceMotion`) content wears only
/// the opacity of [transition], in place. Under a muted `TickerMode` a
/// change keeps nothing on the clock; when the ticker runs again it shows
/// as far as its time has come.
///
/// See also:
///
///  * [ContentTransition], how its content comes and goes.
///  * `MotionNumericText`, which rolls the digits of a number.
///  * [AnimatedSwitcher], the Flutter counterpart.
class const MotionContentTransition({
  /// The current child.
  ///
  /// Give distinct keys to trigger transitions.
  required final Widget child,

  /// How children come and go.
  final ContentTransition transition = const ContentTransition.blurReplace(),

  /// The [MotionAnimation] a change made outside a transaction runs on.
  final MotionAnimation animation = defaultAnimation,

  /// Where children sit in this widget's sliding size.
  final AlignmentGeometry alignment = Alignment.center,

  /// Whether children are clipped to this widget's size.
  final Clip clipBehavior = Clip.none,

  /// Where an arriving child takes touches: by default where it is drawn.
  final MotionHitPolicy hitPolicy = MotionHitPolicy.drawn,

  /// When accessibility reads an arriving child: by default once it rests.
  final MotionSemanticsPolicy semanticsPolicy = MotionSemanticsPolicy.atRest,
  super.key,
}) extends StatefulWidget {
  /// Creates a content transition host.
  this;

  /// The default spring for content transitions, approximated rather than
  /// measured.
  static const MotionAnimation defaultAnimation = Spring.response(
    0.32,
    dampingRatio: 0.92,
  );

  @override
  State<MotionContentTransition> createState() =>
      _MotionContentTransitionState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<ContentTransition>('transition', transition))
      ..add(DiagnosticsProperty<MotionAnimation>('animation', animation))
      ..add(DiagnosticsProperty<AlignmentGeometry>('alignment', alignment))
      ..add(EnumProperty<Clip>('clipBehavior', clipBehavior))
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

final class _Entry(
  final int key,
  var Widget child, {
  var MotionValue<double>? arrival,
}) {
  MotionValue<double>? departure;
}

class _MotionContentTransitionState() extends State<MotionContentTransition> {
  late final MotionClock _clock = MotionClockScope.of(context);
  late final MotionChanges _changes = MotionChanges(clock: _clock);
  late final MotionSelection<int> _retired = _changes.select(
    (changes) => changes.retired,
  );
  late final MotionSelection<List<double>> _progress = _changes.select(
    (changes) => changes.progress,
    equals: listEquals,
  );
  late final List<_Entry> _entries = [_Entry(0, widget.child)];
  int _keys = 1;
  late final MotionFollow _follow = MotionFollow.widget(
    following: false,
    heard: [(_retired, _prune)],
  );

  @override
  void initState() {
    super.initState();
    _follow.attach();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow.following = followsMotion(context);
  }

  @override
  void didUpdateWidget(MotionContentTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = _entries.last;
    if (Widget.canUpdate(current.child, widget.child)) {
      current.child = widget.child;
      return;
    }
    final change = _changes.start(
      _clock.now,
      MotionTransaction.layoutAnimation ?? widget.animation,
      delay: MotionTransaction.layoutWait(_clock),
    );
    if (change == null) {
      _entries
        ..clear()
        ..add(_Entry(_keys++, widget.child));
      return;
    }
    current.departure = change;
    if (widget.child.key case final GlobalKey key) {
      _entries.removeWhere((entry) => entry.child.key == key);
    }
    _entries.add(_Entry(_keys++, widget.child, arrival: change));
    _forgetRetired();
  }

  void _prune() => setState(_forgetRetired);

  void _forgetRetired() {
    _entries.removeWhere(
      (entry) => entry.departure != null && !_changes.runs(entry.departure!),
    );
    for (final entry in _entries) {
      if (entry.arrival case final arrival? when !_changes.runs(arrival)) {
        entry.arrival = null;
      }
    }
  }

  @override
  void dispose() {
    _follow.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MotionScope(
      motion: _changes,
      child: _ContentHost(
        alignment: widget.alignment,
        clipBehavior: widget.clipBehavior,
        progress: _progress,
        children: [
          for (final entry in _entries)
            _ContentSlot(
              key: ValueKey<int>(entry.key),
              arrival: entry.arrival,
              departure: entry.departure,
              transition: widget.transition,
              hitPolicy: widget.hitPolicy,
              semanticsPolicy: widget.semanticsPolicy,
              child: entry.child,
            ),
        ],
      ),
    );
  }
}

class const _ContentHost({
  required final AlignmentGeometry alignment,
  required final Clip clipBehavior,
  required final ValueListenable<List<double>> progress,
  super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderContentHost createRenderObject(BuildContext context) =>
      _RenderContentHost(
        alignment: alignment,
        textDirection: Directionality.maybeOf(context),
        clipBehavior: clipBehavior,
        progress: progress,
      )..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderContentHost renderObject,
  ) {
    renderObject
      ..alignment = alignment
      ..textDirection = Directionality.maybeOf(context)
      ..clipBehavior = clipBehavior
      ..progress = progress
      ..following = followsMotion(context);
  }
}

class _ContentHostParentData()
    extends ContainerBoxParentData<_RenderContentSlot> {}

/// Lays every child out under its own constraints and takes the size of
/// the children blended by how far each has arrived and not yet left, so
/// the size slides through a change; children sit at [alignment]. While
/// the children differ in what it laid out or measured, it lays out again
/// on every frame of a change, so a parent that measures it by intrinsics
/// measures again; only then.
class _RenderContentHost({
  required var AlignmentGeometry _alignment,
  required var TextDirection? _textDirection,
  required var Clip _clipBehavior,
  required var ValueListenable<List<double>> _progress,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<_RenderContentSlot, _ContentHostParentData>,
        RenderBoxContainerDefaultsMixin<
          _RenderContentSlot,
          _ContentHostParentData
        >,
        RenderMotionFollowMixin,
        MotionTransactionReader {
  this {
    motionFollow.hear([(_progress, _progressed)]);
  }

  AlignmentGeometry get alignment => _alignment;
  set alignment(AlignmentGeometry value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  TextDirection? get textDirection => _textDirection;
  set textDirection(TextDirection? value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  Clip get clipBehavior => _clipBehavior;
  set clipBehavior(Clip value) {
    if (value == _clipBehavior) return;
    _clipBehavior = value;
    markNeedsPaint();
  }

  ValueListenable<List<double>> get progress => _progress;
  set progress(ValueListenable<List<double>> value) {
    if (identical(value, _progress)) return;
    _progress = value;
    motionFollow.hear([(value, _progressed)]);
    _progressed();
  }

  // Set by a layout or a measure that blended children of different
  // extents, cleared by the next frame of a change: only such a blend
  // moves with the progress.
  bool _blendsDiffer = false;
  final LayerHandle<ClipRectLayer> _clip = LayerHandle();

  void _progressed() {
    if (!_blendsDiffer) return;
    _blendsDiffer = false;
    markNeedsLayout();
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ContentHostParentData) {
      child.parentData = _ContentHostParentData();
    }
  }

  static const double _noWeight = 1e-6;

  static double _weightOf(_RenderContentSlot child) {
    final arrived = child.arrival?.value ?? 1;
    final left = child.departure?.value ?? 0;
    return arrived * (1 - left);
  }

  Size _blend(Size Function(_RenderContentSlot child) sizeOf) {
    var width = 0.0;
    var height = 0.0;
    var weights = 0.0;
    Size? last;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final size = sizeOf(child);
      if (last != null && size != last) _blendsDiffer = true;
      final weight = _weightOf(child);
      width += size.width * weight;
      height += size.height * weight;
      weights += weight;
      last = size;
    }
    if (last == null) return Size.zero;
    if (weights.abs() < _noWeight) return last;
    return Size(width / weights, height / weights);
  }

  double _blendExtent(double Function(_RenderContentSlot child) extentOf) {
    var extent = 0.0;
    var weights = 0.0;
    double? last;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final weight = _weightOf(child);
      final value = extentOf(child);
      if (last != null && value != last) _blendsDiffer = true;
      last = value;
      extent += value * weight;
      weights += weight;
    }
    if (last == null) return 0;
    if (weights.abs() < _noWeight) return last;
    return extent / weights;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _blendExtent((child) => child.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _blendExtent((child) => child.getMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _blendExtent((child) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _blendExtent((child) => child.getMaxIntrinsicHeight(width));

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.constrain(
        _blend((child) => child.getDryLayout(constraints)),
      );

  @override
  double? computeDryBaseline(
    covariant BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final current = lastChild;
    if (current == null) return null;
    final distance = current.getDryBaseline(constraints, baseline);
    if (distance == null) return null;
    final size = getDryLayout(constraints);
    final offset = _alignment
        .resolve(_textDirection)
        .alongOffset(size - current.getDryLayout(constraints) as Offset);
    return distance + offset.dy;
  }

  @override
  void performLayout() {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      child.layout(constraints, parentUsesSize: true);
    }
    size = constraints.constrain(_blend((child) => child.size));
    final alignment = _alignment.resolve(_textDirection);
    for (var child = firstChild; child != null; child = childAfter(child)) {
      (child.parentData! as _ContentHostParentData).offset = alignment
          .alongOffset(size - child.size as Offset);
    }
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final current = lastChild;
    if (current == null) return null;
    final offset = (current.parentData! as _ContentHostParentData).offset;
    final distance = current.getDistanceToActualBaseline(baseline);
    return distance == null ? null : distance + offset.dy;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  bool get _overflows {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final offset = (child.parentData! as _ContentHostParentData).offset;
      if (offset.dx < 0 ||
          offset.dy < 0 ||
          offset.dx + child.size.width > size.width ||
          offset.dy + child.size.height > size.height) {
        return true;
      }
    }
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_clipBehavior == Clip.none || !_overflows) {
      _clip.layer = null;
      defaultPaint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      defaultPaint,
      clipBehavior: _clipBehavior,
      oldLayer: _clip.layer,
    );
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _clipBehavior != Clip.none && _overflows ? Offset.zero & size : null;
}

/// One child of a [MotionContentTransition], the same widget whether it
/// rests, arrives or leaves, so its element and `State` live on as it
/// changes role.
class const _ContentSlot({
  required final ValueListenable<double>? arrival,
  required final ValueListenable<double>? departure,
  required final ContentTransition transition,
  required final MotionHitPolicy hitPolicy,
  required final MotionSemanticsPolicy semanticsPolicy,
  super.key,
  super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderContentSlot createRenderObject(BuildContext context) =>
      _RenderContentSlot(
          arrival: arrival,
          departure: departure,
          transition: transition,
          traits: MotionTraitsOverride.of(context),
          textDirection: Directionality.maybeOf(context),
        )
        ..following = followsMotion(context)
        ..hitPolicy = hitPolicy
        ..semanticsPolicy = semanticsPolicy;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderContentSlot renderObject,
  ) {
    renderObject
      ..arrival = arrival
      ..departure = departure
      ..transition = transition
      ..traits = MotionTraitsOverride.of(context)
      ..textDirection = Directionality.maybeOf(context)
      ..following = followsMotion(context)
      ..hitPolicy = hitPolicy
      ..semanticsPolicy = semanticsPolicy;
  }
}

/// Paints a resting child as it is, with no layer of its own. While the
/// child arrives or leaves it becomes a repaint boundary, as
/// `FadeTransition`'s render object does while it fades, and each frame
/// updates only its composited layer; a leaving child takes no hits and
/// has no semantics.
class _RenderContentSlot({
  required var ValueListenable<double>? _arrival,
  required var ValueListenable<double>? _departure,
  required var ContentTransition _transition,
  required var MotionTraits _traits,
  required var TextDirection? _textDirection,
}) extends RenderProxyBox with RenderMotionFollowMixin, RenderMotionDrawnMixin {
  this {
    _hear();
  }

  void _hear() => motionFollow.hear([
    if (_arrival case final arrival?) (arrival, _moved),
    if (_departure case final departure?) (departure, _moved),
  ]);

  ValueListenable<double>? get arrival => _arrival;
  set arrival(ValueListenable<double>? value) {
    if (identical(value, _arrival)) return;
    _change(() {
      _arrival = value;
      _hear();
    });
  }

  ValueListenable<double>? get departure => _departure;
  set departure(ValueListenable<double>? value) {
    if (identical(value, _departure)) return;
    _change(() {
      _departure = value;
      _hear();
    });
  }

  ContentTransition get transition => _transition;
  set transition(ContentTransition value) {
    if (value == _transition) return;
    _transition = value;
    _worn = null;
    markNeedsCompositedLayerUpdate();
  }

  MotionTraits get traits => _traits;
  set traits(MotionTraits value) {
    if (value == _traits) return;
    _traits = value;
    _worn = null;
    markNeedsCompositedLayerUpdate();
  }

  TextDirection? get textDirection => _textDirection;
  set textDirection(TextDirection? value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsCompositedLayerUpdate();
  }

  void _change(VoidCallback update) {
    final wasMoving = moving;
    update();
    if (child != null && wasMoving != moving) {
      markNeedsCompositingBitsUpdate();
    }
    _worn = null;
    drawnChanged();
  }

  void _moved() {
    _worn = null;
    drawnChanged();
  }

  @override
  bool get isRepaintBoundary => child != null && moving;

  @override
  Iterable<MotionClock> get drawnClocks => clocksOf([?_arrival, ?_departure]);

  // The look worn now, kept until a value or setting changes it.
  MotionPose? _worn;

  MotionPose get _pose => _worn ??= wornDuringChange(
    arriving: switch (_arrival) {
      final arrival? => _transition.poseAt(arrival.value, incoming: true),
      null => null,
    },
    leaving: switch (_departure) {
      final departure? => _transition.poseAt(departure.value, incoming: false),
      null => null,
    },
    traits: _traits,
  );

  @override
  bool get moving => _arrival != null || _departure != null;

  @override
  bool get absent => _departure != null;

  @override
  Matrix4? get drawnTransform => moving
      ? poseTransform(
          _pose,
          size,
          pivot: _transition.alignment,
          textDirection: _textDirection,
        )
      : null;

  @override
  double get drawnOpacity => moving ? _pose.opacity : 1;

  @override
  double get drawnBlur => moving ? _pose.blur : 0;
}
