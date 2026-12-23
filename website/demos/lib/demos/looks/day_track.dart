import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/day_track.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ShootingLight({super.key}) extends StatefulWidget {
  @override
  State<ShootingLight> createState() => _ShootingLightState();
}

class _ShootingLightState() extends State<ShootingLight> {
  static const _hours = ['Dawn', 'Noon', 'Dusk', 'Night'];

  var _hour = 0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      const PhotoText('Erg Chebbi', size: 26, weight: FontWeight.w700),
      const PhotoText('When do you want the dunes?', weight: FontWeight.w500),
      const SizedBox(height: 6),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        // #docregion look
        child: GlassSegmentedControl<int>(
          segments: [
            for (final (index, name) in _hours.indexed)
              GlassSegment(value: index, label: Text(name)),
          ],
          groupValue: _hour,
          onChanged: (hour) => setState(() => _hour = hour),
          style: GlassSegmentedControl.styleFrom(
            foregroundColor: const Color(0xFFFFFFFF),
            metrics: const GlassSegmentedMetrics(
              height: 44,
              inset: 3,
              padding: 12,
            ),
            builder: (context, details) => Stack(
              children: [
                Positioned.fill(
                  child: DayTrack(details: details, skies: DayTrack.hours),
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
        ),
        // #enddocregion look
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: ShootingLight(),
  backdrop: Backdrop.dunes,
  height: 340,
  zoom: 1.9,
  padding: EdgeInsets.all(16),
);
