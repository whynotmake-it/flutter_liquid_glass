import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripWindow({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        sizing: GlassSheetSizing.form,
        semanticLabel: 'New trip',
        builder: (context) => const NewTrip(),
      ),
      child: const Text('New trip'),
    ),
  );
  // #enddocregion look
}

class const NewTrip({super.key}) extends StatefulWidget {
  @override
  State<NewTrip> createState() => _NewTripState();
}

class _NewTripState() extends State<NewTrip> {
  var _people = 2.0;
  var _shared = true;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('New trip'),
      leading: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      trailing: [
        GlassBarItem.prominent(
          icon: const Icon(CupertinoIcons.checkmark),
          semanticLabel: 'Create',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: ListView(
      children: [
        GlassListSection(
          children: [
            GlassListRow(
              leading: const Icon(CupertinoIcons.map),
              title: const Text('Where'),
              detail: const Text('Dune coast'),
              onPressed: () {},
            ),
            GlassListRow(
              leading: const Icon(CupertinoIcons.calendar),
              title: const Text('When'),
              detail: const Text('4 to 9 May'),
              onPressed: () {},
            ),
            GlassListRow(
              leading: const Icon(CupertinoIcons.person_2),
              title: Text('${_people.round()} people'),
              accessories: [
                GlassListAccessory.custom(
                  GlassStepper(
                    value: _people,
                    min: 1,
                    max: 9,
                    semanticLabel: 'People',
                    onChanged: (people) => setState(() => _people = people),
                  ),
                ),
              ],
            ),
          ],
        ),
        GlassListSection(
          footer: const Text('Everyone on the trip can add stops.'),
          children: [
            GlassListRow(
              title: const Text('Plan it together'),
              accessories: [
                GlassListAccessory.custom(
                  GlassSwitch(
                    value: _shared,
                    onChanged: (on) => setState(() => _shared = on),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TripWindow(),
  frame: DemoFrame.window,
  backdrop: Backdrop.dunes,
);
