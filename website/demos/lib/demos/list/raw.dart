import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Departures({super.key}) extends StatelessWidget {
  static const _trains = [
    ('21:12', 'Porto', '4'),
    ('21:43', 'Madrid', '7'),
    ('22:05', 'Faro', '2'),
    ('22:30', 'Coimbra', '5'),
  ];

  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        for (final (time, place, track) in _trains)
          Departure(time: time, place: place, track: track, onPressed: () {}),
      ],
    ),
  );
}

// #docregion look
class const Departure({
  required final String time,
  required final String place,
  required final String track,
  required final VoidCallback onPressed,
  super.key,
}) extends StatelessWidget {
  static const _board = Color(0xFF15130F);
  static const _amber = Color(0xFFFFC53D);

  @override
  Widget build(BuildContext context) => RawGlassListRow(
    onPressed: onPressed,
    builder: (context, details) => ValueListenableBuilder(
      valueListenable: details.highlight,
      builder: (context, lit, _) => ColoredBox(
        color: Color.lerp(_board, _amber, lit)!,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: Color.lerp(_amber, _board, lit),
              fontSize: 24,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            child: Row(
              children: [
                SizedBox(width: 88, child: Text(time)),
                Expanded(child: Text(place)),
                Text(track),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion look
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: Departures()),
  backdrop: Backdrop.city,
  height: 390,
  zoom: 1.3,
);
