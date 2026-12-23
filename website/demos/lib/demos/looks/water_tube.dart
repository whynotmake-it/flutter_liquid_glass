import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/water_tube.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FillTheTrough({super.key}) extends StatefulWidget {
  @override
  State<FillTheTrough> createState() => _FillTheTroughState();
}

class _FillTheTroughState() extends State<FillTheTrough> {
  static const _liters = 240;
  static const _readings = [0.0, 0.42, 0.78, 1.0];

  late final Timer _sensor;
  var _reading = 0;

  @override
  void initState() {
    super.initState();
    _sensor = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => setState(() => _reading = (_reading + 1) % _readings.length),
    );
  }

  @override
  void dispose() {
    _sensor.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = _readings[_reading];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const PhotoText(
            'Filling the trough',
            size: 24,
            weight: FontWeight.w700,
            align: TextAlign.start,
          ),
          // #docregion look
          GlassProgressView(
            value: level,
            semanticLabel: 'Water in the trough',
            style: GlassProgressViewStyle(
              builder: (context, details) =>
                  WaterTube(details: details, height: 34),
            ),
          ),
          // #enddocregion look
          PhotoText(
            '${(level * _liters).round()} of $_liters liters',
            weight: FontWeight.w500,
            align: TextAlign.start,
          ),
        ],
      ),
    );
  }
}
// #enddocregion

const demo = Demo(
  child: FillTheTrough(),
  backdrop: Backdrop.dunes,
  height: 320,
  zoom: 2.1,
  padding: EdgeInsets.all(16),
);
