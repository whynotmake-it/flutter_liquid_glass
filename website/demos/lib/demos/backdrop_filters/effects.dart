import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
const _gray = [
  0.21, 0.72, 0.07, 0.0, 0.0, //
  0.21, 0.72, 0.07, 0.0, 0.0, //
  0.21, 0.72, 0.07, 0.0, 0.0, //
  0.0, 0.0, 0.0, 1.0, 0.0,
];

const _filter = ColorFilter.matrix(_gray);

final effects = {
  'Frost': const LiquidGlassFilterEffect.frost(sigma: 12),
  'Frost without color': LiquidGlassFilterEffect.frost(
    sigma: 12,
    colorMatrix: _gray,
  ),
  'Color filter': const LiquidGlassFilterEffect.image(_filter, reach: 0),
};
// #enddocregion

class const EffectCard({
  super.key,
  required final String name,
  required final LiquidGlassFilterEffect effect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(30),
    child: LiquidGlassBackdropFilter(
      effect: effect,
      child: SizedBox(
        width: 214,
        height: 190,
        child: Align(
          alignment: const Alignment(0, 0.8),
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Color(0xFFFFFFFF),
              shadows: [Shadow(color: Color(0x99000000), blurRadius: 8)],
            ),
          ),
        ),
      ),
    ),
  );
}

class const EffectRow({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 18,
    runSpacing: 18,
    alignment: WrapAlignment.center,
    children: [
      for (final MapEntry(:key, :value) in effects.entries)
        EffectCard(name: key, effect: value),
    ],
  );
}

const demo = Demo(
  child: EffectRow(),
  backdrop: Backdrop.bloom,
  height: 280,
);
