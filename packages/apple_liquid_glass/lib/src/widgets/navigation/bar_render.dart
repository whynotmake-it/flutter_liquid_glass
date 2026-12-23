part of 'bar.dart';

class const _BarItems({
  required final _Bar bar,
  required final InputZonesController<Object> zones,
  required final double bottomInset,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderBarItems createRenderObject(BuildContext context) => _RenderBarItems(
    bar,
    rtl: context.isRightToLeft,
    sideInset: glassBarSideInsetOf(context, bar.kind),
    bottomInset: bottomInset,
    zones: zones,
    look: GlassHighlightLook.of(context),
  )..following = followsMotion(context);

  // The bar rebuilds only for a change, which its layout applies.
  @override
  void updateRenderObject(BuildContext context, _RenderBarItems renderObject) {
    renderObject.rtl = context.isRightToLeft;
    renderObject.sideInset = glassBarSideInsetOf(context, bar.kind);
    renderObject.bottomInset = bottomInset;
    renderObject.zones = zones;
    renderObject.look = GlassHighlightLook.of(context);
    renderObject.following = followsMotion(context);
    renderObject.markNeedsLayout();
  }
}

class _ItemData() extends ContainerBoxParentData<RenderBox> {}

/// Lays the bar's buttons out to measure them, hands the widths to the
/// host, and paints each where the host's motion puts it: moved, scaled,
/// faded and blurred, without a layout per frame, with the keyboard focus
/// ring and the hover response of its zone by the rule of
/// [GlassHighlights]: the ring outside the button's capsule, the hover a
/// glass body's wash over it (approximations, not measured). The zones
/// take the buttons' input; a custom item's own widget is hit, and read
/// by assistive technology, while its zone frame is live.
class _RenderBarItems(
  final _Bar bar, {
  required var bool _rtl,
  required var double _sideInset,
  required var double _bottomInset,
  required var InputZonesController<Object> _zones,
  required var GlassHighlightLook _look,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ItemData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ItemData>,
        MotionResolveHost,
        RenderMotionFollowMixin {
  bool get rtl => _rtl;
  set rtl(bool value) {
    if (value == _rtl) return;
    _rtl = value;
    markNeedsLayout();
  }

  double get sideInset => _sideInset;
  set sideInset(double value) {
    if (value == _sideInset) return;
    _sideInset = value;
    markNeedsLayout();
  }

  double get bottomInset => _bottomInset;
  set bottomInset(double value) {
    if (value == _bottomInset) return;
    _bottomInset = value;
    markNeedsLayout();
  }

  InputZonesController<Object> get zones => _zones;
  set zones(InputZonesController<Object> value) {
    if (identical(value, _zones)) return;
    _zones = value;
    for (final MapEntry(key: id, value: highlight) in _shown.entries) {
      highlight.states = value.states(id);
    }
  }

  GlassHighlightLook get look => _look;
  set look(GlassHighlightLook value) {
    if (value == _look) return;
    _look = value;
    for (final highlight in _shown.values) {
      highlight.look = value;
    }
  }

  final Map<RenderBox, LayerHandle<ContainerLayer>> _layers = {};
  final Map<RenderBox, LayerHandle<ContainerLayer>> _shared = {};
  final Map<RenderBox, LayerHandle<ContainerLayer>> _faded = {};
  final Map<Object, GlassHighlight> _shown = {};
  List<Object> _laidOut = const [];

  // The buttons' highlights, and the lift of every item's island, a search
  // field's too, which carries the item.
  void _hearHighlights() => motionFollow.hear([
    for (final highlight in _shown.values) (highlight, markNeedsPaint),
    for (final id in _laidOut) (bar.inputOf(id).island.lift, markNeedsPaint),
  ]);

  GlassHighlight _highlightOf(Object id) {
    if (_shown[id] case final highlight?) return highlight;
    final highlight = GlassHighlight(
      look: _look,
      states: _zones.states(id),
      clock: bar.motion.clock,
    );
    _shown[id] = highlight;
    _hearHighlights();
    return highlight;
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ItemData) child.parentData = _ItemData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    bar.items = this;
  }

  @override
  void detach() {
    if (identical(bar.items, this)) bar.items = null;
    super.detach();
  }

  @override
  void dropChild(covariant RenderBox child) {
    _layers.remove(child)?.layer = null;
    _shared.remove(child)?.layer = null;
    _faded.remove(child)?.layer = null;
    super.dropChild(child);
  }

  @override
  void dispose() {
    for (final handle in [
      ..._layers.values,
      ..._shared.values,
      ..._faded.values,
    ]) {
      handle.layer = null;
    }
    super.dispose();
  }

  Object _idOf(RenderBox child) => (child as _RenderItemBox).id;

  // Whether the items are being laid out, when none of them may be marked
  // for layout: a field box that moved then lays out in the resolve phase.
  bool _laying = false;

  @override
  void performLayout() {
    _laying = true;
    try {
      _layOut();
    } finally {
      _laying = false;
    }
    // The resolve phase gives the pages their title rooms and lets the keyed
    // capsules take part in their identities in the frame they are laid out.
    scheduleResolve();
  }

  void _layOut() {
    bar.host._drainWithdrawals();
    size = constraints.biggest;
    // A toolbar's box reaches above and below its row while its search
    // stands away; its items stand in the row.
    final row = bar.kind == GlassBarKind.toolbar
        ? bar.metrics.capsuleHeight
        : size.height;
    final widths = <Object, double>{};
    var child = firstChild;
    while (child != null) {
      final id = _idOf(child);
      final button = bar.buttons[id];
      if (button?.fills ?? false) {
        // Its capsule takes the room the bar leaves it, whatever its content.
        widths[id] = 0;
      } else {
        child.layout(BoxConstraints(maxHeight: row), parentUsesSize: true);
        widths[id] = child.size.width;
      }
      if (button?.item case GlassBarButton() || null) _highlightOf(id);
      child = childAfter(child);
    }
    final before = _shown.length;
    _shown.removeWhere((id, _) => !widths.containsKey(id));
    final laidOut = widths.keys.toList();
    if (_shown.length != before || !listEquals(laidOut, _laidOut)) {
      _laidOut = laidOut;
      _hearHighlights();
    }
    bar.measured(
      widths,
      size.width,
      rtl: _rtl,
      sideInset: _sideInset,
      bottomInset: _bottomInset,
    );
    child = firstChild;
    while (child != null) {
      final id = _idOf(child);
      final button = bar.buttons[id];
      if (button?.field ?? false) {
        // It lays itself out as wide as it is drawn, frame by frame.
        child.layout(const BoxConstraints());
      } else if (button?.fills ?? false) {
        child.layout(
          BoxConstraints.tight(bar.fillSizeOf(id)),
          parentUsesSize: true,
        );
      }
      child = childAfter(child);
    }
  }

  @override
  void resolve() {
    bar.resolve();
    var child = firstChild;
    while (child != null) {
      if (child is _RenderFieldBox) child._moved();
      child = childAfter(child);
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final id = _idOf(child);
    final frame = bar.itemFrames[id];
    if (frame == null) return;
    if (bar.liftOf(id) case final lift?) transform.multiply(lift);
    final c = frame.center;
    transform.translateByDouble(c.dx, c.dy, 0, 1);
    transform.scaleByDouble(frame.scale, frame.scale, 1, 1);
    final half = child.size.center(Offset.zero);
    transform.translateByDouble(-half.dx, -half.dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    var child = lastChild;
    while (child != null) {
      final frame = bar.zoneFrameOf(_idOf(child));
      // The zones host hands a point in the zone it hit; the item, drawn
      // centred in its zone, reaches as far as the zone.
      if (frame != null && frame.live && frame.rect.contains(position)) {
        final box = Rect.fromCenter(
          center: frame.rect.center,
          width: child.size.width,
          height: child.size.height,
        );
        final reach = PressReach(minimumHit: frame.rect.size);
        final hit = result.addWithPaintOffset(
          offset: box.topLeft,
          position: reach.hitPoint(box, position) ?? position,
          hitTest: (result, transformed) =>
              child!.hitTest(result, position: transformed),
        );
        if (hit) return true;
      }
      child = childBefore(child);
    }
    return false;
  }

  // The items assistive technology reads: those whose zone frame is live.
  Set<Object> _read = const {};

  /// The motion moved the items: they paint again, and assistive
  /// technology hears of an item that came or went.
  void moved() {
    markNeedsPaint();
    final read = <Object>{};
    var child = firstChild;
    while (child != null) {
      final id = _idOf(child);
      if (bar.zoneFrameOf(id)?.live ?? false) read.add(id);
      child = childAfter(child);
    }
    if (setEquals(read, _read)) return;
    _read = read;
    markNeedsSemanticsUpdate();
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    var child = firstChild;
    while (child != null) {
      if (_read.contains(_idOf(child))) visitor(child);
      child = childAfter(child);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final drawn = <_DrawnItem>[];
    var child = firstChild;
    while (child != null) {
      final id = _idOf(child);
      final frame = bar.itemFrames[id];
      final handle = _layers.putIfAbsent(child, LayerHandle.new);
      if (frame == null ||
          frame.presence <= 0 ||
          frame.scale <= 0 ||
          bar.inHeldCapsule(id) ||
          bar.identityElsewhere(id)) {
        handle.layer = null;
        child = childAfter(child);
        continue;
      }
      final box = child;
      final origin = offset + frame.center - box.size.center(Offset.zero);
      // The lift and the scale, in the coordinates of the item's origin.
      Matrix4? transform;
      if (bar.liftOf(id) case final lift?) {
        transform = Matrix4.translationValues(
          offset.dx - origin.dx,
          offset.dy - origin.dy,
          0,
        );
        transform.multiply(lift);
        transform.translateByDouble(
          origin.dx - offset.dx,
          origin.dy - offset.dy,
          0,
          1,
        );
      }
      if (frame.scale != 1) {
        final c = box.size.center(Offset.zero);
        transform ??= Matrix4.identity();
        transform.translateByDouble(c.dx, c.dy, 0, 1);
        transform.scaleByDouble(frame.scale, frame.scale, 1, 1);
        transform.translateByDouble(-c.dx, -c.dy, 0, 1);
      }
      // The item's capsule, in the layer's coordinates.
      final body = Rect.fromCenter(
        center: box.size.center(Offset.zero),
        width: frame.size.width,
        height: bar.metrics.buttonHeight,
      );
      drawn.add(
        _DrawnItem(
          box,
          handle,
          origin: origin,
          transform: transform,
          // A title item's content keeps the width its capsule settles at,
          // and shows only within the capsule while it changes.
          clip: switch (bar.buttons[id]) {
            _Button(fills: true, field: false) => RRect.fromRectAndRadius(
              body,
              Radius.circular(body.height / 2),
            ),
            _ => null,
          },
          opacity: frame.presence,
          blur: GlassFrame.visibleBlur(frame.blur / 2),
          body: body,
          highlight: _shown[id],
        ),
      );
      child = childAfter(child);
    }
    final leaders = <RenderBox>{};
    for (var i = 0; i < drawn.length;) {
      var end = i + 1;
      while (end < drawn.length && drawn[i].sharesLayer(drawn[end])) {
        end++;
      }
      final run = drawn.sublist(i, end);
      if (run.length == 1) {
        _paintItem(
          context,
          run.single,
          opacity: run.single.opacity,
          blur: run.single.blur,
        );
      } else {
        // Items that blur alike, as those of one change do, share one layer
        // that blurs them together and fades them as the most shown of them:
        // an item's own layer would cost a pass to fade it and three more to
        // blur it. Those that fade further, as the items of a capsule that
        // leaves, fade the rest on a layer of their own inside it, a pass.
        final opacity = run.map((d) => d.opacity).reduce(math.max);
        _pushRun(
          context,
          _shared,
          leaders,
          run.first.box,
          opacity: opacity,
          blur: run.first.sigma,
          (context) {
            for (var j = 0; j < run.length;) {
              var k = j + 1;
              while (k < run.length && run[k].fadesAs(run[j])) {
                k++;
              }
              final faded = run.sublist(j, k);
              if (faded.first.fadesAsOpacity(opacity)) {
                for (final item in faded) {
                  _paintItem(context, item);
                }
              } else if (faded.length == 1) {
                _paintItem(
                  context,
                  faded.single,
                  opacity: faded.single.opacity / opacity,
                );
              } else {
                _pushRun(
                  context,
                  _faded,
                  leaders,
                  faded.first.box,
                  opacity: faded.first.opacity / opacity,
                  blur: 0,
                  (context) {
                    for (final item in faded) {
                      _paintItem(context, item);
                    }
                  },
                );
              }
              j = k;
            }
          },
        );
      }
      i = end;
    }
    for (final handles in [_shared, _faded]) {
      for (final MapEntry(key: box, value: handle) in handles.entries) {
        if (!leaders.contains(box)) handle.layer = null;
      }
    }
  }

  // Pushes the layer [handles] keeps for [leader] and paints into it, faded
  // by [opacity] and blurred by [blur] in the bar's coordinates.
  void _pushRun(
    PaintingContext context,
    Map<RenderBox, LayerHandle<ContainerLayer>> handles,
    Set<RenderBox> leaders,
    RenderBox leader,
    void Function(PaintingContext context) paint, {
    required double opacity,
    required double blur,
  }) {
    final handle = handles.putIfAbsent(leader, LayerHandle.new);
    final held = handle.layer;
    final layer = held is MotionTransitionLayer
        ? held
        : MotionTransitionLayer();
    layer.update(transform: null, clip: null, opacity: opacity, blur: blur);
    handle.layer = layer;
    leaders.add(leader);
    context.pushLayer(layer, (context, _) => paint(context), Offset.zero);
  }

  // One item on its layer: one whose blur the glass over the bar knows the
  // reach of, so an item that blurs in then lies in the copies of the glass
  // it is under, not in every copy of the frame. An item alone fades and
  // blurs on its own layer; one of a shared layer fades there only by what
  // the shared layer leaves to it.
  void _paintItem(
    PaintingContext context,
    _DrawnItem item, {
    double opacity = 1,
    double blur = 0,
  }) {
    final held = item.handle.layer;
    final layer = held is MotionTransitionLayer
        ? held
        : MotionTransitionLayer();
    layer.offset = item.origin;
    layer.update(
      transform: item.transform,
      clip: item.clip,
      opacity: opacity,
      blur: blur,
    );
    item.handle.layer = layer;
    context.pushLayer(layer, (context, _) {
      context.paintChild(item.box, Offset.zero);
      item.highlight?.paint(
        context.canvas,
        shape: LiquidRoundedSuperellipse.capsule,
        body: item.body,
      );
    }, Offset.zero);
  }

  @override
  bool get alwaysNeedsCompositing => true;
}

/// An item's source under its menu anchor: its own tap.
class const _ItemSource({
  required final VoidCallback onPressed,
  required final String? semanticLabel,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_ItemSource> createState() => _ItemSourceState();
}

class _ItemSourceState() extends State<_ItemSource> {
  late final List<Interaction> _tap = [
    PressInteraction(
      onTap: (_) => widget.onPressed(),
    ),
  ];

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _tap,
    semantics: SemanticsProperties(label: widget.semanticLabel),
    reach: glassButtonReach,
    child: GlassSource(
      description: const GlassSourceDescription(),
      child: widget.child,
    ),
  );
}

/// Reads its child, a menu and its source, to assistive technology only
/// while the menu shows: the item's zone speaks for the source otherwise.
class const _OpenMenuSemantics({
  required final _Bar bar,
  required final Object id,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderOpenMenuSemantics createRenderObject(BuildContext context) =>
      _RenderOpenMenuSemantics(bar, id);
}

class _RenderOpenMenuSemantics(
  final _Bar bar,
  // The item's element is keyed by its id, so the id never changes.
  final Object id,
) extends RenderProxyBox {
  bool _open = false;

  void _check() {
    final open = bar.menuShows(id);
    if (open == _open) return;
    _open = open;
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _open = bar.menuShows(id);
    bar.frames.addListener(_check);
  }

  @override
  void detach() {
    bar.frames.removeListener(_check);
    super.detach();
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_open) super.visitChildrenForSemantics(visitor);
  }
}

class const _ItemBox({required final Object id, required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderItemBox createRenderObject(BuildContext context) => _RenderItemBox(id);

  @override
  void updateRenderObject(BuildContext context, _RenderItemBox renderObject) {
    renderObject.id = id;
  }
}

class _RenderItemBox(var Object id) extends RenderProxyBox {}

/// A search field's box: as large as the bar draws the field now
/// ([_Bar.fillSizeOf]), laid out again on its own as that changes, the
/// bar's other items staying as they are.
class const _FieldBox({
  required final _Bar bar,
  required final Object id,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderFieldBox createRenderObject(BuildContext context) =>
      _RenderFieldBox(id, bar);

  @override
  void updateRenderObject(BuildContext context, _RenderFieldBox renderObject) {
    renderObject.id = id;
  }
}

class _RenderFieldBox(super.id, final _Bar _bar) extends _RenderItemBox {
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _bar.frames.addListener(_moved);
  }

  @override
  void detach() {
    _bar.frames.removeListener(_moved);
    super.detach();
  }

  void _moved() {
    if (_bar._items?._laying ?? false) return;
    if (hasSize && _bar.fillSizeOf(id) != size) markNeedsLayout();
  }

  @override
  void performLayout() {
    size = constraints.constrain(_bar.fillSizeOf(id));
    child?.layout(BoxConstraints.tight(size));
  }
}

// An item of the bar as one frame draws it.
class const _DrawnItem(
  final RenderBox box,
  final LayerHandle<ContainerLayer> handle, {
  required final Offset origin,
  required final Matrix4? transform,
  required final RRect? clip,
  required final double opacity,
  required final double blur,
  required final Rect body,
  required final GlassHighlight? highlight,
}) {
  int get _alpha => Color.getAlphaFromOpacity(opacity);

  // The blur on the bar's coordinates, where the item's scale applies to
  // it.
  double get sigma => blur * (transform?.getMaxScaleOnAxis() ?? 1);

  // Whether one layer can blur [other] with this item, or fade it where
  // neither blurs: neither clipped, and blurred alike, or faded alike and
  // unblurred. Blurring the two together blurs each, as a blur is linear and
  // items do not overlap.
  bool sharesLayer(_DrawnItem other) =>
      clip == null &&
      other.clip == null &&
      switch (blur > 0) {
        true => sigma == other.sigma,
        false => other.blur == 0 && _alpha < 255 && fadesAs(other),
      };

  bool fadesAs(_DrawnItem other) => _alpha == other._alpha;

  bool fadesAsOpacity(double opacity) =>
      _alpha == Color.getAlphaFromOpacity(opacity);
}
