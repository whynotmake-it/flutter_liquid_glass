# Demos of the site

One demo is one Dart file. The site shows it recorded in real glass, live in
the page and as source, all three from that file.

## Write a demo

`lib/demos/<area>/<name>.dart`, both names in snake_case; its id is
`<area>/<name>`.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WifiSwitch({super.key}) extends StatefulWidget {
  ...
}
// #enddocregion

const demo = Demo(child: WifiSwitch(), height: 300, zoom: 3);
```

- The reader sees what lies between `#docregion` and `#enddocregion`: whole
  classes they can paste into an app. Imports and staging stay outside.
- The file ends in a top-level `demo`, a `Demo` with plain literals.
- A file whose name starts with `_` is not a demo; several demos may share it.
- Import only your own area's shared files, never another demo.

### How it is staged

| Field | |
| --- | --- |
| `frame` | `stage` (default, 760 x 280): the child centered over the backdrop. `phone` (390 x 780): a phone's page with safe areas, the child first in the navigator; the site shows it smaller, live too, laid out at its 390 points. `window` (1000 x 680): an iPad's window; it is regular from 668 wide. `bare` (760 x 280): the child fills the box and paints its own ground. |
| `backdrop` | `Backdrop.aurora`, `alpine`, `bloom`, `coast`, `city`, `dunes`: photos. `page` (default): the site's panel color. `grid`: ruled paper with a Siemens star, best for showing refraction. `type`: rows of large words. `Backdrop.color(color, dark: color)`. |
| `height`, `width` | The box, on the site and in recordings; the frame's when left out. A stage must hold together from its `narrowest` to 1000 wide. |
| `zoom` | Draws the demo larger than life: the box is laid out at `1 / zoom` of its size and magnified. A switch alone wants 3, a button 1.5 to 2. |
| `narrowest` | The least width the child is laid out at, in its own points: 340 when left out. On a phone a demo that needs more is drawn smaller, and `flutter test` fails for one that overflows there. |
| `brightness` | Pins one appearance; the demo is then recorded in that one alone. |
| `padding` | The room around the child of a stage, 24 by default. |

Every frame has a `GlassScope` with Inter as its font, a `GlassToaster` and a
navigator, so sheets, menus, alerts, toasts and pushed pages work in all of
them. The host sets the theme and the renderer: never pin them inside the
demo unless the demo is about that. For pictures use `Photo.dunes.image`; no
network, no other assets. Icons are `CupertinoIcons` from
`package:cupertino_ui/cupertino_ui.dart`.

Recordings are full-bleed: no bezel, no round corners, no margin. The site
clips them.

## Script its recording

`record/<area>/<name>.dart` with a top-level `script`. A demo without one gets
a still alone.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  steps: [
    Tap(0.5, find.byType(GlassSwitch)),
    Tap(2.4, find.byType(GlassSwitch)),
  ],
);
```

| Step | |
| --- | --- |
| `Tap(start, finder)` | A quick tap. |
| `Press(start, end, finder)` | A finger held still. |
| `Drag(start, end, finder, by: Offset, to: finder)` | Lands, rests for `lift` seconds (0.15), then moves by `by` or onto `to` on `curve`. `Curves.easeIn` lets go in a flick. |
| `Type(start, end, 'text')` | Types into the focused field; tap it first. An empty text clears it. |
| `Do(start, (tester) {...})` | Anything else. |

- Times are seconds. A finder may match several widgets: the first is taken.
  `at: Alignment(-0.8, 0)` lands elsewhere than the target's center. Offsets
  are the demo's own points, before `zoom`.
- A soft dot shows the finger; `touches: false` leaves it out.
- **Clips loop.** End where you began: toggle back, drag back, dismiss, and
  leave 0.6 s or more at rest before the end for springs to settle. The
  recorder prints `the loop jumps` when the last frame differs from the first.
  Where a demo cannot return (a counter), `fade: 0.4` blends the end into the
  start.
- `still: 1.8` takes the still, which is also the poster, from that second
  instead of the first frame. Pick the moment that explains the demo.
- `before: (tester) async {...}` sets the demo up ahead of the first frame.
- 3 to 6 seconds is enough. Start the first step at 0.4 or later.

## Record it

```sh
tool/record.sh switch/basic --sheet               # check a script (light)
tool/record.sh switch/basic --sheet --theme dark
tool/record.sh 'switch/**' --still                # the stills, both themes
```

`--sheet` plays the whole script but draws only 12 frames of it, into
`build/sheets/<id>.<theme>.png`, and the still, into `website/public/media/`.
**Look at the sheet and the still of both themes** before you call a demo
done. That is all a writer records.

The clips are the watcher's: `tool/record.sh --watch` runs in the background
on a Mac and records every clip that is missing or stale once its files have
rested for five minutes: first the demos of the home page and the gallery,
then the first demo of each page, then the others. It writes
`<id>.<light|dark>.webp`, `<id>.<light|dark>.mp4` and `<id>.json`, says in its
log what failed and, every ten minutes, how much is left. While it runs, a
request for clips ends at once; `--force` records them anyway, after the batch
the watcher is at. Without it, `tool/record.sh --all` records what is stale,
and `--all --check` lists it.

- A clip is stale when its demo, script, shared files or the stage changed.
  `--library` counts media made with other library code as stale too;
  `tool/record.sh 'page_view/**' --again` marks the demos you name, for the
  watcher to record them after a change to the library.
- What failed is in `build/failed/<id>.<theme>.txt`, the first error on top.
- `tool/record.sh --sweep` deletes the media of demos that are gone; with
  `--check` it only lists them.
- It builds only the demos you name, so a broken file elsewhere does not stop
  you. Any number of runs may go side by side: three testers at most run at
  once on the machine, sheets and stills ahead of clips, and one build of the
  Mac app.
- `the loop jumps` means the last frame differs from the first; see above.
- `the tester stopped at frame N, going on` is no error: the tester sometimes
  dies while a frame is read, and the recorder resumes.

### What draws it

| | Draws | Used for |
| --- | --- | --- |
| The Mac app, `tool/src/mac_app.dart` | on the GPU, with Metal | the clips and their stills, on a Mac with Xcode |
| `flutter_tester` | on the processor | sheets and `--still`, which it starts sooner; everything on Linux, where it was not tried yet; the clips on a Mac too with `--tester` |

Both play a demo to the same clock, one step per frame, at 60 Hz, in English
and with no settings of the machine, so both give the same picture: over four
demos the least alike frame had a PSNR of 46 dB. The app is built into
`build/mac/`, shows no window and takes no focus.

All 500 demos in both themes are 964 recordings and 575 MB. On an M3 Pro with
11 cores and 18 GB they took 36 minutes, with other work on it. One demo after
an edit takes about a minute, nearly all of it the build of the app. The
encoder is what costs, so the time goes with the cores: on a GitHub runner with
three of them expect two to three hours for everything, which is an estimate
and not a measurement. A deploy records there only when asked to
([Publishing](../README.md#publishing)). It stops recording after four and a
half hours, keeps what it has, and the next one goes on from there.
`flutter_tester` would take about ten hours here.

GitHub Pages takes a gigabyte for a whole site. The encoders' settings are at
the top of `tool/record.dart`; changing one makes every recording stale.

## Check it

```sh
dart format lib/demos/switch record/switch
flutter analyze
```

`test/demos_test.dart` plays every demo and its script in both themes; run
`dart run tool/registry.dart` first, which also writes the site's list of
demos, `website/src/generated/demos.json`. Run it through the slots:

```sh
GLASS_DOCS_SHORT=1 tool/slot.sh tester 3 flutter test --enable-impeller \
  --enable-flutter-gpu test/demos_test.dart --name 'switch/'
```

## Live views

`dart run tool/build_web.dart` builds `lib/main_web.dart` into
`website/public/live/`, without the demos that do not compile, which it names
(`--strict` fails instead). It takes 2 GB of memory. A page
mounts a demo in an element that has its size:

```js
const { mountDemo } = await import('/live/embed.js');
const view = await mountDemo(element, { id: 'switch/basic', theme: 'dark' });
view.update({ theme: 'light' });
view.dispose();
```

A view never takes the page's focus when it loads. A finger's vertical swipe
over a `stage` that has nothing to scroll scrolls the page.
