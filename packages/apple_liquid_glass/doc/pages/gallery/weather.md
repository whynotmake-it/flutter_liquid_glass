---
title: Weather
---

# Weather

A weather page over a photo of the sky, with panels that fold under their titles and a lens that scrubs through the day.

*Recording: A finger drags a glass lens along a strip of hours. The mountains behind the page turn from day to dusk to a night with northern lights, and the temperature rolls down. Then the page scrolls, and each glass panel folds up under its own title.*

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

const white = Color(0xFFFFFFFF);
const dim = Color(0xB3FFFFFF);

/// The weather of a day from 6 in the morning, hour 6, to 3 at night, 27.
double degreesAt(double hour) => 13 + 8 * math.sin((hour - 9) / 12 * math.pi);

double nightAt(double hour) => ((hour - 19) / 3).clamp(0.0, 1.0);

double glowAt(double hour) =>
    (1 - (hour - 19).abs() / 2.6).clamp(0.0, 1.0) +
    (1 - (hour - 5.5).abs() / 2).clamp(0.0, 1.0);

String skyAt(double hour) => switch (hour) {
  < 8 => 'Sunrise',
  < 18 => 'Mostly Sunny',
  < 20.5 => 'Sunset',
  < 23 => 'Clear',
  _ => 'Northern Lights',
};

String clockAt(double hour) => switch (hour.round() % 24) {
  0 => '12 AM',
  12 => '12 PM',
  < 12 && final am => '$am AM',
  final pm => '${pm - 12} PM',
};

class const WeatherPage({super.key}) extends StatefulWidget {
  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState() extends State<WeatherPage> {
  final _hour = MotionValue<double>(15);

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: GlassPageScaffold(
      backgroundColor: const Color(0xFF0B1626),
      toolbar: GlassToolbar(
        items: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.map),
            semanticLabel: 'Map',
            onPressed: () {},
          ),
          const GlassBarSpacer.flexible(),
          GlassBarItem(
            icon: const Icon(CupertinoIcons.list_bullet),
            semanticLabel: 'Places',
            onPressed: () {},
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Sky(hour: _hour),
          CustomScrollView(
            slivers: [
              SliverPersistentHeader(pinned: true, delegate: Summary(_hour)),
              Panel(
                icon: CupertinoIcons.clock,
                title: 'Hourly forecast',
                child: DayStrip(hour: _hour),
              ),
              const Panel(
                icon: CupertinoIcons.calendar,
                title: '7-day forecast',
                child: Week(),
              ),
              const Panel(
                icon: CupertinoIcons.wind,
                title: 'Wind',
                child: Readings([
                  ('Wind', '11 km/h'),
                  ('Gusts', '24 km/h'),
                  ('From', 'NW'),
                ]),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 420)),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Day, dusk and night by the hour: two photos and the glow between them.
class const Sky({required final MotionValue<double> hour, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(image: Photo.alpine.image, fit: BoxFit.cover),
      MotionTransition(
        opacity: MotionSelection(() => glowAt(hour.value) * 0.75),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xCC46307A), Color(0xE6FF8A4C)],
            ),
          ),
        ),
      ),
      MotionTransition(
        opacity: MotionSelection(() => nightAt(hour.value)),
        child: Image(image: Photo.aurora.image, fit: BoxFit.cover),
      ),
    ],
  );
}

/// The place and its weather, large at rest and two lines once scrolled.
class const Summary(final MotionValue<double> hour)
    extends SliverPersistentHeaderDelegate {
  @override
  double get maxExtent => 272;

  @override
  double get minExtent => 124;

  @override
  bool shouldRebuild(Summary oldDelegate) => hour != oldDelegate.hour;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) {
    final folded = shrink / (maxExtent - minExtent);
    return ListenableBuilder(
      listenable: hour,
      builder: (context, _) {
        final now = hour.value;
        final degrees = '${degreesAt(now).round()}\u00b0';
        return DefaultTextStyle.merge(
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: white,
            fontSize: 17,
            fontWeight: FontWeight.w500,
            shadows: [Shadow(color: Color(0x73000000), blurRadius: 14)],
          ),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              const Positioned(
                top: 44,
                child: Text('Alder Lake', style: TextStyle(fontSize: 30)),
              ),
              Positioned(
                top: 84,
                child: Opacity(
                  opacity: (folded * 3 - 2).clamp(0, 1),
                  child: Text('$degrees  |  ${skyAt(now)}'),
                ),
              ),
              Positioned(
                top: 80 - shrink * 0.2,
                child: Opacity(
                  opacity: (1 - folded * 2).clamp(0, 1),
                  child: Column(
                    children: [
                      MotionNumericText(
                        degrees,
                        style: const TextStyle(
                          fontSize: 96,
                          height: 1.1,
                          fontWeight: FontWeight.w200,
                          letterSpacing: -4,
                        ),
                      ),
                      Text('${skyAt(now)} at ${clockAt(now)}'),
                      const Text('H:21\u00b0  L:5\u00b0'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The day as a strip of hours over the curve of its temperatures, with a
/// lens to drag along it.
class const DayStrip({required final MotionValue<double> hour, super.key})
    extends StatelessWidget {
  static const _height = 124.0;
  static const _icons = [
    CupertinoIcons.sunrise_fill,
    CupertinoIcons.cloud_sun_fill,
    CupertinoIcons.sun_max_fill,
    CupertinoIcons.sun_max_fill,
    CupertinoIcons.sunset_fill,
    CupertinoIcons.moon_stars_fill,
    CupertinoIcons.sparkles,
    CupertinoIcons.sparkles,
  ];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: hour,
    builder: (context, now, _) => RawGlassSlider(
      value: now,
      min: 6,
      max: 27,
      adjustmentStep: 1,
      semanticLabel: 'Hour',
      semanticFormatterCallback: clockAt,
      metrics: GlassSliderMetrics.ios.copyWith(
        height: _height,
        thumbSize: const Size(44, 112),
        liftedThumbSize: const Size(58, 128),
      ),
      onChanged: (value) => hour.target = value,
      builder: _look,
    ),
  );

  static Widget _look(BuildContext context, GlassSliderDetails details) =>
      Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: CurvePainter()),
          const Hours(_icons),
          GlassSurface.live(
            role: GlassRole.lens,
            frame: MotionSelection(
              () => details.thumb.value.copyWith(
                shape: const LiquidRoundedSuperellipse(radius: 22),
                lift: 1,
              ),
            ),
            child: const SizedBox.expand(),
          ),
        ],
      );
}

class const Hours(final List<IconData> icons, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, icon) in icons.indexed)
        Expanded(
          child: Column(
            children: [
              const SizedBox(height: 14),
              Text(
                clockAt(6 + index * 3),
                style: const TextStyle(color: dim, fontSize: 11),
              ),
              const SizedBox(height: 6),
              Icon(icon, color: const Color(0xFFFFD84D), size: 20),
              const Spacer(),
              Text(
                '${degreesAt(6 + index * 3).round()}\u00b0',
                style: const TextStyle(color: white, fontSize: 15),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
    ],
  );
}

class const CurvePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Path();
    for (var x = 0.0; x <= size.width; x += 3) {
      final hour = 6 + (x / size.width * 8 - 0.5) * 3;
      final y = 84 - (degreesAt(hour) - 13) * 1.6;
      x == 0 ? line.moveTo(x, y) : line.lineTo(x, y);
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF7FD1FF), Color(0xFFFFC53D), Color(0xFF6B7BFF)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(CurvePainter oldDelegate) => false;
}

class const Week({super.key}) extends StatelessWidget {
  static const _days = [
    ('Today', CupertinoIcons.sun_max_fill, 5, 21),
    ('Thu', CupertinoIcons.sun_max_fill, 7, 23),
    ('Fri', CupertinoIcons.cloud_sun_fill, 9, 20),
    ('Sat', CupertinoIcons.cloud_rain_fill, 8, 14),
    ('Sun', CupertinoIcons.cloud_fill, 4, 12),
    ('Mon', CupertinoIcons.cloud_sun_fill, 3, 16),
    ('Tue', CupertinoIcons.sun_max_fill, 6, 19),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (day, icon, low, high) in _days)
        SizedBox(
          height: 40,
          child: Row(
            children: [
              SizedBox(width: 62, child: Text(day)),
              Icon(icon, color: white, size: 20),
              SizedBox(
                width: 48,
                child: Text('$low\u00b0', textAlign: TextAlign.end),
              ),
              const SizedBox(width: 10),
              Expanded(child: _range(low, high)),
              SizedBox(
                width: 38,
                child: Text('$high\u00b0', textAlign: TextAlign.end),
              ),
            ],
          ),
        ),
    ],
  );

  static Widget _range(int low, int high) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(3),
    child: ColoredBox(
      color: const Color(0x33000000),
      child: Row(
        children: [
          Spacer(flex: low),
          Expanded(
            flex: high - low,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF5AC8FA), Color(0xFFFFB340)],
                ),
              ),
              child: SizedBox(height: 5),
            ),
          ),
          Spacer(flex: 25 - high),
        ],
      ),
    ),
  );
}

class const Readings(final List<(String, String)> readings, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (name, value) in readings)
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(color: dim, fontSize: 13)),
              Text(value, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 14),
            ],
          ),
        ),
    ],
  );
}

/// A glass panel that folds under its title as it scrolls past the line the
/// page pins to.
class const Panel({
  required final IconData icon,
  required final String title,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<Panel> createState() => _PanelState();
}

class _PanelState() extends State<Panel> {
  static const _title = 38.0;
  static const _gap = 10.0;

  final _presence = MotionSignal<double>(1);
  late final _frame = MotionSelection(
    () => GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 22),
      opacity: _presence.value,
    ),
  );

  @override
  Widget build(BuildContext context) => FoldingSliver(
    folded: _title + _gap,
    presence: _presence,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, _gap),
      child: GlassSurface.live(
        role: GlassRole.panel,
        frame: _frame,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: _title),
                child: ClipRect(
                  child: OverflowBox(
                    fit: OverflowBoxFit.deferToChild,
                    alignment: Alignment.bottomCenter,
                    maxHeight: double.infinity,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: white, fontSize: 17),
                      child: widget.child,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: _title,
                child: Row(
                  spacing: 6,
                  children: [
                    Icon(widget.icon, color: dim, size: 15),
                    Text(
                      widget.title,
                      style: const TextStyle(color: dim, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class const FoldingSliver({
  required final double folded,
  required final MotionSignal<double> presence,
  required super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderFoldingSliver createRenderObject(BuildContext context) =>
      RenderFoldingSliver(folded, presence);
}

class RenderFoldingSliver(
  final double folded,
  final MotionSignal<double> presence,
) extends RenderSliverSingleBoxAdapter {
  var _top = 0.0;

  @override
  void performLayout() {
    final child = this.child!;
    final width = constraints.asBoxConstraints();
    child.layout(width, parentUsesSize: true);
    final full = child.size.height;
    final passed = constraints.scrollOffset + math.max(0, constraints.overlap);
    final left = full - passed;
    final shown = math.max(left, folded);
    child.layout(width.tighten(height: shown), parentUsesSize: true);
    presence.write(presence.clock.now, (left / folded).clamp(0, 1));

    _top = full - constraints.scrollOffset - shown;
    (child.parentData! as SliverPhysicalParentData).paintOffset = Offset(
      0,
      _top,
    );
    geometry = SliverGeometry(
      scrollExtent: full,
      paintExtent: calculatePaintOffset(constraints, from: 0, to: full),
      maxPaintExtent: full,
      hasVisualOverflow: true,
    );
  }

  @override
  double childMainAxisPosition(RenderBox child) => _top;
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

This is the whole app but for its pictures: `Photo` holds this site's, so give `Sky` two photos of
your own, one by day and one by night. Open `WeatherPage` as a page of an app that has a `GlassScope`
above its navigator, as in [Your first app](guide/first-app): without one, glass draws flat.

## How it is built

### One number is the time of day

`_hour` is a `MotionValue` that holds the hour. The strip writes it, and the sky, the temperature
and the line under it read it. The sky is a stack of two photos with a warm gradient between them,
and a `MotionTransition` sets how much of each shows:

`website/demos/lib/demos/apps/weather.dart`

```dart
/// Day, dusk and night by the hour: two photos and the glow between them.
class const Sky({required final MotionValue<double> hour, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(image: Photo.alpine.image, fit: BoxFit.cover),
      MotionTransition(
        opacity: MotionSelection(() => glowAt(hour.value) * 0.75),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xCC46307A), Color(0xE6FF8A4C)],
            ),
          ),
        ),
      ),
      MotionTransition(
        opacity: MotionSelection(() => nightAt(hour.value)),
        child: Image(image: Photo.aurora.image, fit: BoxFit.cover),
      ),
    ],
  );
}
```

Dragging the lens rebuilds the summary and the slider. The photos are not rebuilt: only their opacity
changes, in the layer.

### The strip is a slider

The lens needs a value for every move of the finger, so it is a `RawGlassSlider` with a thumb almost
as tall as the strip. The builder draws the hours and the curve in place of a track, and puts a
`GlassSurface.live` with `GlassRole.lens` where `details.thumb` says:

`website/demos/lib/demos/apps/weather.dart`

```dart
@override
Widget build(BuildContext context) => ValueListenableBuilder(
  valueListenable: hour,
  builder: (context, now, _) => RawGlassSlider(
    value: now,
    min: 6,
    max: 27,
    adjustmentStep: 1,
    semanticLabel: 'Hour',
    semanticFormatterCallback: clockAt,
    metrics: GlassSliderMetrics.ios.copyWith(
      height: _height,
      thumbSize: const Size(44, 112),
      liftedThumbSize: const Size(58, 128),
    ),
    onChanged: (value) => hour.target = value,
    builder: _look,
  ),
);

static Widget _look(BuildContext context, GlassSliderDetails details) =>
    Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        const CustomPaint(painter: CurvePainter()),
        const Hours(_icons),
        GlassSurface.live(
          role: GlassRole.lens,
          frame: MotionSelection(
            () => details.thumb.value.copyWith(
              shape: const LiquidRoundedSuperellipse(radius: 22),
              lift: 1,
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ],
    );
```

`lift: 1` keeps it a lens at rest too, where the stock thumb settles into a white capsule. The lens is
the handle: as on the stock slider, a touch beside it does nothing. Keys and screen readers come with
the slider: an adjustment is one hour, and `semanticFormatterCallback` reads it out as a time.

`_look` is a static function, so a move of the lens does not build the hours again. A closure written
in `build` would be a new builder each time, and every move would build the strip again.

### A panel folds as it passes the line

A panel is a sliver of its own. It measures its child at full height, then lays it out again as tall
as what is still below the pinned summary, and never shorter than its title:

`website/demos/lib/demos/apps/weather.dart`

```dart
class const FoldingSliver({
  required final double folded,
  required final MotionSignal<double> presence,
  required super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderFoldingSliver createRenderObject(BuildContext context) =>
      RenderFoldingSliver(folded, presence);
}

class RenderFoldingSliver(
  final double folded,
  final MotionSignal<double> presence,
) extends RenderSliverSingleBoxAdapter {
  var _top = 0.0;

  @override
  void performLayout() {
    final child = this.child!;
    final width = constraints.asBoxConstraints();
    child.layout(width, parentUsesSize: true);
    final full = child.size.height;
    final passed = constraints.scrollOffset + math.max(0, constraints.overlap);
    final left = full - passed;
    final shown = math.max(left, folded);
    child.layout(width.tighten(height: shown), parentUsesSize: true);
    presence.write(presence.clock.now, (left / folded).clamp(0, 1));

    _top = full - constraints.scrollOffset - shown;
    (child.parentData! as SliverPhysicalParentData).paintOffset = Offset(
      0,
      _top,
    );
    geometry = SliverGeometry(
      scrollExtent: full,
      paintExtent: calculatePaintOffset(constraints, from: 0, to: full),
      maxPaintExtent: full,
      hasVisualOverflow: true,
    );
  }

  @override
  double childMainAxisPosition(RenderBox child) => _top;
}
```

The glass is the child's background, so it gets shorter with the child and keeps its corners round.
Once only the title is left the panel slides on, and `presence` takes the glass out with it.

### The glass fades as glass

`presence` goes into the `GlassFrame` of the panel and not into an `Opacity` around it. The surface
then fades its refraction and its light together with what is in it:

`website/demos/lib/demos/apps/weather.dart`

```dart
/// A glass panel that folds under its title as it scrolls past the line the
/// page pins to.
class const Panel({
  required final IconData icon,
  required final String title,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<Panel> createState() => _PanelState();
}

class _PanelState() extends State<Panel> {
  static const _title = 38.0;
  static const _gap = 10.0;

  final _presence = MotionSignal<double>(1);
  late final _frame = MotionSelection(
    () => GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 22),
      opacity: _presence.value,
    ),
  );

  @override
  Widget build(BuildContext context) => FoldingSliver(
    folded: _title + _gap,
    presence: _presence,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, _gap),
      child: GlassSurface.live(
        role: GlassRole.panel,
        frame: _frame,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: _title),
                child: ClipRect(
                  child: OverflowBox(
                    fit: OverflowBoxFit.deferToChild,
                    alignment: Alignment.bottomCenter,
                    maxHeight: double.infinity,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: white, fontSize: 17),
                      child: widget.child,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: _title,
                child: Row(
                  spacing: 6,
                  children: [
                    Icon(widget.icon, color: dim, size: 15),
                    Text(
                      widget.title,
                      style: const TextStyle(color: dim, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
```

## Take it further

- Feed `degreesAt` and `skyAt` from a forecast, and let a tap on a day in `Week` choose the day the
  strip shows.
- Put a second place beside this one in a `GlassPageView`.
- Let the week open into a page of its own with a `GlassPageRoute`.

The widgets of this page: [slider](widgets/slider), [raw controls](widgets/raw),
[toolbar](widgets/toolbar), [GlassSurface](glass/surface),
[lenses and magnifiers](glass/lenses), [MotionValue](motion/values) and
[transitions](motion/transitions).
