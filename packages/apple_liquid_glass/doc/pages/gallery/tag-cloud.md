---
title: Tag cloud
---

# Tag cloud

Tap a tag and it moves to the front, while every other tag slides to its new place in the wrap.

*Recording: A cloud of blue tags. A tap on Accessibility sends it to the front and the others slide along and wrap to new lines. Menus follows, then Shuffle sends all of them past each other at once.*

The change behind this is two lines on a list: remove the tag, insert it at 0. A `Wrap` lays the
result out and jumps, as a `Wrap` does. `MotionLayout` stands around it, sees where each child was and
where it is now, and slides it there.

No positions are measured in your code, no keys to global boxes, no animation controller per tag. It
works the same around a `Column`, a `Row` or a layout of your own.

## Worth taking

**Give the layout a spring once.** Layout usually moves on the spring of the change that caused it, set
with `withSpring`. A `LayoutPlanner.flip` with its own `animation` moves on that whoever caused the
change, so a plain `setState` is enough:

```dart
MotionLayout(
  planner: const LayoutPlanner.flip(animation: Spring.snappy),
  layoutBuilder: (context, children) =>
      Wrap(spacing: 8, runSpacing: 8, children: children),
  children: [
    for (final tag in tags) Tag(tag, key: ValueKey(tag)),
  ],
)
```

**The key is the tag.** A child is known by its key. Key by index and the layout would believe that
nothing moved and that each tag changed its text.

**Tap again while they fly.** A tag that is still sliding turns toward its new place from where it is,
with the speed it has. Shuffle twice in a row and no tag jumps.

The children are drawn on their way and hit where layout put them, so a tap goes to where a tag is
heading. `MotionLayout.hitPolicy` changes that.

`example/lib/motion/chips.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A cloud of tags that reorders on a `MotionLayout`: a tapped tag moves to
/// the front and every tag slides to its new place in the wrap, on the
/// planner's own spring, with no `withSpring` at the change.
class const ChipsSection({super.key}) extends StatefulWidget {
  @override
  State<ChipsSection> createState() => _ChipsSectionState();
}

class _ChipsSectionState() extends State<ChipsSection> {
  static const _planner = LayoutPlanner.flip(animation: Spring.snappy);

  final _random = math.Random(3);
  final _tags = [
    'Flutter',
    'Springs',
    'Glass',
    'UIKit',
    'Layout',
    'Gestures',
    'Sheets',
    'Menus',
    'Toolbars',
    'Accessibility',
    'Replay',
    'Physics',
  ];

  void _front(String tag) => setState(() {
    _tags.remove(tag);
    _tags.insert(0, tag);
  });

  void _shuffle() => setState(() => _tags.shuffle(_random));

  @override
  Widget build(BuildContext context) {
    final tint = GlassDynamicColor.resolve(GlassColors.systemBlue, context);
    return GlassListSection(
      header: const Text('Chips'),
      footer: const Text('Tap a tag to move it to the front.'),
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: MotionLayout(
            planner: _planner,
            layoutBuilder: (context, children) =>
                Wrap(spacing: 8, runSpacing: 8, children: children),
            children: [
              for (final tag in _tags)
                GestureDetector(
                  key: ValueKey(tag),
                  onTap: () => _front(tag),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: tint.withValues(alpha: 0.14),
                      shape: const StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(tag, style: TextStyle(color: tint)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        GlassListRow(
          leading: const Icon(CupertinoIcons.shuffle),
          title: const Text('Shuffle'),
          onPressed: _shuffle,
        ),
      ],
    );
  }
}
```

See also: [Layout that animates](motion/layout), [Grid to list](gallery/grid-to-list),
[Springs](motion/springs).
