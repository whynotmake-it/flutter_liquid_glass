import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/composer/liquid_glass_underlay.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/composer/tracked_plan_site.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/scenery.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/rendering/ancestor_clip.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/clip_shape.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/rendering/ground_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/rendering/painted_ink.dart';
import 'package:liquid_glass_renderer/src/rendering/retained_glass_clip.dart';
import 'package:liquid_glass_renderer/src/rendering/seeded_mask_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';

part 'package:liquid_glass_renderer/src/composer/glass_form_layers.dart';
part 'package:liquid_glass_renderer/src/composer/glass_form_nodes.dart';
part 'package:liquid_glass_renderer/src/composer/glass_form_open.dart';
part 'package:liquid_glass_renderer/src/composer/glass_form_sight.dart';

const Rect _everywhere = Rect.largest;

Rect _union(Rect a, Rect b) {
  if (a.isEmpty) return b;
  if (b.isEmpty) return a;
  return a.expandToInclude(b);
}

/// The frame in paint order, retained and compared with the layer tree once a
/// frame.
///
/// A layer keeps its dirty bit private and a composited property update changes
/// a layer without touching its children, so the walk visits every layer. An
/// unchanged layer costs a few compares and allocates nothing.
///
/// After [lower], everything here equals what a fresh [GlassForm] of the same
/// tree would hold. The soundness test asserts it after every generated
/// mutation.
@internal
final class GlassForm implements PlanScenery {
  @override
  final DirtyLog dirty = DirtyLog();

  /// This frame's number.
  int frame = 0;

  /// Layers visited by the last [lower], for tests.
  int get length => _count;

  /// The sites of the last [lower], in paint order.
  @override
  List<WritableSiteFacts> get sites => _sites;
  List<WritableSiteFacts> _sites = [];
  List<WritableSiteFacts> _lastSites = [];

  // Whether the sites are those of the last frame, in that order.
  bool _sitesKept = false;

  /// Whether a site asks this frame what it did not ask the last, or stands
  /// under another clip or state, or over other glass, than it did.
  bool get sitesChanged => _sitesChanged;
  bool _sitesChanged = false;

  @override
  bool get sitesAsBefore => _sitesKept && !_sitesChanged;

  /// Asks every site of the frame what it needs at the pixels of [view],
  /// and settles what the asks decide: the sites gone since the last frame,
  /// and each site's floor.
  void askSites(ViewPixels view) {
    _noteSitesGone();
    for (final node in _siteNodes) {
      node.frameSite.prepare(view, walk: node);
      noteAsk(node.facts, node.site.ask(view, walk: node));
    }
    _noteChanges();
    _settleFloors();
  }

  // Notes the sites that changed this frame. Glass that stood may fall into
  // step with other glass as it changes ([SiteFacts.outOfStep]), so the
  // sites group anew.
  void _noteChanges() {
    for (final site in _sites) {
      if ((site.askedAt == frame ||
              site.loggedAt == frame ||
              _changedUnder(site)) &&
          site.noteChange(frame, showsTexture: _volatileCount > 0)) {
        _sitesChanged = true;
      }
    }
  }

  // Whether something changed this frame where [site] reads, above the ground
  // that hides the rest from it.
  bool _changedUnder(SiteFacts site) {
    final SiteFacts(:order, :ask) = site;
    if (!dirty.under(order, ask.reads).any(ask.readsIn)) return false;
    final ground = _groundOf(site);
    return ground == null ||
        lastChangedUnder(order, ask.reads, ground: ground) >= frame;
  }

  PlanGround? _groundOf(SiteFacts site) {
    final reads = site.ask.reads;
    return groundUnder(
      site.order,
      reads.inflate(_copyReach / _dpr).intersect(_screen),
      reads,
      glass: site.order,
      drawn: site.drawnInClip,
    );
  }

  final List<SiteNode> _siteNodes = [];

  /// The site nodes, parallel to [sites].
  List<SiteNode> get siteNodes => _siteNodes;

  /// The screen in logical pixels.
  Rect get screen => _screen;
  Rect _screen = Rect.zero;

  /// The screen's device pixels per logical pixel.
  double get devicePixelRatio => _dpr;

  Layer? _root;
  double _dpr = 0;
  OpenNode? _top;
  late FormWorld _outside;

  final List<FormNode> _flat = [];
  int _count = 0;
  final List<VolatileZone> _volatile = [];
  int _volatileCount = 0;

  // Whether this frame holds a [ForeignNode], which the scene's build tells
  // about.
  bool _foreignSeen = false;
  bool _checkingForeign = false;

  // The containers a copy draws as a layer apart, each after what it holds.
  final List<OpenNode> _withPasses = [];

  final List<SeedMaskNode> _seedMasks = [];

  // The grounds that hide some of what lies below them, in paint order.
  final List<GroundNode> _grounds = [];

  int _suppress = 0;
  int _next = 0;
  OpenNode? _owner;

  // The view, which holds the outermost boundaries.
  _Boundary? _view;

  // The innermost repaint boundary round what the walk reads.
  _Boundary? _boundary;

  // The boundaries right under each one the walk of this frame looked in.
  final _boundariesUnder = <_Boundary, Map<Layer, RenderObject>>{};

  /// Compares [root]'s tree with the last frame's, on a [screen] in logical
  /// pixels.
  void lower(ContainerLayer root, double devicePixelRatio, Rect screen) {
    frame++;
    dirty.clear();
    _sitesChanged = false;
    _next = 0;
    _count = 0;
    _volatileCount = 0;
    _goneAt.clear();
    _foreignSeen = false;
    _withPasses.clear();
    _seedMasks.clear();
    _grounds.clear();
    final recycled = _lastSites;
    _lastSites = _sites;
    _sites = recycled;
    _sites.length = 0;
    _siteNodes.length = 0;
    _screen = screen;
    if (!identical(root, _root) || devicePixelRatio != _dpr) {
      _root = root;
      _view = null;
      _dpr = devicePixelRatio;
      _outside = FormWorld(
        Matrix4.diagonal3Values(1 / devicePixelRatio, 1 / devicePixelRatio, 1),
      );
      _top = switch (_nodeOf(root)) {
        final OpenNode node => node,
        _ => PlainNode(root),
      };
      dirty.add(0, _everywhere);
    }
    _boundary = switch (root.owner) {
      final RenderObject view => _view ??= _Boundary(view, _outside),
      _ => null,
    };
    _top!.refreshIn(this, _outside);
    _boundariesUnder.clear();
    _flat.length = _count;
    _volatile.length = _volatileCount;
    if (_foreignSeen && !_checkingForeign) {
      _checkingForeign = true;
      // After the frame: the scene is built, and what a foreign layer says
      // of its place then decides the zones of the frames to come.
      SchedulerBinding.instance.addPostFrameCallback(_checkForeign);
    }
    assert(
      _sites.length == _siteNodes.length,
      'Every site has exactly one site node.',
    );
  }

  /// Has each seeded mask of the frame ([LiquidGlassSeededMaskLayer]) seed
  /// its pass while something inside it reads its backdrop this frame, a
  /// backdrop filter that reads its own or glass or a filter the plan has
  /// read the backdrop, whatever else inside draws from copies, which read
  /// past the mask's pass. Runs once the sites know their fates, before the
  /// scene is built, so a seed is never a frame late.
  void seedMasks() {
    for (final mask in _seedMasks) {
      (mask.layer as LiquidGlassSeededMaskLayer).seeded = _seeds(mask);
    }
  }

  bool _seeds(SeedMaskNode mask) {
    for (final node in _siteNodes) {
      if (node.order <= mask.order) continue;
      if (node.order >= mask.end) break;
      if (_readsBackdrop(node.site)) return true;
    }
    for (var i = 0; i < _volatileCount; i++) {
      if (_volatile[i] case BackdropFilterNode(:final order)
          when order > mask.order && order < mask.end) {
        return true;
      }
    }
    return false;
  }

  static bool _readsBackdrop(PlanSite site) {
    if (site
        case TrackedPlanSite(
          tracked: final LiquidGlassRenderObject glass,
        )
        when glass.attached && glass.readsBackdrop) {
      return true;
    }
    return switch (site.fate) {
      ShownFate(read: GlassRead(source: BackdropRead())) => true,
      _ => false,
    };
  }

  void _checkForeign(Duration _) {
    _checkingForeign = false;
    for (var i = 0; i < _volatileCount; i++) {
      if (_volatile[i] case final ForeignNode node) node._checkPlacement();
    }
  }

  // Logs what glass that left drew. A layer holding it may cover nothing of
  // its own, and what reads over it holds its glass. Glass that left one
  // container for another, as that of a page which starts to slide, asks on
  // from what it asked there.
  void _noteSitesGone() {
    final last = _lastSites;
    var held = last.length == _sites.length;
    for (var i = 0; held && i < last.length; i++) {
      held = identical(last[i], _sites[i]);
    }
    _sitesKept = held;
    if (held) return;
    final kept = Set<SiteFacts>.identity()..addAll(_sites);
    final gone = Map<Object, WritableSiteFacts>.identity();
    for (final site in last) {
      if (kept.contains(site)) continue;
      dirty.add(site.leftAt ?? -1, site.ask.drawn);
      gone[site.id] = site;
    }
    if (gone.isEmpty) return;
    for (final site in _sites) {
      if (gone[site.id] case final was?) site.askOnFrom(was);
    }
  }

  void _enter(FormNode node) {
    node
      ..order = _next++
      ..owner = _owner;
    if (_count == _flat.length) {
      _flat.add(node);
    } else {
      _flat[_count] = node;
    }
    _count++;
  }

  void _log(int order, Rect rect) {
    if (_suppress == 0) dirty.add(order, rect);
  }

  // A node that left has no order this frame. Its place is where the walk
  // stands: what comes next, the first that painted over it, gets [_next].
  void _logGone(Rect rect) {
    _goneAt.add(_next - 1);
    _log(_next - 1, rect);
  }

  // Where the walk stood as each node that left this frame went, logged or
  // not, in paint order.
  final List<int> _goneAt = [];

  /// The root's node, once a [lower] found one.
  FormNode? get top => _top;

  /// The node at [order] in paint order.
  FormNode nodeAt(int order) => _flat[order];

  /// Takes what [site] asks this frame, and logs where its glass moved or
  /// changed, which what lies over it reads.
  void noteAsk(WritableSiteFacts site, SiteAsk ask) {
    final last = site.ask;
    final asked = site.takeAsk(ask, frame: frame);
    final around = site.noteForLog();
    if (asked || !around) _sitesChanged = true;
    if (around && last.drawn == ask.drawn && last.paints == ask.paints) return;
    site.loggedAt = frame;
    dirty.add(site.order, _union(last.drawn, ask.drawn));
  }

  // The facts of the sites a slot shows, this frame.
  Map<PlanSite, SiteFacts> get _glassShown => _glassShownOrNull ??= {
    for (final node in _siteNodes) node.site: node.facts,
  };
  Map<PlanSite, SiteFacts>? _glassShownOrNull;

  // Finds where each site may share a filter, once its rects are known.
  void _settleFloors() {
    _glassShownOrNull = null;
    for (final site in _sites) {
      site.settleFloor(site.ask.hidden ? -1 : floorOf(site));
      if (site.countSitesUnderFloor(_sites)) _sitesChanged = true;
      final pointwise = site.ask.pointwise && !site.ask.hidden;
      final copyFloor = pointwise
          ? copyFloorOf(site, _glassShown)
          : site.order - 1;
      final node = pointwise && copyFloor >= 0 ? _flat[copyFloor] : null;
      if (site.settleCopyFloor(copyFloor, node)) _sitesChanged = true;
    }
  }

  /// The order of the last thing a copy for [site] replays: a leaf that
  /// meets what it reads, content that may reach it, or glass. Nothing from
  /// there to the site reaches what it reads, so a site that reads only the
  /// pixel it draws ([SiteAsk.pointwise]) reads the same copy taken there,
  /// and rows of a list that move with it leave that copy as it was.
  ///
  /// Glass ends it where a read for [site] holds that glass, what the two
  /// paint meeting ([SiteFacts.drawnInClip]): what a slot shows has no
  /// bounds here, and a copy draws no other glass. [glass] holds the facts
  /// of the sites a slot shows. Rects that only touch, but for rounding, do
  /// not meet: a row's bounds end where the next row's begin.
  int copyFloorOf(SiteFacts site, Map<PlanSite, SiteFacts> glass) {
    final reads = site.ask.reads.deflate(precisionErrorTolerance);
    var i = site.order - 1;
    while (i >= 0) {
      final node = _flat[i];
      final parent = node.parent;
      if (parent != null &&
          parent.end <= site.order &&
          !parent.holdsComposed &&
          !meets(parent.bounds, reads)) {
        i = parent.order - 1;
        continue;
      }
      switch (node) {
        case PictureNode(:final screen):
          if (meets(screen, reads)) return i;
        case final VolatileZone zone:
          if (zone.reaches(this, reads)) return i;
        case OutputNode(site: final shown?):
          if (glass[shown] case final facts?
              when !meets(facts.drawnInClip, site.drawnInClip)) {
            break;
          }
          return i;
        case SiteNode(:final facts):
          if (meets(facts.ask.drawn, reads)) return i;
        case OpenNode() || OutputNode():
          break;
      }
      i--;
    }
    return -1;
  }

  /// The order of the last thing painted under [site]'s body: a leaf meeting
  /// what it draws, or anything that can't be replayed meeting what it reads.
  ///
  /// Walks back from the site, skipping groups its rects miss, so it usually
  /// stops at the card under the glass a few nodes back.
  ///
  /// A picture has the bounds of the repaint boundary round it, and glass lies
  /// clear of a label in it by what the render objects say they painted
  /// ([PictureNode.inkOnScreen]). A label between two shapes of the site lies
  /// under neither ([SiteAsk.parts]).
  int floorOf(SiteFacts site) {
    var beside = 0;
    final drawn = site.ask.drawn;
    final reads = site.ask.reads;
    var i = site.order - 1;
    while (i >= 0) {
      final node = _flat[i];
      // What another site paints with its glass moves back with it or lies
      // over it, as the plan decides from that site's own facts.
      final other = node.owner;
      if (other != null && other.end <= site.order) {
        i = other.order - 1;
        continue;
      }
      final parent = node.parent;
      if (parent != null &&
          parent.end <= site.order &&
          !meets(parent.bounds, reads) &&
          !meets(parent.bounds, drawn)) {
        i = parent.order - 1;
        continue;
      }
      switch (node) {
        case PictureNode(:final screen):
          if (site.ask.paintsIn(screen) &&
              (++beside > _mostBeside ||
                  node.inkOnScreen.any(site.ask.shows))) {
            return i;
          }
        case final VolatileZone zone:
          if (zone.reaches(this, reads)) return i;
        case OpenNode() || OutputNode():
          break;
      }
      i--;
    }
    return -1;
  }

  // The pictures whose bounds hold a site, painted beside it, that it looks
  // past for its floor: the rows of a long list painted in one boundary.
  static const int _mostBeside = 24;

  // The most device pixels along each side a copy reaches past what a site
  // reads: a coarse copy holds whole pixels of its own.
  static const int _copyReach = 16;

  VolatileZone? _limiting(SiteFacts site) {
    VolatileZone? limiting;
    if (_volatileCount == 0) return null;
    final ground = _groundOf(site);
    for (var i = 0; i < _volatileCount; i++) {
      final node = _volatile[i];
      if (node.order >= site.order) continue;
      if (ground != null && node.end <= ground.order) continue;
      // A copy leaves out what such a container holds, glass included.
      final holds = site.order < node.end;
      if (!holds &&
          !site.ask.partReads.any((part) => node.reaches(this, part))) {
        continue;
      }
      if (node.kind.limit == ReadLimit.backdropOnly) return node;
      limiting ??= node;
    }
    return limiting;
  }

  @override
  Iterable<Rect> leftOutOf(GlassRead read) sync* {
    if (!read.hasGaps) return;
    for (var i = read.ground?.order ?? 0; i < read.stop && i < _count; i++) {
      final screen = switch (_flat[i]) {
        PictureNode(picture: _?, :final screen) => screen,
        VolatileNode(:final screen) => screen,
        _ => null,
      };
      if (screen != null && read.leavesOut(screen)) yield screen;
    }
  }

  /// Whether a texture that takes new frames shows on the screen: the engine
  /// draws the last scene again for each of them, with no frame of the app's.
  bool get showsTexture {
    for (var i = 0; i < _volatileCount; i++) {
      if (_volatile[i]
          case VolatileNode(
            layer: TextureLayer(freeze: false),
            :final screen,
          )
          when meets(screen, _screen)) {
        return true;
      }
    }
    return false;
  }

  @override
  ReadLimit limitUnder(SiteFacts site) =>
      _limiting(site)?.kind.limit ?? ReadLimit.none;

  @override
  String? whyLimited(SiteFacts site) => switch (_limiting(site)) {
    final node? => node.kind.reasonFor(node.layer),
    null => null,
  };

  @override
  PlanGround? groundUnder(
    int order,
    Rect copied,
    Rect footprint, {
    required int glass,
    required Rect drawn,
  }) {
    for (var i = _grounds.length - 1; i >= 0; i--) {
      final ground = _grounds[i];
      if (ground.order >= order) continue;
      if (ground.holdsAsPage(glass, drawn, _screen, 1 / _dpr)) {
        return ground.page;
      }
      if (encloses(ground.shown, copied) &&
          ground.showsAllOf(footprint.intersect(ground.shown))) {
        return ground;
      }
    }
    return null;
  }

  @override
  ReadSight sightOver(PlanGround ground, int order, Rect seen) =>
      _SightWalk(ground.order, order, seen, _glassShown).from(_top!);

  @override
  int passesUnder(
    int order,
    Rect footprint, {
    required bool flat,
    PlanGround? ground,
  }) {
    var total = 0;
    for (final node in _withPasses) {
      if (node.order >= order) continue;
      if (ground != null && node.end <= ground.order) continue;
      if (node.end > order ||
          node.holdsComposed ||
          meets(node.bounds, footprint)) {
        total += node.passes(flat: flat);
      }
    }
    return total;
  }

  @override
  int lastChangedUnder(int order, Rect footprint, {PlanGround? ground}) {
    var latest = 0;
    var i = ground?.order ?? 0;
    while (i < order && i < _count) {
      final node = _flat[i];
      if (node is OpenNode &&
          node.end <= order &&
          !meets(node.bounds, footprint)) {
        i = node.end;
        continue;
      }
      if (node.changedAt > latest && meets(node.extent, footprint)) {
        latest = node.changedAt;
      }
      i++;
    }
    return latest;
  }
}

/// What a container gives its children. Retained: an unchanged frame writes
/// nothing and allocates nothing.
@internal
final class FormWorld {
  /// Creates the world outside everything, under [base].
  FormWorld(this.base);

  /// The transform to the screen, without [dx] and [dy].
  Matrix4 base;

  /// The horizontal translation after [base].
  double dx = 0;

  /// The vertical translation after [base].
  double dy = 0;

  /// The clip on the screen, if any.
  Rect? clip;

  /// Inherited alpha, filters and clips.
  StateChain state = StateChain.root;

  /// How far, in the units [reaching] answers in, a filter above may spread
  /// what is drawn here: the reach of a blur, or infinity for a filter that
  /// may move it anywhere. Under one, [clip] holds only the clips inside it,
  /// which it spreads as well.
  double spread = 0;

  /// Whether a filter above may move what is drawn anywhere.
  bool get filtered => spread == double.infinity;

  /// Bumped when anything above changed.
  int stamp = 1;

  /// The shift from the canvas bounds of a picture painted here to where it
  /// draws. Flutter records a picture's bounds in its painting context, and a
  /// layer pushed in its parent's context, a leader or the opacity of
  /// [PaintingContext.pushOpacity], moves what it holds but not those bounds.
  Offset canvasShift = Offset.zero;

  /// The canvas bounds the pictures of this painting context share, once a
  /// picture showed them. A layer pushed in its parent's context shares the
  /// instance; a context of its own records a new one.
  Rect? canvas;

  /// Writes [canvas] and [canvasShift]; true when the shift differs.
  bool placeCanvas(Rect? canvas, Offset shift) {
    this.canvas = canvas;
    if (shift == canvasShift) return false;
    canvasShift = shift;
    stamp++;
    return true;
  }

  /// Where [local] lands on the screen.
  Rect reaching(Rect local) {
    if (filtered) return _everywhere;
    final bounds = placing(local);
    final held = clip;
    final cut = held == null ? bounds : held.intersect(bounds);
    return spread == 0 || cut.isEmpty ? cut : cut.inflate(spread);
  }

  /// Where [local] lies on the screen, whatever clips it and with no filter.
  Rect placing(Rect local) =>
      MatrixUtils.transformRect(base, local.shift(Offset(dx, dy)));

  /// The transform from the screen to what [placing] takes, or null where
  /// all that is drawn here lies in no area.
  Matrix4? toLocal() =>
      Matrix4.tryInvert(base)?..leftTranslateByDouble(-dx, -dy, 0, 1);

  /// Takes the values of [outside]; true when any differs.
  bool inherit(FormWorld outside) => set(
    outside.base,
    outside.dx,
    outside.dy,
    outside.clip,
    outside.state,
    spread: outside.spread,
  );

  /// Writes the values; true when any differs.
  ///
  /// An equal [base] counts as the same and the held one stays, so a producer
  /// that builds an equal matrix each frame changes nothing below it.
  bool set(
    Matrix4 base,
    double dx,
    double dy,
    Rect? clip,
    StateChain state, {
    required double spread,
  }) {
    final sameBase = _sameMatrix(this.base, base);
    if (sameBase &&
        this.dx == dx &&
        this.dy == dy &&
        (identical(this.clip, clip) || this.clip == clip) &&
        identical(this.state, state) &&
        this.spread == spread) {
      return false;
    }
    // Nodes below compare the base by identity to keep their own matrices.
    if (!sameBase) this.base = base;
    this.dx = dx;
    this.dy = dy;
    this.clip = clip;
    this.state = state;
    this.spread = spread;
    stamp++;
    return true;
  }

  // Producers keep their matrix while its value holds, so identity settles
  // nearly every compare; the 16 doubles are read only for a new instance.
  static bool _sameMatrix(Matrix4 a, Matrix4 b) {
    if (identical(a, b)) return true;
    final x = a.storage;
    final y = b.storage;
    for (var i = 0; i < 16; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }
}
