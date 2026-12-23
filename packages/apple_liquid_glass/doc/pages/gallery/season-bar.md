---
title: Season tab bar
---

# Season tab bar

A tab bar whose lens takes the color of the season under it, and blends from one to the next as you drag.

*Recording: A finger lifts the lens of a tab bar over Spring and drags it across. The green in it turns amber over Summer, red over Autumn and blue over Winter. A tap on Spring sends it back.*

Drag slowly and stop between two tabs: the lens is half one color and half the other. It follows
where the lens is, so a flick runs through every color on the way.

Only the lens is replaced. `GlassTabBarStyle.builder` hands `SeasonBar` a `GlassSelectorDetails`, and
it gives the rest straight back: `GlassSelectorBody` for the bar, `details.items` for the tabs with
their magnification under the lens. The file leaves out the body's `role`, which draws the bar flat,
like the track of a segmented control. Write `GlassSelectorBody(details: details, role: GlassRole.bar)`
for the glass of a tab bar.

`SeasonBar` has five colors, so it takes a bar of up to five tabs. `styleFor` needs their number:

```dart
GlassTabBar(
  style: SeasonBar.styleFor(destinations.length),
  selectedIndex: selected,
  onDestinationSelected: select,
  destinations: destinations,
)
```

## Worth taking

**Derive a frame from a frame.** The bar already works out where its lens is on every frame. A
`MotionSelection` reads that `GlassFrame`, changes one field and is a moving frame of its own, which
`GlassSurface.live` draws with no rebuild:

```dart
GlassSurface.live(
  role: GlassRole.lens,
  lensContent: details.lensContent,
  frame: MotionSelection(() {
    final lens = details.lens.value;
    return lens.copyWith(tint: seasonUnder(lens));
  }),
  child: const SizedBox.expand(),
)
```

**Color a clear lens from below.** A resting lens wears a tint. A lifted one is clear glass and wears
none, so a painter puts the season on the bar under it, as strong as the lens is lifted, and the glass
bends the edge of that color like anything else it passes over:

```dart
final color = season.withValues(alpha: 0.8 * frame.lift.clamp(0, 1));
```

**Turn a position into a fraction.** `lensPosition` answers 1.5 halfway between the second tab and
the third, counted from the right in a right-to-left language, and `colorAlong` blends the two
neighbors. Both are in `day_track.dart`, the file of the [day track](gallery/day-track): take it along
with this one. They fit any selector.

`example/lib/looks/season_bar.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/day_track.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

/// A tab bar whose lens takes the color of the season it slides over.
///
/// A `GlassTabBarStyle.builder` swaps the lens alone: the body, the drag, the
/// magnified tabs and the semantics stay the bar's.
class const SeasonBar({
  required final GlassSelectorDetails details,

  /// How many tabs the bar has.
  required final int tabs,
  super.key,
}) extends StatelessWidget {
  static const _seasons = [
    Color(0xFF2FA866),
    Color(0xFFF5A623),
    Color(0xFFE5533D),
    Color(0xFF4A7BD9),
    Color(0xFF9B59D0),
  ];

  /// The style that puts it into a bar of [tabs].
  static GlassTabBarStyle styleFor(int tabs) => GlassTabBarStyle(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const Color(0xFFFFFFFF)
          : null,
    ),
    builder: (context, details) => SeasonBar(details: details, tabs: tabs),
  );

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final seasons = _seasons.sublist(0, tabs);
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned.fill(child: GlassSelectorBody(details: details)),
          Positioned.fill(
            child: CustomPaint(
              painter: _SeasonPainter(
                lens: details.lens,
                seasons: seasons,
                direction: direction,
              ),
            ),
          ),
          details.items(
            lens: GlassSurface.live(
              role: GlassRole.lens,
              lensContent: details.lensContent,
              frame: MotionSelection(() {
                final lens = details.lens.value;
                return lens.copyWith(
                  tint: _seasonOf(lens, box.biggest, seasons, direction),
                );
              }),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

Color _seasonOf(
  GlassFrame lens,
  Size size,
  List<Color> seasons,
  TextDirection direction,
) => colorAlong(
  seasons,
  lensPosition(lens, size, seasons.length, direction),
);

// The season under a lifted lens, which is clear glass and wears no tint of
// its own: the lens bends the color's edge as it bends the tabs.
class const _SeasonPainter({
  required final ValueListenable<GlassFrame> lens,
  required final List<Color> seasons,
  required final TextDirection direction,
}) extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = lens.value;
    final rect = frame.rect;
    if (rect == null || frame.lift <= 0) return;
    final season = rect.deflate(5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(season, Radius.circular(season.height / 2)),
      Paint()
        ..color = _seasonOf(
          frame,
          size,
          seasons,
          direction,
        ).withValues(alpha: 0.8 * frame.lift.clamp(0, 1)),
    );
  }

  @override
  bool shouldRepaint(_SeasonPainter oldDelegate) =>
      lens != oldDelegate.lens ||
      seasons != oldDelegate.seasons ||
      direction != oldDelegate.direction;
}
```

See also: [Tab bar](widgets/tab-bar), [Lenses](glass/lenses),
[Mode selector](gallery/mode-selector).
