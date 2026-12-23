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
  Widget build(BuildContext context) => RawGlassSelector(
    itemCount: PhotoLook.values.length,
    selectedIndex: look.index,
    onChanged: (index) => onChanged(PhotoLook.values[index]),
    semanticLabel: 'Look',
    itemLabels: [for (final look in PhotoLook.values) look.title],
    layout: const SegmentedSelectorLayout(
      metrics: GlassSegmentedMetrics(height: 72, inset: 0, padding: 0),
    ),
    itemBuilder: (context, item) => Padding(
      padding: const EdgeInsets.all(4),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            FilteredPhoto(PhotoLook.values[item.index]),
            if (item.states.contains(WidgetState.selected))
              LookName(PhotoLook.values[item.index]),
          ],
        ),
      ),
    ),
    builder: (context, details) => details.items(
      lens: GlassSelectorLens(
        details: details,
        color: const Color(0xFFFFB347),
      ),
    ),
  );
  // #enddocregion look
}

class const LookName(final PhotoLook look, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: GlassDefaultTextStyle(
      role: GlassTextRole.caption1,
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        fontWeight: FontWeight.w600,
        shadows: [Shadow(color: Color(0x99000000), blurRadius: 6)],
      ),
      child: Text(look.title),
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
