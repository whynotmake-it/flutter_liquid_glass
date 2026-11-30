import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_field.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_settings.dart';

/// One frame of a live `LiquidGlassLayer`: its glass and, where its shapes
/// form one body, that body's field. A lifted lens writes its lift here
/// every frame.
///
/// Compares by value: a live layer writes nothing for a frame equal to the
/// last.
@immutable
final class LiquidGlassLayerFrame {
  /// A frame of [settings], shading [field] where given.
  const LiquidGlassLayerFrame({required this.settings, this.field});

  /// The layer's glass this frame.
  final LiquidGlassSettings settings;

  /// The distance field of the one body the layer's shapes form, as
  /// `LiquidGlassLayer.field`.
  final LiquidGlassField? field;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassLayerFrame &&
      other.settings == settings &&
      other.field == field;

  @override
  int get hashCode => Object.hash(settings, field);

  @override
  String toString() =>
      'LiquidGlassLayerFrame($settings'
      '${field == null ? '' : ', field: $field'})';
}
