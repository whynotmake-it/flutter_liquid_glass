import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const JournalPage({super.key}) extends StatefulWidget {
  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState() extends State<JournalPage> {
  // #docregion look
  final _compose = MotionSource();

  GlassBarItem _composeItem() => GlassBarItem.prominent(
    icon: const Icon(CupertinoIcons.square_pencil),
    semanticLabel: 'New entry',
    zoomSource: _compose,
    onPressed: () => unawaited(
      Navigator.of(context).push(
        GlassPageRoute<void>(
          source: _compose,
          builder: (context) => const EntryPage(),
        ),
      ),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Journal')),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.search),
          semanticLabel: 'Search',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        _composeItem(),
      ],
    ),
    child: const Entries(),
  );
}

class const EntryPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Wednesday'),
      trailing: [
        GlassBarItem.prominent(
          icon: const Icon(CupertinoIcons.checkmark),
          semanticLabel: 'Done',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Text('What happened today?', style: TextStyle(fontSize: 28)),
      ),
    ),
  );
}
// #enddocregion

class const Entries({super.key}) extends StatelessWidget {
  static const _entries = [
    ('Monday', 'First frost. The fig is under fleece until March.', '22'),
    ('Saturday', 'Took the coast road, stopped for soup twice.', '20'),
    ('Thursday', 'Finished the long book. The ending holds.', '18'),
    ('Tuesday', 'Snow on the pass, so we walked the lower path.', '16'),
    ('Sunday', 'Bread number nine. Better crust, still flat.', '14'),
    ('Friday', 'Moved the desk to the window. Good call.', '12'),
    ('Wednesday', 'Letters, then the long way home by the river.', '10'),
  ];

  @override
  Widget build(BuildContext context) => GlassContentScroll(
    child: ListView(
      children: [
        GlassListSection(
          children: [
            for (final (day, text, date) in _entries)
              GlassListRow(
                title: Text(day),
                subtitle: Text(text),
                accessories: [GlassListAccessory.custom(Text(date))],
              ),
          ],
        ),
      ],
    ),
  );
}

const demo = Demo(child: JournalPage(), frame: DemoFrame.phone);
