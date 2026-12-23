import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart' show MotionNumericText;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Guests({super.key}) extends StatefulWidget {
  @override
  State<Guests> createState() => _GuestsState();
}

class _GuestsState() extends State<Guests> {
  var _guests = 2.0;

  @override
  Widget build(BuildContext context) => GlassStepper(
    value: _guests,
    min: 1,
    max: 9,
    semanticLabel: 'Guests',
    onChanged: (guests) => setState(() => _guests = guests),
    // #docregion look
    style: GlassStepperStyle(
      metrics: GlassStepperMetrics.ios.copyWith(size: const Size(150, 40)),
      builder: (context, details) {
        final ink = GlassDynamicColor.resolve(GlassColors.label, context);
        Widget sign(GlassStepperHalf half) => GlassStepperSign(
          half: half,
          details: details,
          color: ink,
          limitColor: ink.withValues(alpha: 0.3),
        );
        return GlassStepperPlatter(
          details: details,
          color: GlassDynamicColor.resolve(
            GlassColors.tertiarySystemFill,
            context,
          ),
          dividerColor: const Color(0x00000000),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              sign(GlassStepperHalf.decrement),
              GlassDefaultTextStyle(
                role: GlassTextRole.headline,
                child: MotionNumericText('${_guests.round()}'),
              ),
              sign(GlassStepperHalf.increment),
            ],
          ),
        );
      },
    ),
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(child: Guests(), height: 260, zoom: 2.2);
