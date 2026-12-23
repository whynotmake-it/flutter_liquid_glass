import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Journey({super.key}) extends StatefulWidget {
  @override
  State<Journey> createState() => _JourneyState();
}

class _JourneyState() extends State<Journey> {
  static const _ways = [
    (CupertinoIcons.car_detailed, '3 h 40'),
    (CupertinoIcons.bus, '5 h 15'),
    (CupertinoIcons.tram_fill, '4 h 05'),
    (CupertinoIcons.airplane, '2 h 10'),
  ];
  var _way = 0;

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassSelector(
    itemCount: _ways.length,
    selectedIndex: _way,
    onChanged: (way) => setState(() => _way = way),
    semanticLabel: 'Way to travel',
    itemLabels: const ['Car', 'Bus', 'Train', 'Plane'],
    layout: const SegmentedSelectorLayout(
      metrics: GlassSegmentedMetrics(height: 66, inset: 5, padding: 10),
    ),
    itemBuilder: (context, item) => _Way(
      icon: _ways[item.index].$1,
      time: _ways[item.index].$2,
      picked: item.states.contains(WidgetState.selected),
    ),
    builder: (context, details) => Stack(
      children: [
        Positioned.fill(
          child: GlassSelectorBody(details: details, role: GlassRole.bar),
        ),
        details.items(
          lens: GlassSelectorLens(
            details: details,
            color: const Color(0xFF0A84FF),
          ),
        ),
      ],
    ),
  );
  // #enddocregion look
}

class const _Way({
  required final IconData icon,
  required final String time,
  required final bool picked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = Color(picked ? 0xFFFFFFFF : 0xCCFFFFFF);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 3,
      children: [
        Icon(icon, size: 22, color: color),
        Text(
          time,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 290, child: Journey()),
  backdrop: Backdrop.coast,
  brightness: Brightness.dark,
  height: 300,
  zoom: 2.3,
);
