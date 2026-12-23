---
title: Grid to list
---

# Grid to list

Six glass tiles that stretch from a grid into rows and back. The glass itself changes shape, with nothing laid out on the way.

*Recording: Six square glass tiles over a coast. A tap on the list segment stretches each into a wide row, and they slide past each other into one column. A tap on the grid segment folds them back.*

Scaling a picture of a tile from square to wide would smear its rim and squash its corners. Here the
glass is drawn anew at every size in between, so the edge stays as thin and the corners as round as
they should be, and the coast bends through it all the way.

`MotionLayout` moves the tiles. Usually it does that with a transform around each child. A tile that
calls `MotionLayout.adoptItemOf` says "I draw this myself", takes the rectangle it is given on each
frame, and puts it into the frame of its glass.

## Worth taking

**Adopt the item.** One line in the tile's build turns the transform off:

```dart
Widget build(BuildContext context) {
  MotionLayout.adoptItemOf(context);
  return GlassSurface.live(frame: frame, child: child);
}
```

**Read the layout as a motion.** A `LayoutMotion` of your own, passed as `motion`, answers where any
item stands by its key. The rectangle is shifted into the tile's box, because that is where the glass
draws:

```dart
final frame = layout.select((layout) {
  final box = layout.laidOut(id);
  if (box == null) return GlassFrame(shape: shape);
  final item = layout.item(id);
  return GlassFrame(
    shape: shape,
    rect: item.rect.shift(-box.topLeft),
    opacity: item.pose.opacity,
  );
});
```

**Swap content, keep the box.** The grid shows a column, the list a row. The two are plain widgets in
the same keyed `SizedBox`, and only the box takes part in the motion.

The change itself is one `withSpring` around one `setState`.

The file takes its photo, `Wallpaper`, and its white text, `PhotoText`, from the example app. Put your own
image and `Text` there.

`example/lib/motion/grid_list.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// Glass tiles that switch between a grid and a list in one `withSpring`.
///
/// Each tile adopts its layout item: the layout draws it in place, and its
/// glass takes the item's rect, scale and opacity as its frame, so the
/// glass slides and stretches while nothing lays out again.
class const GridListSection({super.key}) extends StatefulWidget {
  @override
  State<GridListSection> createState() => _GridListSectionState();
}

enum _Arrangement() {
  grid,
  list,
}

class _GridListSectionState() extends State<GridListSection> {
  static const _tiles = [
    (CupertinoIcons.sun_max_fill, 'Sun'),
    (CupertinoIcons.moon_fill, 'Moon'),
    (CupertinoIcons.cloud_fill, 'Clouds'),
    (CupertinoIcons.snow, 'Snow'),
    (CupertinoIcons.wind, 'Wind'),
    (CupertinoIcons.drop_fill, 'Rain'),
  ];

  final _layout = LayoutMotion();
  final _frames = <(Key, LiquidShape), MotionSelection<GlassFrame>>{};
  var _arrangement = _Arrangement.grid;

  // The layout knows each tile by its key.
  MotionSelection<GlassFrame> _frameOf(Key id, LiquidShape shape) =>
      _frames[(id, shape)] ??= _layout.select((layout) {
        final box = layout.laidOut(id);
        if (box == null) return GlassFrame(shape: shape);
        final item = layout.item(id);
        return GlassFrame(
          shape: shape,
          rect: item.rect.shift(-box.topLeft),
          scaleX: item.pose.scale,
          scaleY: item.pose.scale,
          opacity: item.pose.opacity,
        );
      });

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Grid and list'),
    footer: const Text(
      'One withSpring switches the layout; the glass of each tile follows '
      'its layout item.',
    ),
    children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: GlassSegmentedControl<_Arrangement>(
          segments: const [
            GlassSegment(
              value: _Arrangement.grid,
              label: Icon(CupertinoIcons.square_grid_2x2),
              semanticLabel: 'Grid',
            ),
            GlassSegment(
              value: _Arrangement.list,
              label: Icon(CupertinoIcons.list_bullet),
              semanticLabel: 'List',
            ),
          ],
          groupValue: _arrangement,
          onChanged: (arrangement) => withSpring(
            Spring.snappy,
            () => setState(() => _arrangement = arrangement),
          ),
        ),
      ),
      ClipRect(
        child: Stack(
          children: [
            Positioned.fill(
              child: Image(image: Wallpaper.coast.image, fit: BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: LayoutBuilder(
                builder: (context, constraints) => _arranged(
                  constraints.maxWidth,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _arranged(double width) {
    final grid = _arrangement == _Arrangement.grid;
    final side = (width - 2 * 10) / 3;
    final size = grid ? Size.square(side) : Size(width, 56);
    final shape = LiquidRoundedSuperellipse(radius: grid ? 22 : 16);
    return MotionLayout(
      motion: _layout,
      layoutBuilder: (context, children) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: children,
      ),
      children: [
        for (final (icon, title) in _tiles)
          SizedBox.fromSize(
            key: ValueKey(title),
            size: size,
            child: _Tile(
              frame: _frameOf(ValueKey(title), shape),
              child: grid
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 30, color: const Color(0xFFFFFFFF)),
                        const SizedBox(height: 6),
                        PhotoText(title),
                      ],
                    )
                  : Row(
                      children: [
                        const SizedBox(width: 16),
                        Icon(icon, color: const Color(0xFFFFFFFF)),
                        const SizedBox(width: 12),
                        PhotoText(title, size: 17),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

class const _Tile({
  required final MotionSelection<GlassFrame> frame,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    MotionLayout.adoptItemOf(context);
    return GlassSurface.live(
      frame: frame,
      glass: const Glass.clear(),
      child: child,
    );
  }
}
```

See also: [Layout that animates](motion/layout), [Matched geometry](motion/matched),
[Glass surface](glass/surface), [Tag cloud](gallery/tag-cloud).
