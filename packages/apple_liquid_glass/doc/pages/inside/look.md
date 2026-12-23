---
title: The look and its laws
---

# The look and its laws

A menu and a button wear the same glass and look different. How a look works out from a size, which numbers it sets, and why no shape may ask its neighbors.

Put an iOS 27 button next to an iOS 27 menu. Through the button you can read what is behind it. Through
the menu you see a soft field of color. Both are the same material, regular glass, with no setting that
differs.

What differs is the size.

*Live glass on the page: A long pane of regular glass over large text. At 44 points high the text shows clearly, at 200 it dissolves*

One setting, one slider. Pull the height from a button's to a panel's.

You can see why it has to be so. A button covers a word, and a wide blur would leave a smudge there. A
menu covers a paragraph, and has lines of its own to be read on top of it.

## A look is a function

The renderer keeps this in one place. The look behind `LiquidGlassSettings.ios27Regular` is a function.
You give it the shorter side of a shape and the state of the system, and it returns a recipe: about forty
numbers the shader draws with.

- **The blur** and how it changes from the rim to the middle.
- **The haze**, a very wide blur mixed in over the other one. The system's Liquid Glass slider turns it
  up.
- **The face**, which narrows the range of brightness so that text stays readable.
- **The veil**, which calms a large pane. On light glass it pulls the bright parts toward white, on dark
  glass the dark parts toward a dim grey.
- **The edge**: the highlight, the ring of shadow inside it and the thin dark line outside.

The look also answers two questions beside the recipe: how a tint colors this glass, and what shadow it
casts on the page. The bend is no part of it. That comes from the settings, and
[the shader](inside/shader) caps it by the size.

The shader knows none of the reasons. It gets values, and draws whatever they say. That is why
`LiquidGlassSettings.custom` needs no shader of its own, and why everything that is iOS about the glass
lives in Dart, where a test can check it without drawing a pixel.

## From 64 to 160 points

Two sizes frame everything. Glass whose shorter side is up to 64 points is a control. From 160 points
on it is a panel. In between, the blur, the veil and the shadow move in a straight line from the one to
the other.

It's the shorter side that counts, since a tab bar as wide as the screen is still a thin strip. And the
straight lines matter more than the ends. A sheet you drag open or a button that grows into a menu
passes through every size on the way, and at no point may it switch.

Two numbers have a pace of their own. How dark a dark panel makes white is settled by 104 points. And from
96 points on, the highlight wraps farther around the corners, from 80 degrees to 90 on each side. The last
3 of those degrees come at once, at 160 points. That step is too small to notice, and it buys something:
past it nothing in the recipe depends on the size any more, so a sheet that grows from half the screen to
all of it keeps one recipe on the way.

## The slider has a bend in the middle

iOS 27 lets people choose how tinted glass is, on a slider from clear to tinted. You could expect one
line from one end to the other. The haze does cover regular glass that way. The rest changes its pace at the
tick in the middle: the dark fill of dark glass only starts there, and the white fill of light glass is at
20 % there and at 50 % by the end.

*Live glass on the page: A panel of glass over a city at night turns from nearly clear to milky as the slider moves*

Clear glass shows the bend best. Up to the middle it only blurs a little, by a sigma of at most 1.5
points. Past the middle its haze begins, and at the end of the slider the haze covers everything.

The renderer rounds the position to twentieths, as measured on iOS, where the slider also moves in
steps.

## What the system can ask for

Two switches in the accessibility settings change the recipe, and neither adds a special case to the
shader.

*Live glass on the page: A panel over large text. With Reduce Transparency the text behind it is gone, with Increase Contrast the face is lighter*

Reduce Transparency doesn't turn glass into a flat box. The blur in the middle of a panel gets more than
ten times as wide, and in light mode black is lifted to 90 %. What is left of the page is a hint of its
color. The bend at the rim goes away too. Increase Contrast keeps the blur and changes the face: less
color, and on light regular glass a white of at least 45 % over it.

[The theme](renderer/theme) hands both to the glass below it. Light or dark and Increase Contrast it reads
from `MediaQuery`. Flutter reports neither the slider nor Reduce Transparency, so those two you pass to
`LiquidGlassTheme` yourself. Until you do, glass is drawn with the slider at 0 and Reduce Transparency
off. In an app built on `apple_liquid_glass`, `GlassScope` does all of it for you.

## No shape asks its neighbors

Several pieces of glass can share one layer, and in version `1.0.0-dev.1` they shared one size as well.
The look was worked out once for the layer, and every shape in it wore that.

That seems harmless until something moves. Put a 40-point button next to a card of 140 points and the
card wears a button's face. Now let the card fade out. In fake glass a fading shape is drawn by a filter
of its own, so at one percent of the fade the card was suddenly alone, wore its own face, and its color
jumped.

So each shape now gets its own recipe, by its own size, whatever stands beside it.

*Live glass on the page: Three panes in a row, a button, a card and a panel. The larger the pane, the lighter its face and the stronger its shadow*

One layer, three sizes. The veil and the shadow grow from pane to pane, wherever you drag them.

There are three exceptions. The first two are about cost.

- A layer reads one copy of the backdrop, so its shapes share the blur of the smallest one, as the three
  above do. A shape that must blur by its own size goes into a layer of its own.
- A layer shades three recipes at most. If more sizes meet in it, the rest take the nearest of the
  three. All sizes from 160 points up count as one, and all up to 64 as another.
- Shapes that fuse in a `LiquidGlassBlendGroup` have one rim between them, so they share one bend, sized
  for the smallest of the group.

A test holds the rule. It draws the same pill beside a smaller one, one percent into a fade, and alone,
and compares the pixels.

## Your own look

`LiquidGlassSettings.custom` takes any recipe model with any bend, blur and shadow, and
`LiquidGlassColorModel.direct` leaves the recipes behind altogether: a handful of numbers that stay
the same at every size. That is the right start for a style that isn't iOS. For how the numbers of iOS
were found, see [Measured on an iPhone](inside/measured).
