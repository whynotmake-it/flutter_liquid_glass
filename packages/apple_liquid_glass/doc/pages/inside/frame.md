---
title: One frame of glass
---

# One frame of glass

Eight milliseconds in the life of a glass bar, in order. What the renderer knows at each moment, and the one gap in Flutter's frame where glass can be decided.

A list scrolls under a bar of glass. A phone that shows 120 frames a second gives you 8.3 ms for each of
them. In that time the text in the glass has to move, bend at the rim, blur and take on its color, and it
has to be the text of this frame. The bar itself didn't change, and Flutter has no reason to even look at
it.

Here is one such frame, from its first step to the finished glass. The rest of the page goes through it
again, and stops where the order of things turned out to matter.

## Widgets become numbers

You wrote something like this once, and it hasn't been built since:

```dart
LiquidGlassLayer(
  settings: const LiquidGlassSettings.ios27Regular(),
  child: LiquidGlass(
    shape: const LiquidRoundedSuperellipse(radius: 28),
    child: SizedBox(width: 370, height: 56, child: title),
  ),
)
```

"iOS 27 regular glass" is a wish. On the way to the GPU it has to turn into numbers. That happens in one
place, where the settings meet the theme: the appearance, the system's glass slider, Increase Contrast,
Reduce Transparency. Out come plain values, such as how far the rim bends and which
[look](inside/look) the glass wears. Nothing after that point asks what kind of glass it is.

The values stay until a setting changes. Scrolling doesn't touch them.

## What glass has to know, and when

To draw the bar, the renderer needs three facts: its size, its place on the screen, and what lies under
it. Finding them sounds like a matter of asking. The catch is when.

Flutter's frame is a fixed row of steps. Animations tick, widgets build, everything is laid out, then
painted into a tree of layers, and the tree becomes a scene for the GPU. A widget usually decides how it
looks in the paint step, while it's painted.

Glass can't. Flutter repaints only the parts that changed, the deepest ones first, so when glass paints,
the page under it may still show what it showed a frame ago. A layer above may still move the glass itself.
And in the frame at hand the bar doesn't paint at all: scrolling moves a finished layer, and nobody calls
the bar.

So the size is known after layout, but the place and what lies under it only once the last widget of the
view has painted. The scene is built right after. If glass is to show what lies under it in this frame,
everything has to be decided in between, in the amber step of [the figure above](#the-frame).

## The gap between paint and scene

Flutter has no callback for that moment, but it has a door. The object that runs layout and paint is a
`PipelineOwner`, and owners form a tree. A parent paints its own nodes first and then tells its children
to paint. So an owner that has nothing to paint, hung under the one that paints your view, is called when
the view is done:

```dart
final class AfterPaint(final VoidCallback run) extends PipelineOwner {
  @override
  void flushPaint() {
    super.flushPaint();
    run();
  }
}

class RenderAfterPaint(VoidCallback run) extends RenderProxyBox {
  final _after = AfterPaint(run);

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    owner.adoptChild(_after);
  }

  @override
  void detach() {
    owner!.dropChild(_after);
    super.detach();
  }
}
```

A widget that creates this render object can go anywhere in the view. The place in the tree of owners is
what matters: hung under `rootPipelineOwner`, the new owner would be a sibling of the view's, and Flutter
promises no order between siblings.

It's all public API, and it is useful for more than glass. Anything that must see a finished frame before
it leaves fits here.

The renderer hangs such an owner under each view with glass in it, and uses it twice a frame. After
layout and before paint, it looks where each piece of glass is now. Glass that moved in a way its old
layer can't follow is marked, and paints in this frame. After paint, it makes the plan.

Two kinds of picture are taken at other times. `toImage` on a `RepaintBoundary` runs outside the frame, so the
renderer makes one more plan, for that image alone. A `SnapshotWidget`, as Flutter's zoom page transition uses
one, takes its picture in the middle of paint, when there is no plan yet. Glass in it reads what the picture
holds so far, as a `BackdropFilter` does.

## The plan

Now all facts are in, and one function decides for the whole view what the glass reads and how. Which
pieces share a copy of the page, how small the copy may be, what can be kept from the last frame.
[Reading what lies behind](inside/composer) is about that function.

By default it has an easy job: each glass reads the screen behind it, as a `BackdropFilter` does. Once
your app calls `installLiquidGlassComposer`, glass reads small copies of the layers under it instead.
`apple_liquid_glass` calls it for you. The rest of this page is about glass that reads copies.

The plan costs little. In a frame where nothing about the glass changed, the old one still stands. In the
frame this page follows, the layers under the bar moved, so it has new work to hand out.

## What the GPU draws

*Recording: Five tiles with the same piece of coast: the photo, a coarse copy of it, the copy blurred, rings that show the distance to the edge of a rounded shape, and the finished glass.*

The same spot in five stages, laid side by side here. The copy, the blur and the distance never reach the screen. The last shader works from all three.

**The copy.** The layers under the bar are drawn a second time, into a texture that covers the bar and a
margin around it. The margin is there because the rim looks past its own edge. For a bar of 370 x 56
points on an iPhone 16 Pro that is one pixel for every four of the screen, since a blurred picture
doesn't need more.

**The blur.** Two short passes shrink the copy into a few still smaller ones. The last shader mixes them
to any blur between.

**The distance.** At the rim, all that happens depends on how far a pixel is from the edge.
[The shape](inside/shape) turns into a texture of distances, but only where it has to: for a bar like
this one the last shader works the distance out itself, and there is no texture.

**The glass.** The page is drawn to the screen as always, and when it's the bar's turn, one shader runs
over its area. For each pixel it bends the look, reads the copy, blurs, colors and adds light.
[Inside the shader](inside/shader) takes it apart.

## Why not the last frame

There is a much simpler design. Keep a picture of the last frame, and let the glass read that. No plan,
no second drawing, no gap to find. In a page at rest it can't be told apart.

Then somebody scrolls. At 2000 points a second and 120 frames, the page moves 17 points a frame. The text
in the glass stands 17 points behind the text beside it, and the rim, which is there to join the two,
shows a tear. What was glass is now a small screen with a delay.

So one rule stands above all savings here: what the glass shows is never a frame late. Pictures from
earlier frames are used a lot, but each one is checked against the layers of this frame first.

One case is left out. Glass inside a `CompositedTransformFollower` moves with its leader in the same frame.
But if the leader's move also changes how the glass has to be drawn, that is known only after paint, and
the new drawing comes a frame later.

## The first frame and the quiet ones

Shaders take a moment to load. Until they have, glass is drawn as [fake glass](inside/fake-glass).
Await `precacheLiquidGlass` before `runApp` and that gap is closed. With `warmUp: true` it also builds the
GPU's side of the shaders, which the first frame with glass would otherwise wait for. The system keeps
those on disk, so this spares the first launch after an install, and costs a little on every launch.

At the other end is the page that rests. A frame that isn't asked for costs nothing, and glass never asks
for one: the renderer has no ticker and no animation of its own. If something else on the page moves,
glass that stayed the same for 64 ms or more can be kept as a finished picture, and its shader doesn't run.

You can watch all this from your own app. Set `debugPrintLiquidGlassFrameReports` in a debug build, and
each frame says what its glass read and in how many passes. [The frame report](renderer/frame-report)
explains the lines.
