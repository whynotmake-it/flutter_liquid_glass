---
title: Glow and shadow
names: LiquidGlassGlow, LiquidGlassPathSilhouette, LiquidGlassShadow, LiquidGlassShapeSilhouette, LiquidGlassSilhouette
---

# Glow and shadow

A glow follows the finger inside the glass, and shadows lift it off the page.

*Recording: Fingers press and slide on four glass drum pads over a city at night. A soft light follows each finger inside its pad and fades when it leaves.*

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const DrumPad(final String name, {super.key}) extends StatefulWidget {
  @override
  State<DrumPad> createState() => _DrumPadState();
}

class _DrumPadState()
    extends State<DrumPad>
    with SingleTickerProviderStateMixin {
  static const _shape = LiquidRoundedSuperellipse(radius: 36);

  final _frame = ValueNotifier(const LiquidGlassShapeFrame(shape: _shape));
  late final AnimationController _touch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 600),
  )..addListener(_light);
  var _finger = Offset.zero;

  void _light() => _frame.value = LiquidGlassShapeFrame(
    shape: _shape,
    glow: LiquidGlassGlow(
      center: _finger,
      sigma: 44,
      gain: 0.9 * _touch.value,
      wash: 0.08 * _touch.value,
    ),
  );

  void _follow(PointerEvent event) {
    _finger = event.localPosition;
    _light();
  }

  @override
  void dispose() {
    _touch.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) {
      _follow(event);
      _touch.forward();
    },
    onPointerMove: _follow,
    onPointerUp: (_) => _touch.reverse(),
    onPointerCancel: (_) => _touch.reverse(),
    child: LiquidGlass.live(
      frame: _frame,
      child: SizedBox.square(
        dimension: 150,
        child: Center(
          child: Text(
            widget.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Color(0xFFFFFFFF),
            ),
          ),
        ),
      ),
    ),
  );
}

class const DrumPads({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassLayer(
    child: Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        DrumPad('Kick'),
        DrumPad('Snare'),
        DrumPad('Hat'),
        DrumPad('Clap'),
      ],
    ),
  );
}
```

## Light glass under a finger

A `LiquidGlassGlow` is light inside one shape. It goes into a frame of live glass, as
`LiquidGlassShapeFrame.glow`, and has two parts:

- **The spot** brightens what the glass shows around `LiquidGlassGlow.center`. At the center each
  color channel is multiplied by `1 + gain`, falling off on a bell curve with a sigma of
  `LiquidGlassGlow.sigma` logical pixels. The sigma is 0 unless you give one, and then a gain draws
  nothing.
- **The wash** adds the same amount to every channel of the whole shape. It is what lifts dark glass,
  where multiplying has little to work on.

iOS glass under a finger does both. The spot follows the finger, and the wash says the control is
held.

```dart
LiquidGlassShapeFrame(
  shape: LiquidOval(),
  glow: LiquidGlassGlow(
    center: Offset(24, 30),
    sigma: 40,
    gain: 0.6,
    wash: 0.05,
  ),
)
```

`center` counts from the top left corner of the body the frame draws, so on glass that fills its box a
pointer's `localPosition` fits as it is. If the frame moves or stretches the body, the light moves and
stretches with it.

The glow lies under the child, so a label keeps its color. It ends at the edge of its shape, and each
shape of a layer has its own: two fingers on two pads light both. It fades with the glass's
visibility, and fake glass draws it too.

With no gain and no wash nothing is drawn. Fade a glow out by taking both to 0, then leave `glow` out. A
moving glow is cheap, since no outline is drawn again for it.

The bright line along the rim is something else: it is part of [the glass's color](renderer/color).

## Give it a shadow

Regular glass casts the shadow iOS 27 casts, and it grows with the glass. Up to 64 points on the
shorter side it is close to the edge and hardly visible, black at 1 %. From there it widens and darkens
until 160 points, to 12 % under light glass and 18 % under dark:

*Live glass on the page: A panel of regular glass over ruled paper, with a slider for its height and a switch for its shadow*

Make it as low as a button and the shadow nearly goes.

| Glass | Shadow |
| --- | --- |
| `LiquidGlassSettings.ios27Regular` | iOS's, at the size of each shape. `castsShadow: false` takes it away |
| `LiquidGlassSettings.ios27Clear` | none |
| The lifted lenses and the loupe | none of their own |
| `LiquidGlassSettings.custom` | the ones you list, none by default |

Custom glass takes a list of `LiquidGlassShadow`. The fields mean what they mean in Flutter's
`BoxShadow`, and they are cast as given whatever the size of the glass:

*Recording: Three cards of the same glass on a pale green page: one without a shadow, one with a tight contact shadow, one lifted by a wide green shadow.*

```dart
const swatches = [
  Swatch('No shadow'),
  Swatch(
    'Contact',
    shadows: [
      LiquidGlassShadow(
        color: Color(0x33000000),
        offset: Offset(0, 2),
        blurRadius: 6,
      ),
    ],
  ),
  Swatch(
    'Lifted',
    shadows: [
      LiquidGlassShadow(
        color: Color(0x3D0B3A2E),
        offset: Offset(0, 18),
        blurRadius: 36,
        spreadRadius: -6,
      ),
    ],
  ),
];
```

The shadow is cut out behind the glass. You don't see it through the glass, which would turn the face
gray, and it stays outside every other shape of the layer too. A shadow you paint yourself with a
`DecoratedBox` under the glass shows through it.

Shadows fade with the glass's visibility and lose their blur as they do. Only during such a fade do they
show through, as far as the glass is gone. Keep them few and small: each one costs on top of the glass
that casts it.

## Cast the same shadow without glass

A widget that sometimes draws a plain body in place of glass can cast the same shadows, cut out the
same way. `LiquidGlassSilhouette` is the outline of such a body. `LiquidGlassSilhouette.fill` paints
it, and `LiquidGlassSilhouette.paintShadows` paints the shadows around it:

```dart
class PlainBody extends CustomPainter {
  const PlainBody(this.shape, this.shadows);

  final LiquidShape shape;
  final List<LiquidGlassShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final body = LiquidGlassSilhouette.shape(shape, Offset.zero & size);
    body
      ..paintShadows(canvas, shadows)
      ..fill(canvas, Paint()..color = const Color(0xFFF7F9F8));
  }

  @override
  bool shouldRepaint(PlainBody oldDelegate) =>
      oldDelegate.shape != shape || !listEquals(oldDelegate.shadows, shadows);
}
```

`LiquidGlassSilhouette.path` does the same for a body with [an outline of your
own](renderer/outlines). A path casts its shadows without `LiquidGlassShadow.spreadRadius`.

Only shadows you wrote yourself can be cast this way. The one regular glass casts, which grows with its
size, has no public form.

## Reference

### `LiquidGlassGlow`

- `center`: `Offset`, by default `Offset.zero`. The center of the spot.
- `sigma`: `double`, by default `0`. The standard deviation of the spot's falloff.
- `gain`: `double`, by default `0`. How much the spot brightens its center: there the channels are multiplied by `1 + gain`.
- `wash`: `double`, by default `0`. How much every color channel rises, in `[0, 1]` units.

### `LiquidGlassShadow`

- `color`: `Color`, by default `const Color(0xFF000000)`. The color of the shadow.
- `offset`: `Offset`, by default `Offset.zero`. How far the shadow lies from the body that casts it.
- `blurRadius`: `double`, by default `0`. How far the shadow is blurred, as [`BoxShadow.blurRadius`](https://api.flutter.dev/flutter/dart-ui/Shadow/blurRadius.html).
- `spreadRadius`: `double`, by default `0`. How far the shadow grows before it is blurred.

### `LiquidGlassSilhouette`

- LiquidGlassPathSilhouette: The `LiquidGlassSilhouette` a path fills (`LiquidGlassSilhouette.path`).
- LiquidGlassShapeSilhouette: The `LiquidGlassSilhouette` of a shape filling a rect (`LiquidGlassSilhouette.shape`).

- LiquidGlassGlow: The glow a finger raises on one glass shape, for `LiquidGlassShapeFrame.glow`, in the shape's own space: the body the frame draws, from its top left corner, so it moves and scales with the body.
- LiquidGlassPathSilhouette: The `LiquidGlassSilhouette` a path fills (`LiquidGlassSilhouette.path`).
- LiquidGlassShadow: A shadow custom glass casts (`LiquidGlassSettings.custom`), as given at every size, with the meanings these fields have in a [`BoxShadow`](https://api.flutter.dev/flutter/painting/BoxShadow-class.html).
- LiquidGlassShapeSilhouette: The `LiquidGlassSilhouette` of a shape filling a rect (`LiquidGlassSilhouette.shape`).
- LiquidGlassSilhouette: The outline a glass body casts its shadows by: a `LiquidShape` filling a rect (`LiquidGlassSilhouette.shape`), or a path (`LiquidGlassSilhouette.path`), such as a field's edge (`LiquidGlassField.edge`).
