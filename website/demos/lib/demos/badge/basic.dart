import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripTabs({super.key}) extends StatefulWidget {
  @override
  State<TripTabs> createState() => _TripTabsState();
}

class _TripTabsState() extends State<TripTabs> {
  var _tab = 0;
  var _unread = 3;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _tab,
    onDestinationSelected: (tab) => setState(() {
      _tab = tab;
      if (tab == 1) _unread = 0;
    }),
    destinations: [
      const GlassTabDestination(
        icon: Icon(CupertinoIcons.map_fill),
        label: Text('Trips'),
      ),
      GlassTabDestination(
        icon: const Icon(CupertinoIcons.chat_bubble_fill),
        label: const Text('Chats'),
        badge: GlassBadge.count(_unread),
      ),
      const GlassTabDestination(
        icon: Icon(CupertinoIcons.ticket_fill),
        label: Text('Tickets'),
        badge: GlassBadge.text('New'),
      ),
      const GlassTabDestination(
        icon: Icon(CupertinoIcons.person_fill),
        label: Text('You'),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TripTabs(),
  backdrop: Backdrop.dunes,
  height: 300,
  zoom: 1.9,
);
