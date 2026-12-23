import 'package:apple_liquid_glass/src/motion/animation/layout.dart';
import 'package:apple_liquid_glass/src/motion/widgets/drawn.dart';
import 'package:apple_liquid_glass/src/motion/widgets/layout_item.dart';
import 'package:apple_liquid_glass/src/motion/widgets/resolve.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A lazy list that animates whatever a change of its data did to its
/// rows: the sliver counterpart of `MotionLayout`.
///
/// UIKit: `UITableView.performBatchUpdates`. SwiftUI: a `List` under
/// `withAnimation`. Flutter: `SliverAnimatedList`, without telling it what
/// changed.
///
/// [ids] is the order of the whole data; [itemBuilder] builds a row by its
/// id while it is in view. After a change the rows that moved slide from
/// where they were drawn to where the list puts them, rows inserted in view
/// enter from the planner's insert pose, and a row deleted in view stays
/// drawn where it was, taking no room, while it leaves into the remove
/// pose; its element and state live until it has gone. Rows that scroll
/// into view are placed without motion, and changes out of view move
/// nothing. The frame's transaction decides as in `MotionLayout`.
///
/// Rects are in the list's scroll offsets, so a scroll during a change moves
/// the rows together and neither starts nor bends a motion. Rows are drawn
/// where they slide, hit where [hitPolicy] says (by default where the list
/// puts them) and read as [semanticsPolicy] says (by default where they are
/// drawn once they rest); a leaving row is neither hit nor read. A row
/// keeps its laid out size and is drawn centered on its item's rect.
/// `MotionLayout.maybeItemOf`, `MotionLayout.adoptItemOf`,
/// `MotionLayout.leavingOf` and `MotionLayout.holdLeaveOf` work inside a
/// row. The list grows down or right; a reversed axis is not supported.
/// The row of [raised] is drawn above the others, as a row lifted under a
/// finger, and the rows of [lowered] below them, as rows that slide in from
/// under their neighbours.
///
/// See also:
///
///  * `MotionLayout`, for the children of a box.
///  * `LayoutMotion`, the motion underneath.
///  * [SliverAnimatedList], the Flutter counterpart.
class const SliverMotionList({
  /// The rows' ids, in order: the whole data, built or not.
  ///
  /// Give a new list for a change: a list changed in place looks the same as
  /// before, and its change is not animated.
  required final List<Object> ids,

  /// Builds the row of an id.
  required final Widget Function(BuildContext context, Object id) itemBuilder,

  /// How a change animates when the list keeps its own motion,
  /// [LayoutPlanner.flip] when null.
  ///
  /// Give this or [motion], not both: a given motion lays out on its own
  /// planner.
  final LayoutPlanner? planner,

  /// The motion the list drives, kept by an owner that also reads it; the
  /// list keeps one of its own on [planner] when null.
  final LayoutMotion? motion,

  /// Called with each change of the rows in view, after the planner planned
  /// it, in the frame's resolve phase before paint: it must not rebuild;
  /// what it marks for layout is laid out again in that frame.
  final ValueChanged<LayoutChange>? onLayout,

  /// Where a child takes touches while it slides: by default where layout
  /// put it, as UIKit hit-tests a view's model layer during an animation.
  final MotionHitPolicy hitPolicy = MotionHitPolicy.model,

  /// When accessibility reads a child while it slides: by default once it
  /// rests, where it rests.
  final MotionSemanticsPolicy semanticsPolicy = MotionSemanticsPolicy.atRest,

  /// The id of the row drawn above the others, or null to draw them in
  /// order.
  final Object? raised,

  /// The ids of the rows drawn below the others.
  final Set<Object> lowered = const {},
  super.key,
}) extends StatefulWidget {
  /// Creates a list of the rows of [ids].
  this
    : assert(
        motion == null || planner == null,
        "A SliverMotionList given a motion lays out on that motion's "
        'planner: give the planner to the motion.',
      );

  @override
  State<SliverMotionList> createState() => _SliverMotionListState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<Object>('ids', ids, level: DiagnosticLevel.fine))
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
      )
      ..add(DiagnosticsProperty<Object>('raised', raised, defaultValue: null))
      ..add(
        IterableProperty<Object>(
          'lowered',
          lowered,
          defaultValue: const <Object>{},
        ),
      );
  }
}

class _SliverMotionListState()
    extends State<SliverMotionList>
    with LayoutMotionOwner<SliverMotionList> {
  List<Object> _ids = const [];
  List<Object> _order = const [];
  Set<Object> _arrived = const {};
  final Map<Key, int> _indexOf = {};

  @override
  LayoutMotion? get givenMotion => widget.motion;

  @override
  LayoutPlanner? get givenPlanner => widget.planner;

  @override
  ValueChanged<LayoutChange>? get onLayout => widget.onLayout;

  @override
  void didUpdateWidget(SliverMotionList oldWidget) {
    super.didUpdateWidget(oldWidget);
    motionUpdated(oldWidget.motion);
  }

  // A ghost keeps its place after the row that preceded it in the last
  // order, or the order's start.
  List<Object> _merge(List<Object> ids) {
    final order = List<Object>.of(ids);
    for (var i = 0; i < _order.length; i++) {
      final id = _order[i];
      if (!ghosts.contains(id) || order.contains(id)) continue;
      var at = 0;
      for (var j = i - 1; j >= 0; j--) {
        final before = order.indexOf(_order[j]);
        if (before >= 0) {
          at = before + 1;
          break;
        }
      }
      order.insert(at, id);
    }
    return order;
  }

  @override
  Widget build(BuildContext context) {
    final ids = widget.ids;
    final present = ids.toSet();
    updateGhosts(_ids, present);
    _arrived = present.difference(_ids.toSet());
    _ids = ids;
    final order = _order = _merge(ids);
    _indexOf.clear();
    var semantic = 0;
    final semantics = <int?>[];
    for (var i = 0; i < order.length; i++) {
      final id = order[i];
      final entry = entries[id] ??= LayoutItemEntry(motion, id);
      _indexOf[ObjectKey(entry)] = i;
      semantics.add(ghosts.contains(id) ? null : semantic++);
    }
    return MotionScope(
      motion: motion,
      child: _SliverHost(
        state: this,
        raised: widget.raised,
        lowered: widget.lowered,
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) => _probe(context, order[i], semantics[i]),
            childCount: order.length,
            findChildIndexCallback: (key) => _indexOf[key],
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: false,
            addSemanticIndexes: false,
          ),
        ),
      ),
    );
  }

  // A row keeps one shape of widgets whether it leaves or not: a wrapper
  // that came and went with the leave would move the probe to another
  // render parent in the frame it stops being read, which leaves the row's
  // semantics under the parent it left.
  Widget _probe(BuildContext context, Object id, int? semanticIndex) {
    final entry = entries[id]!;
    final ghost = ghosts.contains(id);
    final child = ghost
        ? entry.last ?? const SizedBox.shrink()
        : entry.last = widget.itemBuilder(context, id);
    return _SemanticIndex(
      key: ObjectKey(entry),
      index: semanticIndex,
      child: LayoutProbe(
        key: entry.key,
        create: _RenderProbe.new,
        motion: motion,
        entry: entry,
        ghost: ghost,
        hitPolicy: widget.hitPolicy,
        semanticsPolicy: widget.semanticsPolicy,
        child: LayoutItemScope(entry: entry, leaving: ghost, child: child),
      ),
    );
  }

  void _resolve(_RenderSliverHost host) {
    final rects = <Object, Rect>{
      for (final probe in host.probes)
        if (!probe.ghost && probe.hasSize) probe.id: probe.layoutRect,
    };
    final ghosts = {
      for (final probe in host.probes)
        if (probe.ghost) probe.id,
    };
    final motion = this.motion;
    for (final id in motion.ids.toList()) {
      if (!rects.containsKey(id) && !ghosts.contains(id)) motion.forget(id);
    }
    place(host, rects, arrived: _arrived);
    _arrived = const {};
  }
}

class const _SemanticIndex({
  required final int? index,
  required Widget super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderSemanticIndex createRenderObject(BuildContext context) =>
      _RenderSemanticIndex(index);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSemanticIndex renderObject,
  ) {
    renderObject.index = index;
  }
}

// RenderIndexedSemantics, with no index for a leaving row.
class _RenderSemanticIndex(var int? _index) extends RenderProxyBox {
  int? get index => _index;
  set index(int? value) {
    if (value == _index) return;
    _index = value;
    markNeedsSemanticsUpdate();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (_index case final index?) config.indexInParent = index;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(IntProperty('index', index, ifNull: 'leaving'));
  }
}

class const _SliverHost({
  required final _SliverMotionListState state,
  required final Object? raised,
  required final Set<Object> lowered,
  required Widget sliver,
}) extends SingleChildRenderObjectWidget {
  this : super(child: sliver);

  @override
  _RenderSliverHost createRenderObject(BuildContext context) =>
      _RenderSliverHost(state, raised, lowered);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliverHost renderObject,
  ) {
    renderObject
      ..state = state
      ..raised = raised
      ..lowered = lowered;
  }
}

class _RenderSliverHost(
  var _SliverMotionListState state,
  var Object? _raised,
  var Set<Object> _lowered,
) extends RenderProxySliver with MotionResolveHost, LayoutProbeHost {
  Object? get raised => _raised;
  set raised(Object? value) {
    if (value == _raised) return;
    _raised = value;
    markNeedsPaint();
  }

  Set<Object> get lowered => _lowered;
  set lowered(Set<Object> value) {
    if (setEquals(value, _lowered)) return;
    _lowered = value;
    markNeedsPaint();
  }

  // A row painted again after the list moves its layer above the rows
  // painted before: every row but the lowered ones goes again, in order,
  // when some are lowered, and the raised one goes last.
  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final raised = _raised;
    final lowered = _lowered;
    if (raised == null && lowered.isEmpty) return;
    void again(LayoutProbeBox probe) {
      if (!probe.hasSize || probe.layer?.parent == null) return;
      final at = MatrixUtils.getAsTranslation(probe.getTransformTo(this));
      if (at != null) context.paintChild(probe, offset + at);
    }

    if (lowered.isNotEmpty) {
      final shown = [
        for (final probe in probes)
          if (probe is _RenderProbe &&
              !lowered.contains(probe.id) &&
              probe.id != raised)
            probe,
      ]..sort((a, b) => a._listIndex.compareTo(b._listIndex));
      shown.forEach(again);
    }
    if (raised == null) return;
    for (final probe in probes) {
      if (probe.id == raised && probe is _RenderProbe && !probe.ghost) {
        again(probe);
        return;
      }
    }
  }

  @override
  void performLayout() {
    assert(
      constraints.growthDirection == GrowthDirection.forward &&
          (constraints.axisDirection == AxisDirection.down ||
              constraints.axisDirection == AxisDirection.right),
      'SliverMotionList grows down or right only.',
    );
    super.performLayout();
    scheduleResolve();
  }

  @override
  void resolve() => state._resolve(this);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<Object>('leaving', state.ghosts, ifEmpty: 'none'))
      ..add(DiagnosticsProperty<Object>('raised', _raised, defaultValue: null))
      ..add(IterableProperty<Object>('lowered', _lowered, ifEmpty: 'none'));
  }
}

class _RenderProbe(super.motion, super.entry, {required super.ghost})
    extends LayoutProbeBox {
  BoxConstraints? _lastConstraints;

  // A sliver ghost takes no room and is not read, so its flip lays it out
  // and reads its semantics again.
  @override
  set ghost(bool value) {
    if (value == ghost) return;
    super.ghost = value;
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  bool get _vertical => switch (host) {
    final RenderSliver sliver => sliver.constraints.axis != Axis.horizontal,
    _ => true,
  };

  @override
  void performLayout() {
    final child = this.child;
    if (!ghost) {
      _lastConstraints = constraints;
      super.performLayout();
      host?.scheduleResolve();
      return;
    }
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_lastConstraints ?? constraints, parentUsesSize: true);
    size = constraints.constrain(
      _vertical ? Size(child.size.width, 0) : Size(0, child.size.height),
    );
  }

  int get _listIndex {
    RenderObject? node = this;
    while (node is RenderBox) {
      if (node.parentData case final SliverMultiBoxAdaptorParentData data) {
        return data.index ?? 0;
      }
      node = node.parent;
    }
    return 0;
  }

  /// The child's size: a ghost takes no room but keeps what it drew.
  @override
  Size get drawnSize => child?.size ?? size;

  @override
  Rect? get placed => motion.hostLaidOut(id) == null ? null : layoutRect;

  /// Where the list puts this row, in the list's scroll offsets.
  @override
  Rect get layoutRect {
    var main = 0.0;
    var cross = 0.0;
    RenderObject node = this;
    while (node is RenderBox) {
      final data = node.parentData;
      if (data is SliverMultiBoxAdaptorParentData) {
        main += data.layoutOffset ?? 0;
        break;
      }
      if (data is BoxParentData) {
        main += _vertical ? data.offset.dy : data.offset.dx;
        cross += _vertical ? data.offset.dx : data.offset.dy;
      }
      final parent = node.parent;
      if (parent == null) break;
      node = parent;
    }
    final origin = _vertical ? Offset(cross, main) : Offset(main, cross);
    return origin & drawnSize;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !ghost && super.hitTest(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (!ghost) super.visitChildrenForSemantics(visitor);
  }
}
