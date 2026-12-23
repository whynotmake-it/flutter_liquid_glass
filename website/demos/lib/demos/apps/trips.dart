import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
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

  // #docregion shelf
  void _choose(Shelf shelf) {
    withSpring(Spring.snappy, () => setState(() => _shelf = shelf));
    _columns.show(GlassSplitViewColumn.secondary);
  }
  // #enddocregion shelf

  // #docregion open
  void _open(Trip trip) => unawaited(
    Navigator.of(context, rootNavigator: true).push(
      GlassPageRoute<void>(
        source: _sources[trip],
        builder: (context) => TripPage(trip),
      ),
    ),
  );
  // #enddocregion open

  // #docregion split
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
  // #enddocregion split

  // #docregion cards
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
  // #enddocregion cards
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
  // #docregion inspector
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
  // #enddocregion inspector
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
// #enddocregion

const demo = Demo(child: TripsPage(), frame: DemoFrame.window);
