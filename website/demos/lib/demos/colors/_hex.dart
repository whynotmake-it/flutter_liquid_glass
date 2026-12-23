import 'dart:ui';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';

String hexOf(Color color) {
  final argb = GlassDynamicColor.plain(color).toARGB32();
  final rgb = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final percent = (argb >>> 24) * 100 / 255;
  return percent == 100
      ? rgb.toUpperCase()
      : '${rgb.toUpperCase()} ${percent.round()}%';
}
