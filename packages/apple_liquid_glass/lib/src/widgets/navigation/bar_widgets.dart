part of 'bar.dart';

// Keeps an island that leaves built while it leaves, on the bar's own
// transitions and not the frame's. One that arrives stands where it is laid
// out at once: the container shows its glass, and a fade of its own would
// keep the bar moving after it is built.
final class const _BarIslandsPlanner() extends LayoutPlanner {
  static const _flip = LayoutPlanner.flip();

  @override
  MotionAnimation get animation => GlassContainerVariant.toolbar.spring;

  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) => {
    for (final MapEntry(:key, :value) in _flip.plan(change).entries)
      key: change.entries[key] is LayoutEntering ? const LayoutPlan() : value,
  };
}

class const _BackIntent() extends Intent;

// Runs the page's back while it has one: a page's own key, whether or not
// its bar draws the back button.
class _GoBack(final _GlassBarSlotState _slot) extends Action<_BackIntent> {
  @override
  bool isEnabled(_BackIntent intent) => _slot.widget.link.back != null;

  @override
  void invoke(_BackIntent intent) => _slot.widget.link.back?.call();
}

// The key that goes back from a glass page on [platform], as its back
// button does: command-[ on iOS and macOS, alt-left elsewhere, as browsers
// bind back on each.
SingleActivator _backKeyFor(TargetPlatform platform) => switch (platform) {
  TargetPlatform.iOS || TargetPlatform.macOS => const SingleActivator(
    LogicalKeyboardKey.bracketLeft,
    meta: true,
    includeRepeats: false,
  ),
  _ => const SingleActivator(
    LogicalKeyboardKey.arrowLeft,
    alt: true,
    includeRepeats: false,
  ),
};

class const _LinkScope({
  required final GlassPageBarLink? link,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_LinkScope oldWidget) => false;
}

/// Gives the bars under it bars of their own, which draw in their own box
/// as bars outside any glass page route do, apart from the bars of the
/// page around them: for a column of a page that has bars of its own.
@internal
class const GlassOwnBars({
  /// The content whose bars are its own.
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  /// Gives the bars of [child] bars of their own.
  this;

  @override
  Widget build(BuildContext context) => _LinkScope(link: null, child: child);
}

/// The z-slot a glass page route gives its navigator's bars: two
/// [OverlayPortal]s around the page's content, whose overlay children are
/// the navigation bar's view and the toolbar's while the page is the
/// host's painter.
///
/// The overlay children paint right above the route's page and below every
/// later route, inherit the route's themes, direction and media query,
/// and are neither painted nor hit while the route is offstage. They sit
/// outside the page's card and swipe: the bars stay while the page moves.
/// A screen reader reads the navigation bar, then the page, then the
/// toolbar, as VoiceOver reads a UIKit page. An overlay child is read as a
/// child of its portal's node, by where it stands: the navigation bar's
/// stands over the bar's band alone, so it is read before the page beside
/// it, and the toolbar's is read inside the page's node, after the page.
@internal
class const GlassBarSlot({
  /// The page's link.
  required final GlassPageBarLink link,

  /// The page's content.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Gives [link]'s page a slot around [child].
  this;

  @override
  State<GlassBarSlot> createState() => _GlassBarSlotState();
}

class _GlassBarSlotState() extends State<GlassBarSlot> {
  final _portal = OverlayPortalController();
  final _toolbarPortal = OverlayPortalController();
  ValueListenable<GlassPageBarLink?>? _painter;
  late final _back = _GoBack(this);

  @override
  void initState() {
    super.initState();
    _portal.show();
    _toolbarPortal.show();
    _follow();
  }

  @override
  void didUpdateWidget(GlassBarSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.link.host, widget.link.host)) _follow();
  }

  @override
  void dispose() {
    _painter?.removeListener(_painted);
    super.dispose();
  }

  void _follow() {
    _painter?.removeListener(_painted);
    _painter = widget.link.host.painter;
    _painter!.addListener(_painted);
  }

  // Another page's slot takes the bars, or this one does: a page's event,
  // not a frame of motion.
  void _painted() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final link = widget.link;
    final host = link.host;
    Widget bar(GlassBarKind kind, GlobalKey key) =>
        identical(host.painter.value, link)
        ? _MovingSemantics(
            key: key,
            child: GlassBarView(host: host, kind: kind),
          )
        : const SizedBox.shrink();
    // A portal reads its overlay child as a child of its own child's node,
    // ordered by where they stand, and each overlay child covers the whole
    // screen: the page's node starts at the bar's row, under the status bar,
    // so the navigation bar comes before it, and ends a point short of the
    // bottom, so the toolbar comes after it.
    return ScopeCommands(
      shortcuts: {_backKeyFor(defaultTargetPlatform): const _BackIntent()},
      actions: {_BackIntent: _back},
      child: _LinkScope(
        link: link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (context) =>
              bar(GlassBarKind.navigation, host.viewKey),
          child: _PageSemantics(
            top: math.max(1, BarRoom.rowTopOf(context)),
            child: OverlayPortal(
              controller: _toolbarPortal,
              overlayChildBuilder: (context) =>
                  bar(GlassBarKind.toolbar, host.toolbarViewKey),
              child: _PageSemantics(bottom: 1, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds the semantics of a bar anew in each page's slot.
///
/// A bar that moves into a page under a dialog moves out of the semantics
/// tree, and the framework goes on placing its nodes by the slot they left,
/// which fails its own assertion.
class const _MovingSemantics({required super.child, super.key})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderMovingSemantics createRenderObject(BuildContext context) =>
      _RenderMovingSemantics();
}

class _RenderMovingSemantics() extends RenderProxyBox {
  @override
  void detach() {
    super.detach();
    clearSemantics();
  }
}

/// The node of a page under its bars, [top] points short of its box's top
/// and [bottom] short of its bottom.
class const _PageSemantics({
  required super.child,
  final double top = 0,
  final double bottom = 0,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderPageSemantics createRenderObject(BuildContext context) =>
      _RenderPageSemantics(top: top, bottom: bottom);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPageSemantics renderObject,
  ) => renderObject
    ..top = top
    ..bottom = bottom;
}

class _RenderPageSemantics({
  required var double _top,
  required var double _bottom,
}) extends RenderProxyBox {
  double get top => _top;
  set top(double value) {
    if (value == _top) return;
    _top = value;
    markNeedsSemanticsUpdate();
  }

  double get bottom => _bottom;
  set bottom(double value) {
    if (value == _bottom) return;
    _bottom = value;
    markNeedsSemanticsUpdate();
  }

  @override
  Rect get semanticBounds {
    final top = math.min(_top, size.height);
    return Rect.fromLTRB(
      0,
      top,
      size.width,
      math.max(top, size.height - _bottom),
    );
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..explicitChildNodes = true;
  }
}

/// The bars of [host]: the navigation bar's row under the status bar and
/// the toolbar's row 28 points above the screen's bottom (24 in a window
/// compact in height), under a keyboard as a [GlassToolbar] stands, each
/// with its capsules and their buttons; with [only], that bar alone,
/// filling the box it is given.
///
/// Each bar builds in a [LayoutBuilder], so a page that declares while it
/// builds reaches it in the same frame.
@internal
class const GlassBarView({
  /// The bars.
  required final GlassBarHost host,

  /// The one bar to draw in the given box, or null for both in their
  /// places on the screen.
  final GlassBarKind? only,

  /// Where [only]'s items stand from the box's sides ([BarRoom.sidesOf]).
  final BarSides? sides,

  /// The one bar to draw in its place on the screen, or null for both.
  final GlassBarKind? kind,

  /// The space between a toolbar drawn alone ([only]) and the bottom of its
  /// box.
  final double bottom = 0,
  super.key,
}) extends StatelessWidget {
  /// Creates the view of [host].
  this : assert(only == null || sides != null, 'One bar needs its sides');

  @override
  Widget build(BuildContext context) {
    final only = this.only;
    if (only != null) {
      final bar = host._bars[only]!;
      final sides = this.sides!;
      final inset = glassBarSideInsetOf(context, bar.kind);
      return Padding(
        padding: EdgeInsets.only(
          left: sides.left - inset,
          right: sides.right - inset,
        ),
        child: _Band(bar: bar, bottom: this.bottom),
      );
    }
    final navigation = host._bars[GlassBarKind.navigation]!;
    final toolbar = host._bars[GlassBarKind.toolbar]!;
    final (:top, sides: row) = BarRoom.navigationRowOf(context);
    final bottom = BarRoom.sidesOf(context, inset: toolbar.sideInset);
    final kind = this.kind;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (kind != GlassBarKind.toolbar)
          Positioned(
            top: top,
            left: row.left - BarRoom.navigationInsetOf(context),
            right: row.right - BarRoom.navigationInsetOf(context),
            height: GlassNavigationBar.heightOf(context),
            child: _Aside(
              slide: host.slide,
              rise: host.rise,
              child: _Band(bar: navigation),
            ),
          ),
        if (kind != GlassBarKind.navigation)
          Positioned(
            bottom: 0,
            left: bottom.left - toolbar.sideInset,
            right: bottom.right - toolbar.sideInset,
            child: _Band(
              bar: toolbar,
              bottom: BarRoom.bottomOf(
                context,
                inset: GlassToolbar.bottomInsetOf(context),
              ),
            ),
          ),
      ],
    );
  }
}

/// Cuts off what moves above the clipped box's top, and nothing below: a
/// pulled large title still follows the content down.
@internal
class const BelowTop() extends CustomClipper<Rect> {
  /// Creates the clipper.
  this;

  @override
  Rect getClip(Size size) => const Rect.fromLTRB(-100000, 0, 100000, 100000);

  @override
  bool shouldReclip(BelowTop oldClipper) => false;
}

// One bar's row: its glass and its buttons, rebuilt during its layout. It
// owns the zones of the bar's items while it shows them. A toolbar's stands
// [bottom] above the bottom of its box.
class const _Band({required final _Bar bar, final double bottom = 0})
    extends StatefulWidget {
  @override
  State<_Band> createState() => _BandState();
}

class _BandState() extends State<_Band> {
  final _zones = InputZonesController<Object>();

  _Bar get bar => widget.bar;

  @override
  void initState() {
    super.initState();
    bar.zones = _zones;
  }

  @override
  void didUpdateWidget(_Band oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.bar, bar)) return;
    oldWidget.bar.letGo(_zones);
    bar.zones = _zones;
    _islands = _islandsOf(bar);
  }

  // The bar's islands, the same widget while the bar is: the band's
  // builds leave them as they are, and the bar builds them again itself
  // once it has measured, once a frame ([_Bar.islandsView]).
  late Widget _islands = _islandsOf(bar);

  static Widget _islandsOf(_Bar bar) => _MarkedBuilder(
    build: (context) {
      bar.islandsView = context as Element;
      return _BarIslands(bar: bar);
    },
  );

  @override
  void dispose() {
    bar.letGo(_zones);
    _zones.dispose();
    super.dispose();
  }

  InputZone<Object> _zoneOf(BuildContext context, Object id, _Button button) {
    final input = bar.inputOf(id);
    final item = button.item;
    final action = _actionOf(button);
    final menu = action.menu != null;
    input.onPressed = action.onPressed;
    final hold = menu && action.onPressed != null;
    final selected = item is GlassBarButton && item.selected;
    input.follow(
      item is GlassBarButton ? item.statesController : null,
      _zones,
      enabled: action.enabled,
      selected: selected,
    );
    input.zoomFrom(bar, item is GlassBarButton ? item.zoomSource : null);
    return InputZone<Object>(
      id: id,
      interactions: menu ? input.menuSource : input.press,
      enabled: action.enabled,
      states: {if (selected) WidgetState.selected},
      focusNode: item is GlassBarButton ? item.focusNode : null,
      reach: glassButtonReach,
      semantics: SemanticsProperties(
        label: switch (button.back) {
          final back? => back.labelIn(context),
          null => _labelOf(item!),
        },
        value: switch (item) {
          GlassBarButton(badge: final GlassBadge badge) => badge.semanticsValue(
            context,
          ),
          _ => null,
        },
        selected: switch (item) {
          GlassBarButton(selected: true) => true,
          _ => null,
        },
        button: true,
        expanded: menu ? bar.menuShows(id) : null,
        onLongPress: hold ? input.menu.open : null,
      ),
    );
  }

  // An item's title, as UIKit's: what screen readers say and its overflow
  // row shows, the label's text even where the icon is what the bar draws.
  static String? _labelOf(GlassBarItem item) => switch (item) {
    GlassBarButton(:final semanticLabel, :final label, :final icon) =>
      semanticLabel ?? glassLabelTextOf(label) ?? glassLabelTextOf(icon),
    GlassBarCustomItem() || GlassBarSearchItem() => null,
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      bar.view = context as Element;
      final localizations = GlassLocalizations.of(context);
      bar.moreLabel = localizations.moreLabel;
      bar.closeLabel = localizations.closeButtonLabel;
      final roster = bar.roster();
      bar.keepInputs(roster.keys);
      final items = InputZones<Object>(
        // An item no page declares any more is leaving: it gets no zone,
        // which also keeps a hidden zone's stale semantics out of a bar
        // that moves to another route's overlay. Custom content and a
        // search field take their own input.
        zones: [
          for (final MapEntry(key: id, value: button) in roster.entries)
            if (button.item case GlassBarButton() || null
                when bar.measuredIds.contains(id))
              _zoneOf(context, id, button),
        ],
        frameOf: bar.zoneFrameOf,
        frames: bar.frames,
        controller: _zones,
        excludeChildSemantics: false,
        child: _BarItems(
          bar: bar,
          zones: _zones,
          bottomInset: widget.bottom,
          children: [
            for (final MapEntry(key: id, value: button) in roster.entries)
              _BarItem(
                key: ValueKey(id),
                bar: bar,
                zones: _zones,
                id: id,
                button: button,
              ),
          ],
        ),
      );
      final band = Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [_islands, items],
      );
      final view = GlassTraitsPlace(
        traits: bar.look?.traits ?? GlassTraits.of(context),
        child: MotionScope(
          motion: bar.motion,
          child: RepaintBoundary(
            child: switch (bar.fade) {
              final fade? => MotionTransition(opacity: fade, child: band),
              null => band,
            },
          ),
        ),
      );
      if (bar.kind != GlassBarKind.toolbar) return view;
      final reach = MediaQuery.sizeOf(context).height;
      if (reach != bar.reach) {
        bar.reach = reach;
        bar._raised();
      }
      // A toolbar's band is as tall as the capsules of the look it wears,
      // which a page's new look changes with no build of the view, and
      // reaches as far as its search stands away ([_Bar.raise]).
      return Padding(
        padding: EdgeInsets.only(
          bottom: math.max(0, widget.bottom - bar.sink),
        ),
        child: SizedBox(
          height: bar.raise + bar.metrics.capsuleHeight + bar.sink,
          child: view,
        ),
      );
    },
  );
}

// Builds its child in layout as a [LayoutBuilder] does, though only when
// marked: a new size alone builds nothing, so past the frame it comes in,
// the bar, which marks it in its items' resolve phase, builds it at most
// once a frame.
class const _MarkedBuilder({
  required final Widget Function(BuildContext context) build,
}) extends AbstractLayoutBuilder<void> {
  @override
  Widget Function(BuildContext context, void _) get builder =>
      (context, _) => build(context);

  @override
  _RenderMarkedBuilder createRenderObject(BuildContext context) =>
      _RenderMarkedBuilder();
}

class _RenderMarkedBuilder()
    extends RenderProxyBox
    with
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<void, RenderBox> {
  @override
  void get layoutInfo {}

  @override
  void performLayout() {
    runLayoutCallback();
    super.performLayout();
  }
}

// The navigation bar a width aside by [slide] while a page that hides it
// comes or goes, and [rise] points above its place while the toolbar's
// search has it out of the way.
class const _Aside({
  required final ValueListenable<double> slide,
  required final ValueListenable<double> rise,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderAside createRenderObject(BuildContext context) =>
      _RenderAside(slide, rise, rtl: context.isRightToLeft);

  @override
  void updateRenderObject(BuildContext context, _RenderAside renderObject) {
    renderObject.slide = slide;
    renderObject.rise = rise;
    renderObject.rtl = context.isRightToLeft;
  }
}

class _RenderAside(
  var ValueListenable<double> _slide,
  var ValueListenable<double> _rise, {
  required var bool _rtl,
}) extends RenderProxyBox {
  ValueListenable<double> get rise => _rise;
  set rise(ValueListenable<double> value) {
    if (identical(value, _rise)) return;
    if (attached) {
      _rise.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _rise = value;
    markNeedsPaint();
  }

  ValueListenable<double> get slide => _slide;
  set slide(ValueListenable<double> value) {
    if (identical(value, _slide)) return;
    if (attached) {
      _slide.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _slide = value;
    markNeedsPaint();
  }

  bool get rtl => _rtl;
  set rtl(bool value) {
    if (value == _rtl) return;
    _rtl = value;
    markNeedsPaint();
  }

  final _offset = LayerHandle<OffsetLayer>();

  Offset get _shift =>
      Offset(_slide.value * size.width * (_rtl ? -1 : 1), _rise.value);

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _slide.addListener(markNeedsPaint);
    _rise.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _slide.removeListener(markNeedsPaint);
    _rise.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _offset.layer = null;
    super.dispose();
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(_shift.dx, _shift.dy, 0, 1);

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _shift,
        position: position,
        hitTest: (result, local) => super.hitTest(result, position: local),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    final shift = _shift;
    if (shift == Offset.zero) {
      _offset.layer = null;
      super.paint(context, offset);
      return;
    }
    final layer = _offset.layer ??= OffsetLayer();
    layer.offset = offset + shift;
    context.pushLayer(layer, super.paint, Offset.zero);
  }
}

/// How close glass items come before they fuse: the spacing of the glass
/// container a bar's capsules share, constant through item changes.
///
/// Measured on an iPhone 16 Pro and the iOS simulator (bars passport,
/// "Container spacing").
const double _fusion = 12;

/// The bar's glass as an app draws it: one container of the toolbar
/// variant over the bar's box, an island per item that draws glass at its
/// slice of its capsule, and a union per capsule. The items draw above, on
/// the bar's own layer, carried by each island's lift.
class const _BarIslands({required final _Bar bar}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (bar.islandsCarry != Offset.zero) {
      bar.islands.carry(bar.islandsCarry);
      bar.islandsCarry = Offset.zero;
    }
    bar.carryWidened();
    final placed = [
      for (final capsule in bar.islandLayout)
        if (!bar.bare.contains(capsule.id))
          for (final (item, slice) in _slicesOf(capsule))
            if (!bar.inHeldCapsule(item))
              (
                capsule,
                (bar.islandsEpoch, capsule.segment, item),
                item,
                slice,
                bar.islandIdentityOf(capsule, item),
              ),
    ];
    return IgnorePointer(
      child: GlassContainer(
        spacing: _fusion,
        variant: GlassContainerVariant.toolbar,
        controller: bar.islands,
        child: MotionLayout(
          planner: const _BarIslandsPlanner(),
          layoutBuilder: (context, children) => CustomMultiChildLayout(
            delegate: _SliceLayout({
              for (final (_, id, _, slice, _) in placed)
                id: slice.shift(Offset(0, bar.rowTop)),
            }),
            children: children,
          ),
          children: [
            for (final (capsule, id, item, _, (identity, namespace)) in placed)
              LayoutId(
                key: ValueKey(id),
                id: id,
                child: _Lean(
                  bar: bar,
                  item: item,
                  child: GlassIsland(
                    id: identity,
                    namespace: namespace,
                    union: _CapsuleUnion(
                      bar.islandsEpoch,
                      bar.motion.capsuleOf(item)?.id ?? capsule.id,
                      capsule.segment,
                    ),
                    glass: bar.glassOf(context, capsule.id, item),
                    controller: bar.inputOf(item).island,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The union the islands of a capsule draw: the capsule's id, in the bar's
/// generation of islands.
@immutable
class const _CapsuleUnion(
  final int epoch,
  final Object id,

  /// The end of the bar the capsule stands at, which its body keeps to as it
  /// leaves; no part of which union it is.
  final Object? segment,
) {
  @override
  bool operator ==(Object other) =>
      other is _CapsuleUnion && other.epoch == epoch && other.id == id;

  @override
  int get hashCode => Object.hash(epoch, id);
}

/// Each item's box in [capsule]: the capsule cut halfway between its items,
/// so the boxes together are the capsule.
List<(Object, Rect)> _slicesOf(GlassBarCapsuleLayout capsule) {
  final items = [...capsule.items]
    ..sort((a, b) => a.rect.left.compareTo(b.rect.left));
  final rect = capsule.rect;
  return [
    for (var k = 0; k < items.length; k++)
      (
        items[k].id,
        Rect.fromLTRB(
          k == 0
              ? rect.left
              : (items[k - 1].rect.right + items[k].rect.left) / 2,
          rect.top,
          k == items.length - 1
              ? rect.right
              : (items[k].rect.right + items[k + 1].rect.left) / 2,
          rect.bottom,
        ),
      ),
  ];
}

// Leans an island with its capsule while a finger drags its page
// ([_Bar.leanOf]): by its paint transform alone, so a frame of the drag
// builds and lays out nothing.
class const _Lean({
  required final _Bar bar,
  required final Object item,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderLean createRenderObject(BuildContext context) =>
      _RenderLean(bar, item);

  @override
  void updateRenderObject(BuildContext context, _RenderLean renderObject) =>
      renderObject
        ..bar = bar
        ..item = item;
}

final class _RenderLean(var _Bar _bar, var Object _item)
    extends RenderProxyBox {
  _Bar get bar => _bar;
  set bar(_Bar value) {
    if (identical(value, _bar)) return;
    if (attached) _bar._leans.remove(this);
    _bar = value;
    if (attached) _bar._leans.add(this);
    markNeedsPaint();
  }

  Object get item => _item;
  set item(Object value) {
    if (value == _item) return;
    _item = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _bar._leans.add(this);
  }

  @override
  void detach() {
    _bar._leans.remove(this);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final lean = _bar.leanOf(_item);
    if (lean == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      lean,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_bar.leanOf(_item) case final lean?) transform.multiply(lean);
  }
}

final class _SliceLayout(final Map<Object, Rect> _slices)
    extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    for (final MapEntry(key: id, value: slice) in _slices.entries) {
      layoutChild(id, BoxConstraints.tight(slice.size));
      positionChild(id, slice.topLeft);
    }
  }

  @override
  bool shouldRelayout(_SliceLayout oldDelegate) =>
      !mapEquals(oldDelegate._slices, _slices);
}

class const _BarItem({
  required final _Bar bar,
  // The zones of the band that builds the item: its menu holds the item's.
  required final InputZonesController<Object> zones,
  required final Object id,
  required final _Button button,
  super.key,
}) extends StatelessWidget {
  // The item's zone in the bar's InputZones takes its input and speaks for
  // it, so its glyph is not read on its own.
  @override
  Widget build(BuildContext context) {
    switch (button.item) {
      case GlassBarCustomItem(:final child):
        return _ItemBox(id: id, child: child);
      case final GlassBarSearchItem item:
        return _FieldBox(
          bar: bar,
          id: id,
          child: _SearchSlot(bar: bar, id: id, item: item),
        );
      case _:
    }
    final item = button.item;
    // A filling capsule lays its item out as wide as it stands; the glyph
    // stands in its middle, as the menu's copy of the capsule draws it.
    final own = _glyphOf(context, id, button);
    final drawn = ExcludeSemantics(
      child: button.fills ? Center(child: own) : own,
    );
    // Keyed as Flutter's back buttons are, so `find.backButton()` finds it.
    final glyph = button.back == null
        ? drawn
        : KeyedSubtree(key: StandardComponentType.backButton.key, child: drawn);
    if (item case GlassBarButton(zoomSource: final zoom?)) {
      giveZoomLook(
        zoom,
        GlassTraitsPlace(
          traits: GlassTraits.of(context),
          child: _capsuleLook(
            context,
            id,
            glass: bar.capsuleGlassOf(context, id),
          ),
        ),
      );
    }
    final action = _actionOf(button);
    final menu = action.menu;
    if (menu == null) return _ItemBox(id: id, child: glyph);
    // The menu's source takes the touches; its keys and focus are the
    // zone's, so it is no stop of its own. Its open menu lies in its
    // semantics, so they are read while it shows.
    return _ItemBox(
      id: id,
      child: _OpenMenuSemantics(
        bar: bar,
        id: id,
        child: ExcludeFocusTraversal(
          child: GlassMenuAnchor(
            menuChildren: menu,
            order: action.order,
            semanticLabel: _BandState._labelOf(item!),
            controller: bar.inputOf(id).menu,
            scalesOnPress: false,
            sourceOf: (overlay) => bar.menuSource(id, overlay),
            heldSource: zones.sourceOf(id),
            sourceLook: _capsuleLook(context, id),
            child: _ItemSource(
              onPressed: action.onPressed ?? bar.inputOf(id).menu.open,
              semanticLabel: _BandState._labelOf(item),
              child: glyph,
            ),
          ),
        ),
      ),
    );
  }

  // The capsule [id] stands in, as a presentation that holds it draws it in
  // the bar's place: its items' glyphs, over its [glass] where the
  // presentation draws no glass of its own.
  Widget _capsuleLook(BuildContext context, Object id, {Glass? glass}) =>
      _CapsuleLook(
        bar: bar,
        item: id,
        glass: glass,
        glyphs: {
          for (final MapEntry(key: id, value: button) in bar.buttons.entries)
            if (button.item case GlassBarButton() || null)
              id: _glyphOf(context, id, button),
        },
      );

  Widget _glyphOf(BuildContext context, Object id, _Button button) {
    final look = bar.look?.itemStyle;
    final item = button.item;
    final enabled = _actionOf(button).enabled;
    final prominent = item is GlassBarButton && item.prominent;
    final styled = prominent
        ? look?.prominentForegroundColor ??
              (enabled
                  ? GlassTheme.contentColorOf(context)(
                      bar.prominentTintOf(context, item) ??
                          GlassTheme.tintOf(context),
                    )
                  : _disabledIconColor)
        : look?.foregroundColor?.resolve({
            if (!enabled) WidgetState.disabled,
          });
    final selected = item is GlassBarButton && item.selected;
    final own = item is GlassBarButton ? item.tint : null;
    final tint = GlassTheme.tintOf(context, color: own);
    final color = selected && enabled
        ? GlassTheme.contentColorOf(context)(tint)
        : GlassDynamicColor.resolve(
            (enabled && !prominent ? own : null) ??
                styled ??
                (enabled
                    ? GlassTheme.colorsOf(context).label
                    : _disabledIconColor),
            context,
          );
    final scale = GlassTextScale.of(
      context,
      max: glassBarMaxTextScale,
      role: GlassTextRole.body,
    );
    final text = scale.resolve(
      barLabelStyleOf(context)
          .copyWith(fontWeight: prominent ? FontWeight.w600 : null)
          .merge(look?.textStyle)
          .copyWith(
            color: styled == null && !enabled
                ? GlassDynamicColor.resolve(_disabledLabelColor, context)
                : color,
          ),
    );
    if (button.back case final back?) {
      final metrics = bar.metrics;
      final rtl = context.isRightToLeft;
      // A title too long for the bar leaves the chevron alone.
      final shown = switch (back.shown) {
        final title?
            when scale
                    .measure(
                      title,
                      text,
                      textDirection: Directionality.of(context),
                      maxLines: 1,
                    )
                    .size
                    .width <=
                _maxBackTitle =>
          title,
        _ => null,
      };
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: metrics.backChevronInset),
          SizedBox(
            width: metrics.backChevronWidth,
            height: _chevronHeight,
            child: CustomPaint(
              painter: GlassChevronPainter(color: color, pointsLeft: !rtl),
            ),
          ),
          if (shown case final title?) ...[
            SizedBox(width: metrics.backChevronGap),
            Flexible(
              child: ClipRect(
                child: Text(
                  title,
                  style: text,
                  textScaler: scale.scaler,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                ),
              ),
            ),
            SizedBox(width: metrics.backTrailingPadding),
          ] else
            SizedBox(width: metrics.backChevronInset),
        ],
      );
    }
    final glyph = _GlyphMetrics(
      metrics: bar.metrics,
      child: IconTheme.merge(
        data: IconThemeData(size: bar.metrics.iconSize, color: color),
        child: DefaultTextStyle(
          style: text,
          maxLines: 1,
          child: scale.apply(_glyphOfItem(item)!),
        ),
      ),
    );
    final badge = item is GlassBarButton ? item.badge : null;
    final drawn = !selected && badge == null
        ? glyph
        : _selectedAndBadged(
            context,
            glyph,
            badge,
            enabled: enabled,
            tint: tint,
            selected: selected,
          );
    final builder = bar.look?.itemBuilder;
    if (builder == null || item is! GlassBarButton) return drawn;
    return zones.withStates(
      id,
      (context, zone) => builder(
        context,
        GlassBarItemDetails(
          item: item,
          states: _itemStates(zone, enabled: enabled, selected: selected),
          foregroundColor: color,
          child: drawn,
        ),
      ),
    );
  }

  Widget _selectedAndBadged(
    BuildContext context,
    Widget glyph,
    Widget? badge, {
    required bool enabled,
    required Color tint,
    required bool selected,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (selected)
          Positioned(
            left: -bar.metrics.selectedIndicatorOutset,
            right: -bar.metrics.selectedIndicatorOutset,
            top: 0,
            bottom: 0,
            child: OverflowBox(
              minHeight: bar.metrics.selectedIndicatorHeight,
              maxHeight: bar.metrics.selectedIndicatorHeight,
              child: SizedBox.expand(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: enabled
                        ? tint
                        : GlassDynamicColor.resolve(
                            GlassColors.tertiarySystemFill,
                            context,
                          ),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ),
          ),
        glyph,
        if (badge != null)
          PositionedDirectional(
            end: -bar.metrics.badgeOffset.dx,
            top: -bar.metrics.badgeOffset.dy,
            child: FractionalTranslation(
              translation: Offset(context.isRightToLeft ? -0.5 : 0.5, -0.5),
              child: badge,
            ),
          ),
      ],
    );
  }

  static const double _chevronHeight = 23;

  // The widest a back button's title shows: a wider one leaves the chevron
  // alone (214 points showed, 251.67 did not; iOS 27.2 simulator).
  static const double _maxBackTitle = 250;

  // UIKit tints a disabled item, icon, title and prominent glyph alike,
  // tertiaryLabel (0.698 and 0.549 under Increase Contrast), which the
  // bar's glass renders far dimmer on a label than on an icon; these draw
  // the measured peaks over the capsule (bars passport, disabled items;
  // iOS 27.2 simulator under Increase Contrast).
  static const _disabledIconColor = GlassDynamicColor.withBrightnessAndContrast(
    color: Color(0x55000000),
    darkColor: Color(0x3CFFFFFF),
    highContrastColor: Color(0x8A000000),
    darkHighContrastColor: Color(0x7FFFFFFF),
  );
  static const _disabledLabelColor =
      GlassDynamicColor.withBrightnessAndContrast(
        color: Color(0x19000000),
        darkColor: Color(0x12FFFFFF),
        highContrastColor: Color(0x4D000000),
        darkHighContrastColor: Color(0x31FFFFFF),
      );
}

/// The glyphs of [item]'s capsule, each where it stands in the capsule, over
/// the capsule's [glass] if given: what rides the capsule's shape as it
/// shrinks into a menu, whose own glass is the capsule's, and what a page or
/// sheet zoomed out of the item draws as it grows out of the capsule and
/// lands in it. An item with a custom view has no copy to ride it, so it is
/// left out.
class const _CapsuleLook({
  required final _Bar bar,
  required final Object item,
  required final Map<Object, Widget> glyphs,
  final Glass? glass,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = bar.capsuleSize(item);
    if (size == null) return const SizedBox.shrink();
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        children: [
          if (glass case final glass?)
            Positioned.fill(
              child: GlassSurface(glass: glass, child: const SizedBox.expand()),
            ),
          for (final (id, rect) in bar.capsuleItems(item))
            if (glyphs[id] case final glyph?)
              Positioned.fromRect(
                rect: rect,
                child: Center(child: glyph),
              ),
        ],
      ),
    );
  }
}

/// The chevron of a back button as a bar item's icon, in the icon theme's
/// color and pointing to the leading edge, for an item that goes back where
/// the bar gives no back button, such as the first page of a column's
/// navigator:
///
/// ```dart
/// GlassBarButton(
///   icon: const GlassBackChevron(),
///   semanticLabel: GlassLocalizations.of(context).backButtonLabel,
///   onPressed: () => Navigator.of(context).maybePop(),
/// )
/// ```
///
/// See also:
///
///  * [GlassNavigationBar], whose back button draws it.
///  * [GlassBarButton], the item to put it in.
class const GlassBackChevron({super.key}) extends StatelessWidget {
  /// Creates the chevron.
  this;

  @override
  Widget build(BuildContext context) => SizedBox(
    width:
        (context.dependOnInheritedWidgetOfExactType<_GlyphMetrics>()?.metrics ??
                GlassTheme.styleOf<GlassNavigationBarStyle>(context)?.metrics ??
                GlassBarMetrics.navigation)
            .backChevronWidth,
    height: _BarItem._chevronHeight,
    child: CustomPaint(
      painter: GlassChevronPainter(
        color: glyphColorOf(context),
        pointsLeft: !context.isRightToLeft,
      ),
    ),
  );
}

// The metrics of the bar a glyph stands in, which a [GlassBackChevron] in
// the glyph takes before the theme's.
class const _GlyphMetrics({
  required final GlassBarMetrics metrics,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_GlyphMetrics oldWidget) =>
      metrics != oldWidget.metrics;
}

/// The overflow button's glyph: three dots, as iOS draws SF Symbols'
/// `ellipsis` at the bar's 17 point symbols (dots 3.42 across, 6.67 apart,
/// measured from the symbol), in a box 24 wide that pads the button to
/// UIKit's 38.
class const _MoreGlyph() extends StatelessWidget {
  static const double _width = 24;
  static const double _dot = 3.42;
  static const double _pitch = 6.67;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _width,
    height: IconTheme.of(context).size,
    child: CustomPaint(painter: _DotsPainter(glyphColorOf(context))),
  );
}

class const _DotsPainter(final Color color) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()..color = color;
    for (final i in const [-1, 0, 1]) {
      canvas.drawCircle(
        center + Offset(i * _MoreGlyph._pitch, 0),
        _MoreGlyph._dot / 2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => oldDelegate.color != color;
}
