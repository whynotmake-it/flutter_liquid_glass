import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/rendering/held_filters.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_uniforms.dart';

/// [ui.ImageFilter.shader] over [shader], reading its input bilinearly.
///
/// Up to Flutter 3.47 the filter samples its input as the image bound to the
/// shader's first sampler says, and the glass binds one there with
/// [ui.FilterQuality.low]. From 3.50 the input ignores that image and takes
/// the filter's own `filterQuality`, nearest unless asked; this asks for
/// [ui.FilterQuality.low] wherever the parameter exists.
@internal
ui.ImageFilter bilinearShaderFilter(ui.FragmentShader shader) {
  if (!kReleaseMode) GlassWork.filters++;
  const Object create = ui.ImageFilter.shader;
  if (create
      is ui.ImageFilter Function(
        ui.FragmentShader shader, {
        ui.FilterQuality filterQuality,
      })) {
    return create(shader, filterQuality: ui.FilterQuality.low);
  }
  return ui.ImageFilter.shader(shader);
}

/// [bilinearShaderFilter] holding the uniforms [shader] has now.
@internal
ui.ImageFilter shaderFilterNow(ui.FragmentShader shader) =>
    _holdingNow(bilinearShaderFilter(shader));

// [filter] holding the uniforms its shader has now, which a filter
// otherwise takes when a paint or a scene first holds it: a later write to
// the shader must not reach it.
ui.ImageFilter _holdingNow(ui.ImageFilter filter) {
  ui.Paint().imageFilter = filter;
  return filter;
}

/// One transparent pixel: what a sampler is bound to where a draw has no image
/// of its own for it.
@internal
final ui.Image transparentPixel = () {
  final recorder = ui.PictureRecorder();
  Canvas(recorder);
  return recorder.endRecording().toImageSync(1, 1);
}();

/// [shaderFilterNow] of [shader], whose first sampler is what the filter
/// reads: bound to [transparentPixel] at [ui.FilterQuality.low], which up to
/// Flutter 3.47 is how the filter samples its input.
@internal
ui.ImageFilter inputShaderFilterNow(ui.FragmentShader shader) {
  shader.setImageSampler(0, transparentPixel, filterQuality: FilterQuality.low);
  return shaderFilterNow(shader);
}

/// The image filters of a [LiquidGlassShaderFilterEffect] over rects, from
/// a shader of the effect's program it owns: one for each of the last few
/// effects and rects it was asked for, made again only for another.
@internal
final class ShaderEffectFilter {
  /// Holds the filters of the last [held] effects and rects.
  ShaderEffectFilter({int held = 1}) : _filters = HeldFilters(held);

  ui.FragmentProgram? _program;
  ui.FragmentShader? _shader;
  final HeldFilters<(LiquidGlassShaderFilterEffect, Rect)> _filters;

  /// The filter of [effect] whose `uRect` is [rect], in the fragments of the
  /// texture the engine binds as its input.
  ui.ImageFilter of(LiquidGlassShaderFilterEffect effect, Rect rect) {
    if (!identical(effect.program, _program)) {
      _filters.clear();
      _shader?.dispose();
      _shader = effect.program.fragmentShader();
      _program = effect.program;
    }
    final shader = _shader!;
    return _filters.of((effect, rect), () {
      putAppShaderUniforms(shader, rect, effect.floats, effect.images);
      // The engine's own sampling of the input, as in a BackdropFilter.
      if (!kReleaseMode) GlassWork.filters++;
      return _holdingNow(ui.ImageFilter.shader(shader));
    });
  }

  /// Lets go of the shader.
  void dispose() {
    _shader?.dispose();
    _shader = null;
    _program = null;
    _filters.clear();
  }
}
