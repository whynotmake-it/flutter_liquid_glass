import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:layer_rules/layer_rules.dart';

const _rules = LayerRules(
  package: 'liquid_glass_renderer',
  libraries: {
    'painting': {},
    'plan': {'painting'},
    'rendering': {'painting'},
    'composer': {'painting', 'plan', 'rendering'},
    'ios27': {'painting'},
    'widgets': {'painting', 'rendering', 'ios27'},
  },
  sourceOnly: {'plan', 'ios27'},
  umbrella: 'liquid_glass_renderer',
  umbrellaLibraries: {'painting', 'widgets'},
  otherLibrariesThroughSource: true,
  packages: {
    'flutter',
    'flutter_gpu',
    'vector_math',
    'meta',
  },
  forbidden: {
    everyLibrary: [
      'package:material_ui/material_ui.dart',
      'package:cupertino_ui/cupertino_ui.dart',
      'package:logging/',
    ],
  },
  bans: [
    ...workspaceBans,
    Ban(
      'AnimationController',
      animationControllerPattern,
      reason:
          'The renderer animates nothing: motion belongs to the widget '
          'libraries on top, which drive glass through its live frames.',
    ),
    Ban(
      'Ticker',
      tickerPattern,
      reason:
          'The renderer animates nothing: motion belongs to the widget '
          'libraries on top, which drive glass through its live frames.',
    ),
    Ban(
      'backdrop-read',
      r'toImageSync\(|pushBackdropFilter\(|(?<![\w.])(?:BackdropFilterLayer|'
          'BackdropFilter|BackdropKey|BackdropGroup|'
          r'OpacitySeedLayer)\(',
      reason:
          'Glass reads its backdrop, or takes a copy of the screen, only '
          "as the frame's planner decides: the backdrop filter layer reads "
          'its own backdrop where no composer is installed, and the '
          'composer plans every read where it is. The warm-up draws its '
          'own detached layer tree that is never part of a frame, the '
          "shader filter's one image is the empty pixel bound "
          'where a draw has no image of its own, the consolidated fake '
          'glass layer shares one capture among its own reads, a seeded '
          'mask reads the backdrop its content fades over, as the planner '
          'decides where one is installed, bent '
          'content draws a picture of what lies over a shape, which the '
          'caller paints and which holds nothing of the screen, and a '
          "fake field body's node image holds the field's samples.",
      allowedIn: {
        'lib/src/composer/',
        'lib/src/rendering/backdrop_filter_layer.dart',
        'lib/src/rendering/backdrop_rig.dart',
        'lib/src/rendering/bent_content.dart',
        'lib/src/rendering/consolidated_fake_glass_layer.dart',
        'lib/src/rendering/fake_glass_field_image.dart',
        'lib/src/rendering/opacity_pass_seed.dart',
        'lib/src/rendering/seeded_mask_layer.dart',
        'lib/src/rendering/shader_filter.dart',
        'lib/src/rendering/warm_up.dart',
      },
    ),
    Ban(
      'input-sampler',
      r'setImageSampler\(\s*0,\s*transparentPixel',
      reason:
          "A filter shader's input is bound in one place "
          '(inputShaderFilterNow): up to Flutter 3.47 the filter samples its '
          'input as the image bound there says.',
      allowedIn: {'lib/src/rendering/shader_filter.dart'},
    ),
    Ban(
      'copy-grid',
      r'\.cover\(|\.outTo\(|\.pixelsOn\(|'
          r'devicePixelRatio\s*/\s*share|/\s*share\b.*\bpixels\b',
      reason:
          "A copy's grid is its read's geometry's to decide and its "
          "place's to lay out: readers take the boxes and texels they "
          'give, round nothing to pixels of their own and carry no ratio '
          "between a copy's pixels and the screen's.",
      allowedIn: {
        'lib/src/plan/copy_place.dart',
        'lib/src/plan/impeller.dart',
        'lib/src/plan/read_layout.dart',
        'lib/src/painting/view_pixels.dart',
      },
    ),
    Ban(
      'pixel-rounding',
      r'(?:devicePixelRatio|\bdpr\b)[^;\n]*\.(?:floor|ceil|round)(?:ToDouble)?\(|'
          r'\.(?:floor|ceil|round)(?:ToDouble)?\(\)[^;\n]*/\s*'
          r'(?:devicePixelRatio|dpr)\b|'
          r'\.(?:floor|ceil|round)(?:ToDouble)?\(\)\s*-\s*[\w.]+\)\s*/',
      reason:
          "Rounding a length to device pixels is ViewPixels's: a rect "
          'rounded twice, or by two rules, lands a pixel off the one '
          'beside it. That holds whatever the ratio is called: a value '
          'rounded where a transform puts it and mapped back is rounded '
          'to pixels.',
      allowedIn: {
        'lib/src/plan/impeller.dart',
        'lib/src/painting/impeller_blur.dart',
        'lib/src/painting/view_pixels.dart',
      },
    ),
    Ban(
      'overlaps',
      r'\.overlaps\(',
      reason:
          "Whether two rects reach each other is rects.dart's: an empty "
          'rect, clipped away or drawing nothing, meets nothing wherever '
          'it lies.',
      allowedIn: {'lib/src/painting/rects.dart'},
    ),
    Ban(
      'read-member-index',
      r'\bmembers\[\d',
      reason:
          "Which member of a read is its band's painter, and which are "
          "glass, is the read's to say (GlassRead.bandPainter, "
          'glassMembers).',
      allowedIn: {'lib/src/plan/plan_result.dart'},
    ),
    Ban(
      'buffer-rounding',
      r'\.(?:floor|ceil)\(\)',
      reason:
          "A glass's geometry buffer is rounded to device pixels by "
          'ViewPixels (bufferOf, wholeSized, pixelsOf), in the layer and in '
          'its drift alike.',
      bannedIn: {
        'lib/src/rendering/tiling_drift.dart',
        'lib/src/rendering/liquid_glass_layer.dart',
      },
    ),
    Ban(
      'visibility-threshold',
      r'\bvisibility\s*(?:>|<=)\s*0\b',
      reason:
          'Whether glass shows is one answer (DrawnAppearance.shows), and '
          'whether a layer draws a shape another (FrameShapes.drawn); '
          "a lone shadow's is the painting law's (paintLoneGlassShadows).",
      bannedIn: {'lib/src/'},
      allowedIn: {'lib/src/rendering/drawn_values.dart'},
    ),
    Ban(
      'ancestor-walk',
      r'\bvisitAncestorElements\b',
      reason:
          'Where glass draws, beside its siblings or in a layer of its '
          "own under another glass, is the nearest GlassHost's answer, "
          'not an ancestor walk.',
      bannedIn: {'lib/src/widgets/'},
    ),
    Ban(
      'uniform-write',
      r'\.(?:setFloat|getUniformFloat)\(',
      reason:
          "A fragment shader's uniforms are found and written in one "
          'file, by name or by a lane table.',
      allowedIn: {'lib/src/rendering/shader_uniforms.dart'},
    ),
    Ban(
      'warm-up-samplers',
      r'\.setImageSampler\(',
      reason:
          'The warm-up draws through the code that draws frames: a '
          "program's samplers are bound where its draws are written.",
      bannedIn: {'lib/src/rendering/warm_up.dart'},
    ),
    Ban(
      'geometry-settings',
      r'\bLiquidGlassSettings\b',
      reason:
          'Geometry hears of settings only through what they ask of it, '
          "the layer's GeometryNeed: a frost or a tint redraws no geometry, "
          'and a rising bevel only each step of its reach.',
      bannedIn: {
        'lib/src/rendering/flutter_gpu_geometry_renderer.dart',
        'lib/src/rendering/flutter_gpu_geometry_renderer_native.dart',
        'lib/src/rendering/flutter_gpu_geometry_renderer_native_pages.dart',
        'lib/src/rendering/flutter_gpu_geometry_renderer_native_quads.dart',
        'lib/src/rendering/flutter_gpu_geometry_renderer_native_resources.dart',
        'lib/src/rendering/flutter_gpu_geometry_renderer_web.dart',
        'lib/src/rendering/geometry_render_link.dart',
        'lib/src/rendering/geometry_tiling.dart',
        'lib/src/rendering/geometry_tiling_atlas.dart',
        'lib/src/rendering/geometry_tiling_bounds.dart',
        'lib/src/rendering/geometry_tiling_groups.dart',
        'lib/src/rendering/geometry_tiling_values.dart',
        'lib/src/composer/group_atlas.dart',
        'lib/src/rendering/liquid_glass.dart',
        'lib/src/rendering/liquid_glass_blend_group.dart',
        'lib/src/rendering/render_liquid_glass_geometry.dart',
        'lib/src/rendering/shape_set.dart',
        'lib/src/rendering/tiling_drift.dart',
      },
    ),
    Ban(
      'shader-constant',
      r'(?<![\d.])(?:0\.2126|0\.7152|0\.0722|0\.258819|0\.965926|'
          r'1 / 12|1 / 6|8 / 3)(?!\d)',
      reason:
          'A number Dart and the shaders share is written once, in the '
          "table the shaders' constants are generated from.",
      allowedIn: {'lib/src/painting/shader_constants.dart'},
    ),
    Ban(
      'copy-frost',
      r'\bfrostInPlace\(',
      reason:
          'A copy comes to hold a frost only where its layers are made: a '
          "read's corner in the frame and a page in an image. Every "
          'reader takes what the copy holds from there.',
      allowedIn: {
        'lib/src/composer/copy_frost.dart',
        'lib/src/composer/copy_read.dart',
        'lib/src/composer/read.dart',
      },
    ),
    Ban(
      'shadow-blur',
      r'\bBlurStyle\.|\bMaskFilter\.blur\(',
      reason:
          'Glass casts its shadows by one law '
          '(LiquidGlassSilhouette.paintShadows): one fade, one reach, one '
          'cut. A blur anywhere else is a second law.',
      allowedIn: {'lib/src/painting/liquid_glass_shadow.dart'},
    ),
    Ban(
      'shape-switch',
      r'^\s*(?:case\s+)?(?:final\s+)?Liquid(?:RoundedSuperellipse|RoundedRectangle|Oval)\b[^;\n]*=>'
          r'|\b(?:is|case)\s+(?:final\s+)?Liquid(?:RoundedSuperellipse|RoundedRectangle|Oval)\b',
      reason:
          'What a shape is to the shaders is answered by its drawn '
          'values, and a fill by LiquidShape.paintInterior; only the clip '
          "picks Flutter's clip widget for each shape.",
      allowedIn: {
        'lib/src/painting/liquid_shape.dart',
        'lib/src/rendering/drawn_values.dart',
        'lib/src/widgets/optimized_clip.dart',
      },
    ),
    Ban(
      'full-glass',
      r'\bisShaderFilterSupported\b|\bkIsWeb\b',
      reason:
          'Whether full glass draws is one state for the process '
          '(FullGlass), and whether the engine draws shader filters one '
          'fact beside it; a layer or a read that asked the engine itself '
          'would answer a third way.',
      allowedIn: {'lib/src/rendering/full_glass.dart'},
    ),
    Ban(
      'planned-reads',
      r'\.planned\s*=|plannedBackdrop|\.suppressed\s*=',
      reason:
          'What glass reads in a frame is one fact of its own, whether '
          'it reads in the slot a planner that reads copies fills, and '
          "one verdict of the frame's plan, written once for each fate "
          'the plan gives; whether it reads its backdrop and whether its '
          'opacity pass is seeded derive from those two.',
      allowedIn: {
        'lib/src/composer/tracked_plan_site.dart',
        'lib/src/rendering/liquid_glass_render_object.dart',
        'lib/src/rendering/opacity_pass_seed.dart',
      },
    ),
    Ban(
      'stored-walk',
      r'SiteWalk\?\s+walk;|\.walk\b',
      reason:
          "Where a frame's walk found a site holds for that frame only: "
          'the composer passes it to the site it prepares and asks, and a '
          "replay asks the site's fate, so no site keeps a walk a later "
          'frame could read.',
      bannedIn: {'lib/src/'},
    ),
    Ban(
      'backdrop-key',
      r'\.backdropKey\s*(?:\?\?)?=',
      reason:
          "Which backdrop a glass's filter reads is its rig's to set: its "
          'own key until a read shares the backdrop of a group '
          "(BackdropRig.shareBackdrop). An app's LiquidGlassBackdropFilter "
          "reads the backdrop its widget names, as Flutter's BackdropFilter "
          'does, and its layer alone picks that or the one the plan gives. '
          'The warm-up keys the filters of its own detached tree.',
      allowedIn: {
        'lib/src/rendering/backdrop_rig.dart',
        'lib/src/rendering/backdrop_filter_layer.dart',
        'lib/src/rendering/render_backdrop_filter.dart',
        'lib/src/rendering/warm_up.dart',
        'lib/src/widgets/liquid_glass_backdrop_filter.dart',
      },
    ),
    Ban(
      'reads-copies',
      r'GlassFrames\.readsCopies\(',
      reason:
          "Whether glass reads copies is its view's planner's answer, which "
          'a tracked render object asks through one getter '
          '(TransformTrackingRenderObjectMixin.plannerReadsCopies).',
      allowedIn: {
        'lib/src/rendering/transform_tracking_render_object_mixin.dart',
      },
    ),
    Ban(
      'blur-reach',
      r'[sS]igma\s*\*\s*[34](?:\.0*)?\b|\b[34](?:\.0*)?\s*\*\s*\w*[sS]igma\b'
          r'|\b_?blurReach\b',
      reason:
          "How far a blur reads past what it covers is Impeller's "
          '(ImpellerBlur.reach) where Impeller blurs, at the pixel ratio a '
          "backdrop filter layer finds in its view, and the shader's taps' "
          '(CopyNeed.reachAt) where a shader frosts.',
      allowedIn: {'lib/src/painting/impeller_blur.dart'},
    ),
    Ban(
      'ios27-law',
      r'[Ii]os27|GlassRecipe\.of|GlassVariant|GlassLift|recipeSizes',
      reason:
          "How iOS 27 glass looks at a size is its law's to say, behind the "
          'look the glass wears (GlassLook): rendering, the plan and the '
          'composer draw what a look answers and name no platform.',
      bannedIn: {
        'lib/src/rendering/',
        'lib/src/plan/',
        'lib/src/composer/',
      },
    ),
  ],
);

void main() {
  final report = checkLayers(Directory.current, _rules);

  test('every lib/src folder is one library behind one library file', () {
    expect(report.structure, isEmpty);
  });

  test('imports and bans break the rules only as test/rules/debt.txt '
      'lists', () {
    final failure = holdDebt(
      File('test/rules/debt.txt'),
      report.violations,
      update: updateDebtRequested,
    );
    if (failure != null) fail(failure);
  });
}
