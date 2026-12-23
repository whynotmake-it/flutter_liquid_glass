import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlantPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.fitted],
        semanticLabel: 'Watering',
        builder: (context) => const Watering(),
      ),
      child: const Text('Watering'),
    ),
  );
  // #enddocregion look
}

class const Watering({super.key}) extends StatefulWidget {
  @override
  State<Watering> createState() => _WateringState();
}

class _WateringState() extends State<Watering> {
  var _reminds = false;
  var _days = 3.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: GlassListSection(
      header: const Text('Watering'),
      children: [
        GlassListRow(
          leading: const Icon(CupertinoIcons.bell),
          title: const Text('Remind me'),
          accessories: [
            GlassListAccessory.custom(
              GlassSwitch(
                value: _reminds,
                onChanged: (on) => setState(() => _reminds = on),
              ),
            ),
          ],
        ),
        if (_reminds) ...[
          GlassListRow(
            leading: const Icon(CupertinoIcons.calendar),
            title: Text('Every ${_days.round()} days'),
            accessories: [
              GlassListAccessory.custom(
                GlassStepper(
                  value: _days,
                  min: 1,
                  max: 14,
                  semanticLabel: 'Days between waterings',
                  onChanged: (days) => setState(() => _days = days),
                ),
              ),
            ],
          ),
          const GlassListRow(
            leading: Icon(CupertinoIcons.clock),
            title: Text('At'),
            detail: Text('8:00'),
          ),
        ],
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: PlantPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.bloom,
  height: 520,
);
