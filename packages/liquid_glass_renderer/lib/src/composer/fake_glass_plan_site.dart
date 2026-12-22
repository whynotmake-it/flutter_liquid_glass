import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/rig_fill.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/composer/tracked_plan_site.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';

/// A [RenderConsolidatedFakeGlassLayer] as the frame's composer draws it:
/// the site the plan asks for the filter its shapes share, which reads an
/// image of a copy wherever it reads one.
@internal
final class FakeGlassPlanSite extends TrackedPlanSite {
  FakeGlassPlanSite._(this.glass) : super(glass);

  /// The plan site of [glass], made the first time the composer meets it.
  factory FakeGlassPlanSite.of(RenderConsolidatedFakeGlassLayer glass) {
    if (glass.attachment case final FakeGlassPlanSite site) return site;
    final site = FakeGlassPlanSite._(glass);
    glass.attachment = site;
    return site;
  }

  /// The fake glass.
  final RenderConsolidatedFakeGlassLayer glass;

  late final FakeRigFill _rig = FakeRigFill(glass.sharedRig);

  @override
  SiteAsk askAttached(ViewPixels view) => _rig.ask(view);

  @override
  void beginAttached(SiteFate fate) {
    if (fate is HiddenFate && glass.sharedRig.hasSlot) _rig.hide();
  }

  @override
  void showAttached(GlassRead read, ReadPixels pixels) {
    switch (pixels) {
      case ImagePixels(:final copy):
        _rig.showImage(read, copy);
      case BackdropPixels(:final group):
        if (glass.sharedRig.hasSlot) {
          _rig.showBackdrop(group, work: _rig.backdropWork);
        }
      case ScenePixels():
        assert(false, 'Fake glass reads an image, never a copy in the scene.');
    }
  }

  @override
  void addAttachedOutput(SceneOut out, CornerRead outer) {
    if (fate case LeadFate(read: GlassRead(source: ImageRead()))) {
      if (_rig.imageShown case final picture?) out.picture(picture);
    }
  }

  @override
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get standingWork =>
      _rig.standingWork;

  @override
  void dispose() => _rig.dispose();
}
