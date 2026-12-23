import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Storage({super.key}) extends StatelessWidget {
  static const _coral = Color(0xFFFF6B4A);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassProgressView(
    value: 96,
    total: 128,
    style: GlassProgressViewStyle(
      progressColor: _coral,
      trackColor: _coral.withValues(alpha: 0.2),
    ),
    label: const Text('Storage'),
    currentValueLabel: const Text('32 GB left of 128'),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 300, child: Storage()),
  height: 240,
  zoom: 2,
);
