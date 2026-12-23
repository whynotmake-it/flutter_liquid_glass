---
title: Reading what lies behind
---

# Reading what lies behind

Why a look at the backdrop is the most expensive thing glass does, and how the renderer replaces it with small copies, shares them and plans it all in one function.

To bend and blur what lies behind it, glass has to know what lies behind it. On a GPU that is a harder
question than it sounds, because a frame is drawn into a picture nobody can read yet.

A pass draws into a target. While it runs, no shader can look at that target. Flutter's `BackdropFilter`
gets around this in the direct way. It ends the pass, reads what was drawn so far, and starts a new one
on top.

## What one look costs

The first backdrop read in a frame has a price of its own: Impeller can't draw to the screen any more,
so the whole frame goes to memory first and gets copied over at the end. After that, each read splits
the frame once more.

A phone's GPU is built to avoid exactly this. It works on the screen in small tiles that fit into fast
memory on the chip, and what makes it efficient is that a finished tile leaves that memory once. Every
split sends all the tiles out to main memory and brings them all back.

So the cost has little to do with the glass. A round button of 44 points makes the GPU move a whole
screen. Six buttons move it six times, unless they share one read in a `BackdropGroup`, which works only
where none of them lies over another.

## Draw it twice instead

There is another way to know what lies behind a button. Whoever drew the page knows, and can draw it
again.

Flutter keeps a frame as a tree of layers, and a layer is a list of recorded drawing commands.
The renderer walks the tree, finds the layers under the glass, and has them drawn a second time into a
small texture, cut to the piece the glass will look at. That is a copy. The glass reads it like any
image, and the frame itself runs in one pass, straight to the screen.

Drawing something twice sounds like a step back. Two things make it cheap. The copy covers only the
glass and a margin around it, for a bar a few percent of the screen. And blurred glass needs no sharp copy,
so it is drawn at a half or a quarter of the size.

The levels of [the shader's blur](inside/shader#blur-it-doesnt-do) lie in the same texture, under the
copy. For every kind of iOS 27 glass that blurs they take two short passes, however wide the blur is.

On a Pixel 6a the four scenes measured took 43 to 70 % less GPU time with copies than with backdrop reads.
Copies are off until you call `installLiquidGlassComposer`, as [the composer page](renderer/composer)
shows. `apple_liquid_glass` calls it for you.

## Sharing a copy

A toolbar with three buttons doesn't need three copies. One that covers all of them costs a little more
area and saves two passes. Twelve buttons scattered over a page are a harder case, because a common copy
is mostly page nobody looks at.

The renderer decides with one sum. It counts the pixels a common copy adds over the separate ones, adds
three sevenths of the empty area between the glass, in pixels of the screen, and compares that with the
price of one more read.

The numbers were measured once, on a Pixel 6a. A read took 0.121 ms of GPU time and a
million copied pixels 0.35 ms, which puts a read at 346 thousand pixels. It's a rule for when to join,
and nothing in it predicts the time of a frame.

Cleverer groupings were tried. One joined the closest pieces first. Another let a copy span any amount of
empty area for free. On the phone, while a menu opened, each took about 30 % more GPU work than the plain
rule, give or take 10: go through the glass in the order it is painted, and let each piece join the latest
copy it fits in.

Sharing has one cost the sum doesn't see. When something changes under one piece, all glass on the copy is
drawn again, so a button that shares with glass over a video would be drawn in every frame, though
nothing under it moves. When one piece has
changed for 30 frames while another stood, the two part, and the one that stands can be kept.

## Rent or buy

A page at rest gives the same copy every frame. Then it pays to keep it as an image and skip the drawing.
But an image isn't free: it needs a render of its own, 0.9 ms on that phone, as much as seven reads. If
the page moves in the next frame, all of it was wasted.

Nobody can know whether the page will move. It's the question of whether to rent skis or buy them when
you don't know how often you'll go, and it has a known answer: rent until you have paid the price of a
pair, then buy. You never spend more than twice what someone who knew the future would.

Glass does the same. It counts what each frame's copy costs, and buys the image after as many quiet
frames as add up to its price. If an image turns out a bad buy, the next wait is twice as long, up to 64
times. That goes past the known answer, for pages that stop and start again and again.

Glass that holds still itself goes one step further. Once it has stayed the same for at least 64 ms, and
long enough to pay for it, it is kept as a finished picture, and its shader doesn't run at all.

## The plan is a function

All these decisions touch each other. Glass on glass needs the lower one in its copy. A copy that is
shared can't be cut by two different clips. A frame may take at most 24 passes before copies move to
images. Decided one by one, inside each widget, they would depend on who was asked first.

So each piece of glass only states facts: where it is, what it reads, how much it blurs, whether it
moved. One function takes all the facts of a frame and returns the whole plan.

```text
plan(scene, what is held from before, policy, frame) -> reads, and what to keep
```

It draws nothing and remembers nothing. The same facts always give the same plan. That buys three things:

- **Tests without a GPU.** A test writes down a page of glass as plain values and checks the plan.
- **Frames that skip it.** If no fact changed, the last plan still stands, and the frame pays only for
  asking.
- **An answer to "why".** The function can say why two pieces of glass didn't share, and
  [the frame report](renderer/frame-report) prints it: `costs more together: 41200 px`.

A table of numbers keeps the plan honest. A test plays the scenes of the example app's benchmark frame by
frame, at the size of a Pixel 6a's screen, and writes down the passes and pixels their glass took. In the
scrolling photo page, the copies of a frame come to 141 thousand pixels on average, 5 % of that screen.
When a change makes a scene cost more, the table's diff shows it in review, before anyone holds a phone.

## What a copy can't know

A list of drawing commands doesn't say what it hides. If a page fills the screen with white, the layers
under it can't be seen, but nothing in the recording says so, and the copy draws them all the same.

The page itself knows. A `LiquidGlassGroundLayer` is a fill that says it's opaque, and the pages, tabs and
sheets of `apple_liquid_glass` lie on one. Glass over it then reads nothing from below. And a page that
slides by whole pixels can carry its glass along as it was drawn, since everything the glass shows moves
with it. In the example app, swiping back from one page of menu buttons to another takes 5 passes a frame.
With the glass drawn anew it took at least 21.

A list of commands doesn't say where it draws either. All it has are bounds, and those are the size of the
`RepaintBoundary` it was recorded in. They are wrong in both directions:

- **Too large.** An avatar beside a glass card has the bounds of the whole row, so it seems to lie under the
  card. Then no two rows of a chat could share a copy.
- **Too small.** A badge hung over the corner of a card, or a wide shadow, is drawn past the bounds. A copy that
  trusts them leaves it out.

The render objects know better, so the renderer asks them. Each says what it paints and where, up to the
nearest `RepaintBoundary`. In a benchmark that scrolls rows of an avatar beside a glass card, a frame takes 9
passes that way, and 24 with a copy for each row. Where an answer can't be trusted, as from a `CustomPaint`,
the renderer takes the safe side and [the row gets its own copy](renderer/composer#let-list-rows-share-a-read).

**Where copies end** Some content can't be drawn twice, such as a platform view or another `BackdropFilter`. Glass over it, or
inside such a filter, reads the backdrop, as it would without copies. So does glass that is rotated or
skewed. After 60 such frames in a row, a debug build names the glass once in the log, with the reason. A
video can be drawn twice, but its copy is new in every frame and never kept.

## One pixel off

A copy that is almost right looks broken. For a while, faded text under a moving lens twitched on the
Pixel 6a. For about 50 frames in 12 seconds, all of it stood one pixel of the copy aside.

Impeller places a layer inside another by rounding the distance between them down to a whole pixel. Here
that distance was a whole number already, in theory. In practice it went through a few additions of
32-bit numbers, and sometimes came out as 99.99999, which rounds down to 99.

The fix was to stop aiming at the edge. The layers of a copy are placed 1/32 of a pixel above and left of
whole pixels, where rounding down always gives the same answer, and the twitch was gone. If you round a
computed number down, keep it away from the places where a small error changes the answer.
