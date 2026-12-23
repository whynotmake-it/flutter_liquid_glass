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
    style: GlassSegmentedControl.styleFrom(
      foregroundColor: const Color(0xFFFFFFFF),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w600,
        shadows: [Shadow(color: Color(0xB3000000), blurRadius: 8)],
      ),
      metrics: GlassSegmentedMetrics.ios.copyWith(height: 48, inset: 4),
      builder: (context, details) => Stack(
        children: [
          const Positioned.fill(child: PhotoTrack()),
          details.items(
            lens: GlassSelectorLens(
              details: details,
              color: const Color(0x66FFFFFF),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class const PhotoTrack({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(24),
    child: Row(
      children: [
        for (final look in PhotoLook.values)
          Expanded(child: FilteredPhoto(look)),
      ],
    ),
  );
}
// #enddocregion

Widget _picker(PhotoLook look, ValueChanged<PhotoLook> onChanged) =>
    LookPicker(look: look, onChanged: onChanged);

const demo = Demo(
  child: PhotoEditor(control: _picker),
  height: 560,
  zoom: 2.1,
);
