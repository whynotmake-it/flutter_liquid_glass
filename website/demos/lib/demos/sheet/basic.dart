import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CoastPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        showDragHandle: true,
        semanticLabel: 'Coast walk',
        builder: (context) => const CoastWalk(),
      ),
      child: const Text('Coast walk'),
    ),
  );
  // #enddocregion look
}

class const CoastWalk({super.key}) extends StatelessWidget {
  static const _stops = [
    (CupertinoIcons.flag, 'Harbour', '9:00'),
    (CupertinoIcons.camera, 'Black cove', '9:50'),
    (CupertinoIcons.drop, 'Tide pools', '10:30'),
    (CupertinoIcons.book, 'Old chapel', '11:10'),
    (CupertinoIcons.lightbulb, 'Lighthouse', '11:40'),
    (CupertinoIcons.bag, 'Pier cafe', '12:30'),
    (CupertinoIcons.sun_max, 'Long beach', '13:15'),
    (CupertinoIcons.house, 'Home', '14:05'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Coast walk'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: ListView(
      children: [
        GlassListSection(
          header: const Text('7.4 km, five hours'),
          children: [
            for (final (icon, stop, time) in _stops)
              GlassListRow(
                leading: Icon(icon),
                title: Text(stop),
                detail: Text(time),
                onPressed: () {},
              ),
          ],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: CoastPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.coast,
);
