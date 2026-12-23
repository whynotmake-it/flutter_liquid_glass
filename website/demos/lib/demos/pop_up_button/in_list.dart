import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const AlarmSettings({super.key}) extends StatefulWidget {
  @override
  State<AlarmSettings> createState() => _AlarmSettingsState();
}

class _AlarmSettingsState() extends State<AlarmSettings> {
  final _menu = GlassMenuController();
  var _sound = 'Harbor';

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Alarm'),
    children: [
      // #docregion look
      GlassListRow(
        title: const Text('Sound'),
        onPressed: _menu.open,
        accessories: [
          GlassListAccessory.custom(
            GlassPopUpButton<String>(
              controller: _menu,
              value: _sound,
              onChanged: (sound) => setState(() => _sound = sound),
              semanticLabel: 'Sound',
              menuChildren: [
                for (final sound in const ['Harbor', 'First light', 'Rain'])
                  GlassPopUpItem(value: sound, title: sound),
              ],
              builder: (context, details) => GlassButton.plain(
                onPressed: details.onPressed,
                statesController: details.statesController,
                focusNode: details.focusNode,
                child: details.label,
              ),
            ),
          ),
        ],
      ),
      // #enddocregion look
      const GlassListRow(title: Text('Repeat'), detail: Text('Weekdays')),
      const GlassListRow(title: Text('Label'), detail: Text('Rowing')),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Align(
    alignment: Alignment.topCenter,
    child: SizedBox(width: 380, child: AlarmSettings()),
  ),
  height: 360,
  zoom: 1.4,
);
