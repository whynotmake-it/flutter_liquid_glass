---
title: Controls and lenses
names: ActivityMotion, DatePickerCalendarMotion, DatePickerLabelMotion, DatePickerMotion, DatePickerPlacement, FlexLaw, FlexValues, GlassPickerCylinder, GlassPressContent, GlassPressMotion, GlassPressing, GlassSwipeSide, HoldRepeat, LensEvent, LensMotion, LensSelected, LensSlot, ListEditMotion, ListReorder, ListReorderPlacement, ListRowHighlightMotion, ListRowPlanner, OutlineDisclosureMotion, PageControlEvent, PageControlMotion, PageControlPicked, ProgressMotion, RefreshMotion, ScrollIndicatorMotion, SegmentHighlightMotion, SegmentedSelectorLayout, SelectorGeometry, SelectorLayout, SliderChangeEnded, SliderChanged, SliderEvent, SliderFelt, SliderMotion, SliderTrackEnds, SmallLensMotion, SwipeActionsMotion, SwipeRelease, SwipeReleaseResult, SwitchChanged, SwitchEvent, SwitchMotion, SwitchShown, TabBarSelectorLayout, TextLoupeMotion, TouchGlowMotion, placeDatePicker
---

# Controls and lenses

The laws of what sits under a finger: how glass is pressed, thumbs slide, selections travel, rows move and spinners turn, with their measured numbers.

*Recording: A finger pulls a square glass tile to the right. The tile stretches toward it and narrows across, and springs back when the finger lets go. A plot beside it draws its width and its height over time.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class const PulledTile(final GlassPressMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<PulledTile> createState() => _PulledTileState();
}

class _PulledTileState() extends State<PulledTile> {
  late final _interactions = [FollowInteraction(widget.motion)];
  late final _glass = widget.motion.select(
    (press) => press.pressing(
      const GlassFrame(shape: LiquidRoundedSuperellipse(radius: 34)),
    ),
  );
  late final _content = widget.motion.selectContent();

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: InputRegion(
      interactions: _interactions,
      child: GlassSurface.live(
        frame: _glass,
        child: SizedBox.square(
          dimension: 116,
          child: MotionTransition(
            offset: _content.offset,
            scaleX: _content.scaleX,
            scaleY: _content.scaleY,
            child: const Center(child: Text('Pull me')),
          ),
        ),
      ),
    ),
  );
}

class const PressDemo({super.key}) extends StatefulWidget {
  @override
  State<PressDemo> createState() => _PressDemoState();
}

class _PressDemoState() extends State<PressDemo> {
  final _motion = GlassPressMotion(size: const Size.square(116));

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      seconds: 2.5,
      low: 0.9,
      high: 1.3,
      rules: const [(1, '1'), (1.1, '1.1'), (1.2, '1.2')],
      lines: [
        Line('Width', GlassColors.systemBlue, () => _motion.scaleX),
        Line('Height', GlassColors.systemOrange, () => _motion.scaleY),
      ],
    ),
    child: PulledTile(_motion),
  );
}
```

`LawStage`, `LawPlot` and `Line` are in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

A law is the movement of one control as a class, without the widget. Each one here drives a control of the
library, so take the control if it does what you need, and the law when you build one that iOS does not have.
[The laws of iOS motion](motion/laws) shows how to host one. This page says what each computes and what you
draw from it.

## Press a piece of glass

`GlassPressMotion` is the press of every glass button. A touch lifts the whole surface, a finger that
drags away stretches it along the way and narrows it across, and its center leans after the finger.
Inside the surface a point of travel stretches a quarter as much as beyond its edge.

It takes the finger as a `PointerFollower`, so a [`FollowInteraction`](motion/follow) feeds it. Then draw
it one of two ways:

- `GlassPressing.pressing` returns your `GlassFrame` as pressed glass draws it: scaled, shifted and lit.
- `GlassPressing.selectContent` gives a `GlassPressContent`, the same movement as three selections for a
  `MotionTransition`. Use it for what lies on the glass, or for something that is no glass at all.

How far it lifts comes from its `size`. A surface less than 120 points long grows by 16 points on its
longer side, so a round button of 44 points becomes 60. On a longer one the shorter side decides: still 16
points up to a side of 44, then less and less, down to 4 from 160 on. `liftedScale` gives the result.

A `FlexLaw` says which parts of the press there are. A button's, `FlexLaw.button`, has them all: it
stretches, it lights up under the finger, and it begins 0.026 seconds after the touch. One of your own
starts without the light and the delay, so ask for them with `glows` and `touchDelay`; `stretches: false`
leaves only the lift. `GlassPressMotion.search` is the press of a search field, which lifts after 0.05
seconds and does not stretch.

To draw something else from it, read `values`. A `FlexValues` holds the two scales and the drift, and its
`lean` is where the center shows. Reduce Motion holds all four still and keeps the glow; that part is the
library's own.

### Light under the finger

`TouchGlowMotion` is that glow by itself: a wash over the whole surface and a spot that follows the
finger. Give its `glow` to `GlassFrame.glow`. `TouchGlowMotion.tabBar` makes a tab bar's.

| Moment | What it does |
| --- | --- |
| 0.026 s after the touch, 0.042 s on a tab bar | Both begin to rise |
| 50 points of travel | The spot turns twice as wide and half as strong |
| 0.02 s after the release | Both fall, the spot spreading to 4 times its size |

The spot is 93 points across on a tab bar, which is measured, and 66 on a button, which is the library's own.

## Repeat while a finger holds

*Recording: A finger holds a round glass plus button. The number of copies above it climbs by one every half second, then ten times a second, then twenty, and the plotted line bends upward at each change.*

`HoldRepeat` is the clock behind a stepper that keeps counting. It repeats for the first time after half a
second and gets faster as you go on:

| Repeats so far | Time to the next |
| --- | --- |
| 0 to 5 | 0.5 s |
| 6 to 19 | 0.1 s |
| 20 and more | 0.05 s |

It is no motion and moves nothing by itself. Start it at the touch, reset it at the release and ask it on
every step whether a repeat fires. With `fires: false`, for a finger that slid off or a value at its end,
the repeat is skipped and the pace drops back to the slow one.

`website/demos/lib/demos/laws/repeat.dart`

```dart
final class CopiesMotion() extends Motion {
  final _repeat = HoldRepeat();
  int copies = 1;
  var _heldLong = false;

  @override
  bool get holds => _repeat.due != null;

  void press(double t) {
    advance(t);
    _repeat.start(t);
    changed();
  }

  void release(double t) {
    advance(t);
    _heldLong = _repeat.repeated;
    _repeat.reset();
    changed();
  }

  void tap(double t) {
    advance(t);
    if (!_heldLong) copies++;
    _heldLong = false;
    changed();
  }

  @override
  void didAdvance(double t) {
    while (_repeat.advance(t, fires: true)) {
      copies++;
    }
  }
}
```

`holds` keeps the motion stepping while nothing on screen moves. A tap adds its copy at the release, and a
hold that has repeated adds none.

## Drag a thumb

*Recording: A finger drags a glass bead along a rail with five shutter speeds. The plot shows the finger as a straight slope and the bead as a staircase: it waits near each stop and crosses to the next one late.*

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class const ShutterRail(final SliderMotion motion, {super.key})
    extends StatefulWidget {
  static const rail = Key('rail');
  static const stops = ['1/30', '1/60', '1/125', '1/250', '1/500'];

  @override
  State<ShutterRail> createState() => _ShutterRailState();
}

class _ShutterRailState() extends State<ShutterRail> {
  late final List<Interaction> _interactions = [
    FollowInteraction(
      RailFinger(widget.motion),
      role: InteractionRole.observer,
    ),
    DragInteraction(axis: Axis.horizontal),
  ];
  late final _bead = widget.motion.select((motion) {
    final lens = motion.lens;
    final size = lens.size(motion.now);
    return GlassFrame(
      rect: Rect.fromCenter(
        center: Offset(motion.thumbCenter + lens.shift(motion.now), 28),
        width: size.width * lens.scaleX(motion.now),
        height: size.height * lens.scaleY(motion.now),
      ),
      lift: lens.progress(motion.now).clamp(0.0, 1.0),
    );
  });
  late final _stop = widget.motion.select(
    (motion) => (motion.value * (motion.ticks - 1)).round(),
  );

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: ValueListenableBuilder(
      valueListenable: _stop,
      builder: (context, stop, child) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text(
            ShutterRail.stops[stop],
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: Color(0xFFFFFFFF),
            ),
          ),
          InputRegion(
            interactions: _interactions,
            semantics: SemanticsProperties(
              label: 'Shutter',
              value: ShutterRail.stops[stop],
            ),
            child: child!,
          ),
        ],
      ),
      child: SizedBox(
        key: ShutterRail.rail,
        width: widget.motion.width,
        height: 56,
        child: CustomPaint(
          painter: RailPainter(widget.motion.tickCenters),
          child: GlassSurface.live(
            role: GlassRole.lens,
            frame: _bead,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

class RailFinger(final SliderMotion motion) extends PointerFollower {
  @override
  void down(PointerDownInput input) =>
      motion.pointerDown(input.time, input.position.dx);

  @override
  void move(PointerMoveInput input) =>
      motion.pointerMove(input.time, input.position.dx);

  @override
  void up(PointerUpInput input) =>
      motion.pointerUp(input.time, input.position.dx);

  @override
  void cancel(PointerCancelInput input) => motion.pointerCancel(input.time);
}

class RailPainter(final List<double> stops) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final line = Paint()
      ..color = const Color(0x99FFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(stops.first, y), Offset(stops.last, y), line);
    for (final x in stops) {
      canvas.drawCircle(
        Offset(x, y),
        5.5,
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(RailPainter old) => old.stops != stops;
}

class const StopsDemo({super.key}) extends StatefulWidget {
  @override
  State<StopsDemo> createState() => _StopsDemoState();
}

class _StopsDemoState() extends State<StopsDemo> {
  final _motion = SliderMotion(
    width: 216,
    value: 0,
    ticks: 5,
    metrics: GlassSliderMetrics.ios.copyWith(
      thumbSize: const Size(34, 34),
      liftedThumbSize: const Size(52, 52),
    ),
  );
  var _grab = 0.0;
  var _from = 0.0;
  var _finger = 0.0;

  void _land(double x) {
    _grab = x;
    _from = _finger = _motion.position;
  }

  void _follow(double x) {
    final travel = x - _grab;
    final past = math.max(0, travel.abs() - SliderMotion.panSlop);
    _finger = (_from + travel.sign * past / _motion.width).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.dunes,
    plot: LawPlot(
      law: _motion,
      seconds: 3,
      low: -0.06,
      high: 1.06,
      rules: const [(0, '1'), (0.25, '2'), (0.5, '3'), (0.75, '4'), (1, '5')],
      lines: [
        Line('Bead', GlassColors.systemBlue, () => _motion.position),
        Line('Finger', GlassColors.systemGray, () => _finger),
      ],
    ),
    child: Listener(
      onPointerDown: (touch) => _land(touch.position.dx),
      onPointerMove: (touch) => _follow(touch.position.dx),
      child: ShutterRail(_motion),
    ),
  );
}
```

`LawStage`, `LawPlot` and `Line` are in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

`SliderMotion` turns a finger on a track into a value from 0 to 1. The rail above gives it five `ticks`
and reads two things back: `thumbCenter` for the bead, and `value` for the number. The touch goes in as a
place along the track, from its left end.

The staircase is the detent. The bead leaves its stop by the fifth power of how far the finger has gone
toward the midpoint, so it hardly moves for most of the way and then runs across. With
`snapsToTicks: false` a tick only catches the value within 5 % of the track around it.

| | |
| --- | --- |
| A drag begins after | 10 points, which the thumb never makes up |
| The thumb can be caught | 24 points to either side of its center |
| The track stretches past an end by | up to 12 points, and grows up to 4 points thinner |
| It returns | 0.035 s after the release |
| A fling picks another stop from | 10 points of projected travel |

`GlassSliderMetrics` holds the sizes. `fillEnd`, `trackEnds` (a `SliderTrackEnds`) and
`currentTrackHeight` draw the track, `tickCenters` its marks. `enabledMin` and `enabledMax` bound what a
drag can reach, and with `showsThumb` off the whole track is the handle. A `SliderEvent` is a
`SliderChanged` for each new value, a `SliderChangeEnded` once the drag and the glide after it are over, or a
`SliderFelt` when the finger reaches an end or, with `detent`, another stop: play your haptic there. A slider
with stops ends at the release, since its value is settled by then.

### Switch

`SwitchMotion` runs a thumb between two ends. A tap toggles at the release. A drag moves the thumb across as
soon as it has gone 25 points toward the other side, and back again after 25 points the other way. That only
changes what the switch shows; `value` follows when the finger lifts. A drag that never got that far counts
as a tap.

| | |
| --- | --- |
| The thumb travels | 22 points, in about 0.3 s |
| The color follows | in 0.68 s toward on, 0.4 s toward off |
| After a drag flips it, the color waits | 0.09 s |
| A drag that starts within 0.1 s of the touch first crosses | 5 points |

`GlassSwitchMetrics` sets another size, and the distances above grow with its travel. A `SwitchEvent` is
either `SwitchShown`, the moment the switch looks different, or `SwitchChanged`, the moment you save. The
first comes at every turn of a drag, the second once, after the release.

### The bead itself

The slider and the switch both hold a `SmallLensMotion` as `lens`. It is the white thumb that rises into clear
glass. Take it alone
for any small handle of your own: give it a size at rest, a size lifted and a position as a function of
time.

```dart
final lens = SmallLensMotion(
  restSize: const Size(28, 28),
  liftedSize: const Size(44, 44),
  position: (t) => handle.valueAt(t),
);

void grab(double t) => lens.lift(t);
void drop(double t) => lens.unlift(t);
```

Its values are methods that take the time to answer for, `lens.progress(lens.now)` in a selection. `progress`
goes from 0 to 1 as it turns into glass, `size` is how large it is by then, and `scaleX`, `scaleY` and
`shift` deform it as it speeds up. A lens stays up for at least 0.22 seconds, so a quick tap
still shows it. When its position takes a new course, call `follow`; when it jumps, `resetFlex`.

## Move a selection

`LensMotion` is the lens that travels between the items of a segmented control or a tab bar. Give it a
`LensSlot` for each item, the center and width it may rest at, and pick the character:
`LensMotion.segmented` or `LensMotion.tabBar`, which also lets the whole bar swell under the finger.

```dart
final lens = LensMotion.tabBar(
  slots: const [
    LensSlot(center: 48, width: 88),
    LensSlot(center: 136, width: 88),
    LensSlot(center: 224, width: 88),
  ],
  selected: 0,
  height: 54,
  chromeSize: const Size(272, 62),
  onEvent: (event) {
    if (event case LensSelected(:final index)) show(index);
  },
);
```

Draw the lens around `center`, `size` large, scaled by `scaleX` and `scaleY`, and as clear as `lift` says.
`chrome` is the bar's own swelling, as `FlexValues`. Besides the pointer calls there are four ways to move it:

- `select` travels to an item without lifting, for a key or a change from the app. It raises `LensSelected`
  as a tap does, so pass `notify: false` when the change came from the app.
- `place` puts it there at once.
- `reslot` keeps it in place on screen while items come and go around it.
- `pointerDrag` picks it up under a finger that is already down.

`isSelectable` refuses an item. The lens will not go there, and the bar still swells under the touch.
`LensSelected` is the only `LensEvent`.

`SelectorLayout` works out the slots. It is what [`RawGlassSelector`](widgets/raw) takes to look like one
control or the other: `SegmentedSelectorLayout` shares the width equally, by content or by fixed widths, in the
sizes of `GlassSegmentedMetrics`, and `TabBarSelectorLayout` lays out a floating bar. Call `geometry` with the
width there is and the natural width of each item to get a `SelectorGeometry` for a drawing of your own.

`SegmentHighlightMotion` dims the label under the finger to 20 %, over 0.47 seconds, and brings it back in
0.2. On a dark background iOS dims it to 40 %: pass `SegmentHighlightMotion.darkDimmedOpacity` there.

## Show that something is running

*Recording: A flower of eight white petals turns on clear glass, its brightest petal moving around with a fading tail. Beside it a grid shows how bright each petal is in each of the sixteen images of a turn.*

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class const Petals(final ActivityMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<Petals> createState() => _PetalsState();
}

class _PetalsState() extends State<Petals> {
  late final _image = widget.motion.select((motion) => motion.image);

  @override
  void initState() {
    super.initState();
    widget.motion.start(MotionClock.instance.now);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: CustomPaint(
      size: const Size.square(120),
      painter: PetalPainter(_image),
    ),
  );
}

class PetalPainter(final MotionSelection<int> image) extends CustomPainter {
  this : super(repaint: image);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    for (var spoke = 0; spoke < ActivityMotion.spokes; spoke++) {
      final light = ActivityMotion.brightness(spoke, image.value);
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: const Offset(0, -38),
            width: 26,
            height: 40,
          ),
          Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: light),
        )
        ..rotate(2 * math.pi / ActivityMotion.spokes);
    }
  }

  @override
  bool shouldRepaint(PetalPainter old) => old.image != image;
}

class const ActivityDemo({super.key}) extends StatefulWidget {
  @override
  State<ActivityDemo> createState() => _ActivityDemoState();
}

class _ActivityDemoState() extends State<ActivityDemo> {
  final _motion = ActivityMotion();
  late final _image = _motion.select((motion) => motion.image);

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.aurora,
    plot: CustomPaint(
      size: Size.infinite,
      painter: _Turn(
        _image,
        ink: GlassColors.label.resolveFrom(context),
        tint: GlassColors.systemPink.resolveFrom(context),
      ),
    ),
    child: GlassSurface(
      glass: const Glass.clear(),
      shape: const LiquidOval(),
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Petals(_motion),
      ),
    ),
  );
}

class _Turn(
  final MotionSelection<int> image, {
  required final Color ink,
  required final Color tint,
}) extends CustomPainter {
  this : super(repaint: image);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 58.0;
    const foot = 20.0;
    final width = (size.width - left) / ActivityMotion.images;
    final height = (size.height - foot) / ActivityMotion.spokes;
    for (var spoke = 0; spoke < ActivityMotion.spokes; spoke++) {
      if (spoke.isEven) {
        _label(
          canvas,
          'Petal ${spoke + 1}',
          (label) => Offset(0, (spoke + 0.5) * height - label.height / 2),
        );
      }
      for (var image = 0; image < ActivityMotion.images; image++) {
        final light = ActivityMotion.brightness(spoke, image);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              left + image * width,
              spoke * height,
              width,
              height,
            ).deflate(1.5),
            const Radius.circular(3),
          ),
          Paint()
            ..color = (image == this.image.value ? tint : ink).withValues(
              alpha: light,
            ),
        );
      }
    }
    for (final (at, text) in const [(0.0, '0 s'), (0.5, '0.4 s')]) {
      _label(
        canvas,
        text,
        (label) => Offset(
          left + 2 + at * (size.width - left),
          size.height - label.height,
        ),
      );
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset Function(TextPainter label) at,
  ) {
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          color: ink.withValues(alpha: 0.62),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label
      ..paint(canvas, at(label))
      ..dispose();
  }

  @override
  bool shouldRepaint(_Turn old) => old.ink != ink || old.image != image;
}
```

`LawStage` is in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

`ActivityMotion` is a spinner without a look. It counts through 16 images in 0.8 seconds, and
`ActivityMotion.brightness` tells you how bright each of the 8 spokes is in one of them. The brightest is at
84 %, four spokes fade behind it, and the rest stay at 32 % of that. It stands still until you call `start`,
and a stopped spinner keeps its image and goes on from there.

`ProgressMotion` moves a bar at a constant speed: one whole bar a second, so a step of a tenth takes a
tenth. `set` goes to a value, at once or `animated`, and `run` fills over a time you give. Two changes that
overlap add up. Select its two values, `fraction` and `opacity`, to draw them:

```dart
const barWidth = 300.0;
final motion = ProgressMotion(progress: 0)..travel = barWidth;
final fraction = motion.select((m) => m.fraction.valueAt(m.now));

void play(double seconds) => motion.run(motion.clock.now, 0, 1, seconds);
```

`travel` is how far the fill goes from an empty bar to a full one. A slow fill asks for a frame each time it
has grown by a third of a point, which is 5 a second for these 300 points in three minutes. Until you set
it, the motion takes the bar for 1000 points long and asks more often.

`RefreshMotion` is the pull above a list. `RefreshMotion.triggerPullFor` says how far the content has to come
down in a view of some height: about a fifth of it, 173 points in a window of 874. `pull` shows the ticks one
after another, all of them at `RefreshMotion.fullPullFor`. `trigger` starts them turning once a second, `end`
runs them on to the next half turn in 0.3 seconds, and `reset` clears it for the next pull. Draw each with
`tickOpacity`, turn them all by `rotation` and fade the whole by `opacity`.

## Move the rows of a list

`ListRowHighlightMotion` decides when a touched row turns gray. Inside a scroll view it waits 0.15 seconds, in
case the touch becomes a scroll, and a shorter tap shows it at the release. It fades out over half a second.
`setSelected` keeps it.

`ListRowPlanner` gives a [`MotionLayout`](motion/layout) the movement of a list: every row on one spring of
0.3 seconds, and rows that come or go in the pose of a `GlassListRowAnimation`. Change the rows inside
[`withSpring`](motion/values), since a change outside one jumps. Give it `levelOf`, how deep each row stands,
and an outline unfolds from under its parent, on 0.25 seconds. That takes the default animation,
`GlassListRowAnimation.automatic`.

```dart
MotionLayout(
  planner: const ListRowPlanner(rowAnimation: GlassListRowAnimation.left),
  layoutBuilder: rows,
  children: [
    for (final stop in stops) StopRow(key: ValueKey(stop), stop),
  ],
)
```

Two smaller ones go with it. `ListEditMotion` runs a row in and out of editing, as `progress` from 0 to 1, and
`OutlineDisclosureMotion` turns the chevron of an outline by a quarter.

`ListReorder` is a dragged row. `ListReorder.place` says between which rows it stands, as a
`ListReorderPlacement`: a neighbor gives way once the center of the held row passes the edge between the two as
they would stand after the swap. `ListReorder.giveWay` runs that change on the right spring, and
`ListReorder.land` lets go of the row.

### Swipe a row open

`SwipeActionsMotion` moves a row off its actions. Before the first touch tell it the `rowWidth` and how many
buttons each side has, `trailingCount` and `leadingCount`: a side with none does not move. Then `grab`, `drag`
and `release`. `drag` takes the finger's travel without the first 25 points. Draw the row at `offset` and each
button `buttonWidth` wide.

`release` answers with a `SwipeReleaseResult`: the `GlassSwipeSide` it was on and a `SwipeRelease`.

- `closes`: It closes.
- `opens`: It settles open on its actions.
- `performs`: Its first action runs, a full swipe: a destructive trailing one sweeps the row off, any other sends it home.

| | |
| --- | --- |
| The row starts to move after | 25 points |
| A release goes by its direction above | 50 points a second, and by half the strip below |
| A full swipe commits at | 52.5 % of the row, and at least 20 points past the buttons |
| One that deletes commits | about 86 points short of the row's width, 51 on the leading side |
| The row settles | on a spring of 0.49 s without overshoot |

Past the last button a row without a full swipe follows by the power 0.7 of the excess: 10 points of finger
give 5 of row.

## Pick a page, a row or a day

`PageControlMotion` runs the dots. A tap steps a page toward the side of the current dot it lands on. A finger
that rests for 0.15 seconds scrubs instead, and goes on walking when you hold it past an end. Each page it comes
to arrives as a `PageControlPicked`, with `scrubbed` true for a scrub; that is the only `PageControlEvent`. The
pointer calls count from the first dot, and `contentX` turns a touch into that.

`indicatorRects` tells you where to paint, `width`, `scaleOf` and `fillOpacity` how. More than 8 pages show as a
window that glides. With `showsProgress` the current dot is a capsule that fills up. `startTimerPage`,
`pauseTimer` and `resumeTimer` run a slide show through it, and `onTimerEnd` is where you turn the page.

`GlassPickerCylinder` is the drum a wheel turns on. A picker of 216 points with rows of 32 turns 19 rows to
the circle, on a radius of 97.26 points. It fits Flutter's own wheel:

```dart
const drum = GlassPickerCylinder(height: 216, row: 32);

final wheel = ListWheelScrollView(
  itemExtent: drum.row,
  diameterRatio: drum.diameterRatioIn(216),
  squeeze: drum.squeezeIn(216),
  perspective: GlassPickerCylinder.perspective,
  children: [for (final minute in minutes) Text('$minute')],
);
```

`offsetOf` gives the place of a row as you see it, for a marker drawn beside the wheel.

A compact date picker has four pieces:

| Piece | What it computes |
| --- | --- |
| `placeDatePicker` | A `DatePickerPlacement`: the overlay's `rect`, below its label or above, and the `anchor` it grows from |
| `DatePickerMotion` | Opening and closing about that anchor, and the change from date to time |
| `DatePickerCalendarMotion` | Turning a month by a tap or under a finger, and the way to the year wheels |
| `DatePickerLabelMotion` | The label dimming under a finger |

The calendar is 320 x 332 points, in a month of six weeks too: its rows shrink to 38. Months turn one at a
time, and taps that come faster wait in line. `onTurn` tells you when to show another month. A dragged one goes
on when it is flung faster than 300 points a second, and otherwise to the nearer side.

## Show where the page is

`ScrollIndicatorMotion` is the thin bar beside a scrolling page. `ScrollIndicatorMotion.thumbRect` places it, and
`opacity` and `thickness` say how it looks now.

| | |
| --- | --- |
| At rest | 3 points thick, 3 from the edge, at least 36 long; nothing where the content fits |
| Past an end | It shrinks, down to 7 points |
| Held | 8 points thick, after a press of 0.115 s |
| `flash` | In over 0.5 s, there until 1 s, out over 0.5 s |

`ScrollIndicatorMotion.scrubRatio` turns the travel of a held bar into the travel of the page.
`ScrollIndicatorMotion.colorForShade` gives the color for a `GlassScrollIndicatorShade`, and
`ScrollIndicatorMotion.lumaColor` one for how bright the page beneath is.

## Magnify what a finger hides

`TextLoupeMotion` raises a loupe over a line of text. Call `open` with the caret and the point the finger aims
at, `move` as it goes and `close` at the end. Then draw a capsule at `bodyAt`, as visible as `opacityAt` says,
and the text under it `zoomAt` times larger about `zoomCenterShownAt`.

It is 115 x 85 points, stands 75 above the line and magnifies 1.25 times. The body follows a finger in steady
motion by 0.084 seconds, and comes no closer than 8 points to the left side of its bounds or 16 to the right.
It follows the finger along the line and takes its height from the caret, so it works over a waveform or a
timeline as well as over text.

## Everything on this page

- ActivityMotion: UIKit's activity indicator turning: `images` images a `turn` of 0.8 s, each a step of half a spoke for the brightest one, so it stands on a spoke and between two in turn.
- DatePickerCalendarMotion: The motion of a date picker's calendar: its month page turns and its change between the day grid and the month and year wheels.
- DatePickerLabelMotion: The press highlight of a compact date picker's label: the text dims under a finger over 0.47 s on [`Curves.ease`](https://api.flutter.dev/flutter/animation/Curves/ease-constant.html) and comes back on release.
- DatePickerMotion: The motion of a compact date picker's overlay: opening out of its label and closing back, and a switch between the date and the time picker.
- DatePickerPlacement: Where the overlay of a compact date picker sits.
- FlexLaw: How a `GlassPressMotion` takes a touch: whether it stretches after a dragging finger and glows, and how late it takes the touch up.
- FlexValues: The four channels a flex deforms a surface by: the scale of its width and height and the drift of its center.
- GlassPickerCylinder: The cylinder an iOS 27 picker wheel turns its rows on, `UIPickerView`'s and `UIDatePicker`'s wheels alike.
- GlassPressContent: What content worn whole by a pressed surface follows, each bound once as a selection: the surface's lean and its scales about its center, the offset, scaleX and scaleY of a `MotionTransition`.
- GlassPressMotion: The press iOS gives one glass surface: the lift, the stretch and shift toward a finger that drags, and the touch glow.
- GlassPressing: What a `GlassPressMotion` does to the surface it presses: the one mapping from a press to what is drawn.
- GlassSwipeSide: A side of a swiped row: the edge its actions stand at.
- HoldRepeat: UIKit's autorepeat of a control held down: the first repeat 0.5 s after the touch, then every 0.5 s for five repeats, every 0.1 s up to the twentieth and every 0.05 s after.
- LensEvent: What a `LensMotion` tells its host.
- LensMotion: The motion of a liquid selection lens: a pure function of the touches it is fed and the time it is advanced to.
- LensSelected: The selection changed to `index`.
- LensSlot: A slot the lens can rest in: its center and width along the track.
- ListEditMotion: A list row's change into and out of editing: `progress` runs from 0, out of editing, to 1 on UIKit's table spring, critically damped at 0.3, which moves the content, slides and fades the edit control in and fades the reorder control.
- ListReorder: UIKit's reorder drag of a table row: where the held row stands as it moves, how the rows that give way move, and how a dropped row lands.
- ListReorderPlacement: Where `ListReorder.place` stands a held row: its index among the rows and where its place starts.
- ListRowHighlightMotion: The highlight of a tappable list row (UIKit `UITableViewCell` in a table).
- ListRowPlanner: Plans a list change as UIKit's table animates it: every row moves on one critically damped spring of response 0.3 (stiffness 438.65, damping 41.89), whatever spring the change came with, and a row that leaves or arrives wears `rowAnimation`'s pose.
- OutlineDisclosureMotion: The turn of an outline row's disclosure chevron: 0 pointing forward, 1 pointing down, a quarter turn on the critically damped 0.25 s spring a UIKit collection view list moves on, not the 0.3 s table spring of the rows (`ListEditMotion`).
- PageControlEvent: What a `PageControlMotion` tells its host.
- PageControlMotion: The motion of an iOS 27 page control's indicators.
- PageControlPicked: A touch picked `page`: a tap on one side of the current page's dot, or a scrubbing finger (`scrubbed`) that moved the control to another page.
- ProgressMotion: UIKit's progress view as its progress changes: an animated change moves at one bar a second, `fraction` travelling linearly for as many seconds as the progress changes, and at least `fadeDuration` when the fill appears or leaves, its `opacity` ramping on the same clock.
- RefreshMotion: UIKit's refresh control as the content is pulled, refreshes and ends.
- ScrollIndicatorMotion: The motion, geometry and luma-reactive color law of iOS 27's scroll indicator.
- SegmentHighlightMotion: The dimming of a segmented control's labels under the finger (UIKit `UISegmentedControl`'s segment labels).
- SegmentedSelectorLayout: A segmented control's layout: a `fixed` width keeps a segment at that width; with `proportional` the rest is shared by what each item claims.
- SelectorGeometry: The layout of a selector's row: its size, where each item's slot lies, where the lens rests at each item and where the track or bar is drawn, for a `GlassSelectorMotion` in the room it is given.
- SelectorLayout: How a selector lays out its items: as a segmented control (`SegmentedSelectorLayout`) or as a tab bar (`TabBarSelectorLayout`), each with what only it reads.
- SliderChangeEnded: A drag, and the glide after it, ended on `value`, 0 to 1; so does a cancelled drag.
- SliderChanged: The user changed the value to `value`, 0 to 1.
- SliderEvent: What a `SliderMotion` tells its host.
- SliderFelt: A dragging finger took the value onto either end, or, with `detent`, onto another inner stop of a stepped slider: the moments UIKit's slider plays its end and detent haptics.
- SliderMotion: The motion of an iOS 27 slider: value, thumb lens and track stretch.
- SliderTrackEnds: Where a slider's track ends, stretch included.
- SmallLensMotion: The small liquid lens of a switch's or slider's thumb.
- SwipeActionsMotion: How far a swiped row is moved (negative toward its trailing edge, which shows its trailing actions; positive toward its leading edge), where it goes when the finger lets go, and where its action buttons stand.
- SwipeRelease: Where a released swiped row goes.
- SwipeReleaseResult: Where a swiped row goes as the finger lets go, and the side it stood on.
- SwitchChanged: The user toggled the switch to `on`.
- SwitchEvent: What a `SwitchMotion` tells its host.
- SwitchMotion: The motion of an iOS 27 switch: thumb, track color and thumb lens.
- SwitchShown: A touch changed the state the switch shows to `on`: a drag committing or uncommitting, or a release that toggles.
- TabBarSelectorLayout: A tab bar's layout by `metrics`: with `spans` its box fills the room while the bar draws in it, centered unless `host` stands it at the leading side, and `host` lays the bar out as a host of other chrome.
- TextLoupeMotion: The text loupe of iOS 27: the magnifying glass a long press, a caret grab or a handle drag raises over a text field's caret, as UIKit draws it.
- TouchGlowMotion: The touch glow of a pressed glass surface as a function of time: the glows of the glass press iOS gives, on iOS 27's tab bar and open menu, which share the law and differ in `diameter`, `riseLag` and their peaks.
- placeDatePicker: Places the overlay of a compact date picker of `size` for a `label` in `screen`, as UIKit does on iOS 27.
