import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:meta/meta.dart';

/// [appearance] as the platform draws it: direct glass not given a look to
/// blur by blurs as regular glass of its scheme.
@internal
GlassAppearance withPlatformBlur(GlassAppearance appearance) =>
    switch (appearance.colorModel) {
      final GlassDirectColorModel direct when direct.blursAs == null =>
        appearance.copyWith(
          colorModel: direct.blurringAs(
            Ios27RegularLook(brightness: direct.brightness),
          ),
        ),
      _ => appearance,
    };
