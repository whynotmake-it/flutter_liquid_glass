part of 'menu_anchor.dart';

/// The open menu on the overlay: its glass, the source drawn live on it,
/// its rows and the submenu cards over them, each following the motion's
/// frames without a rebuild.
///
/// The targets of the top card are the zones of one host: one Tab stop,
/// whose arrows, Home and End move the focus among them, Space and Enter
/// choose, the arrow toward the trailing edge opens a submenu and the one
/// toward the leading edge or Escape goes back. The focused row is the
/// highlighted one; the mouse focuses the row it rests on. A finger slides
/// across the rows from a row, a header or a gap between sections: the row
/// under it lights, the one it lifts from is chosen, and a submenu row it
/// rests on opens its card. The motion follows that finger over the whole
/// menu for its stretch and glow: one that lands on the layer, and one its
/// source or the early capture hands on through the host's port once the
/// menu shows under it. Off the rows, where that finger lands and lifts
/// closes the menu or sends a submenu card back ([_OffRows]). A drag on a
/// root list taller than the menu scrolls it instead, and chooses nothing.
class const _MenuLayer({required final _MenuHost<StatefulWidget> host})
    extends StatefulWidget {
  @override
  State<_MenuLayer> createState() => _MenuLayerState();
}

class _MenuLayerState() extends State<_MenuLayer> implements MenuLayerScope {
  late final _scroll = MenuLayerScroll(this);
  final _ids = MenuZoneIds();
  late final _highlight = MenuLayerHighlight(this, zones: _zones, ids: _ids);
  late final _keys = MenuLayerKeys(
    this,
    zones: _zones,
    ids: _ids,
    scroll: _scroll,
  );
  late final _hover = MenuLayerHover(this, keys: _keys);
  late final _cards = MenuLayerCards(
    this,
    scroll: _scroll,
    highlight: _highlight,
  );
  final _zones = InputZonesController<int>();
  late final _items = ZoneStatesMirror<int>(_zones);

  // A row's interactions by card, zone id and whether it opens a submenu:
  // new ones on another card end the touch on the old row.
  final Map<(int, int, bool), List<Interaction>> _rowInputs = {};
  late MenuLayerStructure _built;

  _MenuHost<StatefulWidget> get _host => widget.host;

  @override
  late final MotionSelection<MenuMotion> frames = _host._steps!;

  late final _follow = FollowInteraction(
    _FollowedTouch(
      onDown: _host._layerDown,
      onMove: _host._pointerMove,
      onUp: _host._pointerUp,
      onCancel: _host._pointerCancel,
    ),
    role: InteractionRole.content,
  );

  late final _offRows = _OffRows(_host);

  late final _hoverInput = _HoverInput(onHover: _hovered);

  // The scale of the rows' titles, Bold Text included, as it stands where
  // the source is: what the host measured them at.
  GlassTextScale? _text;

  @override
  MenuMotion get motion => _host._motion!;

  @override
  MenuLayerStructure get built => _built;

  @override
  MenuContent get content => _host._content;

  @override
  void command(
    void Function(MenuMotion motion, double t) command, {
    double? at,
  }) => _host._command(command, at: at);

  @override
  void initState() {
    super.initState();
    frames.addListener(_tick);
    _zones.addListener(_keys.focusMoved);
    _zones.addListener(_focusChanged);
    _built = _structure();
    _scroll.lock(locked: _built.layouts.length > 1);
    _highlight.refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final text = GlassTextScale.of(context, role: MenuLook.titleRole);
    if (_text != null && _text != text) {
      _host._onEnvironmentChanged(_MenuChange.text);
    }
    _text = text;
  }

  @override
  void dispose() {
    frames.removeListener(_tick);
    _zones.removeListener(_keys.focusMoved);
    _zones.removeListener(_focusChanged);
    _cancelRefresh?.call();
    _items.dispose();
    _zones.dispose();
    _scroll.dispose();
    super.dispose();
  }

  MenuLayerStructure _structure() {
    final cards = motion.cards;
    final root = cards[0].layout;
    return MenuLayerStructure(
      layouts: [for (final card in cards) card.layout],
      hidden: [for (final card in cards.skip(1)) card.source, null],
      open: motion.isOpen,
      scrolls: root.height > motion.visibleRootHeight + 0.5,
      top: motion.topCard,
    );
  }

  VoidCallback? _cancelRefresh;

  // A focus that moves is read where the frame settles it, not at each
  // change a touch's handover goes through.
  void _focusChanged() {
    if (_cancelRefresh != null) return;
    final clock = frames.clock;
    _cancelRefresh = clock.schedule(clock.now, (_) {
      _cancelRefresh = null;
      _highlight.refresh();
    });
  }

  void _tick() {
    final structure = _structure();
    if (structure != _built) {
      if (structure.top != _built.top) {
        _keys.cardChanged(structure.top);
        _hover.cardChanged();
      }
      _scroll.lock(locked: structure.layouts.length > 1);
      setState(() => _built = structure);
    }
    _highlight.refresh();
  }

  @override
  bool get current => motion.isOpen && motion.topCard == _built.top;

  @override
  FocusNode get menuFocus => _host._menuFocus;

  void _hovered(Offset local) => _hover.hovered(
    _host._local(
      (context.findRenderObject()! as RenderBox).localToGlobal(local),
    ),
  );

  List<Interaction> _inputsOf(int id, MenuTarget target) {
    final card = _built.top;
    final submenu = target.kind == MenuTargetKind.submenu;
    return _rowInputs.putIfAbsent(
      (card, id, submenu),
      () => [
        _HoverInput(
          onHover: (_) => _hover.rowEntered(id),
          onExit: () => _hover.rowExited(id),
        ),
        PressInteraction(
          role: InteractionRole.content,
          onHighlightChanged: (t, {required highlighted}) =>
              _rowPressed(card, id, t, highlighted: highlighted),
          onTap: (t) {
            if (_built.top != card) return;
            _keys.choose(_ids.targetOf(id), pending: -1, at: t);
          },
        ),
        if (submenu)
          DwellInteraction(
            duration: motion.tuning.hoverOpenDelay,
            hovers: false,
            onDwell: (t) {
              if (!current || _built.top != card) return;
              command(
                (motion, t) => motion.openCard(t, _ids.targetOf(id)),
                at: t,
              );
            },
          ),
      ],
    );
  }

  void _rowPressed(int card, int id, double t, {required bool highlighted}) {
    if (!current || _built.top != card) return;
    final index = _ids.targetOf(id);
    if (highlighted) {
      command((motion, t) => motion.highlight(t, index), at: t);
    } else if (motion.highlighted == index && motion.highlightedCard == card) {
      command((motion, t) => motion.highlight(t, null), at: t);
    }
  }

  int? _zoneAt(Offset position) {
    if (!_host._rowsTake) return null;
    final row = motion.rowAt(position);
    return row == null ? null : _ids.idOf(row);
  }

  static MotionHaptic? _feedback(int id, InteractionEvent event) =>
      switch (event) {
        ScrubChangeEvent() => MotionHaptic.selection,
        _ => null,
      };

  MotionDriven _driven(
    SingleChildRenderObjectWidget Function(MenuMotion motion) template, {
    Widget? child,
    Key? key,
  }) => menuDriven(frames, template, child: child, key: key);

  // A blur too small to see costs a layer and shows nothing.
  late final _contentBlur = MotionSelection<double>(() {
    final motion = frames.value;
    return GlassFrame.visibleBlur(motion.contentBlur / motion.contentScale);
  }, clock: frames.clock);

  late final _lookBlur = MotionSelection<double>(
    () => GlassFrame.visibleBlur(frames.value.buttonLookBlur),
    clock: frames.clock,
  );

  Matrix4 _contentTransform() {
    final scale = motion.contentScale;
    final stretch = motion.contentStretch;
    return Matrix4.diagonal3Values(scale * stretch.dx, scale * stretch.dy, 1);
  }

  // A control's own look stretches across the blob as it grows; a picture
  // of a bar capsule's glyphs rides the blob as it is, every glyph inside.
  Matrix4 _lookTransform() {
    final blob = motion.buttonBlob;
    final stretch = _host._sourceLook == null ? motion.buttonLookStretch : 1.0;
    return Matrix4.diagonal3Values(blob.scale * stretch, blob.scale, 1);
  }

  @override
  Widget build(BuildContext context) {
    final structure = _built;
    final style = _host._style;
    final layouts = structure.layouts;
    final top = layouts.length - 1;
    final under = top == 0 ? layouts.length : top;
    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        // A fade in a chain drops what it hides from screen readers, as
        // a transition's would not.
        _driven(
          (motion) => Opacity(
            opacity: motion.cardGlassTransferred
                ? 0
                : motion.contentOpacity.clamp(0.0, 1.0),
          ),
          child: MotionTransition(
            blur: _contentBlur,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < under; i++)
                  _cards.card(i, layouts[i], style),
              ],
            ),
          ),
        ),
        if (top > 0) _cards.card(top, layouts[top], style),
      ],
    );
    final sourceLook = IgnorePointer(
      child: _driven(
        (motion) => menuPlacement(
          motion.buttonBlob.localRect,
          Transform(
            alignment: Alignment.center,
            transform: _lookTransform(),
            child: Opacity(
              opacity: motion.buttonLookOpacity.clamp(0.0, 1.0),
            ),
          ),
        ),
        // The source, which screen readers read in its place.
        child: ExcludeSemantics(
          child: MotionTransition(
            blur: _lookBlur,
            child: switch (_host._sourceLook) {
              final look? => Center(child: look),
              null => _SourceMirror(host: _host),
            },
          ),
        ),
      ),
    );
    // A menu fading in place lies over its source, which fades on glass of
    // its own.
    final fades = motion.drawsSource && motion.fadesInPlace;
    final shown = structure.open ? layouts[structure.top] : null;
    _items.update([
      for (final (i, target)
          in (shown?.targets ?? const <MenuTarget>[]).indexed)
        if (target.entry case GlassMenuItem(
          :final statesController?,
          :final enabled,
        ))
          (controller: statesController, zone: _ids.idOf(i), enabled: enabled),
      for (final element in shown?.elements ?? const <MenuPlaced>[])
        if (element.entry case GlassMenuItem(
          :final statesController?,
          :final enabled,
        ))
          (controller: statesController, zone: null, enabled: enabled),
    ]);
    final layer = InputZones<int>(
      zones: structure.open
          ? _keys.zonesOf(layouts[structure.top], _inputsOf)
          : const [],
      frameOf: _keys.frameOf,
      frames: frames,
      controller: _zones,
      port: _host._port,
      slides: true,
      slidesFrom: (position) =>
          motion.areaAt(position) == MenuArea.list ||
          motion.onPreview(position),
      zoneAt: _zoneAt,
      feedback: _feedback,
      arrows: InputZoneArrows.grid,
      stops: InputZoneStops.one,
      onEdge: _keys.edge,
      onType: _keys.typeSelect,
      excludeChildSemantics: false,
      interactions: [_follow, _offRows, _hoverInput],
      child: Stack(
        fit: StackFit.expand,
        children: [
          ..._host._backdrop(this),
          if (fades && !_host._drawsSourceWhole)
            IgnorePointer(
              child: MenuLiveGlass(
                live: frames,
                frameOf: () => menuSourceFrame(
                  motion,
                  sourceTint: _host._sourceTint,
                ),
              ),
            ),
          if (fades) sourceLook,
          IgnorePointer(
            child: MenuLiveGlass(
              live: frames,
              frameOf: () => menuFrame(
                motion,
                sourceTint: _host._sourceTint,
                drawsSourceWhole: _host._drawsSourceWhole,
                opacity: motion.glassOpacity,
              ),
            ),
          ),
          if (motion.drawsSource && !fades) sourceLook,
          _driven(
            (motion) => ClipRRect(
              clipper: MenuClip(
                motion.cards.length < 2
                    ? motion.menuBlob.rrect
                    : RRect.fromRectAndRadius(Rect.largest, Radius.zero),
              ),
              child: menuPlacement(
                motion.contentRect.topLeft & motion.menuRect.size,
                Transform(
                  alignment: Alignment.topLeft,
                  transform: _contentTransform(),
                ),
              ),
            ),
            child: IgnorePointer(ignoring: !structure.open, child: content),
          ),
        ],
      ),
    );
    return Actions(
      actions: {DismissIntent: _MenuEscape(this)},
      child: Focus(
        focusNode: _host._menuFocus,
        includeSemantics: false,
        child: _RoomWatcher(host: _host, child: layer),
      ),
    );
  }
}

/// Tells the host whether the room the menu was laid out in still stands,
/// in each frame's resolve phase in which it changed while the menu shows.
class const _RoomWatcher({
  required final _MenuHost<StatefulWidget> host,
  super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRoomWatcher(host);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderRoomWatcher renderObject,
  ) => renderObject.host = host;
}

class _RenderRoomWatcher(var _MenuHost<StatefulWidget> host)
    extends RenderProxyBox
    with MotionResolveHost {
  @override
  bool get resolvesEveryFrame => host._wantsResolve();

  @override
  void resolve() => host._resolve();
}

/// The source's content as it is now, drawn where it stands in the source,
/// in a box of the source's size: its own layer, which leaves the hidden
/// source for the menu's while the menu holds the source.
class const _SourceMirror({required final _MenuHost<StatefulWidget> host})
    extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSourceMirror(host);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSourceMirror renderObject,
  ) => renderObject.host = host;
}

class _RenderSourceMirror(var _MenuHost<StatefulWidget> host)
    extends RenderBox {
  final _transform = LayerHandle<TransformLayer>();

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final content = host._sourceContent();
    final overlay = host._overlayBox;
    final motion = host._motion;
    if (content == null ||
        overlay == null ||
        motion == null ||
        !host._heldSource.isHidden) {
      _transform.layer = null;
      return;
    }
    host._mirrored = content;
    _transform.layer = context.pushTransform(
      true,
      offset - motion.source.shape.topLeft,
      content.getTransformTo(overlay),
      (context, offset) => context.paintChild(content, offset),
      oldLayer: _transform.layer,
    );
  }

  @override
  void dispose() {
    _transform.layer = null;
    super.dispose();
  }
}
