import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RidePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton.prominent(
      onPressed: () => showGlassFullScreen<void>(
        context: context,
        semanticLabel: 'Boarding pass',
        builder: (context) => const BoardingPass(),
      ),
      child: const Text('Boarding pass'),
    ),
  );
}

class const BoardingPass({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Boarding pass'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: ListView(
      children: const [
        Padding(
          padding: EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Icon(CupertinoIcons.qrcode, size: 240),
        ),
        GlassListSection(
          footer: Text('Be at the gate by 9:10.'),
          children: [
            GlassListRow(title: Text('Flight'), detail: Text('KX 204')),
            GlassListRow(title: Text('Gate'), detail: Text('B12')),
            GlassListRow(title: Text('Seat'), detail: Text('14A')),
          ],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: RidePage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.aurora,
);
