import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Volume({super.key}) extends StatefulWidget {
  @override
  State<Volume> createState() => _VolumeState();
}

class _VolumeState() extends State<Volume> {
  var _volume = 4.0;

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassStepper(
    value: _volume,
    max: 8,
    semanticLabel: 'Volume',
    onChanged: (volume) => setState(() => _volume = volume),
    metrics: GlassStepperMetrics.ios.copyWith(size: const Size(168, 52)),
    builder: (context, details) => GlassSurface(
      states: details.statesListenable,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 150),
        offset: switch (details.pressed) {
          GlassStepperHalf.decrement => const Offset(-0.04, 0),
          GlassStepperHalf.increment => const Offset(0.04, 0),
          null => Offset.zero,
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 7,
          children: [
            for (var bar = 1; bar <= 8; bar++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 7,
                height: 10.0 + 2.5 * bar,
                decoration: BoxDecoration(
                  color: Color.fromRGBO(255, 255, 255, bar > _volume ? 0.3 : 1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Volume(),
  backdrop: Backdrop.aurora,
  height: 260,
  zoom: 2,
);
