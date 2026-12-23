import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TextSize({super.key}) extends StatefulWidget {
  @override
  State<TextSize> createState() => _TextSizeState();
}

class _TextSizeState() extends State<TextSize> {
  var _size = 15.0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 64,
        child: Center(
          child: Text(
            'Ferns unroll from the middle',
            maxLines: 2,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: _size, height: 1.2),
          ),
        ),
      ),
      const SizedBox(height: 12),
      // #docregion look
      GlassSlider(
        value: _size,
        min: 12,
        max: 24,
        ticks: 5,
        onChanged: (size) => setState(() => _size = size),
        minimumValueLabel: const Text('A', style: TextStyle(fontSize: 13)),
        maximumValueLabel: const Text('A', style: TextStyle(fontSize: 22)),
        semanticLabel: 'Text size',
        semanticFormatterCallback: (size) => '${size.round()} points',
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 290, child: TextSize()),
  height: 380,
  zoom: 2.2,
);
