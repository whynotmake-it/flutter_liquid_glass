import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SortTrips({super.key}) extends StatefulWidget {
  @override
  State<SortTrips> createState() => _SortTripsState();
}

class _SortTripsState() extends State<SortTrips> {
  var _by = 'Date';

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      for (final by in const ['Date', 'Distance', 'Name'])
        GlassMenuItem(
          title: by,
          state: by == _by ? GlassMenuItemState.on : GlassMenuItemState.off,
          onPressed: () => setState(() => _by = by),
        ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Sort trips'),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, -0.7), child: SortTrips()),
  backdrop: Backdrop.dunes,
  height: 440,
  zoom: 1.7,
);
