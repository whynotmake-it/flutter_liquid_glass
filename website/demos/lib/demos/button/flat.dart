import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FlatKinds({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      FlatRow(onPressed: () {}),
      const FlatRow(onPressed: null),
    ],
  );
}

class const FlatRow({required final VoidCallback? onPressed, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    // #docregion look
    children: [
      GlassButton.plain(onPressed: onPressed, child: const Text('Plain')),
      GlassButton.gray(onPressed: onPressed, child: const Text('Gray')),
      GlassButton.tinted(onPressed: onPressed, child: const Text('Tinted')),
      GlassButton.filled(onPressed: onPressed, child: const Text('Filled')),
    ],
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(child: FlatKinds(), height: 260, zoom: 1.9, narrowest: 360);
