import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BoardingPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    // #docregion look
    toolbar: GlassToolbar(
      style: GlassToolbarStyle(
        itemStyle: GlassBarItem.styleFrom(
          foregroundColor: const Color(0xFFFFD9A0),
          prominentColor: const Color(0xFFFF7A1A),
          prominentForegroundColor: const Color(0xFF2A1200),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.bag),
          semanticLabel: 'Bags',
          badge: const GlassBadge.count(2),
          onPressed: () {},
        ),
        GlassBarButton(label: const Text('Seat 14A'), onPressed: () {}),
        const GlassBarSpacer.flexible(),
        GlassBarButton.prominent(label: const Text('Board'), onPressed: () {}),
      ],
    ),
    // #enddocregion look
    child: Image(image: Photo.city.image, fit: BoxFit.cover),
  );
}
// #enddocregion

const demo = Demo(
  child: BoardingPage(),
  frame: DemoFrame.phone,
  height: 300,
  brightness: Brightness.dark,
);
