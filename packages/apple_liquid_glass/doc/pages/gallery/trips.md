---
title: Trips on an iPad
---

# Trips on an iPad

A travel app for a wide window, with a sidebar, cards that zoom into a full page, and an inspector that slides in beside the photo.

*Recording: A tap on a photo card in a two column window zooms it into a full page. A button slides a glass panel in from the right with a budget, a segmented control, two steppers and a switch, and the budget rolls as the number of travelers changes. A drag down shrinks the page back into its card.*

```dart
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

const white = Color(0xFFFFFFFF);

enum Trip(
  final String place,
  final String dates,
  final Photo photo, {
  final bool planned = false,
}) {
  coast('Calanques', 'June 12 - 18', Photo.coast, planned: true),
  alpine('Alder Lake', 'July 3 - 9', Photo.alpine, planned: true),
  dunes('Erg Chebbi', 'October 20 - 24', Photo.dunes, planned: true),
  aurora('Lofoten', 'February, last year', Photo.aurora),
  city('Osaka', 'April, last year', Photo.city),
  bloom('Keukenhof', 'May, last year', Photo.bloom);

  bool isIn(Shelf shelf) => switch (shelf) {
    Shelf.all => true,
    Shelf.planned => planned,
    Shelf.been => !planned,
  };
}

enum Shelf(final String title, final IconData icon) {
  all('All trips', CupertinoIcons.square_grid_2x2),
  planned('Planned', CupertinoIcons.calendar),
  been('Been there', CupertinoIcons.checkmark_seal),
}

class const TripsPage({super.key}) extends StatefulWidget {
  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState() extends State<TripsPage> {
  final _columns = GlassSplitViewController();
  final _sources = {for (final trip in Trip.values) trip: MotionSource()};
  var _shelf = Shelf.all;

  @override
  void dispose() {
    _columns.dispose();
    super.dispose();
  }

  void _choose(Shelf shelf) {
    withSpring(Spring.snappy, () => setState(() => _shelf = shelf));
    _columns.show(GlassSplitViewColumn.secondary);
  }

  void _open(Trip trip) => unawaited(
    Navigator.of(context, rootNavigator: true).push(
      GlassPageRoute<void>(
        source: _sources[trip],
        builder: (context) => TripPage(trip),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassSplitView(
    controller: _columns,
    primaryWidth: const GlassWidthRange(
      minimum: 230,
      preferred: 264,
      maximum: 340,
    ),
    resizable: true,
    primary: GlassPageScaffold(
      navigationBar: const GlassNavigationBar(largeTitle: Text('Wander')),
      child: GlassContentScroll(
        child: ListView(
          children: [
            GlassListSection(
              children: [
                for (final shelf in Shelf.values)
                  GlassListRow(
                    leading: Icon(shelf.icon),
                    title: Text(shelf.title),
                    selected: shelf == _shelf,
                    onPressed: () => _choose(shelf),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    secondary: GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        largeTitle: Text(_shelf.title),
        trailing: [
          GlassBarItem.prominent(
            icon: const Icon(CupertinoIcons.add),
            semanticLabel: 'New trip',
            onPressed: () {},
          ),
        ],
      ),
      child: GlassContentScroll(
        child: ListView(children: [_cards()]),
      ),
    ),
  );

  Widget _cards() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
    child: LayoutBuilder(
      builder: (context, box) => MotionLayout(
        layoutBuilder: (context, children) =>
            Wrap(spacing: 16, runSpacing: 16, children: children),
        children: [
          for (final trip in Trip.values)
            if (trip.isIn(_shelf))
              SizedBox(
                key: ValueKey(trip),
                width: (box.maxWidth - 16) / 2,
                height: 218,
                child: TripCard(
                  trip,
                  source: _sources[trip]!,
                  onPressed: () => _open(trip),
                ),
              ),
        ],
      ),
    ),
  );
}

class const TripCard(
  final Trip trip, {
  required final MotionSource source,
  required final VoidCallback onPressed,
  super.key,
}) extends StatelessWidget {
  static const _corners = BorderRadius.all(Radius.circular(24));

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onPressed,
      child: ClipRSuperellipse(
        borderRadius: _corners,
        child: GlassZoomSource(
          source: source,
          borderRadius: _corners,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(image: trip.photo.image, fit: BoxFit.cover),
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TripTitle(trip, size: 22),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class const TripTitle(
  final Trip trip, {
  required final double size,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: const TextStyle(
      color: white,
      shadows: [Shadow(color: Color(0x99000000), blurRadius: 16)],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          trip.place,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w700,
            letterSpacing: size / -45,
          ),
        ),
        Text(trip.dates, style: TextStyle(fontSize: 11 + size / 7)),
      ],
    ),
  );
}

class const TripPage(final Trip trip, {super.key}) extends StatefulWidget {
  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState() extends State<TripPage> {
  final _inspector = MotionValue<double>(0);
  late final _aside = MotionSelection(() => (1 - _inspector.value) * 360);
  late final _shift = MotionSelection(() => _inspector.value * -70);
  late final _shown = MotionSelection(
    () => _inspector.target > 0 || _inspector.value > 0,
  );

  void _toggle() => withSpring(
    Spring.snappy,
    () => _inspector.target = 1 - _inspector.target,
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.slider_horizontal_3),
          semanticLabel: 'Plan',
          onPressed: _toggle,
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned.fill(
          right: -140,
          child: MotionTransition(
            translateX: _shift,
            child: Image(image: widget.trip.photo.image, fit: BoxFit.cover),
          ),
        ),
        Positioned(
          left: 32,
          bottom: 32,
          child: TripTitle(widget.trip, size: 54),
        ),
        Positioned(
          top: 84,
          right: 20,
          bottom: 24,
          width: 316,
          child: ValueListenableBuilder(
            valueListenable: _shown,
            builder: (context, shown, plan) =>
                Visibility(visible: shown, maintainState: true, child: plan!),
            child: MotionTransition(translateX: _aside, child: const Plan()),
          ),
        ),
      ],
    ),
  );
}

/// The inspector: who goes, for how long, and what that comes to.
class const Plan({super.key}) extends StatefulWidget {
  @override
  State<Plan> createState() => _PlanState();
}

class _PlanState() extends State<Plan> {
  var _people = 2;
  var _nights = 6;
  var _way = 'Train';
  var _breakfast = true;
  var _shared = true;

  int get _budget {
    final night = _breakfast ? 97 : 85;
    return _people * (_nights * night + (_way == 'Plane' ? 240 : 120));
  }

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 30),
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('For everyone'),
          MotionNumericText(
            '$_budget EUR',
            style: const TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.5,
            ),
          ),
          const Spacer(),
          GlassSegmentedControl(
            segments: [
              for (final way in const ['Train', 'Car', 'Plane'])
                GlassSegment(value: way, label: Text(way)),
            ],
            groupValue: _way,
            onChanged: (way) => setState(() => _way = way),
          ),
          const Spacer(),
          _row(
            '$_people travelers',
            GlassStepper(
              value: _people.toDouble(),
              min: 1,
              max: 9,
              semanticLabel: 'Travelers',
              onChanged: (people) => setState(() => _people = people.round()),
            ),
          ),
          _row(
            '$_nights nights',
            GlassStepper(
              value: _nights.toDouble(),
              min: 1,
              max: 30,
              semanticLabel: 'Nights',
              onChanged: (nights) => setState(() => _nights = nights.round()),
            ),
          ),
          _row(
            'Breakfast',
            GlassSwitch(
              value: _breakfast,
              semanticLabel: 'Breakfast',
              onChanged: (breakfast) => setState(() => _breakfast = breakfast),
            ),
          ),
          _row(
            'Share the plan',
            GlassSwitch(
              value: _shared,
              semanticLabel: 'Share the plan',
              onChanged: (shared) => setState(() => _shared = shared),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: GlassButton.prominent(
              onPressed: () {},
              child: const Text('Book'),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _row(String title, Widget control) => SizedBox(
    height: 56,
    child: Row(
      children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 17))),
        control,
      ],
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

This is the whole app but for its pictures: `Photo` holds this site's, so give each `Trip` an
`AssetImage` of your own. Open `TripsPage` as a page of an app that has a `GlassScope` above its
navigator, as in [Your first app](guide/first-app): without one, glass draws flat.

## How it is built

### The columns

A `GlassSplitView` stands the shelves beside the cards. `resizable` lets a pointer or a finger drag
the line between them, inside the `GlassWidthRange`. Each column is a `GlassPageScaffold` with a bar
of its own:

`website/demos/lib/demos/apps/trips.dart`

```dart
@override
Widget build(BuildContext context) => GlassSplitView(
  controller: _columns,
  primaryWidth: const GlassWidthRange(
    minimum: 230,
    preferred: 264,
    maximum: 340,
  ),
  resizable: true,
  primary: GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Wander')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final shelf in Shelf.values)
                GlassListRow(
                  leading: Icon(shelf.icon),
                  title: Text(shelf.title),
                  selected: shelf == _shelf,
                  onPressed: () => _choose(shelf),
                ),
            ],
          ),
        ],
      ),
    ),
  ),
  secondary: GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: Text(_shelf.title),
      trailing: [
        GlassBarItem.prominent(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'New trip',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(children: [_cards()]),
    ),
  ),
);
```

In a compact window the two columns become one stack of pages, the cards on top and the shelves behind
a back button. Once the user is back at the shelves, a tap on one has to bring the cards up again,
so `_choose` ends with `show`. Side by side that call does nothing:

`website/demos/lib/demos/apps/trips.dart`

```dart
void _choose(Shelf shelf) {
  withSpring(Spring.snappy, () => setState(() => _shelf = shelf));
  _columns.show(GlassSplitViewColumn.secondary);
}
```

### A card opens over both columns

Each card is a `GlassZoomSource`, and the route gets the same `MotionSource`. The page is pushed on
the root navigator, above the split view, so it grows out of the card over the whole window:

`website/demos/lib/demos/apps/trips.dart`

```dart
void _open(Trip trip) => unawaited(
  Navigator.of(context, rootNavigator: true).push(
    GlassPageRoute<void>(
      source: _sources[trip],
      builder: (context) => TripPage(trip),
    ),
  ),
);
```

A `MotionSource` says which card a page came from, so there is one for each trip and it stays the same.
They live in the state of `TripsPage`: a card loses its own state when a shelf takes it away.

Clip the card outside its `GlassZoomSource` and give the source the same `borderRadius`. The page
stretches what is inside the source over itself as it opens, so a clip in there would show its own
corners on the way.

### Cards move when the shelf changes

The cards stand in a `Wrap` inside a `MotionLayout`. `_choose` calls `setState` inside `withSpring`, so
every card that stays springs to its new place:

`website/demos/lib/demos/apps/trips.dart`

```dart
Widget _cards() => Padding(
  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
  child: LayoutBuilder(
    builder: (context, box) => MotionLayout(
      layoutBuilder: (context, children) =>
          Wrap(spacing: 16, runSpacing: 16, children: children),
      children: [
        for (final trip in Trip.values)
          if (trip.isIn(_shelf))
            SizedBox(
              key: ValueKey(trip),
              width: (box.maxWidth - 16) / 2,
              height: 218,
              child: TripCard(
                trip,
                source: _sources[trip]!,
                onPressed: () => _open(trip),
              ),
            ),
      ],
    ),
  ),
);
```

### The inspector is one value

There is no inspector widget in the package. This one is a glass panel in a `Stack`, and
`_inspector` goes from 0 to 1. The panel and the photo both read it, so the photo makes room while
the panel comes in:

`website/demos/lib/demos/apps/trips.dart`

```dart
final _inspector = MotionValue<double>(0);
late final _aside = MotionSelection(() => (1 - _inspector.value) * 360);
late final _shift = MotionSelection(() => _inspector.value * -70);
late final _shown = MotionSelection(
  () => _inspector.target > 0 || _inspector.value > 0,
);

void _toggle() => withSpring(
  Spring.snappy,
  () => _inspector.target = 1 - _inspector.target,
);

@override
Widget build(BuildContext context) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    trailing: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.share),
        semanticLabel: 'Share',
        onPressed: () {},
      ),
      GlassBarItem(
        icon: const Icon(CupertinoIcons.slider_horizontal_3),
        semanticLabel: 'Plan',
        onPressed: _toggle,
      ),
    ],
  ),
  child: Stack(
    children: [
      Positioned.fill(
        right: -140,
        child: MotionTransition(
          translateX: _shift,
          child: Image(image: widget.trip.photo.image, fit: BoxFit.cover),
        ),
      ),
      Positioned(
        left: 32,
        bottom: 32,
        child: TripTitle(widget.trip, size: 54),
      ),
      Positioned(
        top: 84,
        right: 20,
        bottom: 24,
        width: 316,
        child: ValueListenableBuilder(
          valueListenable: _shown,
          builder: (context, shown, plan) =>
              Visibility(visible: shown, maintainState: true, child: plan!),
          child: MotionTransition(translateX: _aside, child: const Plan()),
        ),
      ),
    ],
  ),
);
```

A second tap while it moves turns it round from where it is, with the speed it has.

At 0 the panel is out of sight, but Tab would still walk into it. `Visibility` takes it away until it
comes in again, and `maintainState` keeps what was set in it.

## Take it further

- Show the budget with `showGlassSheet` where the window is narrow.
- Drop the split view into a `GlassTabScaffold` for an app with more than trips in it.
- Give the cards a `GlassContextMenu` to share or delete a trip.

The widgets of this page: [split view](widgets/split-view),
[page transitions](widgets/page-route), [list](widgets/list), [stepper](widgets/stepper),
[segmented control](widgets/segmented-control), [bar items](widgets/bar-items) and
[MotionValue](motion/values).
