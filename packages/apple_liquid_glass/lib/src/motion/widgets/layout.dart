import 'package:apple_liquid_glass/src/motion/animation/layout.dart';
import 'package:apple_liquid_glass/src/motion/widgets/drawn.dart';
import 'package:apple_liquid_glass/src/motion/widgets/layout_item.dart';
import 'package:apple_liquid_glass/src/motion/widgets/resolve.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart'
    show LayoutChange, LayoutItem, LayoutMotion, LayoutPlanner;

/// Builds a [MotionLayout]'s layout around its [children], which are the
/// layout's children wrapped for motion.
typedef MotionLayoutBuilder = Widget Function(
  BuildContext context,
  List<Widget> children,
);

/// Animates whatever layout did to its children.
///
/// UIKit: `layoutIfNeeded` inside `UIView.animate`. SwiftUI: a layout under
/// `withAnimation`. Flutter: `AnimatedList`, for any layout and without
/// telling it what changed.
///
/// [layoutBuilder] lays [children] out as any layout does, for example
/// `(context, children) => Column(children: children)`. Each frame, after
/// layout, the layout's [LayoutMotion] hears where layout put the children
/// and moves them as [LayoutMotion.layout] says, on the animation of the
/// frame's transaction (`MotionTransaction.layoutAnimation`): the children
/// that moved slide from where they were drawn to where layout put them,
/// children that arrived enter from the planner's insert pose and children
/// that left stay drawn, leaving into its remove pose. Under a muted
/// `TickerMode` the layout jumps, and its first layout puts every child in
/// place.
///
/// A child is known by its key, or by its type and its place among the
/// unkeyed children of that type. Flex (`Expanded`, `Flexible`, `Spacer`),
/// Stack (`Positioned`) and `CustomMultiChildLayout` (`LayoutId`) parent
/// data work through the wrapping; other parent data does not. A child
/// keeps its laid out size and is drawn centered on its item's rect. The
/// children are drawn where they slide, hit where [hitPolicy] says (by
/// default where layout put them) and read as [semanticsPolicy] says (by
/// default where they are drawn once they rest); a child that left is
/// neither hit nor read. Nothing builds or lays out while children
/// slide. The children move in the layout's own box: a box that moves, as
/// a layout that shrinks around its children under an `Align` does, takes
/// the children that slide and leave with it, so align the children inside
/// [layoutBuilder] instead. No scroll view may sit between the layout and a
/// child, as a `ListView` inside [layoutBuilder] would: a list that scrolls
/// is a `SliverMotionList`. A descendant may draw its child's item itself
/// ([adoptItemOf]), its leave included while [leavingOf] says the child
/// left, and hold that leave until its own ends ([holdLeaveOf]).
///
/// See also:
///
///  * `SliverMotionList`, for a lazy list.
///  * `LayoutMotion`, the motion underneath, without widgets.
///  * `Matched`, for an identity that moves across the tree.
class const MotionLayout({
  /// Lays the wrapped children out.
  required final MotionLayoutBuilder layoutBuilder,

  /// The children, in layout order.
  required final List<Widget> children,

  /// How a change of layout animates when the layout keeps its own motion,
  /// [LayoutPlanner.flip] when null.
  ///
  /// Give this or [motion], not both: a given motion lays out on its own
  /// planner.
  final LayoutPlanner? planner,

  /// The motion the layout drives, kept by an owner that also reads or
  /// leans it; the layout keeps one of its own on [planner] when null.
  final LayoutMotion? motion,

  /// Called with each change of layout, after the planner planned it, in
  /// the frame's resolve phase before paint: it must not rebuild; what it
  /// marks for layout is laid out again in that frame.
  final ValueChanged<LayoutChange>? onLayout,

  /// Where a child takes touches while it slides: by default where layout
  /// put it, as UIKit hit-tests a view's model layer during an animation.
  final MotionHitPolicy hitPolicy = MotionHitPolicy.model,

  /// When accessibility reads a child while it slides: by default once it
  /// rests, where it rests.
  final MotionSemanticsPolicy semanticsPolicy = MotionSemanticsPolicy.atRest,
  super.key,
}) extends StatefulWidget {
  /// Creates a layout that animates its [children].
  this
    : assert(
        motion == null || planner == null,
        "A MotionLayout given a motion lays out on that motion's planner: "
        'give the planner to the motion.',
      );

  /// Where the nearest child of a [MotionLayout] is drawn, in the layout's
  /// coordinates, or null outside one.
  static ValueListenable<LayoutItem>? maybeItemOf(BuildContext context) =>
      LayoutItemScope.of(context);

  /// Tells the probe of the nearest child of a [MotionLayout] that [context]
  /// draws the item itself, as a glass surface takes its frame from the item at
  /// paint: while any descendant adopts it, the probe adds no transform,
  /// opacity or blur of its own, and the adopter moves, fades and scales what
  /// it draws.
  ///
  /// Does nothing outside a [MotionLayout].
  static void adoptItemOf(BuildContext context) {
    LayoutItemScope.of(context, adopt: true);
  }

  /// Whether the nearest child of a [MotionLayout] around [context] has left
  /// the layout and is drawn leaving: from the build that lets it go, which
  /// builds [context] again, until it has gone. False outside a
  /// [MotionLayout], and for a child that a change without animation takes
  /// out at once.
  ///
  /// A descendant that adopts the item ([adoptItemOf]) draws its leave
  /// itself while this is true; the item stays built
  /// until the layout's own leave of it ends, or, while a descendant holds
  /// the leave ([holdLeaveOf]), until that descendant lets it go. A change that
  /// brings it back makes this false again.
  static bool leavingOf(BuildContext context) =>
      LayoutItemScope.leavingOf(context);

  /// Makes [context] hold the leave of the nearest child of a [MotionLayout]
  /// around it, until the returned callback lets it go or [context] goes:
  /// once the child leaves, it stays built and laid out where it left, past
  /// the layout's own leave of it. Call it where [context] may look up an
  /// inherited widget, as `build` and `didChangeDependencies` may.
  ///
  /// The descendant that draws the child's leave itself decides when it is
  /// over, as one that leaves on its own spring does: the layout's leave
  /// timing no longer does. While several descendants hold it, the child
  /// stays until the last one lets go. A change without animation still
  /// takes the child out at once.
  ///
  /// Letting go, at any time, sends a child that has left at once unless
  /// another descendant still holds its leave; one that is there stays, and
  /// its next leave ends on the layout's own timing unless held again. The
  /// callback lets go once, and only the hold of the latest call for
  /// [context]: one from an earlier call does nothing.
  ///
  /// Outside a [MotionLayout] it holds nothing.
  static VoidCallback holdLeaveOf(BuildContext context) =>
      LayoutItemScope.holdLeaveOf(context);

  @override
  State<MotionLayout> createState() => _MotionLayoutState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<LayoutPlanner>(
          'planner',
          planner,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<LayoutMotion>('motion', motion, defaultValue: null),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<LayoutChange>>.has(
          'onLayout',
          onLayout,
        ),
      )
      ..add(
        EnumProperty<MotionHitPolicy>(
          'hitPolicy',
          hitPolicy,
          defaultValue: MotionHitPolicy.model,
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

class _MotionLayoutState()
    extends State<MotionLayout>
    with LayoutMotionOwner<MotionLayout> {
  List<Object> _ids = const [];

  @override
  LayoutMotion? get givenMotion => widget.motion;

  @override
  LayoutPlanner? get givenPlanner => widget.planner;

  @override
  ValueChanged<LayoutChange>? get onLayout => widget.onLayout;

  @override
  void didUpdateWidget(MotionLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    motionUpdated(oldWidget.motion);
  }

  static List<Object> _idsOf(List<Widget> children) {
    final counts = <Type, int>{};
    return [
      for (final child in children)
        child.key ??
            (
              child.runtimeType,
              counts[child.runtimeType] = (counts[child.runtimeType] ?? -1) + 1,
            ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ids = _idsOf(widget.children);
    updateGhosts(_ids, ids.toSet());
    _ids = ids;
    final children = <Widget>[
      for (var i = 0; i < ids.length; i++)
        _probe(ids[i], widget.children[i], ghost: false),
    ];
    final leaving = <Widget>[
      for (final id in ghosts)
        KeyedSubtree(
          key: ObjectKey(entries[id]),
          child: _probe(id, entries[id]!.last!, ghost: true),
        ),
    ];
    return MotionScope(
      motion: motion,
      // The leaving children come first: one that leaves in a second build
      // of the frame (a rebuild in the resolve phase) is taken from the
      // layout while the layout still holds it, which lets it go. Each
      // leaving child has an element of its own around it: one that comes
      // back in a second build of the frame, after the first built it
      // leaving, is taken from that element, which the frame unmounts
      // before it checks its keys, so the host keeps no claim on the key.
      child: _Host(
        state: this,
        children: [
          ...leaving,
          Builder(
            builder: (context) => widget.layoutBuilder(context, children),
          ),
        ],
      ),
    );
  }

  Widget _probe(Object id, Widget child, {required bool ghost}) {
    final entry = entries[id] ??= LayoutItemEntry(motion, id);
    if (!ghost) entry.last = child;
    return LayoutProbe(
      key: entry.key,
      create: _RenderProbe.new,
      motion: motion,
      entry: entry,
      ghost: ghost,
      hitPolicy: widget.hitPolicy,
      semanticsPolicy: widget.semanticsPolicy,
      child: LayoutItemScope(entry: entry, leaving: ghost, child: child),
    );
  }

  void _resolve(_RenderHost host) => place(host, {
    for (final probe in host.probes)
      if (!probe.ghost) probe.id: probe.layoutRect,
  });
}

class const _Host({
  required final _MotionLayoutState state,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderHost createRenderObject(BuildContext context) => _RenderHost(state);

  @override
  void updateRenderObject(BuildContext context, _RenderHost renderObject) {
    renderObject.state = state;
  }
}

class _HostParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderHost(var _MotionLayoutState state)
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _HostParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _HostParentData>,
        MotionResolveHost,
        LayoutProbeHost {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _HostParentData) {
      child.parentData = _HostParentData();
    }
  }

  // The layout's child, after the leaving ones.
  RenderBox? get _main => lastChild;

  Iterable<_RenderProbe> get _ghosts sync* {
    final main = _main;
    var child = firstChild;
    while (child != null && child != main) {
      yield child as _RenderProbe;
      child = childAfter(child);
    }
  }

  @override
  void performLayout() {
    final main = _main;
    if (main == null) {
      size = constraints.smallest;
      return;
    }
    main.layout(constraints, parentUsesSize: true);
    size = main.size;
    for (final ghost in _ghosts) {
      ghost.layout(ghost.lastConstraints ?? constraints.loosen());
      final data = ghost.parentData! as _HostParentData;
      data.offset = state.motion.hostLaidOut(ghost.id)?.topLeft ?? Offset.zero;
    }
    scheduleResolve();
  }

  @override
  void resolve() => state._resolve(this);

  @override
  void paint(PaintingContext context, Offset offset) {
    final main = _main;
    if (main == null) return;
    for (final ghost in _ghosts) {
      final data = ghost.parentData! as _HostParentData;
      context.paintChild(ghost, offset + data.offset);
    }
    context.paintChild(main, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final main = _main;
    return main != null && main.hitTest(result, position: position);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    final main = _main;
    if (main != null) visitor(main);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _main?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _main?.getMaxIntrinsicWidth(height) ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _main?.getMinIntrinsicHeight(width) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _main?.getMaxIntrinsicHeight(width) ?? 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _main?.getDryLayout(constraints) ?? constraints.smallest;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      IterableProperty<Object>('leaving', state.ghosts, ifEmpty: 'none'),
    );
  }
}

class _RenderProbe(super.motion, super.entry, {required super.ghost})
    extends LayoutProbeBox {
  BoxConstraints? lastConstraints;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    final theirs = child?.parentData;
    if (theirs != null) _copy(theirs, parentData);
  }

  @override
  void layout(Constraints constraints, {bool parentUsesSize = false}) {
    super.layout(constraints, parentUsesSize: parentUsesSize);
    lastConstraints = this.constraints;
    host?.scheduleResolve();
  }

  @override
  Rect? get placed => motion.hostLaidOut(id);

  @override
  Size get drawnSize => size;

  /// Where layout put this child, in the host's coordinates.
  @override
  Rect get layoutRect {
    final host = this.host;
    var offset = Offset.zero;
    RenderObject node = this;
    while (!identical(node, host)) {
      assert(
        node is! RenderAbstractViewport,
        'A MotionLayout child sits in a scrolling view inside its layout.',
      );
      final data = node.parentData;
      if (data is BoxParentData) offset += data.offset;
      node = node.parent!;
    }
    return offset & size;
  }

  // The child's parent data (Expanded, Positioned, LayoutId) belongs to the
  // layout that holds this probe: the child gets the probe's kind, which
  // the probe mirrors onto itself. A child that left keeps what it had.
  @override
  void setupParentData(RenderBox child) {
    final mirror = _mirror(parentData);
    final current = child.parentData;
    if (current is BoxParentData &&
        (current.runtimeType == mirror.runtimeType || parent is _RenderHost)) {
      return;
    }
    child.parentData = mirror;
  }

  static BoxParentData _mirror(ParentData? data) {
    for (final kind in _kinds) {
      if (kind.owns(data)) return kind.create();
    }
    return BoxParentData();
  }

  @override
  void markNeedsLayout() {
    final mine = parentData;
    final theirs = child?.parentData;
    if (theirs != null && _copy(theirs, mine)) markParentNeedsLayout();
    super.markNeedsLayout();
  }

  static bool _copy(ParentData from, ParentData? to) {
    for (final kind in _kinds) {
      if (kind.owns(from)) return kind.copyInto(from, to);
    }
    return false;
  }

  static const _kinds = <_ParentDataKind<BoxParentData>>[
    _ParentDataKind<FlexParentData>(FlexParentData.new, _copyFlex),
    _ParentDataKind<StackParentData>(StackParentData.new, _copyStack),
    _ParentDataKind<MultiChildLayoutParentData>(
      MultiChildLayoutParentData.new,
      _copyId,
    ),
  ];

  static bool _copyFlex(FlexParentData a, FlexParentData b) {
    if (a.flex == b.flex && a.fit == b.fit) return false;
    b
      ..flex = a.flex
      ..fit = a.fit;
    return true;
  }

  static bool _copyStack(StackParentData a, StackParentData b) {
    if (a.top == b.top &&
        a.right == b.right &&
        a.bottom == b.bottom &&
        a.left == b.left &&
        a.width == b.width &&
        a.height == b.height) {
      return false;
    }
    b
      ..top = a.top
      ..right = a.right
      ..bottom = a.bottom
      ..left = a.left
      ..width = a.width
      ..height = a.height;
    return true;
  }

  static bool _copyId(
    MultiChildLayoutParentData a,
    MultiChildLayoutParentData b,
  ) {
    if (a.id == b.id) return false;
    b.id = a.id;
    return true;
  }

  @override
  void performLayout() {
    final theirs = child?.parentData;
    if (theirs != null) _copy(theirs, parentData);
    super.performLayout();
  }
}

/// A kind of parent data a layout gives its children, which a probe takes
/// on and copies from its child: what to make and how to copy, where the
/// copy says whether anything changed.
final class const _ParentDataKind<T extends BoxParentData>(
  final T Function() create,
  final bool Function(T from, T to) _copy,
) {
  bool owns(ParentData? data) => data is T;

  bool copyInto(ParentData from, ParentData? to) =>
      from is T && to is T && _copy(from, to);
}
