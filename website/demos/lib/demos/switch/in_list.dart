import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Reminders({super.key}) extends StatefulWidget {
  @override
  State<Reminders> createState() => _RemindersState();
}

class _RemindersState() extends State<Reminders> {
  final _on = {'Water the ferns': true, 'Open the vents': false};

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Greenhouse'),
    children: [
      for (final MapEntry(key: title, value: on) in _on.entries)
        // #docregion row
        GlassListRow(
          leading: Icon(
            title.startsWith('Water')
                ? CupertinoIcons.drop_fill
                : CupertinoIcons.wind,
          ),
          title: Text(title),
          onPressed: () => setState(() => _on[title] = !on),
          accessories: [
            GlassListAccessory.custom(
              GlassSwitch(
                value: on,
                semanticLabel: title,
                onChanged: (on) => setState(() => _on[title] = on),
              ),
            ),
          ],
        ),
      // #enddocregion row
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 380, child: Reminders()),
  height: 340,
  zoom: 1.4,
);
