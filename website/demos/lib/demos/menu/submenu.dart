import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripsMenu({super.key}) extends StatefulWidget {
  @override
  State<TripsMenu> createState() => _TripsMenuState();
}

class _TripsMenuState() extends State<TripsMenu> {
  var _sort = 'Date';

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      GlassMenuItem(
        title: 'New trip',
        icon: const Icon(CupertinoIcons.airplane),
        onPressed: () {},
      ),
      // #docregion look
      GlassSubmenu(
        title: 'Sort by',
        subtitle: _sort,
        icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
        children: [
          GlassMenuSection(
            singleSelection: true,
            children: [
              for (final sort in const ['Date', 'Name', 'Distance'])
                GlassMenuItem(
                  title: sort,
                  state: sort == _sort
                      ? GlassMenuItemState.on
                      : GlassMenuItemState.off,
                  onPressed: () => setState(() => _sort = sort),
                ),
            ],
          ),
        ],
      ),
      // #enddocregion look
      GlassMenuItem(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Trips'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: TripsMenu()),
  backdrop: Backdrop.coast,
  height: 440,
  zoom: 1.5,
);
