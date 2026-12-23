import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrailPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.map),
          semanticLabel: 'Trail',
          onPressed: () => _showTrail(context),
        ),
      ],
    ),
    child: Image(image: Photo.coast.image, fit: BoxFit.cover),
  );

  // #docregion look
  void _showTrail(BuildContext context) => showGlassSheet<void>(
    context: context,
    detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
    showDragHandle: true,
    builder: (context) => GlassListBackground(
      child: ListView(
        controller: GlassSheet.scrollControllerOf(context),
        // #enddocregion look
        children: const [
          GlassListSection(
            header: Text('Cliff path'),
            children: [
              GlassListRow(title: Text('Distance'), detail: Text('11.8 km')),
              GlassListRow(title: Text('Climb'), detail: Text('410 m')),
              GlassListRow(title: Text('Time'), detail: Text('3 h 50 min')),
            ],
          ),
          GlassListSection(
            header: Text('On the way'),
            children: [
              GlassListRow(
                leading: Icon(CupertinoIcons.drop),
                title: Text('Spring'),
                detail: Text('2.1 km'),
              ),
              GlassListRow(
                leading: Icon(CupertinoIcons.house),
                title: Text('Old mill'),
                detail: Text('6.4 km'),
              ),
              GlassListRow(
                leading: Icon(CupertinoIcons.flag),
                title: Text('Viewpoint'),
                detail: Text('7.9 km'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: TrailPage(), frame: DemoFrame.phone);
