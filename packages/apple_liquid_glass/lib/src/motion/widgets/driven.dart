import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/tracker.dart';
import 'package:apple_liquid_glass/src/motion/widgets/follow.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Drives any chain of single-child render-object widgets from motion
/// values without building.
///
/// UIKit: setting layer properties every frame. SwiftUI: an `Animatable`
/// modifier. Flutter: `AnimatedBuilder` without the build.
///
/// [template] returns the chain, such as `Padding(padding: ..., child:
/// ClipRRect(borderRadius: ...))`, whose innermost child is null; [child]
/// goes there. Its render objects are made once. Whenever the motion
/// values [template] reads change, each level updates its render object
/// before paint, so a frame costs what the changed properties cost (a
/// paint or a layout), never a build. A layout property that the frame's
/// resolve phase changes, such as one read from a `MotionLayout` child's
/// place or from a `MotionMeasure`, is laid out again in that frame. As its
/// motion values move, the chain keeps its shape: the same widget types at
/// the same depths. A MotionDriven rebuilt with a template of another
/// shape, as a renderer's fill is when the renderer changes, makes its
/// chain and its [child] anew. Under a muted `TickerMode` it stops
/// following.
///
/// See also:
///
///  * `MotionTransition`, for looks that only the composited layer changes.
///  * `MotionLayout`, for layout changes.
///  * [AnimatedBuilder], which rebuilds on every tick.
class const MotionDriven({
  /// Returns the chain of single-child render-object widgets to drive.
  required final SingleChildRenderObjectWidget Function() template,

  /// The widget inside the chain.
  final Widget? child,
  super.key,
}) extends StatelessWidget {
  /// Creates a driven chain around [child].
  this;

  @override
  Widget build(BuildContext context) => _MotionChain(
    key: _ChainShape([
      for (final level in _MotionDrivenElement._widgets(
        ReadTracker.untracked(template),
      ))
        level.runtimeType,
    ]),
    template: template,
    child: child,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      ObjectFlagProperty<SingleChildRenderObjectWidget Function()>.has(
        'template',
        template,
      ),
    );
  }
}

// The widget types of a chain, top first: a chain of another shape is
// another element, whose render objects are made for it.
final class const _ChainShape(final List<Type> _types) extends LocalKey {
  @override
  bool operator ==(Object other) =>
      other is _ChainShape && listEquals(other._types, _types);

  @override
  int get hashCode => Object.hashAll(_types);
}

class const _MotionChain({
  required final SingleChildRenderObjectWidget Function() template,
  final Widget? child,
  super.key,
}) extends RenderObjectWidget {
  @override
  RenderObjectElement createElement() => _MotionDrivenElement(this);

  // The chain's widgets are never mounted: this widget stands for them, and
  // makes and updates their render objects as their own elements would.
  static RenderObject _make(RenderObjectWidget level, BuildContext context) =>
      level.createRenderObject(context);

  static void _update(
    RenderObjectWidget level,
    BuildContext context,
    RenderObject renderObject,
  ) => level.updateRenderObject(context, renderObject);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      (context as _MotionDrivenElement)._create();

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (context as _MotionDrivenElement)._apply();
}

class _MotionDrivenElement(_MotionChain super.widget)
    extends RenderObjectElement {
  late MotionSelection<SingleChildRenderObjectWidget> _chain = MotionSelection(
    (widget as _MotionChain).template,
    clock: MotionClockScope.of(this),
  );
  final List<RenderObjectWithChildMixin<RenderObject>> _levels = [];
  List<Type> _shape = const [];
  Element? _child;
  final MotionFollow _follow = MotionFollow.render(following: false);

  RenderObject _create() {
    final levels = _widgets(_chain.value);
    for (final level in levels) {
      final renderObject = _MotionChain._make(level, this);
      if (renderObject is! RenderObjectWithChildMixin<RenderObject>) {
        throw FlutterError(
          '${level.runtimeType} makes a ${renderObject.runtimeType}, which '
          'cannot hold the rest of a MotionDriven chain.\n'
          'Each widget of a MotionDriven template makes a render object '
          'that holds one child.',
        );
      }
      if (_levels.isNotEmpty) _levels.last.child = renderObject;
      _levels.add(renderObject);
    }
    _shape = [for (final level in levels) level.runtimeType];
    return _levels.first as RenderObject;
  }

  void _apply() {
    final levels = _widgets(_chain.value);
    var same = levels.length == _shape.length;
    for (var i = 0; same && i < levels.length; i++) {
      same = levels[i].runtimeType == _shape[i];
    }
    if (!same) {
      throw FlutterError(
        'A MotionDriven template changed its shape from '
        '${_shape.join(' > ')} to '
        '${levels.map((level) => level.runtimeType).join(' > ')}.\n'
        'A MotionDriven makes its render objects as it builds, so as its '
        'motion values move its template returns the same widget types at '
        'the same depths. Rebuild it to change the shape of its chain.',
      );
    }
    for (var i = 0; i < levels.length; i++) {
      _MotionChain._update(levels[i], this, _levels[i] as RenderObject);
    }
  }

  static List<SingleChildRenderObjectWidget> _widgets(
    SingleChildRenderObjectWidget top,
  ) {
    final levels = <SingleChildRenderObjectWidget>[];
    Widget? level = top;
    while (level != null) {
      if (level is! SingleChildRenderObjectWidget) {
        throw FlutterError(
          'A MotionDriven template holds a ${level.runtimeType}.\n'
          'A MotionDriven template chains single-child render-object '
          'widgets only.',
        );
      }
      levels.add(level);
      level = level.child;
    }
    return levels;
  }

  @override
  void mount(Element? parent, Object? newSlot) {
    super.mount(parent, newSlot);
    _follow
      ..hear([(_chain, _apply)])
      ..following = followsMotion(this)
      ..attach();
    _child = updateChild(_child, (widget as _MotionChain).child, null);
  }

  @override
  void update(_MotionChain newWidget) {
    _chain = MotionSelection(
      newWidget.template,
      clock: MotionClockScope.of(this),
    );
    _follow.hear([(_chain, _apply)]);
    super.update(newWidget);
    _child = updateChild(_child, newWidget.child, null);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow.following = followsMotion(this);
  }

  @override
  void unmount() {
    _follow.detach();
    final inner = _levels.skip(1).toList();
    super.unmount();
    // The framework disposes the top of the chain, which has an element;
    // the levels below it have none.
    for (final level in inner) {
      (level as RenderObject).dispose();
    }
  }

  @override
  void visitChildren(ElementVisitor visitor) {
    final child = _child;
    if (child != null) visitor(child);
  }

  @override
  void forgetChild(Element child) {
    assert(child == _child, 'Only the child of a MotionDriven is forgotten.');
    _child = null;
    super.forgetChild(child);
  }

  @override
  void insertRenderObjectChild(RenderObject child, Object? slot) {
    _levels.last.child = child;
  }

  @override
  void moveRenderObjectChild(
    RenderObject child,
    Object? oldSlot,
    Object? newSlot,
  ) {
    assert(false, 'A MotionDriven child never moves.');
  }

  @override
  void removeRenderObjectChild(RenderObject child, Object? slot) {
    _levels.last.child = null;
  }
}
