import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/fake_glass_plan_site.dart';
import 'package:liquid_glass_renderer/src/composer/glass_plan_site.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';
import 'package:meta/meta.dart';

/// The site of a render object a tracking layer tracks, as the frame's
/// composer asks it: the layer is the site's frame site, and what lies in the
/// slot of the render object's glass is its own to draw. Each call reaches
/// the attached render object only; a frame's fate is held either way, and
/// glass learns what the fate has it read ([LiquidGlassRenderObject.planned])
/// before anything else of it.
@internal
abstract base class TrackedPlanSite implements PlanSite, PlannerAttachment {
  /// Creates the site of [tracked].
  TrackedPlanSite(this.tracked);

  /// The site the frame's plan asks for [tracked]: the plan site of glass or
  /// fake glass, or one that only says where it lies.
  factory TrackedPlanSite.of(TransformTrackingRenderObjectMixin tracked) =>
      switch (tracked) {
        final RenderLiquidGlassLayer glass => GlassPlanSite.of(glass),
        final RenderConsolidatedFakeGlassLayer glass => FakeGlassPlanSite.of(
          glass,
        ),
        _ => _TrackedSite(tracked),
      };

  /// The render object the tracking layer tracks.
  final TransformTrackingRenderObjectMixin tracked;

  @override
  SiteAsk ask(ViewPixels view, {SiteWalk? walk}) =>
      tracked.attached ? askAttached(view) : SiteAsk.none;

  /// What the attached render object asks of this frame.
  SiteAsk askAttached(ViewPixels view) => SiteAsk.none;

  @override
  SiteFate get fate => _fate;
  SiteFate _fate = const HiddenFate();

  @override
  void beginFate(SiteFate fate) {
    _fate = fate;
    if (!tracked.attached) return;
    if (tracked case final LiquidGlassRenderObject glass) {
      glass.planned = _siteReadsOf(fate);
    }
    beginAttached(fate);
  }

  /// [fate] begins for the attached render object.
  void beginAttached(SiteFate fate) {}

  @override
  void show(GlassRead read, ReadPixels pixels) {
    if (tracked.attached) showAttached(read, pixels);
  }

  /// Draws [read] from [pixels] for the attached render object.
  void showAttached(GlassRead read, ReadPixels pixels) {}

  @override
  void addOutput(SceneOut out, CornerRead outer) {
    if (tracked.attached) addAttachedOutput(out, outer);
  }

  /// Adds the read the attached render object leads to [out].
  void addAttachedOutput(SceneOut out, CornerRead outer) {}

  @override
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get standingWork => const {};

  // The slot it is shown in holds what it draws; the tracking layer holds only
  // where it lies.
  @override
  bool get drawsChildren => true;

  @override
  bool get outputsInPlace => false;

  @override
  void dispose() {}
}

/// A tracked render object that draws nothing the plan decides.
final class _TrackedSite extends TrackedPlanSite {
  _TrackedSite(super.tracked);
}

SiteReads _siteReadsOf(SiteFate fate) => switch (fate) {
  HiddenFate() => SiteReads.nothing,
  LeadFate(read: GlassRead(source: BackdropRead())) => SiteReads.backdrop,
  LeadFate() || FollowFate() => SiteReads.copy,
};
