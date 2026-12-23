import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrailPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    // #docregion look
    toolbar: GlassToolbar(
      style: GlassToolbar.styleFrom(
        brightness: Brightness.dark,
        glass: const Glass.regular(tint: Color(0x66264D3B)),
        foregroundColor: const Color(0xFFE9F5D8),
        prominentColor: const Color(0xFFC6F26B),
        prominentForegroundColor: const Color(0xFF16301F),
      ),
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.map),
          semanticLabel: 'Map',
          onPressed: () {},
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.compass),
          semanticLabel: 'Compass',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton.prominent(
          label: const Text('Start'),
          onPressed: () {},
        ),
      ],
    ),
    // #enddocregion look
    child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
  );
}
// #enddocregion

const demo = Demo(
  child: TrailPage(),
  frame: DemoFrame.phone,
  height: 300,
);
