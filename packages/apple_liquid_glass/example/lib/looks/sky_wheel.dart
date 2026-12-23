import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// An hour of the day on a wheel: each row wears the sky of its hour, and a
/// lens of clear glass lies over the chosen one.
///
/// Drawn on `RawGlassWheel`, whose core turns, glides and lands the rows;
/// the lens is its selection builder.
class const SkyWheel({
  required final int hour,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 216,
  super.key,
}) extends StatelessWidget {
  static const _skies = [
    (0.0, Color(0xFF10163A)),
    (5.0, Color(0xFF3A3470)),
    (7.0, Color(0xFFF08A6A)),
    (10.0, Color(0xFF58B4F5)),
    (16.0, Color(0xFF2F93F5)),
    (19.0, Color(0xFFF07A50)),
    (21.0, Color(0xFF4A3A80)),
    (24.0, Color(0xFF10163A)),
  ];

  static Color _skyAt(double hour) {
    for (var i = 1; i < _skies.length; i++) {
      final (to, next) = _skies[i];
      if (hour > to) continue;
      final (from, sky) = _skies[i - 1];
      return Color.lerp(sky, next, (hour - from) / (to - from))!;
    }
    return _skies.last.$2;
  }

  static String _name(int hour) => '${'$hour'.padLeft(2, '0')}:00';

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    height: height,
    child: RawGlassWheel(
      count: 24,
      value: hour,
      cylinder: GlassPickerCylinder(height: height, row: 54),
      semanticLabel: semanticLabel,
      rowLabel: _name,
      rowsKey: 'sky',
      onChanged: onChanged,
      rowBuilder: (context, hour) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_skyAt(hour.toDouble()), _skyAt(hour + 1)],
            ),
            borderRadius: BorderRadius.circular(21),
          ),
          child: Center(
            child: Text(
              _name(hour),
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 21,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
      selectionBuilder: (context, details) => const IgnorePointer(
        child: OverflowBox(
          maxWidth: 204,
          maxHeight: 64,
          child: GlassSurface(
            glass: Glass.clear(),
            child: SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}
