import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/picker/_card.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ScorePicker({super.key}) extends StatefulWidget {
  @override
  State<ScorePicker> createState() => _ScorePickerState();
}

class _ScorePickerState() extends State<ScorePicker> {
  static const _cylinder = GlassPickerCylinder(height: 216, row: 56);
  static const _digits = TextStyle(fontSize: 44, fontWeight: FontWeight.w700);

  var _home = 3;
  var _away = 1;

  // #docregion look
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 280,
    height: _cylinder.height,
    child: GlassWheelFrame(
      bandColor: GlassColors.quaternarySystemFill,
      bandHeight: _cylinder.row + 2,
      fade: const GlassWheelFade([
        GlassWheelFadeStop(29, 1),
        GlassWheelFadeStop(70, 0.6),
        GlassWheelFadeStop(100, 0),
      ]),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _wheel('Home', _home, (goals) => setState(() => _home = goals)),
          const Text(':', style: _digits),
          _wheel('Away', _away, (goals) => setState(() => _away = goals)),
        ],
      ),
    ),
  );
  // #enddocregion look

  Widget _wheel(String team, int goals, ValueChanged<int> onChanged) =>
      SizedBox(
        width: 96,
        child: RawGlassWheel(
          count: 20,
          value: goals,
          onChanged: onChanged,
          looping: false,
          cylinder: _cylinder,
          overAndUnderCenterOpacity: 0.4,
          semanticLabel: team,
          rowLabel: (row) => '$row',
          rowsKey: 'goals',
          rowBuilder: (context, row) => Center(
            child: Text(
              '$row',
              textScaler: TextScaler.noScaling,
              style: _digits,
            ),
          ),
        ),
      );
}
// #enddocregion

const demo = Demo(
  child: Card(width: 300, child: ScorePicker()),
  backdrop: Backdrop.alpine,
  height: 420,
  zoom: 1.5,
);
