---
title: Keeping it fast
words: slow, slow scroll, battery, heat, dropped frames, stutter, frame rate, 120 hz
---

# Keeping it fast

Find out why a page with glass drops frames, draw it flat where the phone is too slow, and build pages that stay fast.

## It is slow now

Jank, lag, a low fps, dropped frames: they all look alike on the screen, and glass is one cause of
several. Look at what the glass does before you change anything.

1. Run a profile build on the slowest phone you support: `flutter run --profile`. A debug build, a
   simulator and a desktop say little about it.
2. Put a `LiquidGlassReportOverlay` around the page, as in [the demo below](#what-the-overlay-looks-like),
   and scroll until it stutters.
3. Read the box it draws.

These are the lines to look at, here from a list that scrolls under three round glass buttons:

```text wrap
view 0 frame 8  reads 2  passes 6/24  images 0  backdrop 0  walk 321us  compile 59us  emit 227us
work levels: passes 4  pixels 344132  reads 546599
R0 scene  nesting 0  2 glass  431x117  passes 3  changed
R1 scene  nesting 0  1 glass  117x117  passes 3  changed
```

- `reads` is how many areas of the page the glass took. One for each cluster of glass is right.
- `passes` is how many steps the GPU took for it. The number behind the slash is how many a frame may take
  before the library starts holding pictures of what lies under the glass.
- `backdrop` is how many of the reads took the whole screen. It should be 0.
- `work levels` ends in the number of pixels read to blur them, most of what glass reads.
- Each `R` line is one read, with its size in points.

| You see | It means | What to do |
| --- | --- | --- |
| `backdrop` above 0 | Some glass reads the whole screen in every frame. The log of a debug build says which, and why | [Replace that layer, or move the glass off it](#mind-what-lies-under-glass) |
| About as many `reads` as rows on the screen | The glass of each row blurs its own piece of the page | [Make the rows flat, or let them share a read](#keep-glass-for-what-floats) |
| An `R` line about as large as the screen | One layer of glass spans far more than its shapes cover | [Give each cluster a container of its own](#put-neighbors-in-one-container) |
| Numbers that keep changing while nobody touches the page | Something keeps drawing | [Stop the animation, or put a boundary around it](#stop-what-nobody-sees) |
| Few passes, and it still stutters or the phone gets warm | The time goes into your `build` methods | [Rebuild only what shows the value](#dont-rebuild-the-page-under-a-finger) |
| A hitch at the first glass and never again | The GPU's programs are being built | [Warm them up before `runApp`](#the-first-glass) |
| None of these, and the phone is a slow one | It is too much glass for this GPU | [Draw it flat there](#draw-it-flat-on-a-slow-phone) |

The box updates every 30 frames and stands still when the screen does. Take it away before you time frames
in DevTools, because the reports cost a little too. There, late frames on the UI thread are mostly widgets
being built, and late ones on the raster thread are drawing.

### What the overlay looks like

*Recording: A list of photos scrolls under a navigation bar and a toolbar. A dark box over it counts what the glass of each frame read and how many passes it took.*

```dart
Widget build(BuildContext context) => LiquidGlassReportOverlay(
  alignment: const Alignment(0, 0.72),
  child: GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Roll 12'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          onPressed: () {},
        ),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.trash),
          semanticLabel: 'Delete',
          onPressed: () {},
        ),
      ],
    ),
    child: const GlassContentScroll(child: Frames()),
  ),
);
```

To read the numbers in the console, set `debugPrintLiquidGlassFrameReports` to true.
[Frame reports](renderer/frame-report) goes through every line and shows how to listen to them in code.

## Draw it flat on a slow phone

The library picks its glass by the kind of GPU and measures no speed. Every Android phone with a working
Vulkan driver gets full glass, a cheap one as much as a flagship, and so does every iPhone and iPad from the
A13 on. Fake glass takes over on Android without Vulkan, on older iPhones, on the web, and while iOS 27
asks apps to save resources. [Renderers](guide/renderers#how-the-adaptive-renderer-decides) has the whole
table.

Fake glass is no way out for a slow phone. It leaves out the shader that bends, and still reads and blurs the
page. `FlatGlassRenderer` reads nothing. It draws the same controls on translucent fills, and they work as
before. Put it around the one list that is too much, and the bars above stay glass:

```dart
const GlassRendererScope(renderer: FlatGlassRenderer(), child: Inbox())
```

Or give it to the whole app on the phones you know are slow, from a list of models or a switch in your
settings. It can change while the app runs:

```dart
Widget withGlass(Widget app, {required bool slowPhone}) => GlassScope(
  renderer: slowPhone
      ? const FlatGlassRenderer()
      : const AdaptiveGlassRenderer(),
  child: app,
);
```

## What you pay for

To show what lies behind it, glass has the GPU draw that part of the page once more into a copy, blur the
copy and read it. Each of those steps is a **pass**, and passes are most of what glass costs. Bending, light
and color are the smaller part. Two things follow:

- **A frame that nobody draws costs nothing.** You pay while something moves: a scroll, a finger, an
  animation.
- **What counts is how many areas are read, and how large they are.** Five buttons in one bar read their
  background once. Four buttons in four corners read four areas.

This is what one widget takes on a phone's page, in passes for its most expensive frame. At rest is the
frame that first draws it, and in use means under a finger, or open:

| | At rest | In use |
| --- | --- | --- |
| `GlassButton` | 3 | 3 |
| `GlassButton.gray` | 0 | 0 |
| `GlassNavigationBar`, `GlassToolbar`, `GlassTabBar` | 3 | 3 |
| `GlassSwitch`, `GlassSlider` | 0 | 3 |
| `GlassSegmentedControl` | 0 | 1 |
| `GlassListRow`, `GlassTextField`, `GlassDatePicker`, `GlassStepper`, `GlassBadge` | 0 | 0 |
| A menu, an alert or a sheet | - | 3 |

A whole page with a navigation bar and a tab bar over a long list takes 6 at rest and 7 while it
scrolls. The numbers are counts, not times, and a test of the package holds them.

For a sense of time: on one Pixel 6a, blurring took 0.6 to 0.8 ms of GPU time on average for every million
pixels it read, with single steps of the benchmark from 0.2 to 2 ms. The gallery's photo list, scrolling
under its bars, reads 1.2 million a frame there. That makes 0.7 to 1 ms, of the 16.7 ms a 60 Hz screen gives.

## Keep glass for what floats

Bars, a button over a map, a player at the bottom: glass belongs to the layer above the content. In
the content itself use the flat kinds of the same widgets. `GlassButton.gray`, `GlassButton.tinted`
and `GlassButton.plain` press and look at home beside the glass ones, and take no pass.

Glass in the rows of a list depends on what it shows. In the library's benchmark, counted at a Pixel 6a's
1080 x 2400 pixels, these scroll by with this much glass drawn in a frame:

| The page | Pixels of glass |
| --- | --- |
| A list of photos, with glass only in the bars | 0.6 million |
| A feed of photo cards, each with a glass caption and a glass button on its photo | 0.7 million |
| A chat with a glass message and a glass button in each row, over a photo that stands still | 2 million |

In the feed the photo scrolls along with the glass on it, so the glass shows what it showed a frame ago and is
moved instead of drawn. That takes a page of one color, such as a `GlassPageScaffold` has, and a list inside a
`GlassContentScroll`, which scrolls by whole pixels. Any other list needs
[`WholePixelScrollPhysics`](motion/scroll#scroll-by-whole-pixels).

In the chat every message slides over a new part of the photo, and all of them are drawn anew in every frame.
That is the one to avoid. Give the page a color, or use a `GlassListSection`, whose cells are opaque.

If a design needs glass like that, let the rows share one read. They do so by themselves while an
avatar or a title lies beside the glass and not under it. A `CustomPaint` beside it, or a `Material` with an
elevation such as a `Card`, needs a `RepaintBoundary` around it, because the library can't tell how far it
draws. [Let list rows share a read](renderer/composer#let-list-rows-share-a-read) has the details.

## Put neighbors in one container

Glass parts that belong together go into one `GlassContainer`, or into a bar, whose items share its
glass already:

```dart
GlassContainer(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      for (final tool in tools) GlassIsland(id: tool, child: ToolButton(tool)),
    ],
  ),
)
```

They are then one layer of glass, drawn together. Separate buttons side by side share what they read too,
but each stays a layer of its own. A layer reads one rectangle around all of its shapes, so make a container
for each cluster, and never one over the whole screen for two buttons in opposite corners.

Moving the container as a whole is cheap. Islands that move against each other while they are fused have
their common outline worked out again in every frame, which is fine for a morph and wasteful for an endless
animation.

## Don't rebuild the page under a finger

The passes are the GPU's half. The other half is your `build` methods, and it is where apps lose the
most. A `setState` at the top of a page, called from a slider's `onChanged`, builds the page in every
frame of the drag. On a Pixel 6a a page that built 1300 widgets a frame during a drag drew about 400
mW more than the same page building 190.

Keep a value that moves in a `ValueNotifier`, and let only what shows it listen:

```dart
class _LampPageState extends State<LampPage> {
  final _level = ValueNotifier(0.4);

  @override
  void dispose() {
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      const LampPicture(),
      ValueListenableBuilder(
        valueListenable: _level,
        builder: (context, level, _) => GlassSlider(
          value: level,
          semanticLabel: 'Brightness',
          onChanged: (level) => _level.value = level,
        ),
      ),
    ],
  );
}
```

A debug build finds this for you. When new values of a control have built eight or more other controls
again in 60 frames, the log names the control and what it rebuilt. Set `debugWarnWastedFrames` to false
to turn that off.

## Stop what nobody sees

An animation that never ends asks for frames as long as it is in the tree, and each frame draws the
whole screen, glass included. Put a `VisibleTickerMode` above the widget that holds the controller. It
pauses the animation while it is scrolled away or covered by another page:

```dart
const VisibleTickerMode(child: PulsingDot())
```

Put a `RepaintBoundary` around what repaints by itself, such as a level meter. Without one its repaint is
the whole page's, and every bar over the page reads it again.

## Mind what lies under glass

Some layers can't be copied, and glass over them falls back to reading the screen, a pass over all
of it in every frame:

- a platform view, such as a native map or a web view
- a Flutter `BackdropFilter`, which `LiquidGlassBackdropFilter` replaces. Glass inside one reads the
  screen too
- a layer class of your own or of another package, until `LiquidGlassUnderlay.registerLayer` teaches
  the library to copy it

Glass that is itself rotated, skewed or mirrored reads the screen as well.

A video under glass is copied, but again for every frame it plays. Keep the bars over it small. Glass
elsewhere on the page isn't drawn along with it: it keeps its image while the video plays.

An `Opacity` over glass is fine for a short fade. One that stays part way, as over a dimmed button, makes the
glass draw a new image of the page in every frame that moves under it. A disabled `GlassButton` dims
its label and needs no `Opacity`. For glass of your own, `LiquidGlassVisibility` of the renderer fades the
glass and its content without that image.

A debug build names glass that has read the screen for 60 frames in a row, or has drawn such an image
for as long, with the reason and a way out. `debugWarnLiquidGlassBackdropReads`, in the renderer's
`composer.dart`, switches the message off.

## The first glass

Full glass needs its shaders loaded, and the first glass on screen draws as fake glass until they are.
Wait for `precacheGlass` before `runApp`, and they are there [from the first
frame](guide/renderers#load-it-before-the-first-frame). The GPU's programs are still built the first time
they draw, which a slower Android phone shows as a hitch. `precacheGlass(warmUp: true)` builds them ahead too.
The system keeps them on disk, so that spares the first launch after an install and makes every launch
draw a little more before its first frame. It is off by default.

## Hold it in a test

A test catches the two common mistakes, a page that never comes to rest and a drag that builds too much:
[Hold what a frame costs](testing/motion#hold-what-a-frame-costs). It can also
[count the reads and passes](renderer/frame-report#hold-it-in-a-test) of a page.

## What the library does by itself

Under a `GlassScope`, pieces of glass that lie close together share one copy, whichever widgets they belong
to. On a Pixel 6a the four scenes measured took [43 to 70 percent less GPU time](renderer/composer) this way
than with every piece reading the screen for itself, as Flutter's `BackdropFilter` does. A bar over a page
that stands still is shown from an image of itself. When a `GlassPageScaffold`, a tab or a sheet slides, the
glass on it is moved along and not drawn again. `GlassActivityIndicator` and the refresh control stop when
they scroll out of view.

For glass you draw with the renderer itself, [its performance page](renderer/performance) goes
deeper, and [the composer](renderer/composer) explains how copies are shared.
