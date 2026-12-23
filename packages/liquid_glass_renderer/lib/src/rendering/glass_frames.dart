import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/full_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';
import 'package:liquid_glass_renderer/src/rendering/warm_up.dart';

/// What plans the glass of one view's frame, between paint and the scene
/// ([GlassFrames]).
///
/// Unless another planning is installed ([GlassFrames.install]), each view's
/// glass is planned by [DirectReads]: every glass reads its own backdrop.
@internal
abstract interface class GlassPlanner {
  /// Whether glass reads copies of what lies under it in place of its
  /// backdrop: only a planner that lays copies out and replays them can.
  bool get readsCopies;

  /// Asks every site of the scene under [root] what it needs and has each
  /// draw what the frame's plan gives it, before the scene is built.
  /// [painted] says whether glass painted since the last plan. [sites] are
  /// the sites of the view's glass, for a planner that does not walk the
  /// layers to find them.
  ///
  /// With [inImage] the scene is an image of some layer under [root], which
  /// may reach past the screen and past the clips above that layer.
  void plan(
    ContainerLayer root, {
    required bool Function() painted,
    required Iterable<FrameSite> sites,
    bool inImage = false,
  });

  /// Lets go of what it holds.
  void dispose();
}

/// The planner where none is installed: each glass and each
/// [LiquidGlassBackdropFilterLayer] reads its own backdrop, which it binds as
/// it paints. Every site of the view's glass is prepared, so that it reads
/// where it lies this frame; the layers around them are not walked, so a
/// frame costs what its glass does, however many layers the page holds.
@internal
final class DirectReads implements GlassPlanner {
  /// Creates the planner.
  DirectReads();

  @override
  bool get readsCopies => false;

  @override
  void plan(
    ContainerLayer root, {
    required bool Function() painted,
    required Iterable<FrameSite> sites,
    bool inImage = false,
  }) {
    final view = root.owner;
    if (view is! RenderView) return;
    final pixels = ViewPixels(view.configuration.devicePixelRatio);
    final prepared = sites.toList();
    for (final site in prepared) {
      site.prepare(pixels);
    }
    for (final site in prepared) {
      site.endFrame();
    }
  }

  @override
  void dispose() {}
}

/// How the glass of every view is planned: the planner each view's glass
/// makes and what it adds to the warm-up (`precacheLiquidGlass`).
@internal
final class GlassPlanning {
  /// Creates a planning.
  const GlassPlanning({required this.newPlanner, this.warmUp});

  /// The planning where none is installed: each glass reads its own
  /// backdrop ([DirectReads]), and the warm-up draws full glass alone.
  static const direct = GlassPlanning(newPlanner: DirectReads.new);

  /// Makes the planner of one view's glass.
  final GlassPlanner Function() newPlanner;

  /// What the planner adds to the warm-up, if anything.
  final CopyWarmUp? warmUp;
}

/// The glass of one view, seen once a frame between paint and compositing.
///
/// A child [PipelineOwner] of the view's owner. Flutter flushes a child owner
/// after the parent's own nodes, phase by phase, and paints every view before
/// the first scene is built, so [flushCompositingBits] runs after layout and
/// before paint, and [flushPaint] after paint and before any scene. Layer
/// mutations made there are propagated by the update pass that follows.
///
/// Before paint it polls where each tracked object is on the screen, so glass
/// that moved past what its retained layers can follow repaints in this frame,
/// and asks each tracked object with a repaint boundary marked under it whether
/// it would paint late ([TransformTrackingRenderObjectMixin.paintsLate]), and
/// marks it to paint in this frame if so. After paint its [GlassPlanner] plans
/// the frame, before any scene is built. Then it submits the frame's
/// flutter_gpu passes.
///
/// What cannot be known before paint stays a frame late: a shape under a
/// [RenderFollowerLayer] whose leader moved this frame, as the leader's offset
/// exists only after paint. Such a mark is counted apart, in
/// [GlassWork.lateMarks].
///
/// One per view owner, adopted by the first render object holding a glass layer
/// that attaches there, tracked ([track]) or a host ([host]), and dropped and
/// disposed when the last one detaches, so a view owner that is disposed never
/// holds one.
@internal
final class GlassFrames extends PipelineOwner {
  GlassFrames._(this._view) : super(onSemanticsUpdate: _noSemantics);

  factory GlassFrames._adopt(PipelineOwner owner) {
    if (_of(owner) case final frames?) return frames;
    final frames = GlassFrames._(owner);
    owner.adoptChild(frames);
    return frames;
  }

  /// How every view's glass is planned: [GlassPlanning.direct] until
  /// another is installed ([install]).
  static GlassPlanning get planning => _planning;
  static GlassPlanning _planning = GlassPlanning.direct;

  /// Has every view's glass planned as [planning] says, from each view's
  /// next frame on, and where a warm-up already ran, runs it again with what
  /// [planning] adds. Only [GlassPlanning.direct] gives way, and once:
  /// installing the same planning again changes nothing.
  static void install(GlassPlanning planning) {
    if (identical(_planning, planning)) return;
    assert(
      identical(_planning, GlassPlanning.direct),
      'Glass is planned by another planning already, which stays once '
      'installed.',
    );
    _planning = planning;
    if (planning.warmUp != null) FullGlass.warmAgain();
  }

  /// Puts [GlassPlanning.direct] back, for a test of what glass draws
  /// without another planning. No glass may be attached then: an app never
  /// goes back.
  @internal
  static void debugInstallDirect() {
    assert(
      _under(RendererBinding.instance.rootPipelineOwner).isEmpty,
      'Glass is attached; put the direct planning back before any attaches.',
    );
    _planning = GlassPlanning.direct;
  }

  /// Whether glass that attached to [owner] reads copies of what lies under
  /// it, as its view's planner decides.
  static bool readsCopies(PipelineOwner owner) =>
      _of(owner)?._planner.readsCopies ?? false;

  // The view's owner, which adopted this and holds its tracked objects.
  final PipelineOwner _view;

  GlassPlanner? _held;
  GlassPlanning? _heldFrom;

  GlassPlanner get _planner {
    if (_held case final held?) return held;
    _heldFrom = _planning;
    return _held = _planning.newPlanner();
  }

  // Whether the planner read copies when the view last painted.
  bool? _paintedForCopies;

  // Before the view paints, takes a planning installed since the last frame
  // and notes whether its planner reads copies: glass paints for both, so
  // where either changed, each tracked object paints again.
  void _takePlanning() {
    var repaint = false;
    if (_held case final held? when !identical(_heldFrom, _planning)) {
      held.dispose();
      _held = null;
      repaint = true;
    }
    final copies = _planner.readsCopies;
    if (_paintedForCopies != null && _paintedForCopies != copies) {
      repaint = true;
    }
    _paintedForCopies = copies;
    if (!repaint) return;
    for (final tracked in _tracked) {
      tracked.markNeedsPaint();
    }
  }

  // Counts the passes that ask tracked objects before paint; each holds the
  // pass that last asked it.
  int _pass = 0;

  // It owns no render object; with semantics enabled it still gets a
  // semantics owner, which never has anything to send.
  static void _noSemantics(SemanticsUpdate update) => update.dispose();

  /// Starts following [tracked] on the glass of [owner]'s view, adopting it
  /// under [owner] if [owner] has none. Call from a render object's `attach`.
  static void track(
    PipelineOwner owner,
    TransformTrackingRenderObjectMixin tracked,
  ) {
    GlassFrames._adopt(owner)._tracked.add(tracked);
  }

  /// Stops following [tracked]. The last tracked object or host to leave
  /// drops the view's glass. Call from a render object's `detach`, before
  /// `super.detach`.
  static void untrack(
    PipelineOwner owner,
    TransformTrackingRenderObjectMixin tracked,
  ) {
    final frames = _of(owner);
    if (frames == null || !frames._tracked.remove(tracked)) return;
    frames._dropIfEmpty(owner);
  }

  /// Plans the scenes of [owner]'s view for [holder], a render object that
  /// holds a glass layer without being tracked, adopting the view's glass
  /// under [owner] if it has none. Call from a render object's `attach`.
  static void host(PipelineOwner owner, LiquidGlassBackdropFilterHost holder) {
    GlassFrames._adopt(owner)._hosts.add(holder);
  }

  /// Stops planning for [holder]. The last tracked object or host to leave
  /// drops the view's glass. Call from a render object's `detach`, before
  /// `super.detach`.
  static void unhost(
    PipelineOwner owner,
    LiquidGlassBackdropFilterHost holder,
  ) {
    final frames = _of(owner);
    if (frames == null || !frames._hosts.remove(holder)) return;
    frames._dropIfEmpty(owner);
  }

  void _dropIfEmpty(PipelineOwner owner) {
    if (_tracked.isNotEmpty || _hosts.isNotEmpty) return;
    owner.dropChild(this);
    dispose();
  }

  // The pipeline owner of the view whose scene [layer] is in, if a view's.
  static PipelineOwner? _viewOwnerOf(Layer layer) => switch (layer.owner) {
    RenderView(:final owner?) => owner,
    _ => null,
  };

  static GlassFrames? _of(PipelineOwner owner) {
    GlassFrames? found;
    owner.visitChildren((child) {
      if (child is GlassFrames) found = child;
    });
    return found;
  }

  /// The glass of the views under [root] and its descendant owners, for
  /// benches and tests.
  @visibleForTesting
  static List<GlassFrames> debugAllUnder(PipelineOwner root) => _under(root);

  static List<GlassFrames> _under(PipelineOwner root) {
    final all = <GlassFrames>[];
    void visit(PipelineOwner owner) {
      if (owner is GlassFrames) all.add(owner);
      owner.visitChildren(visit);
    }

    visit(root);
    return all;
  }

  /// The planner this view's glass is planned by, for tests.
  @visibleForTesting
  GlassPlanner get debugPlanner => _planner;

  /// Whether this view's glass is being planned, for tests.
  @visibleForTesting
  bool get debugInPlan => _inPlan;

  /// Marks [node] to paint again from a decision made between paint and the
  /// scene. While its view's glass is planned, the frame's paint is over
  /// and the node paints in the next frame, as a mark made while the scene
  /// is built would.
  static void repaint(RenderObject node) {
    if (!kReleaseMode) GlassWork.marks++;
    final owner = node.owner;
    if (owner == null || !(_of(owner)?._inPlan ?? false)) {
      node.markNeedsPaint();
      return;
    }
    if (!kReleaseMode) GlassWork.lateMarks++;
    // After the frame: paint is over, so the mark is the next frame's.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (node.attached) node.markNeedsPaint();
    });
  }

  final Set<TransformTrackingRenderObjectMixin> _tracked = Set.identity();
  final Set<LiquidGlassBackdropFilterHost> _hosts = Set.identity();
  bool _inPlan = false;

  // Whether glass painted since the last plan: it paints a slot the plan fills.
  bool _painted = true;

  /// Notes that a tracked object of [owner]'s view painted this frame.
  static void trackedPainted(PipelineOwner owner) {
    _of(owner)?._painted = true;
  }

  // The frame this view's glass was planned in.
  Duration? _planned;

  /// What this view's glass saw since it was adopted.
  @visibleForTesting
  final GlassFramesCensus census = GlassFramesCensus();

  /// Sites that rested since this was last cleared.
  @internal
  static int debugRests = 0;

  @override
  void flushCompositingBits() {
    super.flushCompositingBits();
    _takePlanning();
    for (final tracked in _tracked) {
      if (tracked.repaintsOnMove) tracked.layer?.pollTransform();
    }
    _askOverDirtyBoundaries();
  }

  // Asks the nearest tracked object above each boundary the view is about to
  // paint whether it would paint late. A layout may run this again in the frame
  // (a resolve phase), which asks again.
  void _askOverDirtyBoundaries() {
    final dirty = _view.nodesNeedingPaint;
    if (dirty.isEmpty || _tracked.isEmpty) return;
    final pass = ++_pass;
    var shallowest = -1;
    for (final tracked in _tracked) {
      if (shallowest < 0 || tracked.depth < shallowest) {
        shallowest = tracked.depth;
      }
    }
    var marks = false;
    for (final node in dirty) {
      for (
        var parent = node.parent;
        parent != null && parent.depth >= shallowest;
        parent = parent.parent
      ) {
        if (parent is! TransformTrackingRenderObjectMixin) continue;
        if (parent.paintsLateAsked != pass) {
          parent.paintsLateAsked = pass;
          if (parent.paintsLate()) {
            parent.paintsLateMarked = pass;
            marks = true;
          }
        }
        break;
      }
    }
    // Marking adds to the list walked above.
    if (!marks) return;
    for (final tracked in _tracked) {
      if (tracked.paintsLateMarked == pass) repaint(tracked);
    }
  }

  @override
  void flushPaint() {
    super.flushPaint();
    census.frames++;
    census.tracked += _tracked.length;
    final root = _root();
    if (root == null) return;
    _inPlan = true;
    final clock = kReleaseMode ? null : (Stopwatch()..start());
    try {
      // A tracked object's poll may paint it again while the plan's facts are
      // filled.
      _plan(_planner, root, painted: () => _painted, sites: _sites());
      _painted = false;
      _planned = SchedulerBinding.instance.currentFrameTimeStamp;
    } finally {
      _inPlan = false;
      if (clock != null) census.planMicroseconds += clock.elapsedMicroseconds;
    }
  }

  static void _plan(
    GlassPlanner planner,
    ContainerLayer root, {
    required bool Function() painted,
    required Iterable<FrameSite> sites,
    bool inImage = false,
  }) {
    FrameAncestors.current = FrameAncestors();
    try {
      planner.plan(root, painted: painted, sites: sites, inImage: inImage);
    } finally {
      FrameAncestors.current = null;
      // The atlases of a frame whose plan draws none.
      FlutterGpuGeometryRenderer.flush();
    }
  }

  @override
  void dispose() {
    _held?.dispose();
    _held = null;
    super.dispose();
  }

  // The sites of the view's glass whose layers are in its scene.
  Iterable<FrameSite> _sites() sync* {
    for (final tracked in _tracked) {
      if (tracked.layer case final layer? when layer.attached) yield layer;
    }
    for (final host in _hosts) {
      if (host.backdropFilterLayer case final layer? when layer.attached) {
        yield layer.site;
      }
    }
  }

  ContainerLayer? _root() {
    for (final tracked in _tracked) {
      if (_rootOf(tracked.layer) case final root?) return root;
    }
    for (final host in _hosts) {
      if (_rootOf(host.backdropFilterLayer) case final root?) return root;
    }
    return null;
  }

  static ContainerLayer? _rootOf(Layer? layer) =>
      layer == null || !layer.attached ? null : _topOf(layer);

  static bool _plannedAhead(Layer layer) {
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      return false;
    }
    final owner = _viewOwnerOf(layer);
    if (owner == null) return false;
    final frames = _of(owner);
    return frames != null &&
        frames._planned == SchedulerBinding.instance.currentFrameTimeStamp;
  }

  // The roots a scene no view's glass planned was planned for, until the
  // scene's update pass is over: every glass layer of the scene asks.
  static final _plannedRoots = Set<ContainerLayer>.identity();

  /// Scenes planned alone since this was last cleared.
  @visibleForTesting
  static int debugPlannedAlone = 0;

  // An image of layers in no view, as a [SnapshotWidget] takes of its child
  // while it paints: no plan covers it, so [layer] reads its own backdrop in
  // it, where it lies in the image. What it reads stands until its view's
  // next plan.
  static void _readAlone(Layer layer) {
    for (final frames in _under(RendererBinding.instance.rootPipelineOwner)) {
      final site = frames._siteOf(layer);
      final view = frames._view.rootNode;
      if (site == null || view is! RenderView) continue;
      final inPlan = frames._inPlan;
      frames
        .._painted = true
        .._inPlan = true;
      try {
        site
          ..prepare(ViewPixels(view.configuration.devicePixelRatio))
          ..readOwnBackdrop();
      } finally {
        frames._inPlan = inPlan;
        FlutterGpuGeometryRenderer.flush();
      }
      scheduleMicrotask(site.endFrame);
      return;
    }
  }

  // The site of [layer], where an object of this view holds it.
  FrameSite? _siteOf(Layer layer) {
    if (layer case TransformTrackingLayer(:final tracked?)) {
      return _tracked.contains(tracked) ? layer : null;
    }
    for (final host in _hosts) {
      if (host.backdropFilterLayer case final held?
          when identical(held, layer)) {
        return held.site;
      }
    }
    return null;
  }

  // A scene the view's glass did not plan: an image of a subtree taken
  // outside a frame, which plans once from nothing held. What it draws stands
  // until the next plan.
  static void _planAlone(Layer layer) {
    final root = _topOf(layer);
    if (!_plannedRoots.add(root)) return;
    if (_plannedRoots.length == 1) {
      scheduleMicrotask(_plannedRoots.clear);
    }
    assert(
      !_inFrameUnregistered(root),
      '$layer is composited in a frame, but no render object of its view is '
      "registered with the view's GlassFrames, so nothing planned the scene "
      'ahead. A render object that holds a LiquidGlassBackdropFilterLayer '
      'mixes in LiquidGlassBackdropFilterHost and returns the layer from '
      'backdropFilterLayer.',
    );
    if (!kReleaseMode) debugPlannedAlone++;
    final frames = switch (_viewOwnerOf(root)) {
      final owner? => _of(owner),
      null => null,
    };
    // What the plan drew stands in the view's layers, so the view's own
    // planner shows its plan again.
    frames?._painted = true;
    final planner = _planning.newPlanner();
    try {
      _plan(
        planner,
        root,
        painted: () => true,
        sites: frames?._sites() ?? const [],
        inImage: true,
      );
    } finally {
      planner.dispose();
    }
  }

  static ContainerLayer _topOf(Layer layer) {
    var top = layer;
    while (top.parent != null) {
      top = top.parent!;
    }
    return top as ContainerLayer;
  }

  static bool _inFrameUnregistered(ContainerLayer root) =>
      SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks &&
      switch (_viewOwnerOf(root)) {
        final owner? => _of(owner) == null,
        null => false,
      };
}

/// Plans the scene [layer] is built in, where the view's glass did not plan
/// it ahead.
///
/// A layer whose decisions for a frame are the frame's plan's calls it as
/// the scene is built. A scene the view's [GlassFrames] did not plan, an
/// image of a subtree taken outside a frame, plans here; in one of layers in
/// no view [layer] reads its own backdrop. In a frame the
/// view's glass plans ahead for the render object that holds the layer,
/// tracked ([GlassFrames.track]) or a [LiquidGlassBackdropFilterHost].
@internal
void planUnlessPlanned(Layer layer) {
  if (!isInView(layer)) {
    GlassFrames._readAlone(layer);
  } else if (!GlassFrames._plannedAhead(layer)) {
    GlassFrames._planAlone(layer);
  }
}

/// Whether the view's glass planned the scene [layer] is being built in.
@visibleForTesting
bool debugPlannedAhead(Layer layer) => GlassFrames._plannedAhead(layer);

/// Counts of a [GlassFrames]'s frames.
@internal
final class GlassFramesCensus {
  /// Frames painted while the view had a tracked object or a host.
  int frames = 0;

  /// Tracked objects summed over [frames].
  int tracked = 0;

  /// The microseconds the view's planner took over [frames], in debug and
  /// profile builds.
  int planMicroseconds = 0;
}
