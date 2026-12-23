import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Mailboxes({super.key}) extends StatelessWidget {
  static const _boxes = {'Inbox': 12, 'Receipts': 0, 'Garden club': 3};

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Mailboxes'),
    children: [
      // #docregion row
      for (final MapEntry(key: name, value: unread) in _boxes.entries)
        GlassListRow(
          title: Text(name),
          accessories: [
            GlassListAccessory.custom(GlassBadge.count(unread)),
            const GlassListAccessory.disclosureIndicator(),
          ],
          onPressed: () => debugPrint(name),
        ),
      // #enddocregion row
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 340, child: Mailboxes()),
  height: 390,
  zoom: 1.7,
);
