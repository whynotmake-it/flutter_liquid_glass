import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Exposure({super.key}) extends StatefulWidget {
  @override
  State<Exposure> createState() => _ExposureState();
}

class _ExposureState() extends State<Exposure> {
  var _stops = 0.0;

  @override
  Widget build(BuildContext context) {
    final gain = math.pow(2, _stops).toDouble();
    // #docregion look
    final slider = GlassSlider(
      value: _stops,
      min: -1,
      max: 1,
      neutralValue: 0,
      ticks: 5,
      snapsToTicks: false,
      onChanged: (stops) => setState(() => _stops = stops),
      semanticLabel: 'Exposure',
      semanticFormatterCallback: (stops) => '${stops.toStringAsFixed(1)} EV',
      style: GlassSlider.styleFrom(
        activeTrackColor: const Color(0xFFFFCC00),
        inactiveTrackColor: const Color(0x66FFFFFF),
        tickColor: const Color(0xFFFFFFFF),
      ),
    );
    // #enddocregion look
    return Stack(
      fit: StackFit.expand,
      children: [
        ColorFiltered(
          colorFilter: ColorFilter.matrix([
            ...[gain, 0, 0, 0, 0],
            ...[0, gain, 0, 0, 0],
            ...[0, 0, gain, 0, 0],
            ...[0, 0, 0, 1, 0],
          ]),
          child: Image(image: Photo.bloom.image, fit: BoxFit.cover),
        ),
        Align(
          alignment: const Alignment(0, 0.7),
          child: SizedBox(width: 280, child: slider),
        ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: Exposure(),
  frame: DemoFrame.bare,
  height: 400,
  zoom: 2,
);
