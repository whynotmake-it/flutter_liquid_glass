import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Verses({super.key}) extends StatefulWidget {
  @override
  State<Verses> createState() => _VersesState();
}

class _VersesState() extends State<Verses> {
  static const _lines = [
    'The tide went out',
    'and left a light',
    'on the sand',
  ];

  // #docregion look
  static const _quiet = TextStyle(
    fontSize: 24,
    height: 1.4,
    letterSpacing: 0,
    color: Color(0x66FFFFFF),
    fontVariations: [FontVariation.weight(450)],
  );
  static const _sung = TextStyle(
    fontSize: 32,
    height: 1.4,
    letterSpacing: -0.6,
    color: Color(0xFFFFFFFF),
    fontVariations: [FontVariation.weight(800)],
  );

  late final _styles = [
    for (final (i, _) in _lines.indexed)
      MotionValue(
        i == 0 ? _sung : _quiet,
        converter: const TextStyleMotionConverter(
          _quiet,
          variationAxes: ['wght'],
        ),
      ),
  ];
  var _line = 0;

  void _next() => withSpring(Spring.snappy, () {
    _line = (_line + 1) % _lines.length;
    for (final (i, style) in _styles.indexed) {
      style.target = i == _line ? _sung : _quiet;
    }
  });
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _next,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, line) in _lines.indexed)
          MotionText(line, style: _styles[i], textAlign: TextAlign.center),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Verses(),
  backdrop: Backdrop.aurora,
  height: 380,
  zoom: 1.7,
);
