import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Prominent({super.key}) extends StatefulWidget {
  @override
  State<Prominent> createState() => _ProminentState();
}

class _ProminentState() extends State<Prominent> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _selected,
    onDestinationSelected: (index) => setState(() => _selected = index),
    destinations: const [
      GlassTabDestination(
        icon: Icon(CupertinoIcons.film),
        selectedIcon: Icon(CupertinoIcons.film_fill),
        label: Text('Films'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.ticket),
        selectedIcon: Icon(CupertinoIcons.ticket_fill),
        label: Text('Tickets'),
      ),
      // #docregion look
      GlassTabDestination(
        icon: Icon(CupertinoIcons.person),
        selectedIcon: Icon(CupertinoIcons.person_fill),
        label: Text('Account'),
        prominent: true,
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Prominent(),
  backdrop: Backdrop.alpine,
  height: 320,
  zoom: 2.1,
);
