---
title: Glass lab
words: playground, configurator, editor
---

# Glass lab

Every setting of the glass, live, and the Dart that draws it.

## What you are looking at

The stage runs the shader files of `liquid_glass_renderer`, translated for WebGL2, with the numbers
the package's Dart code works out for them, compiled to JavaScript. Held against the package's own
render of the same scenes on a Mac, the two differ by less than a quarter of one color step out of
255 on average.

A layer (`LiquidGlassLayer`) is one kind of glass, and all of its shapes share its settings. Shapes
of one layer that come within `blend` of each other fuse (`LiquidGlassBlendGroup`). A second layer is
drawn over the first and bends it too, as it bends the page. One spot of the screen takes at most 16
shapes of a group, so the lab stops there.

The Dart below the stage is one widget, `MyGlass`, with nothing under it. Put it in a `Stack` over your
page, as [the overview](renderer/overview) does, and give its shapes a `child` for what stands on them.

What the lab leaves out is the glow under a finger, outlines of any form and glass that moves by
itself. Those are in [Glow and shadow](renderer/light), [Outlines of any form](renderer/outlines)
and [Glass that moves](renderer/live).

## Reading the cost

The counts are for three pixels to a point, as on a recent iPhone, with each layer planned on its
own. In an app the composer sees the whole frame and lets layers share a copy where it can, so a real
frame may take fewer passes: [Frame reports](renderer/frame-report) counts them in your app.
