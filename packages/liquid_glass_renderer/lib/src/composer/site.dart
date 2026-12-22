import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/finished_glass.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:meta/meta.dart';

/// The layer behind a site ([SiteFacts]), which the frame's plan decides for.
///
/// The view's planner (`GlassPlanner`) prepares each site's layer (its
/// [FrameSite]), asks the site for its facts, decides and tells each its
/// fate, in paint order, before the scene is built.
@internal
abstract interface class PlanSite {
  /// What the site asks of this frame at the pixels of [view], where the
  /// frame's [walk] of the layers found it: a new value each frame, which the
  /// form keeps only where it differs from the last.
  SiteAsk ask(ViewPixels view, {SiteWalk? walk});

  /// The fate the frame's plan last gave the site.
  SiteFate get fate;

  /// This frame's [fate], before any read of the frame is drawn. A site that
  /// draws no read of its own takes its place here.
  void beginFate(SiteFate fate);

  /// Draws [read], which this site leads, from [pixels].
  void show(GlassRead read, ReadPixels pixels);

  /// Adds the read this site leads to [out], inside a copy of what lies under
  /// glass over it.
  void addOutput(SceneOut out, CornerRead outer);

  /// Whether a replay goes into the site's layer for what it holds: false
  /// while this frame's read draws it.
  bool get drawsChildren;

  /// Whether a replay meets the site's output where it meets the site, rather
  /// than at a [GlassSlotLayer] further on.
  bool get outputsInPlace;

  /// What the layers the site shows draw every frame the scene holds them, by
  /// kind, in debug and profile builds: a frame's report adds it up over the
  /// frame's sites.
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get standingWork;
}

/// Where the pixels of a read its lead draws lie this frame: one kind for
/// each [ReadSource] the plan gives a read.
@internal
sealed class ReadPixels {
  const ReadPixels();
}

/// A [SceneRead]: the read's copy, laid out over its layer in the frame's
/// scene, a layer that replays what lies under the lead when the scene is
/// added.
@internal
final class ScenePixels extends ReadPixels {
  /// Creates the pixels.
  const ScenePixels(this.corner);

  /// The copy's layer.
  final CornerRead corner;
}

/// An [ImageRead]: an image of the read's copy.
@internal
final class ImagePixels extends ReadPixels {
  /// Creates the pixels.
  const ImagePixels(this.copy, this.finisher, {required this.stillSince});

  /// Where the read's copy lies in its image.
  final ImageCopy copy;

  /// What finishes the glass the read draws once it draws the same.
  final GlassFinisher finisher;

  /// The last frame that changed the read: what lies under its glass, or
  /// what the glass asks.
  final int stillSince;
}

/// A [BackdropRead]: the backdrop itself.
@internal
final class BackdropPixels extends ReadPixels {
  /// Creates the pixels.
  const BackdropPixels(this.group);

  /// The key the read shares one copy of the backdrop under, if it does.
  final BackdropKey? group;
}

/// Glass that draws other sites of its read in its own filter.
@internal
abstract interface class ReadPainter {
  /// The filter that draws [read] over [corner].
  ui.ImageFilter readFilter(GlassRead read, CornerRead corner);

  /// Equal while [recordImage] draws the same for [read] over [copy].
  Object imageKey(GlassRead read, ImageCopy copy);

  /// Records [read] over [copy], in the coordinates [screenToCanvas] takes the
  /// screen's device pixels to.
  ui.Picture recordImage(
    GlassRead read,
    ImageCopy copy,
    Matrix4 screenToCanvas,
  );
}

/// The role of glass whose [painter] draws the read it is the first glass of.
///
/// Equal while the same painter's origin stays in place on the screen, so a
/// resting glass asks the same.
@internal
final class PainterRole extends GlassSiteRole {
  /// Creates the role of [painter] whose transform puts its origin at
  /// [originOnScreen] this frame.
  const PainterRole(this.painter, {required this.originOnScreen});

  /// What draws the read.
  final ReadPainter painter;

  /// Where the glass's transform puts its origin on the screen this frame, in
  /// logical pixels.
  final Offset originOnScreen;

  @override
  bool isMoveOf(SiteRole other, Offset by) =>
      other is PainterRole &&
      identical(other.painter, painter) &&
      (originOnScreen - other.originOnScreen - by).distance <= moveSlack;

  @override
  bool operator ==(Object other) =>
      other is PainterRole &&
      identical(other.painter, painter) &&
      other.originOnScreen == originOnScreen;

  @override
  int get hashCode => Object.hash(identityHashCode(painter), originOnScreen);
}

/// A read as a layer of the scene.
///
/// While nothing under its footprint and nothing of its filter changed, it
/// stays out of the scene's rebuild: the engine layer it made holds.
@internal
final class ReadLayer extends ContainerLayer {
  ui.EngineLayer? Function(ui.SceneBuilder builder)? _add;

  /// What the read keeps of the frame between the scenes it is added to.
  final retained = RetainedLayers();

  /// What the read draws every frame the scene holds it.
  final standingWork = <LiquidGlassPassKind, LiquidGlassPassWork>{};

  /// Shows what [add] adds, which returns the engine layer around it. Unless
  /// [changed], the engine layer of the last frame stands for it.
  void show(
    ui.EngineLayer? Function(ui.SceneBuilder builder) add, {
    required bool changed,
  }) {
    _add = add;
    if (changed) markNeedsAddToScene();
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    engineLayer = GlassWork.countInto(standingWork, () => _add?.call(builder));
    retained.built();
  }

  @override
  void dispose() {
    retained.dispose();
    super.dispose();
  }
}
