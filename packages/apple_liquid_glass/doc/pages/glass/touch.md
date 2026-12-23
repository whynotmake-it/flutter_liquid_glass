---
title: Touch: glow and highlight
words: InkWell, ripple, splash
names: GlassHighlight, GlassHighlightLook, GlassHighlightPaint, GlassHighlights, GlassTouchGlow, glassButtonReach, glassMinimumTargetExtent, glassTargetReach
---

# Touch: glow and highlight

How glass answers a finger, a pointer and the keyboard. The light under a fingertip, the lift of a press, the focus ring, and how close a tap has to land.

*Recording: A pad of glass that shapes a sound filter. A finger lands and the glass swells and lights up under it. As the finger moves, the light and the peak of the drawn curve follow, and the cutoff frequency counts along.*

```dart
late final _frame = MotionSelection(() {
  final press = _press.value;
  return GlassFrame(
    shape: const LiquidRoundedSuperellipse(radius: 34),
    scaleX: 1 + 0.03 * press,
    scaleY: 1 + 0.03 * press,
    glow: press < 0.01
        ? null
        : GlassTouchGlow(
            center: _finger.value,
            spot: 0.5 * press.clamp(0, 1),
            sigma: 46,
            wash: 0.05 * press.clamp(0, 1),
          ),
  );
});

@override
Widget build(BuildContext context) => GestureDetector(
  onPanDown: (touch) => _touch(touch.localPosition),
  onPanUpdate: (touch) => _touch(touch.localPosition),
  onPanEnd: (_) => _release(),
  onPanCancel: _release,
  child: GlassSurface.live(
    frame: _frame,
    child: SizedBox.fromSize(
      size: _size,
      child: _Readout(finger: _finger),
    ),
  ),
);
```

The pad above is a plain `GestureDetector` and one motion value for the press. Everything you see
answer the finger is a `GlassTouchGlow` and a scale, both in the frame of a
[live surface](glass/surface#move-it).

Take the shortest of these that does what you need:

| You want | Use |
| --- | --- |
| A button | [`GlassButton`](widgets/button), or `RawGlassButton` for a look of your own |
| A card that lifts under a finger | [`GlassSurface.interactive`](glass/surface#let-a-touch-lift-it) |
| The iOS press on a control with its own gestures | `GlassPressMotion` |
| A light that goes where you say | `GlassTouchGlow` |

## Light it under a finger

A glow has two parts. The wash lifts the whole body a little toward white. The spot is a soft light
around one point, strongest in the middle. It multiplies what shows through the glass, so bright
parts of a photo flare under the fingertip and black stays black.

- `wash`: `double`. How much every color channel rises across the whole surface, in `[0, 1]` units.
- `center`: `Offset`. The center of the spot, in the body's own coordinates.
- `sigma`: `double`. The standard deviation of the spot's falloff, in pixels.
- `spot`: `double`. How strongly the spot lights its center, as a share of the glass's own spot gain.

It lies inside the shape and under the content, so a label keeps its color. How much a `spot` of 1
brightens is the glass's own business: in its middle, untinted regular glass gets four times as
bright in the dark appearance and 1.7 times in the light one, and a tint has a gain of its own.
`GlassTouchGlow.gainOn` tells you what is added, 3 for four times as bright, and
`GlassTouchGlow.shift` moves a glow along with a body.

The light needs liquid or fake glass. Flat glass draws no glow, and neither does a
`GlassRole.track`, so a press should show in one more way than its light, as the scale does here.

Look at your glow in both appearances. The pad stops at half a `spot`, because in the dark a full
one turns the glass white and hides the curve, which is white too.

Let a glow fade instead of cutting it. In the pad it rides the same spring as the scale, and turns
to null once the press is as good as gone.

## Press it like iOS does

`GlassPressMotion` is the whole press of a glass button in one object: the lift, which is smaller
the larger the glass, the stretch along a drag, the lean toward the finger, and the glow. Feed it a
touch and draw what it says:

```dart
class TalkButton({
  required final ValueChanged<bool> onTalk,
  super.key,
}) extends StatefulWidget {
  @override
  State<TalkButton> createState() => _TalkButtonState();
}

class _TalkButtonState extends State<TalkButton> {
  late final _press = GlassPressMotion(clock: MotionClockScope.of(context));
  late final _frame = _press.select(
    (press) => press.pressing(const GlassFrame()),
  );

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _press,
    child: InputRegion(
      reach: glassButtonReach,
      interactions: [
        FollowInteraction(_press),
        PressInteraction(
          onHighlightChanged: (_, {required highlighted}) =>
              widget.onTalk(highlighted),
        ),
      ],
      child: GlassSurface.live(
        frame: _frame,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          child: Text('Hold to talk'),
        ),
      ),
    ),
  );
}
```

`FollowInteraction` only listens. It claims nothing, so your own interactions beside it still decide
what a touch means. [Input regions](motion/input) has the rest of them.

`GlassPressMotion.law` turns parts off. `FlexLaw(stretches: false, glows: true)` lifts and lights,
and stays put under a drag.

## Show focus and hover

*Recording: Four seats on a panel of glass: one at rest, one hovered with a faint fill, one pressed with a stronger fill, one focused with a blue ring around it.*

```dart
Widget _seat(BuildContext context, String name, Set<WidgetState> states) {
  final colors = GlassTheme.colorsOf(context);
  return GlassHighlightPaint.held(
    heldStates: states,
    shape: _shape,
    pressColor: colors.label.withValues(alpha: 0.3),
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: LiquidRoundedSuperellipse(
          radius: 14,
          side: BorderSide(color: colors.label.withValues(alpha: 0.35)),
        ),
      ),
      child: SizedBox.square(
        dimension: 64,
        child: Center(child: Text(name)),
      ),
    ),
  );
}
```

Glass takes this from its renderer. Give a surface the `states` of its control, and it draws a ring
around itself when the keyboard focuses it and brightens under a mouse.

For a part that isn't glass, such as a seat or a row, `GlassHighlightPaint` draws the same answers.
Give it `states` from a controller, or `GlassHighlightPaint.held` with a set you rebuild with:

```dart
InputRegion(
  statesController: states,
  interactions: [PressInteraction(onTap: (_) => pickSeat())],
  child: GlassHighlightPaint(
    states: states,
    shape: const LiquidRoundedSuperellipse(radius: 14),
    pressColor: GlassColors.systemFill,
    child: const SizedBox.square(dimension: 64, child: Center(child: Text('7A'))),
  ),
)
```

The rule behind both is the same everywhere in the package:

- **The ring** lies outside the edge, or inside it with `inside: true` for a part that is clipped.
  Its color is `focusColor`, or a shade of `tint`, or system blue. It shows only while the keyboard is
  in use, so a field focused by a tap has none.
- **Hover** is half of the press: half of `pressColor`, or half of a glass body's wash. Only a mouse
  hovers.

`GlassHighlights` holds that rule as numbers, for a part you paint yourself.
`GlassHighlights.hoverGain` is the half, `GlassHighlights.hoverFillOf` turns a pressed fill into a
hovered one and `GlassHighlights.hoverDimOf` does it for a part that dims.

In a render object, keep a `GlassHighlight`. It follows the states, eases the hover, tells you when
to repaint, and draws the ring and the wash of a hovered glass body with `GlassHighlight.paint`. A
fill such as the seats' is yours to draw. Its colors are a `GlassHighlightLook`, which
`GlassHighlightLook.of` resolves for a context.

## Give a finger room

A control may look smaller than a finger. What it takes and what it shows are two things:

- `glassMinimumTargetExtent` is 44 points, the smallest side of a target in Apple's guidelines.
- `glassTargetReach` grows a small body to that size and lets go as soon as the finger leaves it.
- `glassButtonReach` grows it the same way, then holds on until the finger is more than 70 points
  outside the body. Buttons and segments hold on like this, measured on an iPhone, so a thumb that
  rolls off still presses.

Pass one to `InputRegion.reach`, as the talk button does. The region then takes touches outside its
own box, as far as the widgets around it leave room: a `Row` no taller than the button cuts them off.

## Accessibility

- **Reduce Motion.** The glow stays and the body holds still: `GlassPressMotion` leaves out the lift,
  the stretch and the lean. Hover switches without fading.
- **Reduce Highlighting Effects.** The glow is left out.
- **Increase Contrast.** The focus ring turns opaque.
- A glow is only light. Say what the press does with a label, a haptic or a change on the screen as
  well.

## Reference

### GlassHighlightPaint

- `states`: `ValueListenable<Set<WidgetState>>?`. The part's states as they change, or null for a part that shows neither focus nor hover, and where `heldStates` are its states.
- `focusColor`: `Color?`. The ring's color, or null for the one derived from `tint`.
- `hoverColor`: `Color?`. The hover's color, or null for the default described above.
- `tint`: `Color?`. The tint of the part, which the ring derives from when `focusColor` is null; the system blue when null.
- `shape`: `LiquidShape`, by default `LiquidRoundedSuperellipse.capsule`. The part's shape in its box.
- `inside`: `bool`, by default `false`. Whether the ring lies inside the part, for a part clipped at its edge.
- `wash`: `bool`, by default `false`. Whether the hover adds to the part's colors over it, as a glass body's does, rather than filling under it.
- `pressColor`: `Color?`. What fills the part's shape under it while it is pressed, or null for no press fill.
- `pressed`: `ValueListenable<double>?`. How strongly the part shows its press, 0 to 1, or null to follow the pressed state of its states.
- `focusFillColor`: `Color?`. What fills the part's shape under it while it shows the keyboard focus, inside its ring, or null for no focus fill: a UIKit list cell takes its tint at 0.12.
- `child`: `Widget?`. The widget below this widget in the tree.

- GlassHighlight: Whether an interactive part shows the keyboard focus and how strongly it shows the pointer over it, from its states, and how it paints both: the hover strength eases on `PartPresence.hover`.
- GlassHighlightLook: The colors a part shows the keyboard focus and the pointer over it in, resolved at a context by the rule of `GlassHighlights`, and whether its hover moves.
- GlassHighlightPaint: Draws the press, focus ring and hover response of a part that is not glass (a list row, a page control, a clear button) by the rule of `GlassHighlights`: `pressColor` fills the part's `shape` under it while it is pressed; the hover color fills the shape at the hover's strength, under the part, or is added over it as a glass body's wash when `wash`; the ring follows the shape outside the part, or inside it when `inside`, around `focusFillColor` where it is given.
- GlassHighlights: The one rule by which every interactive part shows the keyboard focus and the pointer over it: a glass body through its renderer, a part that is not glass (a list row, a page control's platter, a clear button) through the same painter (`GlassHighlight.paint`, in the colors of a `GlassHighlightLook`).
- GlassTouchGlow: The glow a finger raises on a pressed glass surface, in one frame.
- glassButtonReach: Where a glass button, a segment and a menu's source take a finger, as `glassTargetReach`, and how far beyond their body a finger still counts as inside: 70 points.
- glassMinimumTargetExtent: The side, in points, of the smallest area that takes a finger: Apple's Human Interface Guidelines ask for a target of at least 44 by 44 points for every control, whatever the size of its look.
- glassTargetReach: Where a control takes a finger: its box grown to `glassMinimumTargetExtent` square.
