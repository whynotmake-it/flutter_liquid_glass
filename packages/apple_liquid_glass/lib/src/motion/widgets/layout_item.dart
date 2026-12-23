import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/layout.dart'
    show LayoutMotionHosting;
import 'package:apple_liquid_glass/src/motion/widgets/drawn.dart';
import 'package:apple_liquid_glass/src/motion/widgets/follow.dart';
import 'package:apple_liquid_glass/src/motion/widgets/resolve.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// One item of a layout host: where it is drawn, which descendants draw it
/// themselves, and which hold its leave.
@internal
final class LayoutItemEntry(
  final LayoutMotion _motion,

  /// The item's key.
  final Object id,
) {
  /// Follows [id] of the motion.
  this : item = _motion.select((m) => m.hostItem(id));

  /// Where the item is drawn.
  final MotionSelection<LayoutItem> item;

  /// The probe's key, which keeps the item's element through moves.
  final GlobalKey key = GlobalKey();

  final Set<Element> _adopters = {};
  final Set<Element> _holders = {};

  /// The probe that draws the item, told when adoption changes.
  RenderObject? probe;

  /// The widget the item last built, which a leaving item keeps.
  Widget? last;

  /// Whether a descendant draws the item itself.
  bool get adopted => _adopters.isNotEmpty;

  /// Records whether [adopter] draws the item.
  void adopt(Element adopter, {required bool adopts}) {
    final was = adopted;
    if (adopts) {
      _adopters.add(adopter);
    } else {
      _adopters.remove(adopter);
    }
    if (adopted != was) probe?.markNeedsCompositedLayerUpdate();
  }

  /// Records whether [holder] holds the item's leave: while any descendant
  /// does, the item stays once it leaves until the last of them ends it.
  void holdLeave(Element holder, {required bool holds}) {
    if (holds) {
      _holders.add(holder);
    } else {
      _holders.remove(holder);
    }
    _motion.holdLeave(id, holds: _holders.isNotEmpty);
  }
}

const Object _adoptsItem = #adopts;
const Object _holdsLeave = #holdsLeave;

/// Hands an item's [entry] to the item's content, and whether it is
/// [leaving].
@internal
class const LayoutItemScope({
  /// The item.
  required final LayoutItemEntry entry,
  required super.child,

  /// Whether the item left the layout and is drawn leaving.
  final bool leaving = false,
  super.key,
}) extends InheritedWidget {
  /// Scopes [child] to [entry].
  this;

  /// The item around [context], or null; with [adopt] the dependent draws
  /// it itself.
  static ValueListenable<LayoutItem>? of(
    BuildContext context, {
    bool adopt = false,
  }) => context
      .dependOnInheritedWidgetOfExactType<LayoutItemScope>(
        aspect: adopt ? _adoptsItem : null,
      )
      ?.entry
      .item;

  /// Whether the item around [context] is leaving, false outside one.
  static bool leavingOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LayoutItemScope>()?.leaving ??
      false;

  // The latest hold of each holder: a callback of an earlier one lets go
  // of nothing.
  static final Expando<Object> _holds = Expando();

  /// Makes [context] hold the leave of the item around it, if any, until
  /// the returned callback lets it go.
  static VoidCallback holdLeaveOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LayoutItemScope>(
      aspect: _holdsLeave,
    );
    if (scope == null) return () {};
    final element = context as Element;
    // The holder may be deactivated by the time it lets go, when it may no
    // longer look up its ancestors; deactivating let go of its hold already.
    final scopeElement = context
        .getElementForInheritedWidgetOfExactType<LayoutItemScope>()!;
    final hold = Object();
    _holds[element] = hold;
    return () {
      if (!identical(_holds[element], hold)) return;
      _holds[element] = null;
      if (!scopeElement.mounted) return;
      if (scopeElement.widget case final LayoutItemScope scope) {
        scope.entry.holdLeave(element, holds: false);
      }
    };
  }

  @override
  bool updateShouldNotify(LayoutItemScope oldWidget) =>
      !identical(oldWidget.entry, entry) || oldWidget.leaving != leaving;

  @override
  InheritedElement createElement() => _LayoutItemScopeElement(this);
}

class _LayoutItemScopeElement(super.widget) extends InheritedElement {
  LayoutItemEntry get _entry => (widget as LayoutItemScope).entry;

  @override
  void updateDependencies(Element dependent, Object? aspect) {
    super.updateDependencies(dependent, aspect);
    if (identical(aspect, _adoptsItem)) _entry.adopt(dependent, adopts: true);
    if (identical(aspect, _holdsLeave)) {
      _entry.holdLeave(dependent, holds: true);
    }
  }

  @override
  void removeDependent(Element dependent) {
    _entry
      ..adopt(dependent, adopts: false)
      ..holdLeave(dependent, holds: false);
    super.removeDependent(dependent);
  }

  @override
  void updated(LayoutItemScope oldWidget) {
    final old = oldWidget.entry;
    if (!identical(old, _entry)) {
      for (final adopter in old._adopters.toList()) {
        old.adopt(adopter, adopts: false);
        _entry.adopt(adopter, adopts: true);
      }
      for (final holder in old._holders.toList()) {
        old.holdLeave(holder, holds: false);
        _entry.holdLeave(holder, holds: true);
      }
    }
    super.updated(oldWidget);
  }
}

/// What `MotionLayout` and `SliverMotionList` keep the same way: the
/// motion (given, or one of their own), the items by id, and the ghosts of
/// items that left while they are still drawn leaving.
@internal
mixin LayoutMotionOwner<W extends StatefulWidget> on State<W> {
  /// The motion the widget was given, or null.
  LayoutMotion? get givenMotion;

  /// The planner of the motion the widget keeps itself, or null for
  /// [LayoutPlanner.flip].
  LayoutPlanner? get givenPlanner;

  LayoutPlanner get _planner => givenPlanner ?? const LayoutPlanner.flip();

  /// Called with each change of layout, in the frame's resolve phase.
  ValueChanged<LayoutChange>? get onLayout;

  /// The items by id, ghosts included.
  final Map<Object, LayoutItemEntry> entries = {};

  /// The ids of items that left and are drawn leaving.
  final Set<Object> ghosts = {};

  bool _muted = false;

  LayoutMotion? _kept;
  final MotionFollow _follow = MotionFollow.widget(following: false);
  bool _hearsGhosts = false;

  /// The motion the widget drives.
  LayoutMotion get motion =>
      givenMotion ??
      (_kept ??= LayoutMotion(
        planner: _planner,
        clock: MotionClockScope.of(context),
      ));

  MotionAnimation? get _animation =>
      _muted ? Spring.immediate : MotionTransaction.layoutAnimation;

  /// Called by each build with the ids of the last build and those it builds:
  /// an id that left stays a ghost, drawn leaving, while the frame animates and
  /// its probe draws it where the host laid it out, and is forgotten otherwise;
  /// an id that came back is no longer a ghost.
  ///
  /// Under a muted `TickerMode` ([followsMotion]) the frame does not animate.
  void updateGhosts(Iterable<Object> last, Set<Object> present) {
    _muted = !followsMotion(context);
    for (final id in last) {
      if (present.contains(id) || ghosts.contains(id)) continue;
      if (entries[id]?.probe != null && motion.keepsLeaving(id, _animation)) {
        ghosts.add(id);
      } else {
        entries.remove(id);
      }
    }
    ghosts.removeAll(present);
    _hearGhosts();
    _follow.following = !_muted;
  }

  /// Hands [rects] to `LayoutMotion.layout` with the frame's layout
  /// animation and, when that changed the items, tells [onLayout] and the
  /// probes of [host]; [arrived] as `LayoutMotion.layout` takes it.
  void place(
    LayoutProbeHost host,
    Map<Object, Rect> rects, {
    Set<Object>? arrived,
  }) {
    final change = motion.layout(
      motion.clock.now,
      rects,
      animation: _animation,
      arrived: arrived,
      delay: _muted ? 0 : MotionTransaction.layoutWait(motion.clock),
    );
    if (change == null) return;
    onLayout?.call(change);
    host.markProbesChanged();
  }

  /// Follows a change of the given motion from [previous].
  void motionUpdated(LayoutMotion? previous) {
    final kept = _kept;
    if (givenMotion == null && kept != null) kept.planner = _planner;
    if (identical(previous, givenMotion)) return;
    entries.clear();
    ghosts.clear();
    _hearsGhosts = false;
    _follow.hear(const []);
  }

  @override
  void initState() {
    super.initState();
    _follow.attach();
  }

  @override
  void dispose() {
    _follow.detach();
    super.dispose();
  }

  // The motion settles its layout after the frame's layout, which a plain
  // listener hears in a frame of its own: it is heard only while ghosts
  // wait to leave, when frames run anyway.
  void _hearGhosts() {
    final hears = ghosts.isNotEmpty;
    if (hears == _hearsGhosts) return;
    _hearsGhosts = hears;
    _follow.hear([
      if (hears) (motion.select((m) => ghosts.where(m.contains).length), _left),
    ]);
  }

  void _left() {
    final gone = ghosts.where((id) => !motion.contains(id)).toList();
    if (gone.isEmpty) return;
    setState(() {
      ghosts.removeAll(gone);
      gone.forEach(entries.remove);
    });
  }
}

/// The render object that hosts the probes of a layout's items and lays
/// its motion out in the resolve phase.
@internal
mixin LayoutProbeHost on MotionResolveHost {
  /// The probes attached under this host.
  final Set<LayoutProbeBox> probes = {};

  /// Marks every probe to draw its item again.
  void markProbesChanged() {
    for (final probe in probes) {
      probe.markNeedsCompositedLayerUpdate();
    }
  }
}

/// The widget of one item of a layout host, which [create] makes the render
/// object of.
@internal
class const LayoutProbe({
  /// Makes the host's kind of probe.
  required final LayoutProbeBox Function(
    LayoutMotion motion,
    LayoutItemEntry entry, {
    required bool ghost,
  })
  create,

  /// The motion that places the item.
  required final LayoutMotion motion,

  /// The item.
  required final LayoutItemEntry entry,

  /// Whether the item left and is drawn leaving.
  required final bool ghost,

  /// Where the item takes touches while it slides.
  required final MotionHitPolicy hitPolicy,

  /// When accessibility reads the item while it slides.
  required final MotionSemanticsPolicy semanticsPolicy,
  required Widget super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Draws the item [entry] of [motion] around [child].
  this;

  @override
  LayoutProbeBox createRenderObject(BuildContext context) =>
      create(motion, entry, ghost: ghost)
        ..hitPolicy = hitPolicy
        ..semanticsPolicy = semanticsPolicy;

  @override
  void updateRenderObject(BuildContext context, LayoutProbeBox renderObject) {
    renderObject
      ..motion = motion
      ..entry = entry
      ..ghost = ghost
      ..hitPolicy = hitPolicy
      ..semanticsPolicy = semanticsPolicy;
  }
}

/// The render object of one item of a layout host: it draws the item
/// where its motion puts it, through one composited layer, unless a
/// descendant draws the item itself.
@internal
abstract class LayoutProbeBox(
  /// The motion that places the item.
  var LayoutMotion motion,
  var LayoutItemEntry _entry, {

  /// Whether the item left and is drawn leaving.
  required var bool ghost,
}) extends RenderProxyBox with RenderMotionDrawnMixin {
  /// Draws the item [entry] of [motion].
  this;

  /// The item.
  LayoutItemEntry get entry => _entry;
  set entry(LayoutItemEntry value) {
    if (identical(value, _entry)) return;
    _unfollow();
    _entry = value;
    _follow();
    drawnChanged();
  }

  LayoutProbeHost? _host;

  /// The host this probe is attached under, or null.
  @protected
  LayoutProbeHost? get host => _host;

  /// The item's key.
  Object get id => _entry.id;

  /// Whether the probe draws the item: no descendant adopted it.
  bool get _drawsItem => !_entry.adopted;

  /// Where the host's layout puts the item, in the rects the host lays its
  /// motion out in.
  Rect get layoutRect;

  /// The rect the item's drawn rect is placed against, or null while the
  /// motion has not laid the item out.
  @protected
  Rect? get placed;

  /// The size the item's content is drawn at.
  @protected
  Size get drawnSize;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    var ancestor = parent;
    while (ancestor != null && ancestor is! LayoutProbeHost) {
      ancestor = ancestor.parent;
    }
    _host = ancestor as LayoutProbeHost?;
    _host?.probes.add(this);
    _follow();
  }

  @override
  void detach() {
    _unfollow();
    _host?.probes.remove(this);
    _host = null;
    super.detach();
  }

  void _follow() {
    if (!attached) return;
    _entry.item.addRenderListener(_itemChanged);
    _entry.probe = this;
  }

  void _unfollow() {
    _entry.item.removeRenderListener(_itemChanged);
    if (identical(_entry.probe, this)) _entry.probe = null;
  }

  void _itemChanged() {
    if (_drawsItem || !moving) drawnChanged();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  bool get moving => !motion.itemRests(id);

  /// The move, scale and turn the item's motion gives the child, or null
  /// at identity or while a descendant draws the item.
  @override
  Matrix4? get drawnTransform {
    if (!_drawsItem || !hasSize) return null;
    final placed = this.placed;
    if (placed == null) return null;
    final item = _entry.item.value;
    return poseTransform(
      item.pose,
      drawnSize,
      shift: item.rect.center - placed.center,
    );
  }

  @override
  Iterable<MotionClock> get drawnClocks => [
    if (_drawsItem) _entry.item.clock,
  ];

  // The child is drawn centered on the item's rect: the mask moves by the
  // child's corner into its coordinates.
  @override
  RRect? get drawnClip {
    final mask = _drawsItem ? _entry.item.value.mask : null;
    if (mask == null) return null;
    return RRect.fromRectAndRadius(
      mask.shift(drawnSize.center(Offset.zero) - _entry.item.value.rect.center),
      Radius.zero,
    );
  }

  @override
  RRect? get modelClip => null;

  @override
  double get drawnOpacity => _drawsItem ? _entry.item.value.pose.opacity : 1;

  @override
  double get drawnBlur => _drawsItem ? _entry.item.value.pose.blur : 0;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Object>('id', id))
      ..add(FlagProperty('ghost', value: ghost, ifTrue: 'leaving'))
      ..add(
        FlagProperty(
          'adopted',
          value: _entry.adopted,
          ifTrue: 'drawn by a descendant',
        ),
      );
  }
}
