---
title: Pull to refresh
words: RefreshIndicator, CupertinoSliverRefreshControl
names: GlassRefreshBuilder, GlassRefreshCallback, GlassRefreshControlStyle, GlassRefreshController, GlassRefreshDetails, GlassRefreshSpin, GlassSliverRefreshControl, RawGlassSliverRefreshControl
---

# Pull to refresh

The spinner a pull uncovers above a list. Eight ticks appear under the finger, turn while your future runs, and the content closes over them.

*Recording: A finger pulls a list of letters down. Ticks appear one by one around a circle above it, start turning, and after a moment a new letter comes in at the top.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const LettersPage({super.key}) extends StatefulWidget {
  @override
  State<LettersPage> createState() => _LettersPageState();
}

class _LettersPageState() extends State<LettersPage> {
  var _letters = [
    ('Mira', 'The seeds are here'),
    ('Oskar', 'Saturday at ten?'),
    ('Garden club', 'Minutes of the last meeting'),
    ('Ilse', 'Your blue pot is still with me'),
    ('Nils', 'Photos from the lake'),
  ];

  Future<void> _fetch() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() => _letters = [('Jonah', 'A letter of today'), ..._letters]);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Letters')),
    child: GlassContentScroll(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          GlassSliverRefreshControl(onRefresh: _fetch),
          SliverSafeArea(
            top: false,
            sliver: GlassSliverListSection(
              itemCount: _letters.length,
              itemBuilder: (context, i) => GlassListRow(
                leading: const Icon(CupertinoIcons.envelope_fill),
                title: Text(_letters[i].$1),
                subtitle: Text(_letters[i].$2),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
```

## Use it

`GlassSliverRefreshControl` is the first sliver of a `CustomScrollView`. `onRefresh` returns a
future, and the ticks turn until it completes.

Two things make it work:

- **Physics that can be pulled.** The pull moves the content past its start. On Android, Windows and
  Linux a list stops dead there, and a list shorter than the screen may not move at all.
  `AlwaysScrollableScrollPhysics` over `BouncingScrollPhysics` covers both.
- **Padding at the bottom only.** The control keeps the content clear of the navigation bar, so the
  slivers after it start right below the bar. A `SliverSafeArea` with `top: false` around them keeps
  the last row clear of a toolbar or the home indicator.

If the future fails, the spinner goes away and the error goes where an unhandled one goes. Catch it
in `onRefresh` when you have something to tell the user.

## What a finger can do

The ticks appear clockwise from the top as the content comes down. When the ring is whole, the
refresh starts with a light impact, still under the finger. Let go, and the content settles 60 points
lower until your future completes.

- **How far.** The content comes down by about a fifth of the scroll view's height before the refresh
  starts: 173 points in a view 874 points tall. A `title` makes that 198. The finger travels further
  than the content, which resists it more and more.
- **Only a finger starts it.** A flick that bounces past the top does not, and neither do a trackpad
  and a wheel. An app that runs on a desktop needs a reload button as well.
- **Holding on is fine.** Work that ends before the finger lifts gives the space back at once, and
  the ticks turn until they are out of sight.

At the end the ticks turn to the next half turn and vanish while the content closes over them, in a
third of a second.

## Refresh from code

A reload button and a pull should end up in the same place. Hand the control a
`GlassRefreshController`:

*Recording: A tap on the reload button in the bar slides the list of departures down and shows the turning ticks, and the list closes again.*

```dart
Future<void> _reload() async {
  if (_refresh.isRefreshing) return;
  _refresh.beginRefreshing();
  await WidgetsBinding.instance.endOfFrame;
  if (!mounted) return;
  unawaited(
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    ),
  );
  await _load();
  if (mounted) _refresh.endRefreshing();
}
```

`GlassRefreshController.beginRefreshing` makes room for the spinner above the content without moving
what is on the screen, and it does not call `onRefresh`: the work is yours to start. Scroll to 0 to
show the spinner, or leave it out of sight when the user is reading further down.
`GlassRefreshController.endRefreshing` takes it away. While no control on the screen has the
controller, both do nothing.

`GlassRefreshController.isRefreshing` is true for a pull too, and the controller tells its listeners
when it changes, so a button can dim itself. Dispose the controller with your `State`.

Leave out `onRefresh` when the end isn't a future, such as a socket that says when it is in sync. A
pull then turns the ticks until you call `endRefreshing`. Listen to the controller to hear that one
has started:

```dart
GlassSliverRefreshControl(controller: refresh)
```

**One of the two is required** A control with neither `onRefresh` nor a controller could never end, and an assert says so.

## Add a line of text

`title` puts one line under the spinner. It says what is loading or how old the content is, and it
makes the control 81.33 points tall:

*Recording: A pull on a greenhouse page shows mint ticks with the line Reading the sensors below them, and the readings change.*

```dart
GlassSliverRefreshControl(
  onRefresh: _read,
  title: const Text('Reading the sensors'),
  style: const GlassRefreshControlStyle(
    color: _mint,
    titleTextStyle: TextStyle(color: _mint),
  ),
),
```

`GlassRefreshControlStyle.color` is the ticks', the same while pulled and while turning. Without it
they are black under the finger and gray while they turn (white and gray in dark), whatever label
colors your theme has. `GlassRefreshControlStyle.titleTextStyle` is merged over the title's own style,
12 points in the theme's label color. Put the style in `GlassThemeData.styles` to change every control
of the app.

## Make it yours

As iOS draws it:

```dart
@override
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: const GlassNavigationBar(title: Text('Letters')),
  child: GlassContentScroll(
    child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        GlassSliverRefreshControl(onRefresh: _fetch),
        SliverSafeArea(
          top: false,
          sliver: GlassSliverListSection(
            itemCount: _letters.length,
            itemBuilder: (context, i) => GlassListRow(
              leading: const Icon(CupertinoIcons.envelope_fill),
              title: Text(_letters[i].$1),
              subtitle: Text(_letters[i].$2),
            ),
          ),
        ),
      ],
    ),
  ),
);
```

Style:

```dart
GlassSliverRefreshControl(
  onRefresh: _read,
  title: const Text('Reading the sensors'),
  style: const GlassRefreshControlStyle(
    color: _mint,
    titleTextStyle: TextStyle(color: _mint),
  ),
),
```

Raw:

```dart
@override
Widget build(BuildContext context) => RawGlassSliverRefreshControl(
  extent: 76,
  onRefresh: onRefresh,
  builder: (context, details) => CustomPaint(
    size: Size.infinite,
    painter: _Sunrise(details),
  ),
);
```

`RawGlassSliverRefreshControl` has the pull, the haptic, the hold and the way back. You give it an
`extent`, the height it holds open while the work runs, and a `builder` for what stands there:

- `reveal`: `MotionSelection<double>`. How much of the control shows, 0 hidden to 1 whole: the opacity the pull reveals it at, whole while it refreshes, and 0 once it hides after its end (`RefreshMotion.opacity`).
- `spin`: `MotionSelection<GlassRefreshSpin>`. The spinner as it moves: how far it has turned, how opaque each tick draws and whether it spins.
- `refreshing`: `bool`. Whether the control refreshes (`GlassRefreshController.isRefreshing`).

`reveal` goes from 0 to 1 as the pull uncovers the control, and `spin` holds a `GlassRefreshSpin`:

- `turns`: `double`. How far the ticks have turned clockwise, in turns (`RefreshMotion.rotation`).
- `ticks`: `List<double>`. How opaque each of the `RefreshMotion.steps` ticks draws, of the control's reveal, clockwise from the tick the turn starts at (`RefreshMotion.tickOpacity`).
- `spinning`: `bool`. Whether the ticks spin: from the start of a refresh until the control hides after its end, while UIKit draws them in the color of a refresh (`RefreshMotion.refreshing`).

The builder runs when a refresh starts and when it ends, not while the finger pulls. What moves is in
the two listenables, so pass them to a painter's `repaint`, as the sun does. You can also leave the
spin alone and drive an animation of your own: [a sprout that grows](gallery/sprout-refresh) is one.

## Accessibility

- **Screen reader.** It hears "Loading..." when a refresh starts, in the language of
  `GlassLocalizations`. A pull is hard to do with a screen reader on, so offer a reload button as
  well.
- **The title.** A screen reader skips it, and it stays at 12 points and one line at every text size.
  Don't put anything there that is not said elsewhere.

## What it costs

The ticks step eight times a second, as on iOS, and only they repaint. A spinner that is scrolled out
of sight asks for no frames, and neither does one at rest.

## Test it

`pullGlassRefresh` pulls until the refresh starts, lets go and waits for it to end:

```dart
testWidgets('a pull brings the new letters', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: LettersPage()));
  await tester.pullGlassRefresh(find.byType(CustomScrollView));
  expect(find.text('Jonah'), findsOneWidget);
});
```

## Reference

### GlassSliverRefreshControl

- `onRefresh`: `GlassRefreshCallback?`. Refreshes the content; the control spins until the future completes.
- `controller`: `GlassRefreshController?`. Starts, ends and reads the refresh from code, or null.
- `style`: `GlassRefreshControlStyle?`. The look, over the theme's and the control's defaults.
- `title`: `Widget?`. What stands under the ticks, or null for nothing.

### RawGlassSliverRefreshControl

- `builder`: `GlassRefreshBuilder`. Builds the spinner and the title in a box `extent` tall.
- `extent`: `double`. The control's height, which it keeps in the content's inset while it refreshes: UIKit's is 60 without a title and the title's height plus 67 with one.
- `onRefresh`: `GlassRefreshCallback?`. Refreshes the content; the control refreshes until the future completes.
- `controller`: `GlassRefreshController?`. Starts, ends and reads the refresh from code, or null.

- GlassRefreshBuilder: Builds a refresh control's spinner and title from `details`; it runs again when the control starts or stops refreshing, or when the control builds with a different builder, never while it is pulled or spins.
- GlassRefreshCallback: Called when a refresh control starts to refresh; it refreshes until the future completes.
- GlassRefreshControlStyle: The look of a `GlassSliverRefreshControl`; a null field leaves it to the theme's style, then the default.
- GlassRefreshController: Starts, ends and reads the refresh of a refresh control from code.
- GlassRefreshDetails: What a `GlassRefreshBuilder` builds a refresh control from.
- GlassRefreshSpin: A refresh control's spinner at one moment.
- GlassSliverRefreshControl: An iOS refresh control: pulled down from the top of a scroll view far enough, it spins while the app refreshes the content.
- RawGlassSliverRefreshControl: A refresh control with the measured pull, trigger, hold and end of iOS 27's `UIRefreshControl` and no look of its own: `builder` draws the spinner and the title.
