import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Scenery({super.key}) extends StatefulWidget {
  @override
  State<Scenery> createState() => _SceneryState();
}

class _SceneryState() extends State<Scenery> {
  var _hour = 'Dusk';

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSegmentedControl<String>(
    segments: const [
      GlassSegment(value: 'Dawn', label: Text('Dawn')),
      GlassSegment(value: 'Dusk', label: Text('Dusk')),
      GlassSegment(value: 'Night', label: Text('Night')),
    ],
    groupValue: _hour,
    onChanged: (hour) => setState(() => _hour = hour),
    semanticLabel: 'Hour',
    style: GlassSegmentedControl.styleFrom(
      foregroundColor: const Color(0xFFFFFFFF),
      metrics: const GlassSegmentedMetrics(height: 48, inset: 4, padding: 14),
      builder: (context, details) => Stack(
        children: [
          Positioned.fill(
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(24),
              child: Image(image: Photo.dunes.image, fit: BoxFit.cover),
            ),
          ),
          details.items(
            lens: GlassSelectorLens(
              details: details,
              color: const Color(0x47FFFFFF),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 290, child: Scenery()),
  height: 300,
  zoom: 2.3,
);
