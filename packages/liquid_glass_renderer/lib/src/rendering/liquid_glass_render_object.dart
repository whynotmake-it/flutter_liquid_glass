import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_rig.dart';
import 'package:liquid_glass_renderer/src/rendering/frame_shapes.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_render_link.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_shadow_recorder.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_shape_helpers.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/rendering/render_liquid_glass_geometry.dart';
import 'package:liquid_glass_renderer/src/rendering/retained_glass_clip.dart';

part 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object_frame.dart';

/// What the view's planner has glass read in a frame.
@internal
enum SiteReads {
  /// Nothing: it is hidden.
  nothing,

  /// A copy of what lies under it, which it draws over itself, or another
  /// glass draws it over in its read.
  copy,

  /// The backdrop itself.
  backdrop,
}

/// Shared base for render objects that assemble [RenderLiquidGlassGeometry]
/// shapes and paint one glass effect over the layer's foreground.
///
/// Subclasses implement only their effect in [paintFrame]: real glass encodes
/// its shapes' geometry plus the final shader filter; fake glass draws a blur
/// plus a surface shader.
abstract class LiquidGlassRenderObject extends RenderProxyBox {
  /// Creates a layer of glass that draws the geometry [link] gathers.
  LiquidGlassRenderObject({
    required this._link,
    required this._settings,
    required this._defaultAppearance,
    required this._devicePixelRatio,
    this._defaultShadows = const [],
  });

  // MARK: Configuration

  GeometryRenderLink _link;

  /// The link its glass and blend groups register their geometry on.
  GeometryRenderLink get link => _link;
  set link(GeometryRenderLink value) {
    if (_link == value) return;
    if (attached) {
      _unhook(_link);
      _hook(value);
    }
    _link = value;
    markNeedsPaint();
  }

  void _hook(GeometryRenderLink link) => link
    ..onMembershipChanged = markNeedsPaint
    ..onGlowChanged = glowChanged;

  void _unhook(GeometryRenderLink link) => link
    ..onMembershipChanged = null
    ..onGlowChanged = null;

  /// Called when the lit shape of [link] or its glow changes.
  @protected
  void glowChanged() => markNeedsPaint();

  /// The registered geometries that are painted when this layer paints (see
  /// [isGlassShapePainted]), in paint order.
  @protected
  List<RenderLiquidGlassGeometry> get paintedGeometries => [
    for (final shape in link.geometries)
      if (isGlassShapePainted(shape, this)) shape,
  ];

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _hook(_link);
  }

  @override
  void detach() {
    _unhook(_link);
    super.detach();
  }

  GlassOptics _settings;

  /// The settings its glass draws with: as given, or a lifted [lens]'s at
  /// the size its shapes draw at, which then ignores what it is given.
  GlassOptics get settings => _settings;
  set settings(GlassOptics value) {
    if (_lens != null) return;
    _setSettings(value);
  }

  void _setSettings(GlassOptics value, {bool painting = false}) {
    if (_settings == value) return;
    final old = _settings;
    _settings = value;
    if (drawsAlike(old, value)) return;
    onSettingsChanged(old);
    if (!painting) markNeedsPaint();
  }

  GlassOpticsLaw? _lens;
  double? _lensShortSide;

  /// The law a lifted lens's [settings] follow at the short side its shapes
  /// draw at, or null where they are given as they are.
  ///
  /// The optics are worn when a frame's shapes are committed, before the
  /// glass draws them or a planner reads them; until shapes have drawn, at
  /// the short side last drawn, or with none.
  GlassOpticsLaw? get lens => _lens;
  set lens(GlassOpticsLaw? value) {
    if (_lens == value) return;
    _lens = value;
    if (value != null) _setSettings(value.opticsAt(_lensShortSide));
  }

  void _wearLens() {
    final lens = _lens;
    if (lens == null) return;
    _lensShortSide = _frame.shownShortSide ?? _lensShortSide;
    _setSettings(lens.opticsAt(_lensShortSide), painting: true);
  }

  /// Whether its glass draws the same with settings [a] as with [b].
  @protected
  bool drawsAlike(GlassOptics a, GlassOptics b) => false;

  /// Called after [settings] changed, before [markNeedsPaint].
  @protected
  void onSettingsChanged(GlassOptics old) {}

  LiquidGlassField? _field;

  /// The field the layer shades its shapes from as one body, whose edge
  /// casts their shadows, or null where each shape is its own body.
  LiquidGlassField? get field => _field;
  set field(LiquidGlassField? value) {
    if (_field == value) return;
    _field = value;
    onFieldChanged();
    markNeedsPaint();
  }

  /// Called after [field] changed, before [markNeedsPaint].
  @protected
  void onFieldChanged() {}

  GlassAppearance _defaultAppearance;

  /// The appearance of glass that sets none of its own.
  GlassAppearance get defaultAppearance => _defaultAppearance;
  set defaultAppearance(GlassAppearance value) {
    if (_defaultAppearance == value) return;
    _defaultAppearance = value;
    _defaultWornByNone = null;
    _defaultsChanged();
    onAppearanceChanged();
    markNeedsPaint();
  }

  List<ShapeShadow> _defaultShadows;

  /// The shadows glass that sets none of its own casts.
  List<ShapeShadow> get defaultShadows => _defaultShadows;
  set defaultShadows(List<ShapeShadow> value) {
    if (listEquals(_defaultShadows, value)) return;
    _defaultShadows = value;
    _defaultsChanged();
    markNeedsPaint();
  }

  /// What its glass wears where it sets none of its own.
  LayerDefaults get defaults =>
      (appearance: _defaultAppearance, shadows: _defaultShadows);

  void _defaultsChanged() {
    for (final geometry in _link.geometries) {
      geometry.layerDefaultsChanged();
    }
  }

  WornAppearance? _defaultWornByNone;

  /// [defaultAppearance] where no shape wears it
  /// ([WearAppearance.wornByNone]).
  WornAppearance get defaultWornByNone =>
      _defaultWornByNone ??= _defaultAppearance.wornByNone;

  /// Called after [defaultAppearance] changed, before [markNeedsPaint].
  @protected
  void onAppearanceChanged() {}

  double _devicePixelRatio;

  /// The device pixels per logical pixel it draws at.
  double get devicePixelRatio => _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (_devicePixelRatio == value) return;
    _devicePixelRatio = value;
    onDevicePixelRatioChanged();
    markNeedsPaint();
  }

  /// Called after [devicePixelRatio] changed, before [markNeedsPaint].
  @protected
  void onDevicePixelRatioChanged() {}

  // MARK: Retained frame state

  GlassFrameState _frameState = GlassFrameState.empty;

  final _frame = FrameShapes();

  List<CommittedGeometry> _encodedGeometryInputs = const [];

  /// Layer-local bounds the retained frame was encoded for. Only effects
  /// that encode geometry read them.
  @protected
  Rect? encodedGeometryBounds;

  /// Bounds the current frame's effect occupies, in local coordinates;
  /// [paintFrame] implementations set it.
  @protected
  Rect effectPaintBounds = Rect.zero;

  @override
  Rect get paintBounds =>
      effectPaintBounds.isEmpty ? super.paintBounds : effectPaintBounds;

  /// Number of times [paint] has run. Ancestor motion should not increment
  /// this once the frame has been encoded.
  @visibleForTesting
  int debugPaintCount = 0;

  final _opacityPassSeed = OpacityPassSeed();
  final _framePoll = FramePollMarker();
  final _effectLayer = LayerHandle<OffsetLayer>();
  final _ancestorClips = RetainedGlassClip();
  late final _shadows = GlassShadowRecorder(
    _frame,
    _ancestorClips,
    () => field,
  );
  final _idleAncestorClips = RetainedGlassClip();
  List<_RetainedShape> _retainedStructure = const [];

  /// The offset this layer last painted at; retained updates reuse it.
  @protected
  Offset retainedPaintOffset = Offset.zero;
  Offset _effectTranslation = Offset.zero;

  /// Whether the committed frame holds shapes but drew no active effect, so
  /// ancestor motion moves its retained layers without a repaint.
  @protected
  bool get hasReusableIdleContents =>
      _frameState != GlassFrameState.active && _frame.geometries.isNotEmpty;

  /// Bounds of the clips between this object and its shapes that are
  /// re-applied around the glass filter, in local coordinates, or `null`.
  @internal
  Rect? get retainedClipBounds =>
      _frameState == GlassFrameState.idle ? null : _ancestorClips.ownerBounds;

  /// Translation applied to the retained layer-owned effect since paint.
  @internal
  Offset get compositorTranslation => _effectTranslation;

  /// The translation its effect layer last composited at.
  @visibleForTesting
  Offset get debugCompositorTranslation => _effectTranslation;

  /// Where the geometry it last encoded stands in its layer as composited:
  /// the encoded bounds' top left, moved by [debugCompositorTranslation].
  @visibleForTesting
  Offset? get debugPlacedGeometryOrigin =>
      encodedGeometryBounds?.topLeft.translate(
        _effectTranslation.dx,
        _effectTranslation.dy,
      );

  /// Moves all layer-owned painting without recording it again.
  @protected
  bool setCompositorTranslation(Offset value) {
    if (_nearOffset(_effectTranslation, value)) return false;
    _effectTranslation = value;
    _effectLayer.layer?.offset = value;
    return true;
  }

  /// Decides whether the opacity pass around this glass is seeded, before
  /// the update pass.
  @protected
  void syncOpacityPass() {
    _syncSeed();
    _opacityPassSeed.syncOpacityPass(this);
  }

  /// Where on the screen the pass begins that the filters of this glass run
  /// in ([OpacityPassSeed.passOriginAt]).
  @protected
  Offset get filterPassOrigin =>
      _opacityPassSeed.passOriginAt(_devicePixelRatio);

  /// What the view's planner has the glass read this frame, or null until a
  /// planner that reads copies tells it.
  @internal
  SiteReads? get planned => _planned;
  SiteReads? _planned;
  @internal
  set planned(SiteReads? value) {
    final blurred = _blurs;
    _planned = value;
    _syncSeed();
    if (_blurs != blurred) GlassFrames.repaint(this);
  }

  /// Whether all the glass reads of its backdrop it reads in the slot a
  /// planner that reads copies fills, where it paints one: its planner reads
  /// copies, and nothing it paints reads a backdrop of its own beside it.
  @protected
  bool get readsInSlot;

  /// Whether the glass reads its own backdrop: it reads outside a slot, or
  /// the plan has it read the backdrop. Glass that reads none leaves a
  /// fractional-opacity pass around it unseeded: glass over its copy needs
  /// no seed, idle or hidden glass reads nothing, and a seeded pass would
  /// stand in the copy's way.
  @internal
  bool get readsBackdrop => !readsInSlot || _planned == SiteReads.backdrop;

  void _syncSeed() => _opacityPassSeed.suppressed = !readsBackdrop;

  /// The rig through which the glass reads its backdrop, whose backdrop
  /// seeds a fractional-opacity pass around it.
  @protected
  BackdropRig get backdropRig;

  /// Whether the last composited frame drew the glass over a copy rather
  /// than reading the backdrop.
  @visibleForTesting
  bool get debugDrewOverCopy => readsInSlot && _planned == SiteReads.copy;

  double _blur = 0;

  /// The sigma, in logical pixels, of a Gaussian blur over the glass and the
  /// child together, where the glass reads a copy of what lies under it;
  /// zero for none.
  double get blur => _blur;
  set blur(double value) {
    if (_blur == value) return;
    _blur = value;
    markNeedsPaint();
  }

  /// The filter of [blur], or null for none: drawn while the last plan had
  /// the glass read a copy, as glass that read its backdrop inside the
  /// filter would read the filter's empty layer. A glass draws its first
  /// planned frame sharp.
  @protected
  ui.ImageFilter? get blurFilter => _blurs
      ? ui.ImageFilter.blur(
          sigmaX: _blur,
          sigmaY: _blur,
          tileMode: TileMode.decal,
        )
      : null;

  bool get _blurs => _blur > 0 && _planned == SiteReads.copy;

  // MARK: Painting

  @override
  @nonVirtual
  void paint(PaintingContext context, Offset offset) {
    _syncSeed();
    _opacityPassSeed.paint(
      context,
      offset,
      _paintGlass,
      owner: this,
      rig: backdropRig,
    );
  }

  void _paintGlass(PaintingContext context, Offset offset) {
    retainedPaintOffset = offset;
    assert(() {
      debugPaintCount++;
      return true;
    }(), 'Track layer paints in debug builds.');
    final bounds = prepareFrameGeometry();
    paintFrame(context, offset, bounds);
    // Foreground always paints in its own render ancestry, above the glass.
    super.paint(context, offset);
  }

  /// Brings every registered geometry up to date for this frame and returns the
  /// bounds of the shapes it draws, or null when it draws none.
  @protected
  Rect? prepareFrameGeometry() {
    final candidate = <CommittedGeometry>[];
    final bounds = collectFrameGeometry(candidate);
    commitFrameGeometry(candidate);
    _frameState = _frame.state(encodesGeometry: encodesGeometry);
    return bounds;
  }

  /// Paints this layer's effect for the just-committed [frameState].
  ///
  /// [geometryBounds] is the union of the committed shapes' geometry bounds
  /// in this layer's coordinates, or `null` when no shape collected geometry
  /// this frame. The foreground is painted by the caller afterwards.
  @protected
  void paintFrame(
    PaintingContext context,
    Offset offset,
    Rect? geometryBounds,
  );

  /// Whether the effect encodes its shapes into geometry, as real glass does.
  ///
  /// A frame that draws none of its shapes then idles and keeps its geometry,
  /// and a shape's encode is current while its geometry revision holds. Without
  /// geometry such a frame is empty, and an encode is current while the
  /// shape's geometry is the one painted from.
  @protected
  bool get encodesGeometry;

  /// The render objects of all committed shapes, in frame order.
  @protected
  Iterable<RenderBox> get shapeRenderObjects => _frame.geometries.expand(
    (committed) => committed.cache.shapes.map((shape) => shape.renderObject),
  );

  /// Snapshots the committed shapes into the encoded inputs.
  @protected
  void rememberFrameInputs() {
    _encodedGeometryInputs = [
      for (final committed in _frame.geometries) committed.snapshot(),
    ];
  }

  /// Drops the encoded input snapshot together with its bounds.
  @protected
  void clearFrameInputs() {
    _encodedGeometryInputs = const [];
    encodedGeometryBounds = null;
  }

  /// Polls the committed shapes ([frameShapes]) for one translation
  /// the compositor can apply without a repaint, or null when there is none
  /// and the frame needs a repaint.
  @protected
  Offset? pollCompositorTranslation() => _compareShapes(record: true);

  /// Whether [pollCompositorTranslation] would find no translation if it ran
  /// now. It records nothing: the poll's baseline stays where it is, so it
  /// can be asked before paint, as often as needed.
  @protected
  bool get compositorPollMisses => _compareShapes(record: false) == null;

  // The one comparison of the painted shapes with the committed ones. With
  // [record] it moves the poll's baseline as the frame's poll does; without,
  // it only answers.
  Offset? _compareShapes({required bool record}) {
    // A shape going offstage or onstage changes this list, which repaints. A
    // node that gathered no shapes is not in the committed list either, so it
    // counts only once a shape of its own moved or starts being painted.
    final current = [
      for (final geometry in paintedGeometries)
        if (!geometry.gatheredNoShapes ||
            geometry.pollRelativeTransforms(this, record: record).childChanged)
          geometry,
    ];
    final committed = _frame.geometries;
    if (_framePoll.polledThisFrame && committed.length == current.length) {
      return Offset.zero;
    }
    if (current.isEmpty && committed.isEmpty) return Offset.zero;
    if (committed.isEmpty || current.length != committed.length) {
      if (record) {
        for (final geometry in current) {
          geometry.pollRelativeTransforms(this);
        }
      }
      return null;
    }

    Offset? shared;
    var canTranslate = true;
    for (var index = 0; index < current.length; index++) {
      final geometry = current[index];
      final last = committed[index];
      final wasCurrent = _isSnapshotCurrent(geometry, last.cache);
      final poll = geometry.pollRelativeTransforms(this, record: record);
      final transform = poll.transform;
      final delta =
          !identical(geometry, last.source) ||
              !wasCurrent ||
              poll.childChanged ||
              transform == null
          ? null
          : _translationDelta(last.toLayer, transform);
      if (delta == null || (shared != null && !_nearOffset(shared, delta))) {
        // Polling goes on: every shape takes its baseline.
        if (!record) return null;
        canTranslate = false;
        continue;
      }
      shared ??= delta;
    }
    if (!canTranslate) return null;
    if (record) {
      // A shape that moved by the shared translation keeps its geometry.
      for (final geometry in current) {
        geometry.acceptCompositorTranslation();
      }
    }
    return shared ?? Offset.zero;
  }

  bool _isSnapshotCurrent(
    RenderLiquidGlassGeometry geometry,
    GeometryCache snapshot,
  ) => encodesGeometry
      ? geometry.hasCurrentRevision(snapshot.revision)
      : geometry.hasCurrentGeometryCache(snapshot);

  static Offset? _translationDelta(Matrix4 before, Matrix4 after) {
    final a = before.storage;
    final b = after.storage;
    for (var index = 0; index < 16; index++) {
      if (index == 12 || index == 13) continue;
      if ((a[index] - b[index]).abs() > _noise) return null;
    }
    return Offset(b[12] - a[12], b[13] - a[13]);
  }

  static const _noise = ScreenPlace.tolerance;

  static bool _nearOffset(Offset a, Offset b) =>
      (a.dx - b.dx).abs() <= _noise && (a.dy - b.dy).abs() <= _noise;

  static bool _nearRect(Rect a, Rect b) =>
      (a.left - b.left).abs() <= _noise &&
      (a.top - b.top).abs() <= _noise &&
      (a.right - b.right).abs() <= _noise &&
      (a.bottom - b.bottom).abs() <= _noise;

  /// The translation that maps the encoded inputs onto [bounds] when every
  /// committed shape still matches its snapshot and moved uniformly, or
  /// `null` otherwise.
  @protected
  Offset? encodedGeometryDelta(Rect bounds) {
    final oldBounds = encodedGeometryBounds;
    final committed = _frame.geometries;
    if (oldBounds == null ||
        _encodedGeometryInputs.length != committed.length) {
      return null;
    }
    Offset? shared;
    for (var index = 0; index < committed.length; index++) {
      final now = committed[index];
      final encoded = _encodedGeometryInputs[index];
      if (!now.sameRevision(encoded)) return null;
      final delta = _translationDelta(encoded.toLayer, now.toLayer);
      if (delta == null || (shared != null && !_nearOffset(shared, delta))) {
        return null;
      }
      shared ??= delta;
    }
    final delta = shared ?? Offset.zero;
    return _nearRect(bounds, oldBounds.shift(delta)) ? delta : null;
  }

  // MARK: Compositing

  /// Runs the per-frame compositing update: opacity seeding, clip sync, and
  /// the compositor-translation poll. Subclasses react through
  /// [onCompositorTranslated] and [onCompositorTranslationMissed].
  @protected
  void runCompositorPoll() {
    syncOpacityPass();
    syncAncestorClips();
    if (pollCompositorTranslation() case final translation?) {
      setCompositorTranslation(translation);
      onCompositorTranslated(translation);
      if (_frameState == GlassFrameState.active &&
          _shadows.slot != null &&
          _ancestorClips.hasIndividualClips &&
          !_framePoll.polledThisFrame) {
        recordGlassShadows(retainedPaintOffset);
      }
      return;
    }
    onCompositorTranslationMissed();
  }

  /// A shared translation was applied to the retained effect.
  @protected
  void onCompositorTranslated(Offset translation) {}

  /// No shared translation applies to the retained effect this frame: what
  /// it painted no longer matches its shapes.
  @protected
  void onCompositorTranslationMissed();

  /// Pushes the retained effect layer under the clips that are active for
  /// the current [frameState], then runs [painter] inside it.
  @protected
  void paintRetainedEffect(
    PaintingContext context,
    Offset offset,
    PaintingContextCallback painter,
  ) {
    final layer = (_effectLayer.layer ??= ThinOffsetLayer())
      ..offset = _effectTranslation;
    _activeClips.pushLayer(context, layer, painter, offset);
  }

  /// Drops the retained effect layer.
  @protected
  void releaseRetainedEffectLayer() {
    _effectLayer.layer = null;
    clearGlassShadows();
  }

  /// Synchronizes the retained clips that are active for [frameState].
  @protected
  void syncAncestorClips() => _activeClips.sync();

  RetainedGlassClip get _activeClips =>
      _frameState == GlassFrameState.idle ? _idleAncestorClips : _ancestorClips;

  /// Updates the dormant-frame clip ancestry from the committed shapes.
  @protected
  void updateIdleAncestorClips() =>
      _idleAncestorClips.update(this, shapeRenderObjects);

  // MARK: Effect bounds and shadows

  /// Logical outset the effect paints around the geometry bounds: the SDF
  /// contour support for real glass, the surface outset for the fallback.
  @protected
  double get materialOutset;

  /// Grows [bounds] by this layer's [materialOutset] and the drawn shapes'
  /// exterior shadows, in layer coordinates.
  @protected
  Rect expandEffectBounds(Rect bounds) =>
      _shadows.expand(bounds.inflate(materialOutset));

  /// Whether [recordGlassShadows] records the shadows for a place under the
  /// glass, where the glass covers them inside its silhouettes, instead of
  /// over it, cut outside them. Only glass that paints every pixel of its
  /// silhouettes opaquely over what lies under it may set it, and only while
  /// no shape fades ([glassShadowsFade]).
  ///
  /// NEAR: over the glass the cut lets the shadow half a pixel into the
  /// glass's edge, so that no seam shows between them; under it the glass
  /// covers its edge pixels by their coverage and needs no reach. The two
  /// differ only along the edge: by up to 57 levels under a shadow of alpha
  /// 0.25 in the host test, and by up to 23 on the Pixel 6a's glass bench
  /// under the 0.08 to 0.1 of glass controls, in a line two device pixels
  /// wide and at corners, where the cut's path and the shader's shape part;
  /// elsewhere by at most 3 levels, as copies without shadows do.
  @internal
  bool shadowsUnderGlass = false;

  /// [shadowsUnderGlass], for tests.

  /// Whether a drawn shape is partly visible.
  @internal
  bool get glassShadowsFade => _shadows.fading;

  /// The picture [recordGlassShadows] last recorded, wherever it lies now.
  @internal
  PictureLayer? get glassShadowPicture => _shadows.picture;

  /// Draws the drawn shapes' exterior shadows into [canvas] at [offset],
  /// kept outside every drawn shape's silhouette, or whole for the glass to
  /// cover with [shadowsUnderGlass].
  @visibleForTesting
  void drawGlassShadows(Canvas canvas, Offset offset) => _shadows.draw(
    canvas,
    offset,
    under: shadowsUnderGlass,
    translation: compositorTranslation,
    bounds: effectPaintBounds,
    devicePixelRatio: devicePixelRatio,
  );

  /// Records the shadows of its drawn shapes at [offset] into a layer of
  /// their own, or returns null when none casts one.
  @protected
  ContainerLayer? recordGlassShadows(Offset offset) {
    final slot = _shadows.begin();
    if (slot == null) return null;
    _shadows.record(
      slot,
      offset,
      under: shadowsUnderGlass,
      translation: compositorTranslation,
      bounds: effectPaintBounds,
      devicePixelRatio: devicePixelRatio,
    );
    return slot;
  }

  /// Drops the layer [recordGlassShadows] recorded.
  @protected
  void clearGlassShadows() => _shadows.clear();

  /// Forgets every registered geometry.
  @override
  @mustCallSuper
  void dispose() {
    _shadows.dispose();
    _opacityPassSeed.dispose();
    _ancestorClips.dispose();
    _idleAncestorClips.dispose();
    clearFrameInputs();
    releaseRetainedEffectLayer();
    super.dispose();
  }

  /// Runs after a frame's shapes are committed to [frameShapes],
  /// before the frame's state is decided.
  @protected
  void onFrameGeometryCommitted() {}
}

/// An [OffsetLayer] that holds no layer of the scene while it does not shift:
/// glass over a scroll adds its layers again every frame, and each one the
/// scene holds costs both threads.
@internal
class ThinOffsetLayer extends OffsetLayer {
  @override
  void addToScene(ui.SceneBuilder builder) {
    if (offset != Offset.zero) {
      super.addToScene(builder);
      return;
    }
    engineLayer = null;
    addChildrenToScene(builder);
  }
}

/// Remembers whether a glass layer polled its shapes' transforms while the
/// current frame painted, so its compositing hook can skip a second poll.
///
/// Nothing between paint and compositing in one frame moves a render object,
/// so that poll would only find the transforms paint just recorded.
@internal
class FramePollMarker {
  bool _polled = false;

  /// Whether this frame's paint already polled.
  bool get polledThisFrame => _polled;

  /// Records a poll made during the current frame's paint. Polls outside a
  /// frame, such as `toImage` captures, are not recorded.
  void markPolled() {
    if (_polled ||
        SchedulerBinding.instance.schedulerPhase !=
            SchedulerPhase.persistentCallbacks) {
      return;
    }
    _polled = true;
    // After the frame: the flag holds for one frame's paint and scene.
    SchedulerBinding.instance.addPostFrameCallback((_) => _polled = false);
  }
}
