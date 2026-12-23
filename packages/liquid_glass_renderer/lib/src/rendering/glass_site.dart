import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';
import 'package:meta/meta.dart';

/// Where a frame's walk of the layers found a site: what the site reads of
/// it.
@internal
abstract interface class SiteWalk {
  /// The transform from the coordinates [at] in the site's layer to the
  /// screen's logical pixels, or null where what lies above cannot say it.
  Matrix4? screenTransform(Offset at);

  /// Whether this frame's walk reached the site and found nothing changed
  /// around it.
  bool get rests;
}

/// The transform from [layer]'s coordinates to the screen's logical pixels:
/// what the frame's [walk] of the layers says where it can, and otherwise
/// what the layers above say now ([layerToScreenNow]).
@internal
Matrix4 siteToScreen(Layer layer, double devicePixelRatio, {SiteWalk? walk}) =>
    walk?.screenTransform(Offset.zero) ??
    layerToScreenNow(layer, devicePixelRatio);

/// What every planner of a view's glass (`GlassPlanner`), the one where no
/// composer is installed included, tells each site of a frame.
@internal
abstract interface class FrameSite {
  /// Takes this frame's place at the pixels of [view]: where the site lies
  /// on the screen, before any of the frame is planned or drawn. [walk] is
  /// where the frame's walk of the layers found it, if the planner walks
  /// them.
  void prepare(ViewPixels view, {SiteWalk? walk});

  /// Has the site read its own backdrop, in place of what a plan last had it
  /// draw: it is in a scene no plan covers. Called once [prepare] placed it.
  void readOwnBackdrop();

  /// The frame's plan is drawn: what held for the frame lets go.
  void endFrame();
}

/// What a planner hangs on a tracked render object to draw it from copies,
/// and lets go of with the object.
@internal
abstract interface class PlannerAttachment {
  /// Lets go of what it holds.
  void dispose();
}

/// What a planner adds in a layer's place in the scene where it draws the
/// layer from a copy.
@internal
abstract interface class SceneStandIn implements PlannerAttachment {
  /// Adds what the layer shows to [builder]; false where the layer adds
  /// itself as it would with no planner.
  bool addTo(ui.SceneBuilder builder);

  /// Whether the plan has [addTo] add what the layer shows.
  bool get draws;

  /// Whether the layer's children are added after what [addTo] added: false
  /// while something else draws them.
  bool get drawsChildren;
}

/// Where a planner shows what it has the glass draw: the walk does not go in,
/// and what is in here says nothing to the plan.
@internal
class GlassSlotLayer extends ContainerLayer {
  /// The tracking layer of the glass the slot shows.
  TransformTrackingLayer? tracking;
}
