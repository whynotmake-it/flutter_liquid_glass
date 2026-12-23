---
title: Frame reports
names: LiquidGlassBackdropCause, LiquidGlassFrameReport, LiquidGlassFrameReportCallback, LiquidGlassFrameReports, LiquidGlassPassKind, LiquidGlassPassWork, LiquidGlassReadReport, LiquidGlassReadSource, LiquidGlassReportOverlay, debugPrintLiquidGlassFrameReports
---

# Frame reports

What the glass of a frame read, where from, why, and how many pixels it took. For finding out which glass on a screen is expensive.

*Recording: A list of colored seed trays scrolls under a glass button. A dark box at the top counts the reads and passes of the button's glass.*

```dart
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const ReportedPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassReportOverlay(
    child: Stack(
      children: [
        Seedlings(),
        Positioned(right: 20, bottom: 20, child: WaterButton()),
      ],
    ),
  );
}

class const WaterButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassLayer(
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 38),
      child: SizedBox(
        width: 190,
        height: 76,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            Icon(CupertinoIcons.drop_fill, color: Color(0xFF12472F)),
            Text(
              'Water all',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF12472F),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class const Seedlings({super.key}) extends StatelessWidget {
  static const _trays = [
    ('Tomato', Color(0xFFE4572E)),
    ('Basil', Color(0xFF3A8F4B)),
    ('Lavender', Color(0xFF8367C7)),
    ('Marigold', Color(0xFFF2A541)),
    ('Cornflower', Color(0xFF2F6FDE)),
  ];

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF1F5EE),
    child: ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 170, 20, 20),
      itemCount: 20,
      itemBuilder: (context, i) {
        final (name, color) = _trays[i % _trays.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
```

## Get a report

[The composer](renderer/composer) writes a `LiquidGlassFrameReport` for every frame that shows glass, in
debug and profile builds, while something asks for one. Without the composer there is nothing to report,
and a release build writes none. There are three ways to ask:

- **On the screen.** `LiquidGlassReportOverlay` lays the last report over its child, as above. It updates
  every 30 frames, and in a release build it is its child and nothing else.
- **In the console.** Set `debugPrintLiquidGlassFrameReports` to true and every frame prints one.
- **In code.** `LiquidGlassFrameReports.addListener` takes a `LiquidGlassFrameReportCallback` and calls it
  after each frame:

```dart
void printBackdropReads(LiquidGlassFrameReport report) {
  for (final read in report.reads) {
    if (read.backdropCause case final cause?) {
      debugPrint('${read.footprint} reads the screen: ${cause.name}');
    }
  }
}

void main() {
  installLiquidGlassComposer();
  LiquidGlassFrameReports.addListener(printBackdropReads);
  runApp(const MyApp());
}
```

`LiquidGlassFrameReports.removeListener` stops it. A report costs the frame a little time to write, so
don't leave a listener on while you measure milliseconds.

## Read one line by line

This is the report of a list that scrolls under three round buttons of 56 points, one in each of three
corners, each on a layer of its own. It was printed under `flutter test` for a view of 402 x 874 points at 3
pixels a point.

```text wrap
view 0 frame 8  reads 2  passes 6/24  images 0  backdrop 0  walk 321us  compile 59us  emit 227us
made: filters 0  pictures 0  images 0  replayed 7  repaints 0 (late 0)
work glass: passes 2  pixels 539696  reads 0
work levels: passes 4  pixels 344132  reads 546599
work copy: passes 0  pixels 134924  reads 0
R0 scene  nesting 0  2 glass  431x117  passes 3  changed
R1 scene  nesting 0  1 glass  117x117  passes 3  changed
why apart:
  TransformTrackingLayer#c3ba8(handles: 2, offset: Offset(0.0, 0.0)): costs more together: 1336906 px
```

**The first line is the summary.** Three buttons took two reads of the page, in 6 passes. A pass is one
texture the GPU draws into before it can go on. The number after the slash is the budget: a frame that
needs more moves reads into held images to get under it. No read came from an image, and none from the screen, which is the
`backdrop 0` you want to see. The three times are what the composer took on the UI thread: comparing the
layers with the last frame, planning, and drawing the plan. These are from a Mac's debug build, so look at
your own.

**`made`** is what had to be built anew. Seven layers of the page were added to the scene a second time,
for the copies. Zero filters and pictures means the glass kept its own from the frame before.

**The `work` lines** say what the passes drew, by kind: the pixels written and the texels read, with 0 where
the reads aren't counted.

- `glass` is the glass shader, one pass a read.
- `levels` are the blurred versions of a copy, two passes a read here. They are most of the reading.
- `copy` is the page drawn again. It has no pass to itself, since it is drawn on the way into the glass.

**Each `R` line is one read.** The first holds the two buttons at the top, 431 x 117 points around both.
The second is the button at the bottom. `scene` says that the layers were replayed, `changed` that they
differ from the last frame. A button of 56 points reads 117, because its blur and its color draw on
what lies around it.

**`why apart`** has a line for each decision not to share, under the name of the glass's layer. One read
for all three would cover the whole height of the screen. Even with the price of the second read taken off, that costs 1.3
million pixels more, so the bottom button reads alone.

### The same page at rest

The list stops, and something elsewhere on the screen keeps drawing frames:

```text wrap
view 0 frame 98 (as planned before)  reads 2  passes 0/24  images 2  backdrop 0  walk 121us  compile 4us  emit 1us
made: filters 0  pictures 0  images 0  replayed 0  repaints 0 (late 0)
work finished: passes 0  pixels 227744  reads 227744
R0 heldImage  nesting 0  2 glass  431x117  passes 0
R1 heldImage  nesting 0  1 glass  117x117  passes 0
```

Nothing under the glass changed, so the plan stands `as planned before`, and both reads are a `heldImage`.
The glass itself didn't change either, so it is `finished`: its shader has stopped, and each frame shows
a picture of what it drew. This is the cheapest glass gets, short of no frame at all.

### One button turned

Turn one of two buttons by a tenth of a radian and scroll again:

```text wrap
view 0 frame 8  reads 2  passes 4/24  images 0  backdrop 1  walk 267us  compile 52us  emit 146us
...
work blur: passes 3  pixels 196608  reads 0
work backdrop: passes 1  pixels 3162132  reads 0
R0 scene  nesting 0  1 glass  117x117  passes 3  changed
R1 backdrop (turned)  nesting 0  1 glass  134x134  passes 1  changed
```

Fewer passes than with three buttons, and more than three times the pixels. The `backdrop` line is one pass
over all 3.2 million pixels of the screen, for one small button. When the list rests, that line stays.

**Passes are not the whole price** Look for `backdrop` first, then at the pixels of `levels` and `glass`, and at the number of passes last.

## Find the cause

`LiquidGlassReadReport.backdropCause` says why a read took the screen:

- `turned`: Its layer is rotated, skewed or seen in perspective.
- `scaled`: Its layer is scaled in a way its effect does not follow from a copy: more than a quarter further along one axis than along the other, or at all for an image filter that is neither a frost nor a color filter, and for an app's shader.
- `blendMode`: It is an app's shader composited otherwise than over what lies under it.
- `undrawableUnder`: A layer under it that a copy cannot draw: a platform view, a backdrop filter the composer does not plan, a layer type it does not know, or a texture under glass that fades.
- `overBackdropGlass`: It lies over glass that reads the backdrop.
- `fades`: It reads only the pixel it draws and fades: a copy cannot carry its opacity, and an image of what lies under it would be drawn again every frame that changes, where the backdrop gives the same pixels.
- `offScreen`: Nothing of it is on the screen, and the scene is an image of a page that may show it all the same (`OffsetLayer.toImage`): a copy would hold nothing there.
- `copiesOff`: The composer reads no copies in this build or test.

`LiquidGlassReadReport.source` is where any read got its pixels:

- `scene`: Layers under the glass, added again to the scene this frame.
- `image`: An image drawn this frame.
- `heldImage`: An image drawn in an earlier frame, which costs one texture read.
- `backdrop`: The screen behind the glass, read as a backdrop filter does.

A read that says `image` in every frame of a scroll never gets to hold one. Look for an `Opacity` that stays part
way above the glass, and put a [`LiquidGlassVisibility`](renderer/live#let-glass-appear) in its place. An image
filter that can't be [drawn in the frame](renderer/backdrop-filters#pick-an-effect) does the same.

For the rest, `LiquidGlassFrameReport.notes` holds the lines under `why apart`. They are written for people,
and their wording changes between releases, so don't parse them. The ones worth knowing:

| Note | What it means |
| --- | --- |
| `costs more together: N px` | the pixels a shared read would cost beyond what it saves |
| `other look` | the glass blurs or bends in another way, so one read can't serve both |
| `other clip, alpha or filter` | something above one of the two clips, fades or filters it |
| `painted over after its lead` | the page paints between the two, so they don't lie over the same thing. In a list, the row may only [seem to paint under its glass](renderer/composer#let-list-rows-share-a-read) |
| `one stands while the other changes` | one of the two has changed for 30 frames, as over a video, and the other keeps its image by reading alone |
| `overlaps` | glass over glass, which has to read after the one below it |
| `never joins: ...` | this glass always reads alone, and the note says why |
| a layer type with `(unregistered)` | [teach the composer](renderer/composer#teach-it-a-layer-of-yours) that layer |

## Compare two builds

`LiquidGlassFrameReport.work` is the part to compare. It counts work and no time, so it is the same
from run to run, and a change that makes glass dearer shows as a larger number before anyone gets out a
phone. That holds for two builds of one screen. Two different screens with equal counts can take different
times.

To turn counts into a feeling for time: in the benchmark app of `apple_liquid_glass`, on a Pixel 6a, a million
texels read by the `levels` passes took 0.6 to 0.8 ms of GPU time on average. Its single scenes ran from 0.2
to 2 ms.

The kinds of pass, as `work` counts them:

- `copy`: The layers under glass drawn again into a copy, or into an image.
- `levels`: The blur and fill levels a copy carries beside it: up to three passes, one that averages the copy into its finer levels, one into the coarser levels and the fill levels, and one between for fill levels read as rows.
- `frost`: A frost drawn into a copy at its own pixels.
- `blur`: Impeller's blur of a copy that has no room for its levels, or of an image.
- `halving`: A layer that halves a copy into a coarser one.
- `glass`: The glass shader, or a filter's own pass, drawing what a read holds: a copy, an image or the backdrop.
- `finished`: Glass that draws the same frame after frame, shown from an image of what its shader drew: no pass of its own, and one texel a pixel.
- `backdrop`: A read of the backdrop: Impeller ends the pass the glass draws into and starts it again over what it drew, once for each backdrop the reads of a frame share. Counted over the view.

Each kind maps to a `LiquidGlassPassWork`, and two of those add up with `+`:

- `passes`: `int`. How many passes, each an offscreen target.
- `pixels`: `int`. The pixels they wrote, in the pixels of the targets they drew into.
- `reads`: `int`. The texels they read; a bilinear read between two texels counts once. Left at 0 where a pass's reads are not counted: the glass shader's and Impeller's blur's, which a frame's pixels stand for.

## Hold it in a test

Once a screen is cheap, a test can keep it so. `flutter test` reads the screen by default, so the test asks for
copies first:

```dart
testWidgets('the list scrolls under one read', (tester) async {
  debugLiquidGlassReadsCopies = true;
  addTearDown(() => debugLiquidGlassReadsCopies = false);
  installLiquidGlassComposer();
  await tester.runAsync(precacheLiquidGlass);

  final reports = <LiquidGlassFrameReport>[];
  LiquidGlassFrameReports.addListener(reports.add);
  addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));

  await tester.pumpWidget(const MyApp());
  await tester.drag(find.byType(ListView), const Offset(0, -200));
  await tester.pump();

  expect(reports.last.reads, hasLength(1));
  expect(reports.last.backdropReads, 0);
  expect(reports.last.passes, lessThanOrEqualTo(3));
});
```

Run it with `--enable-impeller --enable-flutter-gpu`, since [full glass needs both](renderer/fake-glass#in-tests).

## Reference

### `LiquidGlassFrameReport`

- `viewId`: `int`. The id of the view the report is of (`FlutterView.viewId`).
- `frame`: `int`. The composer's frame count for its view.
- `planned`: `bool`. Whether the frame planned; a frame nothing changed in stands on the last plan and takes only the `walkDuration`.
- `reads`: `List<LiquidGlassReadReport>`. The frame's reads in paint order.
- `passBudget`: `int`. The passes a frame may issue before reads move to images.
- `passes`: `int`. The passes the frame takes, each an offscreen target.
- `walkDuration`: `Duration`. Time spent comparing the layer tree with the last frame's.
- `compileDuration`: `Duration`. Time spent deciding the plan.
- `emitDuration`: `Duration`. Time spent drawing the plan into layers and images.
- `filtersBuilt`: `int`. Image filters made in the frame.
- `picturesRecorded`: `int`. Pictures recorded for glass in the frame.
- `imagesDrawn`: `int`. Images drawn for reads in the frame.
- `layersReplayed`: `int`. Layers reads added again to the scene in the frame.
- `repaintsAsked`: `int`. Repaints the composer asked for in the frame.
- `lateRepaints`: `int`. Those of `repaintsAsked` that land in the next frame.
- `work`: `Map<LiquidGlassPassKind, LiquidGlassPassWork>`. What the passes of the frame's glass drew, by kind: the passes, the pixels they wrote and the texels they read, what a frame's GPU time follows. It holds what the view's glass and filters draw every frame the scene holds them, whether the frame added them again or kept them, and the images the frame drew, across every view as `filtersBuilt` counts them. Glass that paints its own read of the backdrop, outside a slot the composer fills, is not counted.
- `notes`: `List<String>`. Why glass stays apart or reads the backdrop, a line of text for each decision, for a reader: the wording follows the plan and is no API.
- `backdropReads`: `int`. How many reads take the screen behind the glass.
- `imageReads`: `int`. How many reads draw from an image.

### `LiquidGlassReadReport`

- `source`: `LiquidGlassReadSource`. Where its backdrop came from.
- `backdropCause`: `LiquidGlassBackdropCause?`. Why it reads the screen behind its glass, where its `source` is `LiquidGlassReadSource.backdrop`, else null.
- `nesting`: `int`. How deep it nests reads: zero over pictures alone, else one more than the deepest read it nests.
- `glassCount`: `int`. How many glass surfaces draw from it.
- `hasBand`: `bool`. Whether a scroll edge draws from it too.
- `footprint`: `Rect`. What it holds of what lies under the glass, in logical pixels.
- `passes`: `int`. The passes of the frame it takes, each an offscreen target.
- `changed`: `bool`. Whether what it holds differs from the last frame.

- LiquidGlassBackdropCause: Why a read takes the screen behind its glass, as a backdrop filter does, rather than a copy of what lies under it: on Impeller the frame goes offscreen for it, a pass over the whole screen, every frame it shows.
- LiquidGlassFrameReport: What the plan decided for one frame and what the frame cost.
- LiquidGlassFrameReportCallback: Signature of a callback that takes a frame's `LiquidGlassFrameReport`.
- LiquidGlassFrameReports: The reports of the frames that draw glass.
- LiquidGlassPassKind: A kind of pass the glass of a frame draws, in a frame's report.
- LiquidGlassPassWork: What passes of one kind drew in a frame.
- LiquidGlassReadReport: One backdrop read of a frame, and the glass that shares it.
- LiquidGlassReadSource: Where a read's backdrop came from in a `LiquidGlassFrameReport`.
- LiquidGlassReportOverlay: Shows the last `LiquidGlassFrameReport` over `child`, in debug and profile builds.
- debugPrintLiquidGlassFrameReports: Whether every frame with glass prints its `LiquidGlassFrameReport`, in debug and profile builds.
