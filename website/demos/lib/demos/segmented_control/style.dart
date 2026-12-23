import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Delivery({super.key}) extends StatefulWidget {
  @override
  State<Delivery> createState() => _DeliveryState();
}

class _DeliveryState() extends State<Delivery> {
  var _how = 'Pick up';

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSegmentedControl<String>(
    segments: const [
      GlassSegment(value: 'Pick up', label: Text('Pick up')),
      GlassSegment(value: 'Courier', label: Text('Courier')),
      GlassSegment(value: 'Post', label: Text('Post')),
    ],
    groupValue: _how,
    onChanged: (how) => setState(() => _how = how),
    semanticLabel: 'Delivery',
    style: const GlassSegmentedStyle(
      backgroundColor: WidgetStatePropertyAll(Color(0xFF0F4A32)),
      thumbColor: WidgetStatePropertyAll(Color(0xFF23895A)),
      foregroundColor: WidgetStateMapper({
        WidgetState.selected: Color(0xFFFFFFFF),
        WidgetState.any: Color(0xB3FFFFFF),
      }),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 290, child: Delivery()),
  height: 300,
  zoom: 2.3,
);
