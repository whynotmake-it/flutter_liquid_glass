import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'dart:ui';

import 'package:glass_webgl_laws/glass_plan.dart';
import 'package:glass_webgl_laws/request.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';

void main() {
  globalContext['liquidGlassPlan'] = _plan.toJS;
  globalContext['liquidGlassMaxShapes'] = geometryMaxShapesPerDraw.toJS;
}

JSObject? _plan(String request) {
  final json = jsonDecode(request) as Json;
  final view = json['view']! as Json;
  double viewValue(String name) => (view[name]! as num).toDouble();
  final plan = planGlass(
    settings: settingsOf(json['settings'] as Json? ?? const {}),
    theme: themeOf(json['theme'] as Json? ?? const {}),
    shapes: [
      for (final shape in json['shapes']! as List<Object?>)
        RequestedShape.of(shape! as Json),
    ],
    blend: (json['blend'] as num? ?? 0).toDouble(),
    screen: Size(viewValue('width'), viewValue('height')),
    devicePixelRatio: viewValue('devicePixelRatio'),
  );
  return plan == null ? null : _planOf(plan);
}

JSObject _object(Map<String, JSAny?> values) {
  final object = JSObject();
  values.forEach((name, value) => object[name] = value);
  return object;
}

JSObject _uniforms(Uniforms uniforms) => _object({
  for (final MapEntry(:key, :value) in uniforms.entries)
    key: Float32List.fromList(value).toJS,
});

JSArray<JSNumber> _rect(Rect rect) =>
    [rect.left.toJS, rect.top.toJS, rect.width.toJS, rect.height.toJS].toJS;

JSArray<JSNumber> _color(Color color) =>
    [color.r.toJS, color.g.toJS, color.b.toJS, color.a.toJS].toJS;

JSObject _planOf(GlassPlan plan) {
  final (:copy, :atlas, :shadows, :program, :uniforms, :rect) = plan;
  return _object({
    'copy': _object({
      'box': _rect(copy.box),
      'share': copy.share.toJS,
      'width': copy.width.toJS,
      'height': copy.height.toJS,
      'textureWidth': copy.textureWidth.toJS,
      'textureHeight': copy.textureHeight.toJS,
      'blurSigma': copy.blurSigma.toJS,
      'blurReach': copy.blurReach.toJS,
      'passes': [
        for (final (:program, :uniforms) in copy.passes)
          _object({'program': program.toJS, 'uniforms': _uniforms(uniforms)}),
      ].toJS,
    }),
    'atlas': atlas == null
        ? null
        : _object({
            'width': atlas.width.toJS,
            'height': atlas.height.toJS,
            'columns': atlas.columns.toJS,
            'rows': atlas.rows.toJS,
            'textureWidth': atlasTextureWidth(atlas).toJS,
            'textureHeight': atlasTextureHeight(atlas).toJS,
            'looks': atlas.looks.toJS,
            'shapes': atlas.shapes.toJS,
            'reach': atlas.reach.toJS,
            'block': _uniforms(atlas.block),
          }),
    'shadows': [
      for (final shadow in shadows)
        _object({
          'color': _color(shadow.color),
          'rect': _rect(shadow.rect),
          'sigma': shadow.sigma.toJS,
          'visibility': shadow.visibility.toJS,
          'outline': _uniforms(shadow.outline),
          'cut': _uniforms(shadow.cut),
        }),
    ].toJS,
    'program': program.toJS,
    'uniforms': _uniforms(uniforms),
    'rect': _rect(rect),
  });
}
