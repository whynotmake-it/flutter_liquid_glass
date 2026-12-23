---
title: Progress and activity
words: CircularProgressIndicator, LinearProgressIndicator, CupertinoActivityIndicator, spinner, loading
names: GlassActivityIndicator, GlassActivityIndicatorBuilder, GlassActivityIndicatorDetails, GlassActivityIndicatorSize, GlassActivityIndicatorSpokes, GlassActivityIndicatorStyle, GlassProgressBar, GlassProgressView, GlassProgressViewBuilder, GlassProgressViewDetails, GlassProgressViewKind, GlassProgressViewStyle
---

# Progress and activity

A bar for a task that knows how far it has come, and turning spokes for one that doesn't.

*Recording: A card of glass over dunes for an offline map. A tap on Get fills the bar in steps while the megabytes under it count up, and a tap on Remove empties it.*

```dart
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const OfflineMap({super.key}) extends StatefulWidget {
  @override
  State<OfflineMap> createState() => _OfflineMapState();
}

class _OfflineMapState() extends State<OfflineMap> {
  static const _size = 412.0;

  Timer? _chunks;
  var _loaded = 0.0;

  @override
  void dispose() {
    _chunks?.cancel();
    super.dispose();
  }

  void _download() {
    _chunks = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      setState(() => _loaded = (_loaded + 96).clamp(0, _size));
      if (_loaded == _size) timer.cancel();
    });
  }

  void _remove() {
    _chunks?.cancel();
    setState(() => _loaded = 0);
  }

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 26),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Row(
        spacing: 20,
        children: [
          Expanded(
            child: GlassProgressView(
              value: _loaded,
              total: _size,
              label: const Text('Sahara, offline'),
              currentValueLabel: Text('${_loaded.round()} of 412 MB'),
              semanticLabel: 'Offline map',
            ),
          ),
          GlassButton.prominent(
            onPressed: _loaded == 0 ? _download : _remove,
            child: Text(_loaded == 0 ? 'Get' : 'Remove'),
          ),
        ],
      ),
    ),
  );
}
```

## Use it

Show a `GlassProgressView` when you can tell how much of the work is done, and a
`GlassActivityIndicator` when you can't.

The progress view takes a `value` from 0 to `total`, which is 1 unless you set it, so you can pass
bytes and a size as they are. A value outside that range fails an assertion in debug mode. Clamp it if
a server may report more than it promised.

- `label` stands above the bar and says what is going on.
- `currentValueLabel` stands under it in small, gray text and says how far it has come.
- `semanticLabel` is the bar's name for a screen reader, which adds the percentage by itself.

The bar is as wide as its parent lets it be. In a `Row`, put it in an `Expanded`.

## How the fill moves

A new `value` doesn't jump. The fill travels at one bar a second, so half of the bar takes half a
second, and a value that arrives on the way adds to the move that runs. Reports that come in
bursts still make one steady fill. Set `animated` to false to jump.

At 0 there is no fill, only the track. From there the fill appears at 8 points wide, or 5.33 in the
[thin bar](#the-thin-bar), and fades in over at least 0.2 seconds. It never gets narrower than that, so
the first percent is visible.

## Run it by the clock

`GlassProgressView.timer` runs between two moments with no value and no `setState`:

*Recording: A tap on Send shows a bar that empties over four seconds beside an Undo button, then the message field comes back.*

```dart
Expanded(
  child: switch (_tapped) {
    final tapped? => GlassProgressView.timer(
      start: tapped,
      end: tapped.add(_grace),
      label: const Text('Sending to Ines'),
      semanticLabel: 'Time left to undo',
    ),
    null => const Text('Dinner on Friday?'),
  },
),
```

It empties, as time left does. Set `countsDown` to false and it fills instead. Show it once `start`
has come. A bar built earlier doesn't wait: it begins to move at once, slower, and still arrives at
`end`. After that it stands still. It calls nothing when the time is over, so keep a `Timer` of your own
for what happens then, as the demo does.

## The thin bar

`GlassProgressViewKind.bar` is the thinner one that belongs to a toolbar or a player. It has no track.

*Recording: A mini player with a cover, a title, a thin line of progress under it and a pause button.*

```dart
const Expanded(
  child: GlassProgressView(
    value: 97,
    total: 231,
    kind: GlassProgressViewKind.bar,
    label: Text('Northern Line'),
    semanticLabel: 'Played',
  ),
),
```

- `standard`: A capsule 4 points tall over a gray track (`UIProgressView.Style.default`).
- `bar`: A line 2.67 points tall with no track, as in a toolbar (`UIProgressView.Style.bar`).

## When the end is unknown

*Recording: Four activity indicators turning: small, medium, large, and a large one with two lines of text under it.*

```dart
Widget build(BuildContext context) => const Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: [
    GlassActivityIndicator(size: GlassActivityIndicatorSize.small),
    GlassActivityIndicator(),
    GlassActivityIndicator(size: GlassActivityIndicatorSize.large),
    GlassActivityIndicator(
      size: GlassActivityIndicatorSize.large,
      label: Text('Finding trains'),
      currentValueLabel: Text('3 of 7 operators'),
    ),
  ],
);
```

`GlassActivityIndicator` turns once in 0.8 seconds. It comes in three sizes, the values of
`GlassActivityIndicatorSize`: `small` is 14 points, `medium` 20 and `large` 37. Use `large` in the
middle of an empty page, `medium` in a row or a bar, `small` within a line of text.

`label` and `currentValueLabel` stand centered under it. As soon as you can count the work, change to
a progress view.

A list that refreshes as you pull it has its own spinner in `GlassSliverRefreshControl`, and a button
shows one with `loading`.

## Stop it

Keep the indicator in the tree and set `animating`:

*Recording: A tap on a row that says Back up now starts a spinner at its trailing end, which goes away two seconds later.*

```dart
GlassListRow(
  leading: const Icon(CupertinoIcons.cloud_upload_fill),
  title: const Text('Back up now'),
  onPressed: _running ? null : _start,
  accessories: [
    GlassListAccessory.custom(
      GlassActivityIndicator(
        animating: _running,
        semanticLabel: 'Backing up',
      ),
    ),
  ],
),
```

A stopped indicator draws nothing but keeps its room, so the row doesn't jump. It comes and goes at
once, without a fade. With `hidesWhenStopped` set to false it stays and stands still. Its labels
don't hide with it.

## Change the colors

*Recording: A storage bar with a coral fill over a pale coral track, three quarters full.*

```dart
Widget build(BuildContext context) => GlassProgressView(
  value: 96,
  total: 128,
  style: GlassProgressViewStyle(
    progressColor: _coral,
    trackColor: _coral.withValues(alpha: 0.2),
  ),
  label: const Text('Storage'),
  currentValueLabel: const Text('32 GB left of 128'),
);
```

The fill takes the theme's `primaryColor`, and the system blue without one. `trackColor` colors what
is not done yet. The spokes have one color, the gray of secondary text:

```dart
GlassScope(
  theme: GlassThemeData(
    primaryColor: brand,
    styles: [
      GlassProgressViewStyle(trackColor: brand.withValues(alpha: 0.2)),
      const GlassActivityIndicatorStyle(color: brand),
    ],
  ),
  child: app,
)
```

While an alert, an action sheet or a popover is up, the fill [turns gray](guide/colors) with every
other accent under it, whichever color it has.

## Make it yours

`GlassProgressViewStyle.builder` replaces the bar and keeps the motion, the labels and what a screen
reader hears:

As iOS draws it:

```dart
class const OfflineMap({super.key}) extends StatefulWidget {
  @override
  State<OfflineMap> createState() => _OfflineMapState();
}

class _OfflineMapState() extends State<OfflineMap> {
  static const _size = 412.0;

  Timer? _chunks;
  var _loaded = 0.0;

  @override
  void dispose() {
    _chunks?.cancel();
    super.dispose();
  }

  void _download() {
    _chunks = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      setState(() => _loaded = (_loaded + 96).clamp(0, _size));
      if (_loaded == _size) timer.cancel();
    });
  }

  void _remove() {
    _chunks?.cancel();
    setState(() => _loaded = 0);
  }

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 26),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Row(
        spacing: 20,
        children: [
          Expanded(
            child: GlassProgressView(
              value: _loaded,
              total: _size,
              label: const Text('Sahara, offline'),
              currentValueLabel: Text('${_loaded.round()} of 412 MB'),
              semanticLabel: 'Offline map',
            ),
          ),
          GlassButton.prominent(
            onPressed: _loaded == 0 ? _download : _remove,
            child: Text(_loaded == 0 ? 'Get' : 'Remove'),
          ),
        ],
      ),
    ),
  );
}
```

Style:

```dart
Widget build(BuildContext context) => GlassProgressView(
  value: 96,
  total: 128,
  style: GlassProgressViewStyle(
    progressColor: _coral,
    trackColor: _coral.withValues(alpha: 0.2),
  ),
  label: const Text('Storage'),
  currentValueLabel: const Text('32 GB left of 128'),
);
```

Your parts:

```dart
GlassProgressView(
  value: _glasses,
  total: _goal,
  semanticLabel: 'Water today',
  style: GlassProgressViewStyle(
    builder: (context, details) => CustomPaint(
      size: const Size.square(112),
      painter: _Ring(details),
    ),
  ),
),
```

The builder gets a `GlassProgressViewDetails`:

- `fraction`: `ValueListenable<double>`. The share of the bar the fill covers, 0 to 1, as it moves (`ProgressMotion.fraction`).
- `opacity`: `ValueListenable<double>`. How strongly the fill shows, 0 to 1, as it fades in from 0 and out to it (`ProgressMotion.opacity`).
- `kind`: `GlassProgressViewKind`. The kind of bar the view asks for.
- `direction`: `TextDirection`. The direction whose leading side the fill grows from.

`fraction` and `opacity` change as the fill moves, and the builder doesn't run for them. Give
them to something that listens. For a painter that is `repaint`, as in the ring:

```dart
class Fill extends CustomPainter {
  Fill(this.details, this.color)
    : super(repaint: Listenable.merge([details.fraction, details.opacity]));

  final GlassProgressViewDetails details;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final done = Size(size.width * details.fraction.value, size.height);
    canvas.drawRect(
      Offset.zero & done,
      Paint()..color = color.withValues(alpha: details.opacity.value),
    );
  }

  @override
  bool shouldRepaint(Fill old) => old.details != details || old.color != color;
}
```

`direction` says which side the bar grows from. `GlassProgressBar` is the stock bar: keep it in your
builder to put something beside or over it.

### The spinner

`GlassActivityIndicatorStyle.builder` does the same for the indicator:

*Recording: Three dots in a gray bubble that rise one after another.*

```dart
Widget build(BuildContext context) => GlassActivityIndicator(
  semanticLabel: 'Ines is typing',
  style: GlassActivityIndicatorStyle(
    builder: (context, details) => CustomPaint(
      size: const Size(44, 20),
      painter: details.shown
          ? _Dots(details.image, GlassTheme.colorsOf(context).secondaryLabel)
          : null,
    ),
  ),
);
```

Its `GlassActivityIndicatorDetails` holds an `image`, the step of the turn, from 0 to 15. It changes 20
times a second, and your painter listens to it as it does to a bar's `fraction`. Count with
`ActivityMotion.images` from `motion_laws.dart` instead of writing 16.

Draw nothing while `shown` is false, and keep your size. The stock look is
`GlassActivityIndicatorSpokes`.

## What it costs

A progress view draws frames only while its fill moves. A timer moves it for its whole time, but asks for
a frame only when the fill has grown by a third of a point, one pixel of an iPhone: 300 points in three
minutes take 5 frames a second. With a `builder` the steps are about three times as fine, because your
fill may go round the view. An activity indicator draws 20 frames a second.

Neither draws any while it is off the screen: scrolled away, in a hidden tab or under another page. A
widget of the same page that covers it doesn't count. Under a photo that has loaded over it an indicator
keeps turning, so set `animating` to false there.

## Accessibility

- **Screen reader.** The bar reads its `semanticLabel` and the percentage of its `value`, not of the
  fill on its way there. A timer reads the share it had when it was last built. The indicator reads
  its `semanticLabel`, or "Loading..." without one, and nothing while it is hidden. Neither
  announces a change by itself.
- **Language.** The percentage and "Loading..." come from `GlassLocalizations.percentValue` and
  `loadingLabel`.
- **Text size.** The labels grow with the text. The bar and the spokes keep their size.
- **Right to left.** The bar fills from the right, and its labels stand on that side.
- **Increase Contrast.** The spokes stand out more, and in light mode the track darkens.
- **Reduce Motion.** The fill still travels and the spokes still turn.

## Test it

A progress view comes to rest, so `settleMotion` waits for it, for up to 10 seconds. An indicator that
turns never does, and `settleMotion` fails on it. Step through it with `pumpMotionFrames`, and wait
again once it has stopped:

```dart
testWidgets('a backup ends', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: BackupPage()));
  await tester.tap(find.text('Back up now'));
  await tester.pumpMotionFrames(10);
  expect(find.bySemanticsLabel('Backing up'), findsOneWidget);

  await tester.pump(const Duration(seconds: 2));
  await tester.settleMotion();
  expect(find.bySemanticsLabel('Backing up'), findsNothing);
});
```

## Reference

### GlassProgressView

- `value`: `double`. How far the task has come, from 0 to `total`.
- `total`: `double`, by default `1`. The value of a finished task.
- `kind`: `GlassProgressViewKind`, by default `GlassProgressViewKind.standard`. The kind of bar it draws.
- `animated`: `bool`, by default `true`. Whether a change of `value` moves there or jumps.
- `style`: `GlassProgressViewStyle?`. The look, over the theme's and the view's defaults.
- `semanticLabel`: `String?`. What screen readers read for it, or null for nothing but its value.
- `label`: `Widget?`. What the progress is of, shown above the bar, as SwiftUI's `label`.
- `currentValueLabel`: `Widget?`. The progress in words, shown under the bar, as SwiftUI's `currentValueLabel`.

### GlassProgressView.timer

- `start`: `DateTime`. Where a `GlassProgressView.timer` starts; null in a view of `value`.
- `end`: `DateTime`. Where a `GlassProgressView.timer` ends; null in a view of `value`.
- `countsDown`: `bool`, by default `true`. Whether a `GlassProgressView.timer` empties as its time passes.
- `kind`: `GlassProgressViewKind`, by default `GlassProgressViewKind.standard`. The kind of bar it draws.
- `style`: `GlassProgressViewStyle?`. The look, over the theme's and the view's defaults.
- `semanticLabel`: `String?`. What screen readers read for it, or null for nothing but its value.
- `label`: `Widget?`. What the progress is of, shown above the bar, as SwiftUI's `label`.
- `currentValueLabel`: `Widget?`. The progress in words, shown under the bar, as SwiftUI's `currentValueLabel`.

### GlassActivityIndicator

- `animating`: `bool`, by default `true`. Whether it turns.
- `size`: `GlassActivityIndicatorSize`, by default `GlassActivityIndicatorSize.medium`. How large it is.
- `hidesWhenStopped`: `bool`, by default `true`. Whether it draws nothing while it does not turn.
- `style`: `GlassActivityIndicatorStyle?`. The look, over the theme's and the indicator's defaults.
- `semanticLabel`: `String?`. What screen readers read for it, or null for the localized loading label.
- `label`: `Widget?`. What it waits for, shown under it, as SwiftUI's `label`.
- `currentValueLabel`: `Widget?`. The progress in words, shown under the `label`, as SwiftUI's `currentValueLabel`.

- GlassActivityIndicator: An iOS activity indicator: eight spokes whose brightest one turns round while a task runs.
- GlassActivityIndicatorBuilder: Builds the spokes of a glass activity indicator from `details`; it runs when the indicator builds, not as the spokes turn.
- GlassActivityIndicatorDetails: What a `GlassActivityIndicatorBuilder` builds an activity indicator's spokes from.
- GlassActivityIndicatorSize: How large a `GlassActivityIndicator` is.
- GlassActivityIndicatorSpokes: The spokes of a glass activity indicator, its default look and a part a `GlassActivityIndicatorStyle.builder` may keep: eight spokes in `color`, each as bright as `ActivityMotion.brightness` gives it at `GlassActivityIndicatorDetails.image`, and nothing while the indicator does not show (`GlassActivityIndicatorDetails.shown`).
- GlassActivityIndicatorStyle: The look of a `GlassActivityIndicator`; a null field leaves it to the theme's style, then the default.
- GlassProgressBar: The bar of a glass progress view, its default look and a part a `GlassProgressViewStyle.builder` may keep: the fill in `progressColor` as far as `GlassProgressViewDetails.fraction`, never narrower than the kind's `GlassProgressViewKind.minimumFill` and not drawn at 0, fading with `GlassProgressViewDetails.opacity` and growing from the leading side, over a capsule track in `trackColor` where the kind is `GlassProgressViewKind.standard`.
- GlassProgressView: An iOS progress bar: a fill that covers the bar as far as a task has come.
- GlassProgressViewBuilder: Builds the bar of a glass progress view from `details`; it runs when the view builds, not as the fill moves.
- GlassProgressViewDetails: What a `GlassProgressViewBuilder` builds a progress view's bar from.
- GlassProgressViewKind: The kind of bar a `GlassProgressView` draws.
- GlassProgressViewStyle: The look of a `GlassProgressView`; a null field leaves it to the theme's style, then the default.
