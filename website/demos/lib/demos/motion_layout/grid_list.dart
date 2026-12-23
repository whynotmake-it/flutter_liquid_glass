import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Places({super.key}) extends StatefulWidget {
  @override
  State<Places> createState() => _PlacesState();
}

class _PlacesState() extends State<Places> {
  static const _places = [
    (Photo.dunes, 'Merzouga', '31 C, clear'),
    (Photo.coast, 'Cala Rossa', '24 C, wind'),
    (Photo.alpine, 'Lake Orun', '9 C, sun'),
    (Photo.bloom, 'Hillegom', '14 C, cloud'),
    (Photo.aurora, 'Senja', '-6 C, night'),
    (Photo.city, 'Nakano', '18 C, rain'),
  ];

  var _grid = true;

  // #docregion look
  Widget _arranged() => MotionLayout(
    layoutBuilder: (context, children) => Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    ),
    children: [
      for (final (photo, name, weather) in _places) ...[
        ClipRRect(
          key: ValueKey(photo),
          borderRadius: BorderRadius.circular(14),
          child: Image(
            image: photo.image,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
          ),
        ),
        if (!_grid)
          SizedBox(
            key: ValueKey(name),
            width: 212,
            child: _Label(name, weather),
          ),
      ],
    ],
  );

  void _arrange(bool grid) =>
      withSpring(Spring.snappy, () => setState(() => _grid = grid));
  // #enddocregion look

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 286,
    child: Column(
      spacing: 16,
      children: [
        GlassSegmentedControl<bool>(
          segments: const [
            GlassSegment(
              value: true,
              label: Icon(CupertinoIcons.square_grid_2x2, size: 18),
              semanticLabel: 'Grid',
            ),
            GlassSegment(
              value: false,
              label: Icon(CupertinoIcons.list_bullet, size: 18),
              semanticLabel: 'List',
            ),
          ],
          groupValue: _grid,
          onChanged: _arrange,
        ),
        _arranged(),
      ],
    ),
  );
}
// #enddocregion

class const _Label(final String name, final String weather)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        name,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: GlassDynamicColor.resolve(GlassColors.label, context),
        ),
      ),
      Text(
        weather,
        style: TextStyle(
          fontSize: 14,
          color: GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ],
  );
}

const demo = Demo(
  child: FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.topCenter,
    child: SizedBox(height: 494, child: Places()),
  ),
  height: 700,
  zoom: 1.3,
);
