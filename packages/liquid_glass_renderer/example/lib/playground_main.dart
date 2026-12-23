import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer_example/app.dart';

void main() {
  debugPaintLiquidGlassGeometry = const bool.fromEnvironment(
    'LIQUID_GLASS_DEBUG_GEOMETRY',
  );
  installLiquidGlassComposer();
  runApp(const PlaygroundApp());
}
