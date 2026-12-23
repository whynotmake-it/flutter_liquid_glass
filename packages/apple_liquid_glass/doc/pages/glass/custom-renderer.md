---
title: A renderer of your own
names: GlassGroupDetails, GlassRenderer, GlassScrollEdgeDetails, GlassSurfaceDetails
---

# A renderer of your own

Every surface in the package is drawn by a renderer you can replace. Change one detail of the glass across an app, or draw every control in a style that isn't glass at all.

*Recording: Buttons, a switch, a slider and a segmented control drawn as ink on paper, with dark outlines and hard shadows. A tap on the segmented control turns all of them to glass and back. Pressed buttons still swell, and the switch's thumb still lifts.*

```dart
class const InkRenderer() extends GlassRenderer {
  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) {
    final dark = GlassTraits.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF26241F) : const Color(0xFFFFFBEF);
    return buildHighlights(
      context,
      details,
      _InkBody(
        frame: details.frame,
        fill: Color.alphaBlend(details.glass.tint ?? paper, paper),
        ink: dark ? const Color(0xFFFFF4D6) : const Color(0xFF1D1B16),
        casts: details.role != GlassRole.track,
        child: details.child,
      ),
    );
  }
}
```

Those are the stock buttons, switch, slider and segmented control. `InkRenderer` draws their bodies
with a pen, and nothing else changed: the press still swells, the thumb still stretches, the screen
reader still hears the same thing. A renderer decides what a body looks like. What it does belongs to
the control.

## Change one thing

Often the glass is fine and one detail should be different everywhere. Extend `LiquidGlassRenderer`,
change the details and hand them back:

*Recording: Two rows of the same three buttons over a city at night. The upper row is regular glass, the lower one clear glass with a warm gold tint.*

```dart
final class const HouseRenderer(final Color tint) extends LiquidGlassRenderer {
  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) {
    if (details.role != GlassRole.control || details.glass.tint != null) {
      return super.buildSurface(context, details);
    }
    return super.buildSurface(
      context,
      GlassSurfaceDetails(
        role: details.role,
        glass: Glass.clear(tint: tint),
        frame: details.frame,
        lens: details.lens,
        states: details.states,
        focusColor: details.focusColor,
        hoverColor: details.hoverColor,
        lensContent: details.lensContent,
        child: details.child,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HouseRenderer && other.tint == tint;

  @override
  int get hashCode => tint.hashCode;
}
```

`HouseRenderer` turns every untinted control into clear gold glass and leaves bars, panels and
buttons with a color of their own alone. The same few lines could make every panel clear, or every
tint a little weaker.

- **Say `final class`.** `LiquidGlassRenderer` is a `base` class, and Dart wants a class that extends
  one to be `final`, `base` or `sealed`.
- **Resolve your colors.** The colors in the details are resolved for the place the surface stands
  in. A system color you add yourself needs `GlassDynamicColor.resolveFrom` with the `context` first.
- **Compare your fields.** Glass below a scope rebuilds when its renderer is no longer equal to the
  last one. `LiquidGlassRenderer` compares types and a plain `GlassRenderer` compares instances, so
  give a renderer with fields an `==` of its own and make one without fields `const`.

To keep fake glass on devices where liquid glass doesn't run well, hand yours to the adaptive
renderer:

```dart
GlassScope(
  renderer: const AdaptiveGlassRenderer(
    capable: HouseRenderer(Color(0x66FFC24A)),
  ),
  child: app,
)
```

On those devices the `fallback` draws, by default the package's fake glass without your change. Think twice
before you pass a renderer of yours there. A `LiquidGlassRenderer` draws fake glass only where full glass
doesn't run at all, as on the web. An old iPhone could run it, slowly, and the `fallback` is what spares it. So
for the web alone your renderer is a good fallback:

```dart
AdaptiveGlassRenderer adaptive(GlassRenderer house) => AdaptiveGlassRenderer(
  capable: house,
  fallback: kIsWeb ? house : const FakeGlassRenderer(),
);
```

## Draw a body from scratch

Extend `GlassRenderer` and write `buildSurface`. It gets a `GlassSurfaceDetails` and returns a widget
that draws the body with the child over it:

- `role`: `GlassRole`. The glass family of the surface.
- `glass`: `Glass`. The glass it is made of.
- `frame`: `ValueListenable<GlassFrame>`. Its frames; a renderer follows them below build rather than rebuilding per frame.
- `child`: `Widget`. The content drawn over the body, clipped to it.
- `lens`: `GlassLens`. What a `GlassRole.lens` body asks of its glass; other roles ignore it.
- `states`: `ValueListenable<Set<WidgetState>>?`. The states of the control the body belongs to, or null for a body that shows neither focus nor hover; a renderer follows them below build.
- `focusColor`: `Color?`. The color of the focus ring, resolved, or null for the renderer's: the package's derive it from the glass's tint, as Cupertino does.
- `hoverColor`: `Color?`. The color the hover response adds to the body, resolved, or null for the renderer's.
- `lensContent`: `ValueNotifier<GlassLensContent?>?`. Where a renderer that draws a `GlassRole.lens` body writes how its lens shows the content the control draws over it, or null when the control draws none.

`buildSurface` runs when a surface rebuilds, and that is rare. A press, a drag or a morph comes
through `frame`, up to 120 times a second, so what you return should listen to it below build. The
ink body is one render object that repaints:

`website/demos/lib/demos/custom_renderer/ink.dart`

```dart
class const _InkBody({
  required final ValueListenable<GlassFrame> frame,
  required final Color fill,
  required final Color ink,
  required final bool casts,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderInk createRenderObject(BuildContext context) =>
      _RenderInk(frame, fill, ink, casts);

  @override
  void updateRenderObject(BuildContext context, _RenderInk renderObject) =>
      renderObject.update(frame, fill, ink, casts);
}

class _RenderInk(
  var ValueListenable<GlassFrame> _frame,
  var Color _fill,
  var Color _ink,
  var bool _casts,
) extends RenderProxyBox {
  void update(
    ValueListenable<GlassFrame> frame,
    Color fill,
    Color ink,
    bool casts,
  ) {
    if (attached) _frame.removeListener(_changed);
    _frame = frame;
    if (attached) _frame.addListener(_changed);
    _fill = fill;
    _ink = ink;
    _casts = casts;
    _changed();
  }

  void _changed() {
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _frame.value.drawnOpacity < 1;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frame.addListener(_changed);
  }

  @override
  void detach() {
    _frame.removeListener(_changed);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final frame = _frame.value;
    final opacity = frame.drawnOpacity;
    if (opacity == 0) return;
    final body = GlassBody.of(frame, size);
    final lift = frame.drawnLift;
    final ink = _ink.withValues(alpha: opacity);
    final fill = Color.lerp(_fill, frame.tint ?? _fill, frame.drawnTintAmount)!;
    body.paintIn(context.canvas, offset, (canvas) {
      final edge = body.edge;
      if (_casts) {
        canvas.drawPath(
          edge.shift(Offset(0, 3 + 4 * lift)),
          Paint()..color = lift > 0 ? ink.withValues(alpha: 0.25) : ink,
        );
      }
      canvas
        ..drawPath(
          edge,
          Paint()
            ..color = fill.withValues(
              alpha: fill.a * opacity * (1 - 0.6 * lift),
            ),
        )
        ..drawPath(
          edge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = ink,
        );
    });
    void content(PaintingContext context, Offset offset) =>
        context.pushClipPath(
          needsCompositing,
          offset,
          body.drawnRect,
          body.edgeInBox,
          (context, offset) {
            final toBox = body.childToBox;
            if (toBox == null) return super.paint(context, offset);
            context.pushTransform(needsCompositing, offset, toBox, super.paint);
          },
        );
    if (opacity == 1) return content(context, offset);
    context.pushOpacity(offset, (255 * opacity).round(), content);
  }
}
```

It goes through the same steps a renderer of yours will:

1. **Listen.** A listener on `details.frame` hears each frame before that frame paints. Mark
   something dirty in it and nothing more: no `setState`.
2. **Ask where.** `GlassBody.of` turns the frame and your size into a place. Inside
   `GlassBody.paintIn` the canvas is in the body's coordinates, so one `GlassBody.edge` is right for
   a resting capsule, a stretched thumb and a torn ticket.
3. **Read the look.** The tint moves from the glass's own to the frame's by `drawnTintAmount`, and
   `drawnOpacity` fades a body that comes or goes.
4. **Place the child.** Clip it to `GlassBody.edgeInBox` and draw it under `GlassBody.childToBox`.
   That is what makes a label grow with its button. Fade it by `drawnOpacity` too, or the label of a
   button that goes stays bright until the last frame.

### What a lens needs

`GlassRole.lens` is the one role that has to change as it lifts. Text and icons are painted over it by
the control, and what lies under it should come through, so go from a solid platter to something the
eye can pass. Ink fades its paper by the lift. `GlassFrame.glassnessAt` gives the moment iOS makes the
change: all of it in the first quarter of the lift. To bend the selected content too, see
[Lenses](glass/lenses#draw-a-lens-in-your-own-renderer).

A `GlassRole.track` is a groove in the page. Fill it, and leave out the shadow.

**Start from the flat one** Where you have nothing special to draw, use `FlatGlassSurface(details: details)` for the body. You
  can take the roles over one at a time and always have an app that works.

## The rest of a renderer

Everything but `buildSurface` has a default, and of those only the magnifier reads the screen.
Override what your style needs:

| Method | Draws | By default |
| --- | --- | --- |
| `GlassRenderer.buildHighlights` | focus ring and hover | Cupertino's ring, half a press |
| `GlassRenderer.buildGroup` | surfaces that belong together | each by itself |
| `GlassRenderer.buildScrollEdge` | content passing under a bar | a fade to the background |
| `GlassRenderer.buildMagnifier` | a loupe's enlarged page | a backdrop filter |
| `GlassRenderer.buildBackdropFill` | a fill that recolors what lies under it | its fallback color |

**Highlights.** Nothing calls `buildHighlights` for you. Your `buildSurface` does, around whatever body
it returns, as ink does. Without that call keyboard users can't see where they are.

**Groups.** `GlassGroupDetails` holds the subtree and a `merge`. A renderer that can run bodies into
one another draws them all from here. Ink doesn't, so its islands slide and reshape without a neck.

**Scroll edges.** `GlassScrollEdgeDetails` describes the band under a bar. Lay your painter out with
`ScrollEdgeBand`, which knows how far the band reaches, or extend `RenderScrollEdge` and add to its
fade. [Scroll edge effect](widgets/scroll-edge) builds one.

- `edge`: `AxisDirection`. The edge: [`AxisDirection.up`](https://api.flutter.dev/flutter/painting/AxisDirection.html#up) under a navigation bar, [`AxisDirection.down`](https://api.flutter.dev/flutter/painting/AxisDirection.html#down) over a toolbar.
- `hard`: `bool`. Whether the effect is UIKit's hard one, the thin film of a navigation bar: a blur with raised saturation and brightness over the bar's own band, a uniform fade toward `background` and a hairline at the bar's edge.
- `extent`: `double`. The distance from the scroll view's edge to the band's far edge: the bar's, or 10 points past a floating bar's at the bottom.
- `presence`: `ValueListenable<double>`. How present the effect is, 0 to 1; a renderer follows it below build.
- `background`: `Color`. What lies behind the content, resolved: the color the content fades toward under the bar.
- `systemExtent`: `double`. How much of `extent` the system's own bar takes at the edge: the status bar's height at the top of a full-screen scroll view, 0 elsewhere.
- `reach`: `ValueListenable<double>?`. How far past `extent` the band reaches now, read as it paints: the height of a section header pinned under the bar, which UIKit's band grows by; null for nothing past it.
- `mask`: `GlassScrollEdgeMask?`. The content the band lies over, when it fades that content toward what lies under it rather than toward `background`: a scroll view's content on glass. A band a `RenderScrollEdge` draws fades it by its own fade.

## Put it to work

`GlassScope.renderer` sets it for the app, and `GlassRendererScope` for a part of it. It can change at
any time, even with a finger on a button: controls keep their state and the next frame is drawn the
new way. That makes a renderer a good theme setting for the people who use your app.

## Accessibility

The controls keep their labels, actions and target sizes whatever you draw. Four things are yours:

- **Focus.** Call `buildHighlights`, or draw a ring of your own from `states`.
- **Contrast.** Read `GlassTraits.of` in `buildSurface` and give `highContrast` a stronger edge. Text
  colors come from the theme, so check that they read on your fill in light and in dark.
- **Reduce Transparency.** If your bodies let the page through, make them solid while
  `reduceTransparency` is on.
- **Show Borders** needs nothing. The surface draws that line over any renderer.

## Test it

Drive a real control under your renderer and hold a finger on it. That covers the three states where
renderers go wrong, resting, moving and settled:

```dart
testWidgets('a held switch paints under ink', (tester) async {
  await tester.pumpWidget(
    GlassTestApp(
      home: GlassRendererScope(
        renderer: const InkRenderer(),
        child: Center(child: GlassSwitch(value: true, onChanged: (_) {})),
      ),
    ),
  );
  final finger = await tester.startGesture(
    tester.getCenter(find.byType(GlassSwitch)),
  );
  await tester.pump(const Duration(milliseconds: 200));
  await finger.up();
  await tester.settleMotion();
  expect(tester.takeException(), isNull);
});
```

## Reference

- GlassGroupDetails: What a renderer needs to build a group of surfaces.
- GlassRenderer: How every glass surface is drawn: real glass, fake glass, one flat look or an app's own, chosen by the app or its user in a `GlassRendererScope` and switchable at any time.
- GlassScrollEdgeDetails: What a renderer needs to draw one scroll edge effect: the band where a scroll view's content passes under a bar.
- GlassSurfaceDetails: What a renderer needs to build one surface.
