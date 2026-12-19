import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

const shape = LiquidRoundedSuperellipse(borderRadius: 20);
final key = BackdropKey();

void debugGeometry() {
  debugPaintLiquidGlassGeometry = true;
}

LiquidGlassSettings settings(BuildContext context) =>
    LiquidGlassSettings.of(context);

Widget backdropGroups() {
  return LiquidGlassLayer(
    useBackdropGroup: true,
    backdropKey: key,
    child: Column(
      children: [
        LiquidGlass.auto(
          shape: shape,
          useBackdropGroup: true,
          backdropKey: key,
          child: const SizedBox(),
        ),
        LiquidGlass.withOwnLayer(
          shape: shape,
          useBackdropGroup: true,
          child: const SizedBox(),
        ),
      ],
    ),
  );
}

List<LiquidGlassSettings> presets() => [
  LiquidGlassSettings.ios27RegularLight(),
  LiquidGlassSettings.ios27RegularDark(),
  LiquidGlassSettings.ios27Regular(brightness: Brightness.dark),
];

LiquidGlassColorModel face() =>
    LiquidGlassColorModel.ios27(brightness: Brightness.light);

List<LiquidShape> shapes(LiquidRoundedRectangle box) => [
  LiquidRoundedSuperellipse(borderRadius: 20),
  LiquidRoundedRectangle(borderRadius: 8),
  box.copyWith(borderRadius: 4),
];

Future<void> warm() async {
  await LiquidGlass.precache();
  await Future.wait([LiquidGlass.precache()]).then((_) => LiquidGlass.precache);
}

Widget blended() => LiquidGlassBlendGroup(
  child: Row(
    children: [
      LiquidGlass.grouped(shape: shape, child: const SizedBox()),
      LiquidGlass.grouped(shape: const LiquidOval(), child: const SizedBox()),
    ],
  ),
);

List<Object> frostBands(
  LiquidGlassFrostBand band,
  LiquidGlassHardFrostBand hard,
  LiquidGlassSoftFrostBand soft,
) => [
  LiquidGlassFrostBand.hard(
    sigma: 4,
    edge: AxisDirection.up,
    fade: const Color(0x80FFFFFF),
    line: const Color(0x1A000000),
    saturation: 1,
    lighten: 0,
  ),
  LiquidGlassFrostBand.soft(
    sigma: 4,
    edge: AxisDirection.down,
    fade: const Color(0x80FFFFFF),
    fadeStart: 0.5,
  ),
  band.fade,
  hard.fade,
  soft.fade,
  hard.line,
];

LiquidGlassLayerFrame blurred(LiquidGlassLayerFrame frame) =>
    LiquidGlassLayerFrame(
      settings: const LiquidGlassSettings.ios27Regular(),
      blur: frame.blur,
    );

List<LiquidGlassSettings> lenses(double lift) => [
  LiquidGlassSettings.ios27Knob(lift: lift),
  LiquidGlassSettings.ios27Thumb(lift: 1),
];
