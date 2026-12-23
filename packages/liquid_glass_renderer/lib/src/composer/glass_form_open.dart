part of 'glass_form.dart';

/// A container: what it gives its children is its own [world].
@internal
abstract class OpenNode extends FormNode {
  /// Creates the node.
  OpenNode(ContainerLayer super.layer);

  /// What its children inherit.
  late final FormWorld world = FormWorld(_noTransform);

  static final Matrix4 _noTransform = Matrix4.identity();

  /// The first child.
  FormNode? first;

  /// The union of what its children cover.
  Rect bounds = Rect.zero;

  /// One past its last descendant in paint order.
  int end = 0;

  @override
  Rect get extent => bounds;

  /// Whether the frame's composing edits this layer's children.
  bool get composes => false;

  bool _holdsComposed = false;

  @override
  bool get holdsComposed => _holdsComposed;

  /// Whether a flat copy draws it or what it holds otherwise than another
  /// does, so that no layer kept of it serves both.
  bool get flatDrawsOtherwise => _flatDrawsOtherwise;
  bool _flatDrawsOtherwise = false;

  /// The pictures it holds, at any depth. The engine fades one picture by
  /// itself and draws more than one into a layer first, which is a pass.
  @protected
  int leaves = 0;

  /// Whether its children show at all.
  bool get shows => true;

  /// Writes [world] from [outside] and the layer's values; true when any
  /// differs.
  bool updateWorld(FormWorld outside);

  /// Adds to [out] what the layer applies to what it holds, around a read of
  /// [footprint].
  void enter(SceneOut out, Rect footprint) {}

  /// The passes [enter] costs a copy: one for each layer it pushes that is
  /// drawn apart, and what a blur takes beside. A [flat] copy
  /// ([SceneOut.flat]) leaves some of them out.
  int passes({required bool flat}) => 0;

  /// Whether [passes] differs for a flat copy.
  bool get flatPassesDiffer => false;

  /// Set while reading the layer when what [enter] adds or what it holds
  /// changed.
  @protected
  bool edited = false;

  @override
  void removedFrom(GlassForm form) {
    form._logGone(bounds);
    _noteSitesLeft(form._next - 1);
  }

  // Tells each site inside where the walk stood as it left ([at]): what it
  // drew lay there in paint order.
  void _noteSitesLeft(int at) {
    if (this case SiteNode(:final facts)) facts._leftAt = at;
    for (var child = first; child != null; child = child.next) {
      if (child is OpenNode) child._noteSitesLeft(at);
    }
  }

  // The paint order of the first thing inside it that draws, if any: where a
  // change of what it gives its children shows. A container that moves,
  // clips, fades or filters what it holds draws nothing itself, and glass
  // inside it before anything drawn there reads what lies under it where
  // the plan now places the glass.
  int? get _firstDrawn {
    for (var node = first; node != null; node = node.next) {
      if (node is SiteNode || node is ForeignNode || node is! OpenNode) {
        return node.order;
      }
      if (node._firstDrawn case final order?) return order;
    }
    return null;
  }

  /// Whether the last [updateWorld] changed the pass it draws what it holds
  /// in: glass inside, reading what lies under it, then lies over another
  /// backdrop, so the change shows from the container's own place.
  @protected
  bool get passChanged => false;

  /// Whether Flutter pushes a layer of this kind in its parent's painting
  /// context, for a layer that holds no picture to tell.
  bool get paintsInPlace => true;

  /// How far the layer moves what it holds, or null where it does more than
  /// move it.
  Offset? get moves => Offset.zero;

  /// The bounds of the painting context Flutter pushes a layer of this kind
  /// with, where the layer itself holds them.
  Rect? get ownCanvas => null;

  /// The shift of the pictures of a painting context of its own, whose bounds
  /// Flutter may work out from its parent's.
  Offset freshShift(FormWorld outside) => Offset.zero;

  bool _placeCanvas(FormWorld outside) {
    Rect? own;
    for (
      var child = (layer as ContainerLayer).firstChild;
      child != null;
      child = child.nextSibling
    ) {
      if (child is PictureLayer && child is! LiquidGlassGroundLayer) {
        own = child.canvasBounds;
        break;
      }
    }
    final above = outside.canvas;
    final inPlace = own != null && above != null
        ? identical(own, above)
        : paintsInPlace;
    final step = moves;
    if (inPlace && step != null) {
      return world.placeCanvas(above ?? own, outside.canvasShift - step);
    }
    return world.placeCanvas(own ?? ownCanvas, freshShift(outside));
  }

  _Boundary? _boundary;
  bool _boundarySought = false;

  @override
  bool refreshIn(GlassForm form, FormWorld outside) {
    form._enter(this);
    final within = form._boundary;
    if (!_boundarySought) {
      _boundarySought = true;
      _boundary = within?.under(layer, world, form);
    }
    form._boundary = _boundary ?? within;
    final changed = _refresh(form, outside);
    form._boundary = within;
    return changed;
  }

  bool _refresh(GlassForm form, FormWorld outside) {
    final moved = updateWorld(outside) | _placeCanvas(outside);
    final before = bounds;
    final gone = form._goneAt.length;
    if (moved) {
      changedAt = form.frame;
      form._suppress++;
    }
    var changed = moved;
    if (shows) {
      if (_walkChildren(form)) changed = true;
    } else {
      _holdsComposed = composes;
      if (first != null || !bounds.isEmpty) {
        if (!moved) form._log(order, bounds);
        first = null;
        changed = true;
        edited = true;
      }
    }
    if (moved) {
      form._suppress--;
    }
    if (passes(flat: false) > 0) form._withPasses.add(this);
    end = form._next;
    if (changed) {
      _recomputeBounds();
      changedAt = form.frame;
      if (moved) {
        final from = passChanged
            ? order
            : min(
                _firstDrawn ?? order,
                gone < form._goneAt.length ? form._goneAt[gone] : end,
              );
        form
          .._log(from, before)
          .._log(from, bounds);
      }
    }
    if (edited) {
      edited = false;
      contentAt = form.frame;
    }
    return changed;
  }

  /// What the layer may draw beyond its children, in its parent's coordinates.
  Rect get extra => Rect.zero;

  void _recomputeBounds() {
    var union = extra;
    for (var child = first; child != null; child = child.next) {
      union = _union(union, child.extent);
    }
    bounds = union;
  }

  bool _walkChildren(GlassForm form) {
    final layer = this.layer as ContainerLayer;
    var changed = false;
    var composed = composes;
    var byKind = flatPassesDiffer;
    var pictures = 0;
    var old = first;
    FormNode? last;
    for (
      var child = layer.firstChild;
      child != null;
      child = child.nextSibling
    ) {
      FormNode node;
      if (old != null && identical(old.layer, child)) {
        node = old;
        old = old.next;
      } else {
        final found = _ahead(old, child);
        if (found != null) {
          var gone = old!;
          while (!identical(gone, found)) {
            gone.removedFrom(form);
            changed = true;
            edited = true;
            gone = gone.next!;
          }
          node = found;
          old = found.next;
        } else {
          node = _nodeOf(child)..parent = this;
          if (node is! OutputNode) changed = true;
          edited = true;
        }
      }
      if (node.refreshIn(form, world)) changed = true;
      if (node.contentAt == form.frame) edited = true;
      if (node.holdsComposed) composed = true;
      switch (node) {
        case PictureNode(picture: _?):
          pictures++;
        case OpenNode():
          pictures += node.leaves;
          if (node._flatDrawsOtherwise) byKind = true;
        default:
          break;
      }
      if (last == null) {
        first = node;
      } else {
        last.next = node;
      }
      last = node;
    }
    for (var gone = old; gone != null; gone = gone.next) {
      if (gone is! OutputNode) changed = true;
      edited = true;
      gone.removedFrom(form);
    }
    if (last == null) {
      first = null;
    } else {
      last.next = null;
    }
    _holdsComposed = composed;
    _flatDrawsOtherwise = byKind;
    leaves = pictures;
    return changed;
  }

  // A list item that left: its next siblings are the same layers.
  static FormNode? _ahead(FormNode? from, Layer child) {
    var node = from?.next;
    for (var i = 0; node != null && i < 8; i++) {
      if (identical(node.layer, child)) return node;
      node = node.next;
    }
    return null;
  }
}

// A copy replays these layers, so each case trusts that Flutter's layer draws
// in `addToScene` what its fields say, and that a container of a listed type
// adds nothing of its own. A new layer type in Flutter, or a listed one that
// starts to draw differently, is what to check here on an upgrade. A
// container of another type is trusted only to place its children where
// `applyTransform` says ([ForeignNode]); no copy replays it.
FormNode _nodeOf(Layer layer) {
  switch (layer) {
    case GlassSlotLayer():
      return OutputNode(layer);
    case LiquidGlassGroundLayer():
      return GroundNode(layer);
    case PictureLayer():
      return PictureNode(layer);
    // A list of videos under glass takes 17 passes on the Pixel 6a, against
    // 50 reading the backdrop, and a video's moving bars stay whole across
    // the glass's edge on the iPhone 16 Pro.
    case TextureLayer():
      return VolatileNode(layer, VolatileKind.texture);
    case PlatformViewLayer():
      return VolatileNode(layer, VolatileKind.platformView);
    case OpacitySeedLayer():
      return OwnNode(layer);
    case BackdropFilterLayer():
      return BackdropFilterNode(layer);
    case LiquidGlassBackdropFilterLayer():
      return SiteNode(layer, FilterPlanSite.of(layer), layer.site);
    case TransformTrackingLayer(:final tracked?):
      return SiteNode(layer, TrackedPlanSite.of(tracked), layer);
    case TransformLayer():
      return TransformNode(layer);
    case FollowerLayer():
      return FollowerNode(layer);
    case OpacityLayer():
      return AlphaNode(layer);
    case ImageFilterLayer():
      return FilterNode(layer);
    case ThinOffsetLayer():
      return ShiftNode(layer);
    case OffsetLayer() when layer.runtimeType == OffsetLayer:
      return ShiftNode(layer);
    case ColorFilterLayer():
      return ColorNode(layer);
    case LiquidGlassSeededMaskLayer():
      return SeedMaskNode(layer);
    case ShaderMaskLayer():
      return MaskNode(layer);
    case ClipRectLayer() ||
        ClipRRectLayer() ||
        ClipRSuperellipseLayer() ||
        ClipPathLayer() ||
        NativeClipLayer():
      return ClipNode(layer as ContainerLayer);
    case LeaderLayer():
      return ShiftNode(layer);
    case AnnotatedRegionLayer():
      return PlainNode(layer as ContainerLayer);
    case ContainerLayer() when layer.runtimeType == ContainerLayer:
      return PlainNode(layer);
    case ContainerLayer() when underlayEffectsOf(layer) != null:
      return EffectsNode(layer);
    case ContainerLayer():
      return ForeignNode(layer);
    case _:
      return VolatileNode(layer, VolatileKind.unknownLayer);
  }
}

// A repaint boundary the walk stands in.
final class _Boundary {
  _Boundary(this._object, this.world);

  final RenderObject _object;

  // What its layer gives its children.
  final FormWorld world;

  int _pastAt = -1;
  Rect? _past;

  // The boundary [layer], new right under this one, is of, giving its children
  // [world]; null where it is of none. The boundaries come up as this one
  // paints, so one look for them a frame costs less than that paint did.
  _Boundary? under(Layer layer, FormWorld world, GlassForm form) {
    if (layer is! OffsetLayer) return null;
    final under = form._boundariesUnder[this] ??= boundariesUnder(
      _object,
      TransformTrackingRenderObjectMixin.layerOf,
    );
    final object = under[layer];
    return object == null ? null : _Boundary(object, world);
  }

  // What it paints past its bounds ([paintedPast]), read once in a [frame]
  // that painted it.
  Rect? pastIn(int frame) {
    if (_pastAt != frame) {
      _pastAt = frame;
      _past = paintedPast(_object, ownPaintOf);
    }
    return _past;
  }
}

/// A container that adds nothing.
@internal
class PlainNode extends OpenNode {
  /// Creates the node.
  PlainNode(super.layer);

  @override
  bool updateWorld(FormWorld outside) => world.inherit(outside);
}

/// All one glass paints: what lies here moves back with its glass or lies over
/// it, as the plan decides from the glass's own facts.
@internal
final class OwnNode extends PlainNode {
  /// Creates the node.
  OwnNode(super.layer);

  @override
  bool refreshIn(GlassForm form, FormWorld outside) {
    final above = form._owner;
    form._owner = this;
    final changed = super.refreshIn(form, outside);
    form._owner = above;
    return changed;
  }
}

/// An offset: what most repaint boundaries are, and all a scroll changes.
@internal
class ShiftNode extends OpenNode {
  /// Creates the node.
  ShiftNode(super.layer);

  Offset get _offset => switch (layer) {
    OffsetLayer(:final offset) => offset,
    LeaderLayer(:final offset) => offset,
    _ => Offset.zero,
  };

  // A repaint boundary paints a context of its own; Flutter's leader and the
  // glass's own offset paint in their parent's.
  @override
  bool get paintsInPlace => layer is LeaderLayer || layer is ThinOffsetLayer;

  // Flutter hands a leader's painter its offset to cancel the leader's; the
  // glass hands its painter the parent's and moves what that drew.
  @override
  Offset? get moves => layer is ThinOffsetLayer ? Offset.zero : _offset;

  @override
  void enter(SceneOut out, Rect footprint) => out.at += _offset;

  Offset _placed = Offset.zero;

  @override
  bool updateWorld(FormWorld outside) {
    final offset = _offset;
    if (offset != _placed) {
      _placed = offset;
      parent?.edited = true;
    }
    return world.set(
      outside.base,
      outside.dx + offset.dx,
      outside.dy + offset.dy,
      outside.clip,
      outside.state,
      spread: outside.spread,
    );
  }
}

/// The facts of a site as the form writes them while it walks the frame.
@internal
final class WritableSiteFacts extends SiteFacts {
  /// Creates the facts of the site known as [id].
  WritableSiteFacts(this.id);

  @override
  final Object id;

  @override
  int get order => _order;
  int _order = 0;

  @override
  int get floor => _floor;
  int _floor = -1;

  /// Where the walk stood as its node left the tree this frame, if it did:
  /// what it drew lay there in paint order. Null where it is still in it,
  /// or left with nothing that said where.
  int? get leftAt => _leftAt;
  int? _leftAt;

  @override
  int get copyFloor => _copyFloor;
  int _copyFloor = -1;

  @override
  bool get copyFloorMoved => _copyFloorMoved;
  bool _copyFloorMoved = false;
  FormNode? _copyFloorNode;

  @override
  StateChain get state => _state;
  StateChain _state = StateChain.root;

  @override
  Rect? get clip => _clip;
  Rect? _clip;
  Rect? _walkClip;

  void _settleClip() {
    final own = _ask.clip;
    final walk = _walkClip;
    _clip = own == null
        ? walk
        : walk == null
        ? own
        : walk.intersect(own);
  }

  @override
  int get index => _index;
  int _index = 0;

  @override
  SiteAsk get ask => _ask;
  SiteAsk _ask = SiteAsk.none;

  // Glass draws no picture, so a fade or a clip around it reaches the dirty
  // log only through what was last noted here.
  StateChain _notedState = StateChain.root;
  Rect? _notedClip;
  bool _notedHidden = false;

  /// Takes its place in the walk: its [order] in paint order, its [index] in
  /// the frame's sites, and the [state] and [clip] it inherits.
  void placeInWalk({
    required int order,
    required int index,
    required StateChain state,
    required Rect? clip,
  }) {
    _order = order;
    _index = index;
    _leftAt = null;
    _copyFloor = order - 1;
    _state = state;
    _walkClip = clip;
    _settleClip();
  }

  @override
  int get askedAt => _askedAt;
  int _askedAt = 0;

  /// The frame its own glass last stood in the dirty log.
  int loggedAt = 0;

  @override
  int get changedAt => _changedAt;
  int _changedAt = 0;

  @override
  int get changingSince => _changingSince;
  int _changingSince = 0;

  @override
  bool get keepsChanging => _keepsChanging;
  bool _keepsChanging = false;

  /// Notes that it changed in [frame]; true where that may have it share a
  /// read with other glass than before: it had stood for
  /// [PlanPolicy.stepFrames], or [keepsChanging] says something else now in a
  /// frame that [showsTexture].
  bool noteChange(int frame, {required bool showsTexture}) {
    final stood = frame - _changedAt >= PlanPolicy.stepFrames;
    final goesOn = _changedAt > 0 && frame - _changedAt == 1;
    final other = stood || showsTexture && goesOn != _keepsChanging;
    if (stood) _changingSince = frame;
    _changedAt = frame;
    _keepsChanging = goesOn;
    return other;
  }

  @override
  Offset? get movedBy => _movedBy;
  Offset? _movedBy;

  /// Takes what the site asked as [was], its facts at another place in the
  /// tree a frame ago.
  void askOnFrom(WritableSiteFacts was) {
    _ask = was._ask;
    _askedAt = was._askedAt;
    _changedAt = was._changedAt;
    _changingSince = was._changingSince;
    _keepsChanging = was._keepsChanging;
  }

  /// Takes what its site asks in [frame]; true when it asks the plan for
  /// something else than the last ask ([SiteAsk.plansAs]).
  bool takeAsk(SiteAsk ask, {int frame = 0}) {
    if (ask == _ask) {
      _movedBy = Offset.zero;
      return false;
    }
    _movedBy = ask.movedFrom(_ask);
    _askedAt = frame;
    final plansAsBefore = ask.plansAs(_ask);
    _ask = ask;
    _settleClip();
    return !plansAsBefore;
  }

  /// Notes the [state], [clip] and hiding the dirty log now knows, after
  /// [takeAsk]; true when they are what it knew before.
  bool noteForLog() {
    final hidden = _ask.hidden;
    final same =
        _state.same(_notedState) &&
        _clip == _notedClip &&
        hidden == _notedHidden;
    _notedState = _state;
    _notedClip = _clip;
    _notedHidden = hidden;
    return same;
  }

  /// Takes its [floor], once every rect of the frame is known.
  void settleFloor(int floor) {
    assert(floor < _order, 'A floor lies under its site in paint order.');
    _floor = floor;
  }

  /// Takes its [copyFloor], the order of [node], or one under its own order
  /// with no node; true when it stops at another node than the last frame.
  bool settleCopyFloor(int floor, FormNode? node) {
    assert(floor < _order, 'A copy stops under its site in paint order.');
    _copyFloor = floor;
    _copyFloorMoved = !identical(node, _copyFloorNode);
    _copyFloorNode = node;
    return _copyFloorMoved;
  }

  /// Counts the frame's [sites] under its [floor]; true when the count
  /// changed. The plan compares a floor only with other sites' order.
  bool countSitesUnderFloor(List<SiteFacts> sites) {
    var under = 0;
    while (under < _index && sites[under].order < _floor) {
      under++;
    }
    final changed = under != _sitesUnderFloor;
    _sitesUnderFloor = under;
    return changed;
  }

  int _sitesUnderFloor = -1;
}

/// The walk's node of a site ([SiteFacts]). It has one [facts] for its life.
@internal
final class SiteNode extends ShiftNode implements SiteWalk {
  /// Creates the node.
  SiteNode(super.layer, this.site, this.frameSite)
    : facts = WritableSiteFacts(layer);

  @override
  bool get paintsInPlace => true;

  /// What the plan reads of it, and the form writes.
  final WritableSiteFacts facts;

  /// What the plan reads of the site's layer.
  final PlanSite site;

  /// What every planner tells the site's layer of a frame: the composer
  /// prepares it before it asks [site], and ends its frame after the plan is
  /// drawn.
  final FrameSite frameSite;

  Matrix4? _screen;
  Offset _screenAt = Offset.zero;
  int _screenStamp = -1;

  /// The transform from the coordinates [at] in this layer's to the screen's
  /// logical pixels, and whether what lies above can say it: a filter above
  /// moves things in ways no matrix tells. Allocates only when it changed.
  @override
  Matrix4? screenTransform(Offset at) {
    if (world.spread > 0) return null;
    final held = _screen;
    if (held != null && _screenStamp == world.stamp && _screenAt == at) {
      return held;
    }
    final next = world.base.clone()
      ..translateByDouble(world.dx + at.dx, world.dy + at.dy, 0, 1);
    _screen = next;
    _screenAt = at;
    _screenStamp = world.stamp;
    return next;
  }

  @override
  bool get composes => true;

  GlassForm? _form;
  int _seen = -1;

  /// Whether this frame's walk reached the site and found nothing changed
  /// around it: where it lies, and all that its parent holds, which is all
  /// that paints with it.
  @override
  bool get rests {
    final frame = _form?.frame;
    return frame == _seen &&
        changedAt != frame &&
        parent != null &&
        parent!.changedAt != frame;
  }

  @override
  bool refreshIn(GlassForm form, FormWorld outside) {
    _form = form;
    _seen = form.frame;
    facts.placeInWalk(
      order: form._next,
      index: form._sites.length,
      state: outside.state,
      clip: outside.clip,
    );
    form._sites.add(facts);
    form._siteNodes.add(this);
    final above = form._owner;
    form._owner = this;
    final changed = super.refreshIn(form, outside);
    form._owner = above;
    return changed;
  }
}
