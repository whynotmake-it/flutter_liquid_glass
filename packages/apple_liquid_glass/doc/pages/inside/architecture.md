---
title: Libraries and layers
---

# Libraries and layers

What is in each package, which way the imports run, and the tests that keep it so.

export const highlights = [['a', apple], ['r', renderer]]
  .flatMap(([pkg, table]) =>
    Object.entries(table).map(([name, uses]) => {
      const lit = uses.map((used) => `.map:has(#${key(pkg, name)}:is(:hover, :focus)) #${key(pkg, used)}`);
      return lit.length ? `${lit.join(',')} { border-color: var(--edge); background: var(--edge-wash); }` : '';
    }),
  )
  .join('\n');

`liquid_glass_renderer` draws the glass, `apple_liquid_glass` builds the controls on it, and
`apple_liquid_glass_test` tests apps built on both. Read this page when you want to know which import
to take, or before you change the packages.

In the first two, every folder of `lib/src/` is one library. A library may import the ones below it
that its row of a table names, and a test reads every import and compares.

  
    apple_liquid_glass
    
      <Lib pkg="a" name="widgets">Controls, bars, lists, text, pages and presentations, as iOS draws them</Lib>
      
        <Lib pkg="a" name="raw">What each control does under a finger, with a builder for its look</Lib>
        
          <Lib pkg="a" name="liquid">The renderers, and the scope that picks one</Lib>
          <Lib pkg="a" name="surfaces">A body of glass, and containers that fuse them</Lib>
        
      
      <Lib pkg="a" name="motion_laws">How each iOS control moves, as classes without a widget</Lib>
      <Lib pkg="a" name="foundation">Colors, type, traits, the window, the platform's settings</Lib>
      
        <Lib pkg="a" name="motion/animation">Springs, values, the clock</Lib>
        <Lib pkg="a" name="motion/input">Gestures as logic</Lib>
        <Lib pkg="a" name="motion/widgets">Both, bound to the tree</Lib>
        <Lib pkg="a" name="motion/presentation">Overlays</Lib>
      
    
  
  
    liquid_glass_renderer
    
      
        <Lib pkg="r" name="widgets">Glass, layers and themes in the tree</Lib>
        <Lib pkg="r" name="composer">Copies of what lies under glass, shared among reads</Lib>
      
      
        <Lib pkg="r" name="rendering">Render objects, layers, shaders' inputs</Lib>
        <Lib pkg="r" name="plan">Which glass reads what, as a pure function</Lib>
        <Lib pkg="r" name="ios27">The look of iOS 27 glass at each size</Lib>
      
      <Lib pkg="r" name="painting">Shapes, settings and colors: values that draw nothing</Lib>
    
  
  Flutter, Impeller and Flutter GPU

Point at a library, or tab to it, and the ones it may import light up. Of the four
motion libraries each may import the ones before it. The build reads the imports from the two tests,
so they cannot fall behind the code.

## Which library to import

One import is enough for an app: `package:apple_liquid_glass/apple_liquid_glass.dart` exports the
widgets and what you need to theme, place and move them. The rest are for closer work:

| Import | When |
| --- | --- |
| `apple_liquid_glass/motion.dart` | A control or an overlay of your own that moves as these do. The four parts can be imported alone |
| `apple_liquid_glass/motion_laws.dart` | The measured laws, to run the switch's or the sheet's motion under a widget of yours |
| `apple_liquid_glass/raw.dart`, `surfaces.dart`, `foundation.dart` | One layer, for a design system that shares the behavior and brings its own look |
| `apple_liquid_glass/motion/testing.dart` | A clock a test moves, a recorder of haptics |
| `liquid_glass_renderer/liquid_glass_renderer.dart` | Glass alone, without the controls |
| `liquid_glass_renderer/composer.dart` | The composer, which copies what lies under glass so that several glasses share one read. `apple_liquid_glass` installs it for you. An app on the renderer alone installs it from here |
| `apple_liquid_glass_test/apple_liquid_glass_test.dart` | Widget tests |

The other libraries of the map have a file named after them too, all but `plan` and `ios27`. Those two
are the renderer's own business, and their names can change in any release.

## Why the order is this one

**One library draws liquid glass.** In `apple_liquid_glass` that is `liquid`. Everything else asks a
`GlassRenderer` for its surfaces, so a `GlassRendererScope` swaps liquid glass for fake or flat below
any widget, and a test runs without a GPU.

**A core knows no surface.** `raw` holds what a slider does under a finger. It may not import
`surfaces`, so nothing in it can assume that glass is there, and `RawGlassSlider` takes any look you
build.

**The measured laws know no widget.** `motion_laws` and `motion/animation` may import neither
`widgets.dart` nor `rendering.dart`. A recording of a finger on an iPhone runs through the same class
in a plain test, without a screen.

**The widgets use the public motion API.** The glass libraries reach the motion libraries through
their public files alone. What they can build, your control can.

**What draws knows no iOS.** Rendering, the plan and the composer may not import `ios27`. They draw
whatever values the look of a glass gives them, and `widgets` is where a look of iOS is picked. Another
look is another value, with nothing to change below it.

## What the tests hold

`test/layer_rules_test.dart` in each package checks these, in every run of the package's tests:

1. Every folder of `lib/src/` is one library, opened by one file of `lib/`, which exports from its own
   folder. `plan` and `ios27` are listed as the two without a file. No file lies beside the folders.
2. A library imports the ones its row names. The table has no cycle, so neither have the imports.
3. The glass libraries reach the motion libraries through their public files, never by their sources.
4. A package depends on the packages its list names. Material and Cupertino are on no list.
5. A set of patterns occurs nowhere in `lib/`, each with the reason beside it.

The fifth is where a decision stays decided. The few files that may break a pattern are named in its
rule, or say why on the line above. Some of the patterns, for the glass libraries of
`apple_liquid_glass`:

| Pattern | Why it is out |
| --- | --- |
| `AnimationController`, `Ticker` | Motion runs on the one `MotionClock` and reaches the screen without a rebuild. The renderer animates nothing at all |
| `GestureDetector`, `Listener` | Input comes through `InputRegion`, so one place decides which control a finger belongs to |
| `BackdropFilter` | Every read of the screen goes through the renderer, which can share it |
| `is LiquidGlassRenderer` | A widget that asks who draws it cannot be drawn by anybody new |
| `MotionClock.instance` | A motion takes the clock of its place, so a subtree can run on a clock of its own in a test |
| `ValueListenableBuilder` | A render object listens to the value it draws |

A break that has to stay for now goes into `test/rules/debt.txt`, where a review sees it. The test
fails when a listed break is gone and still listed, so the file can only shrink.

The rules with all their reasons are in the tests of
<a href={sourceUrl('packages/apple_liquid_glass/test/layer_rules_test.dart')}>apple_liquid_glass</a> and
<a href={sourceUrl('packages/liquid_glass_renderer/test/layer_rules_test.dart')}>liquid_glass_renderer</a>.
A second test, `public_api_test.dart`, compares every public name and signature with a list in the
repository, so a change of the API shows in the diff that makes it.
