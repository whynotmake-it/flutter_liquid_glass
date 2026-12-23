import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart' show MotionNumericText;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const OvenTimer({super.key}) extends StatefulWidget {
  @override
  State<OvenTimer> createState() => _OvenTimerState();
}

class _OvenTimerState() extends State<OvenTimer> {
  var _minutes = 10.0;
  double? _set;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      SizedBox(
        width: 100,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GlassDefaultTextStyle(
              role: GlassTextRole.title1,
              style: const TextStyle(fontWeight: FontWeight.w600),
              child: MotionNumericText('${_minutes.round()} min'),
            ),
            GlassDefaultTextStyle(
              role: GlassTextRole.footnote,
              child: Text(_set == null ? 'Set the oven' : 'Oven set'),
            ),
          ],
        ),
      ),
      // #docregion look
      GlassStepper(
        value: _minutes,
        max: 180,
        semanticLabel: 'Oven timer',
        onChangeStart: (_) => setState(() => _set = null),
        onChanged: (minutes) => setState(() => _minutes = minutes),
        onChangeEnd: (minutes) => setState(() => _set = minutes),
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(child: OvenTimer(), height: 240, zoom: 2.2);
