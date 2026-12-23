import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const QuietTabs({super.key}) extends StatefulWidget {
  @override
  State<QuietTabs> createState() => _QuietTabsState();
}

class _QuietTabsState() extends State<QuietTabs> {
  var _quiet = false;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      GlassButton(
        isSelected: _quiet,
        onPressed: () => setState(() => _quiet = !_quiet),
        child: const Text('Hide counts'),
      ),
      // #docregion look
      GlassTheme(
        data: GlassThemeData(
          styles: [
            GlassBadgeStyle(
              backgroundColor: const Color(0xFFFFD60A),
              indicatorSize: 12,
              indicatorOnly: _quiet,
            ),
          ],
        ),
        child: const MailTabs(),
      ),
      // #enddocregion look
    ],
  );
}

class const MailTabs({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: 0,
    onDestinationSelected: (_) {},
    destinations: const [
      GlassTabDestination(
        icon: Icon(CupertinoIcons.tray_fill),
        label: Text('Inbox'),
        badge: GlassBadge.count(12),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.star_fill),
        label: Text('Starred'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.person_2_fill),
        label: Text('Groups'),
        badge: GlassBadge.count(128),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: QuietTabs(),
  backdrop: Backdrop.dunes,
  height: 340,
  zoom: 1.8,
);
