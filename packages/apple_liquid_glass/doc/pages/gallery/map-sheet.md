---
title: Map and places
---

# Map and places

A map under a sheet that rests as a search field, opens to a list of places and carries the map's buttons along.

*Recording: A finger pulls the search field at the bottom of a map up into a list of places, and two round glass buttons rise with it. A tap on a cafe moves the map there, draws the way and makes the cafe's pin larger. The location button brings the map back, and the sheet is pulled down to its field.*

```dart
import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF1A7BFF);

class const Place(
  final String name,
  final String kind,
  final IconData icon,
  final Color color,
  final int minutes,

  /// The corners of the street grid the way there turns at.
  final List<Offset> way,
) {
  Offset get at => _corner(way.last);
}

const _places = [
  Place(
    'Tidewater Cafe',
    'Cafe, open until 18:00',
    CupertinoIcons.drop_fill,
    Color(0xFFE8871E),
    9,
    [Offset(-1, 0), Offset(-1, -2)],
  ),
  Place(
    'Fern House',
    'Botanical garden',
    CupertinoIcons.tree,
    Color(0xFF2FA35B),
    13,
    [Offset(1, 0), Offset(1, 2), Offset(2, 2)],
  ),
  Place(
    'Paper and Ink',
    'Bookshop',
    CupertinoIcons.book_fill,
    Color(0xFF8E5BD0),
    12,
    [Offset(0, -3), Offset(1, -3)],
  ),
  Place(
    'Platform Five',
    'Station',
    CupertinoIcons.tram_fill,
    Color(0xFFD9425E),
    10,
    [Offset(2, 0), Offset(2, -1)],
  ),
  Place(
    'Old Harbour Baths',
    'Swimming, open until 21:00',
    CupertinoIcons.sun_max_fill,
    Color(0xFF1597C4),
    12,
    [Offset(0, 1), Offset(-1, 1), Offset(-1, 3)],
  ),
];

class const MapPage({super.key}) extends StatefulWidget {
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState() extends State<MapPage> {
  static const _low = 72.0;
  static const _high = 330.0;
  static const _capsule = GlassSheetDetent.height(_low);
  static const _half = GlassSheetDetent.height(_high);

  final _sheet = GlassSheetController();
  final _center = MotionValue<Offset>(Offset.zero);
  final _drawn = MotionValue<double>(0);
  final _lift = ValueNotifier<double>(0);
  Place? _goal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  @override
  void dispose() {
    _sheet.dispose();
    _lift.dispose();
    super.dispose();
  }

  void _show() => unawaited(
    showGlassSheet<void>(
      context: context,
      controller: _sheet,
      detents: const [_capsule, _half, GlassSheetDetent.large],
      largestUndimmedDetent: _half,
      isDismissible: false,
      scalesOnTouch: false,
      semanticLabel: 'Places',
      builder: (context) => PlacesSheet(
        onRisen: (risen) => _lift.value = (_low - _high) * risen,
        onChosen: _go,
      ),
    ),
  );

  void _go(Place place) {
    setState(() => _goal = place);
    _sheet.animateTo(_half);
    _drawn.target = 0;
    withSpring(const Spring(duration: 0.9), () {
      _center.target = place.at / 2 + const Offset(0, 185);
      _drawn.target = 1;
    });
  }

  void _comeBack() => withSpring(const Spring(duration: 0.7), () {
    _center.target = Offset.zero;
    _drawn.target = 0;
  });

  void _tap(TapUpDetails tap) {
    final middle = context.size!.center(Offset.zero);
    final at = tap.localPosition - middle + _center.value;
    for (final place in _places) {
      if ((place.at - at).distance < 24) return _go(place);
    }
  }

  @override
  Widget build(BuildContext context) {
    final town = _Town(
      dark: GlassTraits.of(context).brightness == Brightness.dark,
      style: DefaultTextStyle.of(context).style,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTapUp: _tap,
          onPanUpdate: (drag) => _center.target = _center.value - drag.delta,
          child: ColoredBox(
            color: town.land,
            child: MotionTransition(
              offset: MotionSelection(() => -_center.value),
              child: OverflowBox(
                maxWidth: 1200,
                maxHeight: 1500,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(child: CustomPaint(painter: town)),
                    CustomPaint(painter: _Way(_goal, _drawn)),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 14,
          bottom: 104,
          child: MotionTransition(
            translateY: _lift,
            child: _MapButtons(onLocate: _comeBack),
          ),
        ),
      ],
    );
  }
}

class const _MapButtons({required final VoidCallback onLocate})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = GlassButton.styleFrom(
      minimumSize: const Size.square(48),
      padding: EdgeInsets.zero,
      iconSize: 21,
    );
    return GlassGroup(
      merge: const GlassMerge.spacing(16),
      child: Column(
        spacing: 10,
        children: [
          GlassButton(
            onPressed: () {},
            semanticLabel: 'Layers',
            style: style,
            child: const Icon(CupertinoIcons.map_fill),
          ),
          GlassButton(
            onPressed: onLocate,
            semanticLabel: 'My location',
            style: style,
            child: const Icon(CupertinoIcons.location_fill),
          ),
        ],
      ),
    );
  }
}

class const PlacesSheet({
  required final ValueChanged<double> onRisen,
  required final ValueChanged<Place> onChosen,
  super.key,
}) extends StatefulWidget {
  @override
  State<PlacesSheet> createState() => _PlacesSheetState();
}

class _PlacesSheetState() extends State<PlacesSheet> {
  GlassSheetCapsule? _capsule;
  var _query = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _capsule?.removeListener(_moved);
    _capsule = GlassSheet.maybeCapsuleOf(context)?..addListener(_moved);
  }

  @override
  void dispose() {
    _capsule?.removeListener(_moved);
    super.dispose();
  }

  void _moved() => widget.onRisen(1 - _capsule!.share);

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: GlassSearchField(
          placeholder: 'Search the town',
          onTap: () => GlassSheet.of(context).animateTo(GlassSheetDetent.large),
          onChanged: (query) => setState(() => _query = query.toLowerCase()),
        ),
      ),
      Expanded(
        child: ListView(
          controller: GlassSheet.scrollControllerOf(context),
          padding: const EdgeInsets.only(top: 8, bottom: 20),
          children: [
            GlassListSection(
              header: const Text('Within a walk'),
              children: [
                for (final place in _places)
                  if ('${place.name} ${place.kind}'.toLowerCase().contains(
                    _query,
                  ))
                    GlassListRow(
                      id: place,
                      leading: _Badge(place),
                      title: Text(place.name),
                      subtitle: Text(place.kind),
                      detail: Text('${place.minutes} min'),
                      onPressed: () => widget.onChosen(place),
                    ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

class const _Badge(final Place place) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: place.color, shape: BoxShape.circle),
    child: SizedBox.square(
      dimension: 32,
      child: Icon(place.icon, size: 17, color: _white),
    ),
  );
}

const _tilt = -0.32;

/// Where a corner of the street grid lies, from where you stand.
Offset _corner(Offset at) {
  final (x, y) = (at.dx * 104, at.dy * 76);
  return Offset(
    x * math.cos(_tilt) - y * math.sin(_tilt),
    x * math.sin(_tilt) + y * math.cos(_tilt),
  );
}

/// The places, and the way to [goal] as far as it is drawn.
class _Way(final Place? goal, final MotionValue<double> drawn)
    extends CustomPainter {
  this : super(repaint: drawn);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final shown = drawn.value.clamp(0.0, 1.0);
    if (goal case final goal? when shown > 0) {
      final way = Path()
        ..addPolygon([
          for (final at in [Offset.zero, ...goal.way]) _corner(at),
        ], false);
      final line = way.computeMetrics().single;
      final part = line.extractPath(0, line.length * shown);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final (width, color) in const [(11.0, _white), (7.0, _blue)]) {
        canvas.drawPath(
          part,
          stroke
            ..strokeWidth = width
            ..color = color,
        );
      }
    }
    for (final place in _places) {
      final near = place == goal ? ((shown - 0.7) / 0.3).clamp(0.0, 1.0) : 0.0;
      final radius = 11 + 7 * Curves.easeOutBack.transform(near);
      _dot(canvas, place.at, radius, place.color);
      _write(
        canvas,
        String.fromCharCode(place.icon.codePoint),
        place.at,
        TextStyle(
          fontFamily: place.icon.fontFamily,
          package: place.icon.fontPackage,
          fontSize: radius,
          color: _white,
        ),
      );
    }
    canvas.drawCircle(
      Offset.zero,
      26,
      Paint()..color = const Color(0x331A7BFF),
    );
    _dot(canvas, Offset.zero, 9, _blue);
  }

  void _dot(Canvas canvas, Offset at, double radius, Color color) => canvas
    ..drawCircle(at, radius + 2.5, Paint()..color = _white)
    ..drawCircle(at, radius, Paint()..color = color);

  @override
  bool shouldRepaint(_Way old) => old.goal != goal;
}

void _write(Canvas canvas, String text, Offset center, TextStyle style) {
  final line = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  line.paint(canvas, center - line.size.center(Offset.zero));
}

/// The town: blocks and streets on a tilted grid, a park and the sea.
class const _Town({required final bool dark, required final TextStyle style})
    extends CustomPainter {
  Color get land => Color(dark ? 0xFF1B2530 : 0xFFF2EEE4);

  @override
  void paint(Canvas canvas, Size size) {
    Paint fill(int light, int night) =>
        Paint()..color = Color(dark ? night : light);
    Paint line(int light, int night, double width) => fill(light, night)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    final random = math.Random(4);
    final house = fill(0xFFE6DFD1, 0xFF263341);
    final water = fill(0xFF9CD3EE, 0xFF123C57);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..save()
      ..rotate(_tilt);
    for (var x = -7; x < 7; x++) {
      for (var y = -11; y < 11; y++) {
        final block = Rect.fromLTWH(x * 104, y * 76, 104, 76).deflate(11);
        var left = block.left;
        while (left < block.right - 12) {
          final width = 14 + random.nextDouble() * 20;
          final right = math.min(left + width, block.right);
          final depth = 18 + random.nextDouble() * 6;
          canvas
            ..drawRect(
              Rect.fromLTRB(left, block.top, right, block.top + depth),
              house,
            )
            ..drawRect(
              Rect.fromLTRB(left, block.bottom - depth, right, block.bottom),
              house,
            );
          left += width + 3;
        }
      }
    }
    canvas.drawRRect(
      RRect.fromLTRBR(110, 82, 412, 298, const Radius.circular(14)),
      fill(0xFFC6E5B8, 0xFF1F4233),
    );
    final tree = fill(0xFFA9D49A, 0xFF2A5643);
    for (var i = 0; i < 46; i++) {
      canvas.drawCircle(
        Offset(126 + random.nextDouble() * 270, 98 + random.nextDouble() * 184),
        4 + random.nextDouble() * 6,
        tree,
      );
    }
    final street = line(0xFFFFFFFF, 0xFF34424F, 9);
    for (var x = -7; x <= 7; x++) {
      canvas.drawLine(Offset(x * 104, -840), Offset(x * 104, 840), street);
    }
    for (var y = -11; y <= 11; y++) {
      canvas.drawLine(Offset(-730, y * 76), Offset(730, y * 76), street);
    }
    final road = Path()
      ..moveTo(-730, -76)
      ..lineTo(730, -76)
      ..moveTo(208, -840)
      ..lineTo(208, 840);
    canvas
      ..drawPath(road, line(0xFFE9BE5B, 0xFF6B5A33, 17))
      ..drawPath(road, line(0xFFFFDF8E, 0xFF8A7440, 13))
      ..restore();
    final sea = Path()
      ..moveTo(-600, -760)
      ..lineTo(-250, -760)
      ..cubicTo(-120, -560, -230, -420, -165, -300)
      ..cubicTo(-110, -190, -215, -90, -190, 40)
      ..cubicTo(-160, 180, -250, 240, -215, 380)
      ..cubicTo(-190, 520, -300, 640, -260, 760)
      ..lineTo(-600, 760)
      ..close();
    canvas
      ..drawPath(sea, line(0xFFF9E7B8, 0xFF3A4238, 16))
      ..drawPath(sea, water);
    for (final (name, at, size, light, night) in [
      ('Halcyon Bay', const Offset(-330, -70), 19.0, 0xFF3E8FB8, 0xFF5FA6CC),
      ('Fern Park', _corner(const Offset(2, 2)), 14.0, 0xFF3F7F3E, 0xFF7DBF8C),
      ('Old Town', _corner(const Offset(0, -2)), 15.0, 0xFF7B7364, 0xFFA7B3BF),
      ('Kiln Row', _corner(const Offset(-1, 1)), 13.0, 0xFF7B7364, 0xFFA7B3BF),
    ]) {
      _write(
        canvas,
        name,
        at,
        style.copyWith(
          fontSize: size,
          fontWeight: FontWeight.w600,
          color: Color(dark ? night : light),
          shadows: [Shadow(color: land, blurRadius: 3)],
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_Town old) => old.dark != dark || old.style != style;
}
```

The map is a `CustomPainter`, so the app needs no network and no key. Put your own map in its place
and the rest stays. The code is whole: open `MapPage` as a page of an app that has
a `GlassScope` above its navigator, as in [Your first app](guide/first-app). Without one, glass
draws flat.

## How it is built

### Three heights, the lowest one a search field

A detent is a height the sheet rests at. One of 100 points or less rests as a capsule that floats
clear of the edges, which is all it takes to turn a list into a search field:

`website/demos/lib/demos/apps/map_sheet.dart`

```dart
void _show() => unawaited(
  showGlassSheet<void>(
    context: context,
    controller: _sheet,
    detents: const [_capsule, _half, GlassSheetDetent.large],
    largestUndimmedDetent: _half,
    isDismissible: false,
    scalesOnTouch: false,
    semanticLabel: 'Places',
    builder: (context) => PlacesSheet(
      onRisen: (risen) => _lift.value = (_low - _high) * risen,
      onChosen: _go,
    ),
  ),
);
```

Three parameters make it a part of the page. `largestUndimmedDetent` keeps the map bright and open to
touches up to the middle height, and with `isDismissible` false the sheet has no lower place to go
than its field. With `scalesOnTouch` false it keeps its size under a finger.

### The buttons follow the sheet

The buttons live on the page and the sheet lives in a route above it. What joins them is
`GlassSheet.maybeCapsuleOf`: inside the sheet it gives a `GlassSheetCapsule`, whose `share` is 1 at
the capsule and 0 at the next height, and which tells its listeners whenever that changes.

`website/demos/lib/demos/apps/map_sheet.dart`

```dart
class const PlacesSheet({
  required final ValueChanged<double> onRisen,
  required final ValueChanged<Place> onChosen,
  super.key,
}) extends StatefulWidget {
  @override
  State<PlacesSheet> createState() => _PlacesSheetState();
}

class _PlacesSheetState() extends State<PlacesSheet> {
  GlassSheetCapsule? _capsule;
  var _query = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _capsule?.removeListener(_moved);
    _capsule = GlassSheet.maybeCapsuleOf(context)?..addListener(_moved);
  }

  @override
  void dispose() {
    _capsule?.removeListener(_moved);
    super.dispose();
  }

  void _moved() => widget.onRisen(1 - _capsule!.share);
```

The page multiplies that by the distance between the two heights, so the gap above the sheet stays
the same, and hands it to a `MotionTransition`:

`website/demos/lib/demos/apps/map_sheet.dart`

```dart
Positioned(
  right: 14,
  bottom: 104,
  child: MotionTransition(
    translateY: _lift,
    child: _MapButtons(onLocate: _comeBack),
  ),
),
```

Nothing on the page rebuilds while the sheet moves, under a finger or on its spring. `MotionTransition` moves
the layer its child is painted in, and the glass of the buttons reads the map at the new place.

Above the middle height `share` stays 0, so the buttons stay where they are and the sheet covers
them, as the controls of a map do.

### The camera is one value

The middle of the map is a `MotionValue`. A finger writes its `target` as it moves, and the map is
there at once. A place, tapped in the list or on the map, writes it inside `withSpring`, and the map
flies. The same spring draws the way:

`website/demos/lib/demos/apps/map_sheet.dart`

```dart
void _go(Place place) {
  setState(() => _goal = place);
  _sheet.animateTo(_half);
  _drawn.target = 0;
  withSpring(const Spring(duration: 0.9), () {
    _center.target = place.at / 2 + const Offset(0, 185);
    _drawn.target = 1;
  });
}

void _comeBack() => withSpring(const Spring(duration: 0.7), () {
  _center.target = Offset.zero;
  _drawn.target = 0;
});
```

A finger that lands during the flight takes the map from where it is: the pan starts at the `value` on
screen, and a write with no spring ends the one that ran.

**Paint a big picture once** The town is 1200 x 1500 points of streets and houses. A `RepaintBoundary` keeps its picture, and
  only the layer moves. The way and the pins stand above it in a painter of their own, which repaints
  while the way is drawn.

## Take it further

- Show a place in a sheet of its own: a `showGlassSheet` called with a `context` from inside this one
  stacks on it.
- Wrap the layers button in a `GlassMenuAnchor` that offers the kinds of map.
- Let a pinch zoom: take `onScaleUpdate` in place of `onPanUpdate`, which reports one finger's drag as
  `focalPointDelta` too, and give the scale to `MotionTransition.scale` in a second `MotionValue`.

The widgets of this page: [sheet](widgets/sheet), [search field](widgets/search-field),
[list](widgets/list), [button](widgets/button), [MotionValue](motion/values) and
[transitions](motion/transitions).
