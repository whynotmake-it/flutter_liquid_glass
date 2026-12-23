import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/customization/_editor.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LookPicker({
  required final PhotoLook look,
  required final ValueChanged<PhotoLook> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSegmentedControl<PhotoLook>(
    groupValue: look,
    onChanged: onChanged,
    segments: [
      for (final look in PhotoLook.values)
        GlassSegment(value: look, label: Text(look.title)),
    ],
    style: GlassSegmentedStyle(
      backgroundColor: const WidgetStatePropertyAll(Color(0xFF24364A)),
      thumbColor: const WidgetStatePropertyAll(Color(0xFF3F5C7A)),
      foregroundColor: const WidgetStateMapper({
        WidgetState.selected: Color(0xFFFFC46B),
        WidgetState.any: Color(0xCCFFFFFF),
      }),
      metrics: GlassSegmentedMetrics.ios.copyWith(height: 44, inset: 4),
    ),
  );
  // #enddocregion look
}
// #enddocregion

Widget _picker(PhotoLook look, ValueChanged<PhotoLook> onChanged) =>
    LookPicker(look: look, onChanged: onChanged);

const demo = Demo(
  child: PhotoEditor(control: _picker),
  height: 560,
  zoom: 2.1,
);
