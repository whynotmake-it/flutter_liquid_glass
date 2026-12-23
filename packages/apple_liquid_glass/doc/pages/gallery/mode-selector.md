---
title: Mode selector
---

# Mode selector

Tall tiles of an icon over a name, and a lens that lifts off in one mode's color and lands in the next one's.

*Recording: A tap on Turbo turns the green tile over Eco to clear glass, which crosses a bike's four ride modes and fills with red, while the range above counts down. A finger then drags the glass from Eco to Sport, where it fills with orange.*

Eco is green, Tour is blue, Sport is orange and Turbo is red, and the tile that marks the choice
wears the color of whatever lies under it. On the move it lifts into clear glass, and as it comes
down it fills with the color of the place.

A `GlassSegment` is one label in the control's text style. A tile here is an icon over a name, so
the look goes down to `RawGlassSelector`, which asks you for each item and tells you its states. The
drag, the lift, the keys and the semantics come with it, and the height is a number in the layout:

```dart
layout: SegmentedSelectorLayout(
  metrics: GlassSegmentedMetrics(height: height, inset: 4, padding: 8),
),
```

The bar underneath is still `GlassSelectorBody`: the library's parts work on this level too.

`ModeSelector` isn't in the package. Copy it from the file at the end of this page, along with
`colorAlong` and `lensPosition` from [Day track](gallery/day-track).

## Worth taking

**Make a frame out of a frame.** The core hands over where the lens is, as a `GlassFrame` that
changes while it moves. A `MotionSelection` copies it with a tint of its own, and
`GlassSurface.live` draws the result without a rebuild. The color shows as far as the lens is down,
so there is nothing to time:

```dart
MotionSelection(() {
  final lens = details.lens.value;
  return lens.copyWith(
    tint: colorAlong(
      colors,
      lensPosition(lens, size, modes.length, direction),
    ),
  );
})
```

**Build each tile twice.** The core asks for every item plain and again as `WidgetState.selected`,
and shows the second copy only inside the lens. A white icon there and a dark one outside give a
label that changes color along the edge of the glass:

```dart
final color = item.states.contains(WidgetState.selected)
    ? const Color(0xFFFFFFFF)
    : resting;
```

White has a color to stand on only while the lens is down. In flight it lies on clear glass, so over
a light page the label all but disappears for that moment.

`example/lib/looks/mode_selector.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/day_track.dart';
import 'package:flutter/widgets.dart';

/// One choice of a [ModeSelector]: its icon, its name and the color the lens
/// takes over it.
class const Mode(
  final IconData icon,
  final String title,
  final Color color,
) {}

/// A selector of an app's own: tall tiles of an icon over a name, and a lens
/// that changes color on its way from one to the next.
///
/// `RawGlassSelector` brings the drag, the lift, the keys and the semantics;
/// the layout's metrics make it twice a segmented control's height.
class const ModeSelector({
  required final List<Mode> modes,
  required final int selected,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 68,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final resting = GlassDynamicColor.resolve(GlassColors.label, context);
    return RawGlassSelector(
      itemCount: modes.length,
      selectedIndex: selected,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      itemLabels: [for (final mode in modes) mode.title],
      layout: SegmentedSelectorLayout(
        metrics: GlassSegmentedMetrics(height: height, inset: 4, padding: 8),
      ),
      itemBuilder: (context, item) {
        final mode = modes[item.index];
        final color = item.states.contains(WidgetState.selected)
            ? const Color(0xFFFFFFFF)
            : resting;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(mode.icon, size: height * 0.34, color: color),
            if (height >= 60) ...[
              const SizedBox(height: 3),
              Text(
                mode.title,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        );
      },
      builder: (context, details) => LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            Positioned.fill(child: GlassSelectorBody(details: details)),
            details.items(
              lens: GlassSurface.live(
                role: GlassRole.lens,
                lensContent: details.lensContent,
                frame: MotionSelection(() {
                  final lens = details.lens.value;
                  return lens.copyWith(
                    tint: colorAlong(
                      [for (final mode in modes) mode.color],
                      lensPosition(
                        lens,
                        box.biggest,
                        modes.length,
                        direction,
                      ),
                    ),
                  );
                }),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

See also: [Segmented control](widgets/segmented-control), [Raw controls](widgets/raw), [Day
track](gallery/day-track).
