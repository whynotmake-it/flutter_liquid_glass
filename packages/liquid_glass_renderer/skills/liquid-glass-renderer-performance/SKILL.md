---
name: liquid-glass-renderer-performance
description: >-
  Use when a screen with glass or a backdrop filter of liquid_glass_renderer
  stutters, drops frames, warms the phone, drains the battery or keeps drawing
  while nothing moves.
---

# The cost of liquid_glass_renderer glass

The full page is
`https://tembeon.github.io/flutter_liquid_glass/renderer/performance/index.md`.

## What costs

- The unit of cost is the backdrop read, not the glass widget. Every
  glass layer and every `LiquidGlassBackdropFilter` reads its backdrop as
  Flutter's `BackdropFilter` does. One backdrop read anywhere makes
  Impeller render the whole frame offscreen. Every read splits the frame
  again.
- Fake glass pays the same read and blur as full glass.

## Rules

- Stop an endless animation that has scrolled out of view: each of its steps
  draws the whole frame, glass included.
- Put sibling shapes in one layer, and keep layers no larger than their glass.
- Don't animate the shapes of a `LiquidGlassBlendGroup` apart every frame when
  a plain layer would do. Each such frame redraws the group's geometry. Moving
  the whole group does not.
- Keep shadows few and small.
- Don't tune small blurs for speed. A very small blur can cost more than a
  moderate one, and the iOS 27 kinds already pick their blur per device.
- For low power, draw an opaque surface instead of glass. It reads no
  backdrop.
- Judge cost on a physical device in profile mode, not in a debug build or in
  `flutter test`.
- Heat on a page with little glass is CPU work. Look for a `setState` far
  above what changed: on one Pixel 6a a page that built 1300 widgets again in
  every frame of a drag took about 400 mW more than the same page building 190.
