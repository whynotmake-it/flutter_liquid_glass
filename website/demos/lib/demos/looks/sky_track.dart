import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/sky_track.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DayOrNight({super.key}) extends StatefulWidget {
  @override
  State<DayOrNight> createState() => _DayOrNightState();
}

class _DayOrNightState() extends State<DayOrNight> {
  var _day = false;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(image: Photo.aurora.image, fit: BoxFit.cover),
      AnimatedOpacity(
        opacity: _day ? 1 : 0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
      ),
      Center(
        // #docregion look
        child: GlassSwitch(
          value: _day,
          onChanged: (day) => setState(() => _day = day),
          semanticLabel: 'Daylight',
          style: GlassSwitchStyle(
            builder: (context, details) => Stack(
              children: [
                Positioned.fill(child: SkyTrack(details: details)),
                Positioned.fill(child: GlassSwitchThumb(details: details)),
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
  child: DayOrNight(),
  frame: DemoFrame.bare,
  height: 340,
  zoom: 4.2,
);
