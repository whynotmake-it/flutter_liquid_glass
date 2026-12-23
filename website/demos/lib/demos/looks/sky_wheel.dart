import 'package:apple_liquid_glass_example/looks/sky_wheel.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SunriseLamp({super.key}) extends StatefulWidget {
  @override
  State<SunriseLamp> createState() => _SunriseLampState();
}

class _SunriseLampState() extends State<SunriseLamp> {
  var _hour = 7;

  @override
  Widget build(BuildContext context) {
    final from = '${(_hour - 1) % 24}'.padLeft(2, '0');
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 24,
        children: [
          SizedBox(
            width: 170,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                const PhotoText(
                  'Wake me\nwith light',
                  size: 24,
                  weight: FontWeight.w700,
                  align: TextAlign.start,
                ),
                PhotoText(
                  'Lamp starts at $from:30',
                  align: TextAlign.start,
                ),
              ],
            ),
          ),
          // #docregion look
          SkyWheel(
            hour: _hour,
            semanticLabel: 'Wake-up hour',
            onChanged: (hour) => setState(() => _hour = hour),
          ),
          // #enddocregion look
        ],
      ),
    );
  }
}
// #enddocregion

const demo = Demo(
  child: SunriseLamp(),
  backdrop: Backdrop.aurora,
  height: 420,
  zoom: 1.75,
  padding: EdgeInsets.all(8),
);
