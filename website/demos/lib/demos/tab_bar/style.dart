import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Styled({super.key}) extends StatefulWidget {
  @override
  State<Styled> createState() => _StyledState();
}

class _StyledState() extends State<Styled> {
  var _selected = 0;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _selected,
    onDestinationSelected: (index) => setState(() => _selected = index),
    style: GlassTabBar.styleFrom(
      backgroundColor: const Color(0x66123D2B),
      thumbColor: const Color(0x59D9F26B),
      foregroundColor: const Color(0xFFF3F7E9),
      selectedForegroundColor: const Color(0xFFE4FF6E),
    ),
    // #enddocregion look
    destinations: const [
      GlassTabDestination(
        icon: Icon(CupertinoIcons.sun_max),
        selectedIcon: Icon(CupertinoIcons.sun_max_fill),
        label: Text('Today'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.tree),
        label: Text('Garden'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.book),
        selectedIcon: Icon(CupertinoIcons.book_fill),
        label: Text('Journal'),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Styled(),
  backdrop: Backdrop.bloom,
  height: 360,
  zoom: 2.1,
);
