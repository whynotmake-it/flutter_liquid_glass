import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

/// The height of a row of [scrollUnderChrome]'s list.
const scrollRowExtent = 44.0;

/// A dark colour of its own for row [i] of [scrollUnderChrome]'s list.
Color scrollRowColor(int i) => Color(0xFF000000 | (i * 2654435761) & 0x7F7F7F);

/// A 44-point round regular glass button at [left], [top] of a [Stack].
Widget chromeButton(double left, double top) => Positioned(
  left: left,
  top: top,
  width: 44,
  height: 44,
  child: const RawGlassLayer(
    settings: GlassOptics.ios27Regular(),
    child: RawGlass(
      shape: LiquidRoundedSuperellipse(radius: 22),
      child: SizedBox.expand(),
    ),
  ),
);

/// A list scrolling under chrome: [buttons] buttons along the bottom over a
/// list with [rows] rows, each its own colour.
Widget scrollUnderChrome(
  ScrollController controller, {
  int buttons = 5,
  int rows = 80,
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(400, 800)),
      child: Stack(
        children: [
          Positioned.fill(
            child: ListView.builder(
              controller: controller,
              itemCount: rows,
              itemExtent: scrollRowExtent,
              itemBuilder: (_, i) => ColoredBox(color: scrollRowColor(i)),
            ),
          ),
          for (var i = 0; i < buttons; i++) chromeButton(8 + i * 76.0, 700),
        ],
      ),
    ),
  );
}
