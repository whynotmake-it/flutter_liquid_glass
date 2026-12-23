---
title: Fake glass
words: web glass
---

# Fake glass

A blurred, tinted card with the rim of real glass and no refraction. It stands in where full glass can't draw, and you choose where else.

*Recording: Two clear glass squares slide over two sheets of ruled paper with the words Full and Fake. The left one, full glass, bends the lines and letters at its edge. The right one, fake glass, leaves them straight.*

Full glass on the left, fake glass on the right, both on one frame.

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const LensPair({super.key}) extends StatefulWidget {
  @override
  State<LensPair> createState() => _LensPairState();
}

class _LensPairState() extends State<LensPair> {
  static const _side = 150.0;

  final _frame = ValueNotifier(_at(const Offset(20, 75)));

  static LiquidGlassShapeFrame _at(Offset place) => LiquidGlassShapeFrame(
    shape: const LiquidRoundedSuperellipse(radius: 44),
    rect: place & const Size.square(_side),
  );

  void _drag(DragUpdateDetails drag) =>
      _frame.value = _at(_frame.value.rect!.topLeft + drag.delta);

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanUpdate: _drag,
    child: Row(
      children: [
        Expanded(
          child: Paper(
            'Full',
            glass: ClearGlass(_frame),
          ),
        ),
        Expanded(
          child: Paper(
            'Fake',
            glass: LiquidGlassTheme.merge(
              fallback: LiquidGlassFallback.always,
              child: ClearGlass(_frame),
            ),
          ),
        ),
      ],
    ),
  );
}

class const ClearGlass(
  final ValueNotifier<LiquidGlassShapeFrame> frame, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    settings: const LiquidGlassSettings.ios27Clear(),
    child: LiquidGlass.live(frame: frame, child: const SizedBox.expand()),
  );
}

class const Paper(
  final String word, {
  super.key,
  required final Widget glass,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRect(
    child: CustomPaint(
      painter: const _Lines(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Text(
              word,
              style: const TextStyle(
                fontSize: 150,
                height: 1,
                fontWeight: FontWeight.w800,
                color: Color(0xFF15503C),
              ),
            ),
          ),
          glass,
        ],
      ),
    ),
  );
}

class const _Lines() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFFBF8EF), BlendMode.src);
    final rule = Paint()
      ..color = const Color(0xFF7FA7D9)
      ..strokeWidth = 2;
    for (var y = 15.0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    canvas.drawLine(
      const Offset(46, 0),
      Offset(46, size.height),
      Paint()
        ..color = const Color(0xFFE4574F)
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Lines oldDelegate) => false;
}
```

## What you get

Fake glass is the same `LiquidGlassLayer` with the same shapes, settings and child. It draws from a
backdrop blur and a small surface shader that runs on every Flutter engine, the web included.

| It keeps | It leaves out |
| --- | --- |
| A blur that grows with the glass, the same all over the pane | Refraction: the bend at the edge |
| The color of the face, the tint, the glass slider | The lens: pull, shrink and parted colors |
| The bright rim and the dark edge | The neck between two shapes that fuse |
| Shadows, glows and outlines of your own | The vibrancy of a custom face |
| Fading with `LiquidGlassVisibility` | The haze, and a blur that is sharper at the rim |

The lifted lenses lose the most, since bending is what they do. In a
[blend group](renderer/blending) each shape stands for itself: two that would flow together stay apart
until they touch, and then their rims cross.

## Where it draws

Always where full glass can't: on Skia, on the web, and in an app without Flutter GPU. Also for the
frame or two in which the shaders load, unless you
[load them first](renderer/overview). Beyond that the theme decides:

- `whereWeak`: Fake glass also on GPUs that draw full glass slowly: OpenGL ES on Android and Apple GPUs before the A13 (`LiquidGlassDeviceClass`). The default.
- `whereUnavailable`: Full glass wherever it draws, slow GPUs included: an app that wants the whole effect on every device that can show it.
- `always`: Fake glass everywhere: an app's choice for cost, such as low power.

The default leaves out the two kinds of GPU that draw full glass slowly. The iOS Simulator passes for
one of them, an Apple GPU before the A13, so glass in it is fake. To show the full effect there and on
those phones too:

```dart
LiquidGlassTheme.merge(
  fallback: LiquidGlassFallback.whereUnavailable,
  child: app,
)
```

For fake glass on one screen, merge `LiquidGlassFallback.always` above it.

## Know which one you have

`precacheLiquidGlass` returns what this device can do, and `liquidGlassSupport` holds the same answer
as a listenable:

```dart
final message = switch (liquidGlassSupport.value) {
  LiquidGlassPendingSupport() => 'still loading',
  LiquidGlassAvailableSupport(:final deviceClass) => 'full, $deviceClass',
  LiquidGlassUnavailableSupport(:final reason) => 'fake: $reason',
};
```

When glass looks flat where you expected it to bend, print this first. A `reason` means the engine or
the app's setup. `deviceClass` other than `LiquidGlassDeviceClass.capable` means the policy above chose
fake glass. If both look right, some `LiquidGlassTheme` above has another policy, or its
`LiquidGlassThemeData.prefersReducedResourceUsage` is on. `LiquidGlassThemeData.effectiveFallback` is
the policy with that wish taken into account:

```dart
final policy = LiquidGlassTheme.of(context).effectiveFallback;
final full = policy.drawsFullGlass(liquidGlassSupport.value);
```

Use the same two lines when a widget of yours needs refraction to make sense, and draw something else
in its place.

## What it saves

Less than the name suggests. Fake glass reads the page behind it and blurs it, as full glass does. What
it saves is the last shader, the one that bends and shades, and the texture that holds the outlines. A
`LiquidGlassLayer.backdrop` of one color, which spares full glass its read, does nothing for it.

On an iPhone 15, a list scrolling in an app with glass over it took 6.5 ms of GPU time a frame with fake
glass and 8.5 ms with full glass, in two runs each. That was before
[the composer](renderer/composer). Where it is installed, both kinds draw from its copies.

**For low power, draw a plain surface** A colored box in the glass's shape costs next to nothing. Switch to it when the battery is low or when
`LiquidGlassSupport` names a weak GPU, and keep the glass for devices with room to spare.

## In tests

`flutter test` draws fake glass unless you run it with `--enable-impeller --enable-flutter-gpu`. To
test the code that asks for support, set the answer yourself, and give it back after:

```dart
testWidgets('says why there is no glass', (tester) async {
  debugOverrideLiquidGlassSupport(
    const LiquidGlassSupport.unavailable('no shader filters'),
  );
  addTearDown(() => debugOverrideLiquidGlassSupport(null));
  await tester.pumpWidget(const MyApp());
});
```

It can't pretend that full glass is there: only loading it makes it draw.

How fake glass is painted is on [How fake glass is drawn](inside/fake-glass).
