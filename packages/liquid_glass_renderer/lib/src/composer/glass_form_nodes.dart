part of 'glass_form.dart';

/// One layer as the composer knows it.
@internal
sealed class FormNode {
  /// Creates the node of [layer].
  FormNode(this.layer);

  /// The layer.
  final Layer layer;

  /// Its place in paint order this frame.
  int order = 0;

  /// The container above.
  OpenNode? parent;

  /// The next sibling.
  FormNode? next;

  /// The frame it last changed.
  int changedAt = 0;

  /// The frame what a read adds for it last changed. A move of what holds it,
  /// which [changedAt] counts, changes none of that, and neither does a
  /// [ShiftNode]'s own offset, which counts for its parent.
  int contentAt = -1;

  /// The innermost container of what one site paints with its glass that
  /// holds it, itself if it is one.
  OpenNode? owner;

  /// What it covers on the screen.
  Rect get extent;

  /// Whether the frame's composing may change what lies here after the walk
  /// read it, so [extent] says nothing about it.
  bool get holdsComposed => false;

  /// Reads the layer; true when what it covers changed.
  bool refreshIn(GlassForm form, FormWorld world);

  /// Notes that this node left the tree.
  void removedFrom(GlassForm form) => form._logGone(extent);
}

/// A picture.
@internal
final class PictureNode extends FormNode {
  /// Creates the node.
  PictureNode(PictureLayer super.layer);

  /// What it drew last.
  ui.Picture? picture;

  /// Its canvas bounds.
  Rect local = Rect.zero;

  /// Where it lies on the screen.
  Rect screen = Rect.zero;

  int _seen = 0;

  // What its repaint boundary paints where that is more than [local], in the
  // coordinates of the layer it lies in.
  Rect? _past;
  bool _pastRead = true;

  // Whether its canvas bounds may be less than what it draws: a repaint
  // boundary's picture has the bounds of the boundary, one of what glass paints
  // its own.
  bool get _mayPaintPast => owner == null;

  Rect? _readPast(GlassForm form, FormWorld world) {
    final boundary = form._boundary;
    final past = boundary?.pastIn(form.frame);
    if (past == null || identical(boundary!.world, world)) return past;
    final toLocal = world.toLocal();
    return toLocal == null
        ? null
        : MatrixUtils.transformRect(toLocal, boundary.world.placing(past));
  }

  @override
  Rect get extent => screen;

  @override
  bool refreshIn(GlassForm form, FormWorld world) {
    form._enter(this);
    final layer = this.layer as PictureLayer;
    final drawn = layer.picture;
    final bounds = layer.canvasBounds;
    if (identical(drawn, picture) &&
        (identical(bounds, local) || bounds == local) &&
        _seen == world.stamp &&
        (_pastRead || _holdsScreen(form, world))) {
      return false;
    }
    final before = screen;
    final painted = !identical(drawn, picture);
    picture = drawn;
    local = bounds;
    _seen = world.stamp;
    if (painted) {
      contentAt = form.frame;
      _past = null;
      _pastRead = !_mayPaintPast || drawn == null;
    }
    // A page whose bounds hold the screen shows nothing past them until it
    // moves or the screen grows.
    if (!_pastRead && !_holdsScreen(form, world)) {
      _pastRead = true;
      _past = _readPast(form, world);
    }
    screen = drawn == null ? Rect.zero : _placeIn(world);
    changedAt = form.frame;
    form._log(order, _union(before, screen));
    return true;
  }

  ui.Picture? _inkRead;
  List<Rect>? _ink;

  /// Where on the screen what it drew lies: [screen], or the parts of it the
  /// render objects say that painted it, where glass ends the picture.
  Iterable<Rect> get inkOnScreen {
    if (!identical(_inkRead, picture)) {
      _inkRead = picture;
      _ink = _readInk();
    }
    return _ink?.map(parent!.world.reaching) ?? [screen];
  }

  // The parts in the coordinates of the layer it lies in, which moves without
  // a repaint: read as the layers and the render objects stand in this frame.
  List<Rect>? _readInk() {
    final cut = layer.nextSibling;
    final ink = cut == null ? null : _glassIn(cut)?.inkBefore(cut, ownPaintOf);
    if (ink == null) return null;
    final held = parent!;
    var node = held;
    while (!identical(node.layer, ink.boundary)) {
      final above = node.parent;
      if (above == null) return null;
      node = above;
    }
    if (identical(node, held)) return ink.rects;
    final toLocal = held.world.toLocal();
    return toLocal == null
        ? null
        : [
            for (final rect in ink.rects)
              MatrixUtils.transformRect(toLocal, node.world.placing(rect)),
          ];
  }

  static TransformTrackingRenderObjectMixin? _glassIn(Layer cut) {
    Layer? at = cut;
    while (at != null) {
      switch (at) {
        case TransformTrackingLayer(:final tracked):
          return tracked;
        case PictureLayer():
          at = at.nextSibling;
        case ContainerLayer():
          at = at.firstChild;
        default:
          return null;
      }
    }
    return null;
  }

  // Where it lies on the screen under [world].
  Rect _canvasIn(FormWorld world) =>
      world.reaching(local.shift(world.canvasShift));

  bool _holdsScreen(GlassForm form, FormWorld world) =>
      encloses(_canvasIn(world), form.screen);

  Rect _placeIn(FormWorld world) {
    final canvas = _canvasIn(world);
    final past = _past;
    return past == null ? canvas : _union(canvas, world.reaching(past));
  }
}

/// An opaque ground.
@internal
final class GroundNode extends PictureNode implements PlanGround {
  /// Creates the node.
  GroundNode(LiquidGlassGroundLayer super.layer);

  /// The color it fills with.
  Color get color => (layer as LiquidGlassGroundLayer).color;

  @override
  bool get _mayPaintPast => false;

  Rect _hides = Rect.zero;
  bool _opaque = false;

  /// It as the page of the glass it holds.
  late final PlanGround page = _Page(this);
  Rect _whole = Rect.zero;

  @override
  Rect get shown => _hides;

  @override
  bool get isPage => false;

  @override
  Rect? get clip => parent!.world.clip;

  /// Whether glass that draws [drawn], at [glass] in paint order, lies on it as
  /// on a page as large as [screen].
  ///
  /// A page on its way fills whole device pixels only, one fewer than the
  /// screen where it lies between them.
  bool holdsAsPage(int glass, Rect drawn, Rect screen, double pixel) =>
      glass < parent!.end &&
      _whole.width >= screen.width - 1.5 * pixel &&
      _whole.height >= screen.height - 1.5 * pixel &&
      encloses(_whole.inflate(pixel), drawn);

  @override
  bool refreshIn(GlassForm form, FormWorld world) {
    final changed = super.refreshIn(form, world);
    if (changed) {
      final view = ViewPixels(form.devicePixelRatio);
      _hides = _opaque ? view.inward(screen) : Rect.zero;
      _whole = _opaque ? view.inward(world.placing(local)) : Rect.zero;
    }
    if (!_hides.isEmpty) form._grounds.add(this);
    return changed;
  }

  // It says itself where it fills: no canvas it was painted in does.
  @override
  Rect _placeIn(FormWorld world) {
    _opaque =
        world.state.keepsOpaque &&
        world.spread == 0 &&
        ScreenPlace.of(world.base) is! Turned;
    return world.reaching(local);
  }

  /// Whether no clip around it cuts anything off [rect] on the screen.
  bool showsAllOf(Rect rect) {
    for (var node = parent; node != null; node = node.parent) {
      if (node is ClipNode && !node.holds(rect)) return false;
    }
    return true;
  }
}

// A ground as large as the screen, for the glass it holds: whole, wherever on
// the screen it is and whatever clips it.
final class _Page implements PlanGround {
  _Page(this._ground);

  final GroundNode _ground;

  @override
  int get order => _ground.order;

  @override
  Rect get shown => _ground._whole;

  @override
  bool get isPage => true;

  @override
  Rect? get clip => _ground.clip;
}

/// What the composer itself shows for a site, whose fate holds no layer of the
/// walk. The plan accounts for it through the site's own facts, so it says
/// nothing about what changed.
@internal
final class OutputNode extends FormNode {
  /// Creates the node.
  OutputNode(GlassSlotLayer super.layer);

  /// The site the slot shows.
  PlanSite? get site => switch ((layer as GlassSlotLayer).tracking?.tracked) {
    final tracked? => TrackedPlanSite.of(tracked),
    null => null,
  };

  @override
  Rect get extent => Rect.zero;

  @override
  bool get holdsComposed => true;

  @override
  void removedFrom(GlassForm form) {}

  @override
  bool refreshIn(GlassForm form, FormWorld world) {
    form._enter(this);
    return false;
  }
}

/// A kind of content the layer tree can't vouch for between frames: what a
/// read over it may be, what it reaches on the screen and how a person is
/// told it limits a read.
@internal
enum VolatileKind {
  /// A [TextureLayer]: the scene holds the frame it shows under the glass.
  texture(ReadLimit.sceneOnly, 'a texture'),

  /// A [PlatformViewLayer], which only the engine composites.
  platformView(ReadLimit.backdropOnly, 'a platform view'),

  /// A [BackdropFilterLayer], which reads what lies under it.
  backdropFilter(ReadLimit.backdropOnly, 'a backdrop filter'),

  /// A container of a type nobody registered with `LiquidGlassUnderlay`
  /// ([ForeignNode]), which registering lets a copy draw past.
  foreignContainer(ReadLimit.backdropOnly, null),

  /// A layer of another type the composer does not know, which no
  /// registration teaches it: it may draw anywhere.
  unknownLayer(ReadLimit.backdropOnly, null);

  const VolatileKind(this.limit, this._named);

  /// What it lets a read over it be.
  final ReadLimit limit;

  final String? _named;

  /// Why [layer] of this kind limits a read over it, for a person.
  String reasonFor(Layer layer) => switch ((this, _named)) {
    (_, final named?) => '$named lies under it',
    (foreignContainer, null) =>
      '${layer.runtimeType} (unregistered) reaches its footprint -> '
          'LiquidGlassUnderlay.registerLayer',
    (_, null) => '${layer.runtimeType}, which no copy draws, lies under it',
  };
}

/// A zone of the screen the layer tree can't vouch for between frames: its
/// pixels may change with no layer changing, so it is logged every frame,
/// nothing holds over it, and glass painted after it reads over it as
/// [kind] allows.
@internal
mixin VolatileZone {
  /// The layer that holds it.
  Layer get layer;

  /// Its place in paint order this frame.
  int get order;

  /// One past the last thing it holds in paint order.
  int get end;

  /// The frame it last changed.
  abstract int changedAt;

  /// The frame what a read adds for it last changed.
  abstract int contentAt;

  /// What content it is.
  VolatileKind get kind;

  /// What it may reach on the screen.
  Rect screen = Rect.zero;

  /// Whether it may reach into [rect] on the screen, once the sites of
  /// [form] were asked.
  bool reaches(GlassForm form, Rect rect) => meets(screen, rect);

  // Takes [next] as this frame's zone; true when it moved.
  bool _noteZone(GlassForm form, Rect next) {
    final changed = next != screen;
    if (changed) screen = next;
    changedAt = form.frame;
    contentAt = form.frame;
    if (form._volatileCount == form._volatile.length) {
      form._volatile.add(this);
    } else {
      form._volatile[form._volatileCount] = this;
    }
    form._volatileCount++;
    form.dirty.add(order, screen);
    return changed;
  }
}

// Where content of unknown reach under [world] may draw: inside the clip
// above it, which no filter spreads, or anywhere.
Rect _clipOrEverywhere(FormWorld world) =>
    world.spread == 0 ? world.clip ?? _everywhere : _everywhere;

/// Content the layer tree can't vouch for between frames, a layer that holds
/// no other.
@internal
final class VolatileNode extends FormNode with VolatileZone {
  /// Creates the node.
  VolatileNode(super.layer, this.kind);

  @override
  final VolatileKind kind;

  @override
  int get end => order + 1;

  @override
  Rect get extent => screen;

  @override
  bool refreshIn(GlassForm form, FormWorld world) {
    form._enter(this);
    return _noteZone(form, switch (layer) {
      TextureLayer(:final rect) ||
      PlatformViewLayer(:final rect) => world.reaching(rect),
      _ => _clipOrEverywhere(world),
    });
  }
}

/// A backdrop filter of the app's, which draws what it holds over what lies
/// under it filtered. No copy draws it: glass painted after it reads the
/// backdrop, and so does the glass inside it.
@internal
final class BackdropFilterNode extends OpenNode with VolatileZone {
  /// Creates the node.
  BackdropFilterNode(super.layer);

  @override
  VolatileKind get kind => VolatileKind.backdropFilter;

  late StateChain _chain;
  StateChain? _chainParent;

  // A backdrop of its own: glass in it shares none with glass outside.
  @override
  bool updateWorld(FormWorld outside) {
    if (!identical(_chainParent, outside.state)) {
      _chain = StateChain(outside.state, layer);
      _chainParent = outside.state;
    }
    return world.set(
      outside.base,
      outside.dx,
      outside.dy,
      outside.clip,
      _chain,
      spread: outside.spread,
    );
  }

  // It filters all the clip above it shows, past what it holds.
  @override
  Rect get extra => screen;

  @override
  bool refreshIn(GlassForm form, FormWorld outside) {
    final moved = super.refreshIn(form, outside);
    final zoned = _noteZone(form, _clipOrEverywhere(outside));
    if (zoned) _recomputeBounds();
    return moved || zoned;
  }
}

/// A container of a type nobody registered with `LiquidGlassUnderlay`, such
/// as a package's copy of [LeaderLayer]. A copy of the scene leaves out what
/// it holds, since its `addToScene` may draw that otherwise than its fields
/// say, and glass painted after it reads the backdrop over it.
///
/// It is read as a container all the same, so the glass inside it is
/// planned, and it places what it holds where its `applyTransform` says.
/// The zone glass reads the backdrop over is what it holds, once its type
/// has shown that `applyTransform` tells at paint where it draws: the same
/// after the scene was built as before, which a copy of [FollowerLayer],
/// placing its children while the scene is built, is not. Until then, and
/// for good for a type that told otherwise, the zone is the clip above it,
/// or the whole screen.
@internal
final class ForeignNode extends OpenNode with _Matrix, VolatileZone {
  /// Creates the node.
  ForeignNode(super.layer);

  static final Set<Type> _placedAtPaint = {};
  static final Set<Type> _placedLater = {};
  static final Matrix4 _scratch = Matrix4.zero();

  @override
  VolatileKind get kind => VolatileKind.foreignContainer;

  // The sites inside it, as a range of the form's.
  int _firstSite = 0;
  int _endSite = 0;

  // The glass inside it draws where it does, which no layer bounds tell.
  @override
  bool reaches(GlassForm form, Rect rect) {
    if (meets(screen, rect)) return true;
    for (var i = _firstSite; i < _endSite; i++) {
      if (meets(form._sites[i].ask.drawn, rect)) return true;
    }
    return false;
  }

  Matrix4 _placement() {
    final layer = this.layer as ContainerLayer;
    final placement = _scratch..setIdentity();
    if (layer.firstChild case final child?) {
      layer.applyTransform(child, placement);
    }
    return placement;
  }

  @override
  bool updateWorld(FormWorld outside) {
    final placement = _placement();
    final last = _own;
    return _placeUnder(
      outside,
      last != null && FormWorld._sameMatrix(last, placement)
          ? last
          : placement.clone(),
      outside.clip,
      outside.state,
      spread: outside.spread,
    );
  }

  @override
  bool refreshIn(GlassForm form, FormWorld outside) {
    final type = layer.runtimeType;
    final known = _placedAtPaint.contains(type) && !_placedLater.contains(type);
    _firstSite = form._sites.length;
    final moved = super.refreshIn(form, outside);
    _endSite = form._sites.length;
    final zoned = _noteZone(form, known ? bounds : _clipOrEverywhere(outside));
    form._foreignSeen = true;
    return moved || zoned;
  }

  // Called once the scene was built: what [applyTransform] says now, against
  // what it said before the scene, tells when the type places what it holds.
  void _checkPlacement() {
    final layer = this.layer as ContainerLayer;
    final before = _own;
    if (!layer.attached || layer.firstChild == null || before == null) return;
    if (bounds.isEmpty) return;
    final type = layer.runtimeType;
    if (FormWorld._sameMatrix(before, _placement())) {
      _placedAtPaint.add(type);
    } else {
      _placedLater.add(type);
    }
  }
}
