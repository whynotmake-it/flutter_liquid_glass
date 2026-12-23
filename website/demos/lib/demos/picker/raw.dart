import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Tuner({super.key}) extends StatefulWidget {
  @override
  State<Tuner> createState() => _TunerState();
}

class _TunerState() extends State<Tuner> {
  static const _stations = [
    ('88.4', 'Harbor'),
    ('91.2', 'Night Jazz'),
    ('94.7', 'Kiosk'),
    ('98.1', 'Long Wave'),
    ('101.5', 'Tideline'),
    ('104.9', 'Paper Moon'),
    ('107.3', 'Static'),
  ];

  var _station = 1;

  Widget _row(BuildContext context, int row) {
    final (frequency, name) = _stations[row];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(frequency, style: const TextStyle(fontSize: 38, height: 1)),
        Text(name, style: const TextStyle(fontSize: 20)),
      ],
    );
  }

  // #docregion look
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 330,
    height: 230,
    child: RawGlassWheel(
      count: _stations.length,
      value: _station,
      onChanged: (row) => setState(() => _station = row),
      cylinder: const GlassPickerCylinder(height: 230, row: 60),
      overAndUnderCenterOpacity: 0.5,
      semanticLabel: 'Station',
      rowLabel: (row) => _stations[row].$2,
      rowsKey: 'stations',
      rowBuilder: _row,
      selectionBuilder: (context, details) => OverflowBox(
        maxWidth: 366,
        maxHeight: 72,
        child: GlassSurface(
          glass: const Glass.clear(),
          states: details.statesListenable,
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: DefaultTextStyle(
    style: TextStyle(
      color: Color(0xFFFFFFFF),
      fontFamily: 'Inter',
      fontWeight: FontWeight.w600,
    ),
    child: Tuner(),
  ),
  backdrop: Backdrop.city,
  height: 420,
  zoom: 1.4,
);
