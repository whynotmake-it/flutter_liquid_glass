import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DunesPage({super.key}) extends StatelessWidget {
  // #docregion look
  void _addStop(BuildContext context) => showGlassSheet<void>(
    context: context,
    detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
    semanticLabel: 'Add a stop',
    builder: (sheet) => Navigator(
      onGenerateRoute: (settings) => GlassPageRoute<void>(
        settings: settings,
        builder: (context) => StopKinds(
          onClose: () => Navigator.of(sheet).pop(),
        ),
      ),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => _addStop(context),
      child: const Text('Add a stop'),
    ),
  );
}

class const StopKinds({required final VoidCallback onClose, super.key})
    extends StatelessWidget {
  static const _kinds = [
    (CupertinoIcons.camera, 'Views', ['High dune', 'Salt lake', 'Old pier']),
    (
      CupertinoIcons.bed_double,
      'Camps',
      ['Star camp', 'Palm camp', 'Rock camp'],
    ),
    (CupertinoIcons.drop, 'Water', ['North well', 'Oasis', 'Pump station']),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Add a stop'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: onClose,
        ),
      ],
    ),
    child: ListView(
      controller: GlassSheet.scrollControllerOf(context),
      children: [
        GlassListSection(
          children: [
            for (final (icon, kind, stops) in _kinds)
              GlassListRow(
                leading: Icon(icon),
                title: Text(kind),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () => Navigator.of(context).push(
                  GlassPageRoute<void>(
                    title: kind,
                    builder: (context) => Stops(kind, stops),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class const Stops(final String kind, final List<String> stops, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(title: Text(kind)),
    child: ListView(
      controller: GlassSheet.scrollControllerOf(context),
      children: [
        GlassListSection(
          children: [
            for (final stop in stops)
              GlassListRow(title: Text(stop), onPressed: () {}),
          ],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: DunesPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.dunes,
  height: 660,
);
