---
title: The laws of iOS motion
---

# The laws of iOS motion

Take the motion of the library's switch, sheet or menu without the widget, and run it in one of your own.

*Recording: A tall switch over a mountain lake: a tap sends its glass bead up while the night behind it turns into day, and a drag brings it down again. Beside it a plot draws where the thumb is, how far it has turned into glass and how far the color has changed.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class SkyInput(final SwitchMotion motion) extends PressInteraction {
  @override
  Set<Axis> get dragAxes => const {Axis.vertical};

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case ActivateInput():
        motion.setValue(input.time, value: !motion.value);
        return InteractionUpdate.activated(input);
      case PointerDownInput() when accepts(input):
        motion.pointerDown(input.time, -input.position.dy);
      case PointerMoveInput() when input.pointer == pointer:
        motion.pointerMove(input.time, -input.position.dy);
      case PointerUpInput() when input.pointer == pointer:
        motion.pointerUp(input.time, -input.position.dy);
      case PointerCancelInput() when input.pointer == pointer:
        motion.pointerCancel(input.time);
      default:
    }
    return super.handle(input);
  }
}

class const SkySwitch(final SwitchMotion motion, {super.key})
    extends StatefulWidget {
  static const metrics = GlassSwitchMetrics(
    trackSize: Size(150, 68),
    inset: 5,
    thumbSize: Size.square(58),
    liftedThumbSize: Size.square(84),
  );

  @override
  State<SkySwitch> createState() => _SkySwitchState();
}

class _SkySwitchState() extends State<SkySwitch> {
  static const _night = [Color(0xFF070B24), Color(0xFF3A3F8F)];
  static const _day = [Color(0xFF1479E8), Color(0xFFA9DEFF)];

  late final _interactions = [SkyInput(widget.motion)];
  late final _isDay = widget.motion.select((motion) => motion.value);
  late final _light = widget.motion.select((motion) => motion.color);

  late final _sun = widget.motion.select((motion) {
    final SwitchMotion(:metrics, :lens, :now) = motion;
    final size = lens.size(now);
    final along = metrics.inset + metrics.thumbSize.width / 2 + motion.thumb;
    return GlassFrame(
      shape: const LiquidOval(),
      rect: Rect.fromCenter(
        center: Offset(
          metrics.trackSize.height / 2,
          metrics.trackSize.width - along,
        ),
        width: size.height * lens.scaleY(now),
        height: size.width * lens.scaleX(now),
      ),
      lift: lens.progress(now).clamp(0.0, 1.0),
    );
  });

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: ValueListenableBuilder(
      valueListenable: _isDay,
      builder: (context, isDay, child) => InputRegion(
        interactions: _interactions,
        semantics: SemanticsProperties(label: 'Daylight', toggled: isDay),
        child: child!,
      ),
      child: SizedBox.fromSize(
        size: SkySwitch.metrics.trackSize.flipped,
        child: ValueListenableBuilder(
          valueListenable: _light,
          builder: (context, light, _) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  for (final i in [0, 1])
                    Color.lerp(_night[i], _day[i], light)!,
                ],
              ),
              borderRadius: BorderRadius.circular(34),
            ),
            child: GlassSurface.live(
              role: GlassRole.lens,
              frame: _sun,
              child: Center(
                child: Icon(
                  light > 0.5
                      ? CupertinoIcons.sun_max_fill
                      : CupertinoIcons.moon_fill,
                  size: 28,
                  color: light > 0.5
                      ? const Color(0xFFFF9500)
                      : const Color(0xFF3A3F8F),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const SkyDemo({super.key}) extends StatefulWidget {
  @override
  State<SkyDemo> createState() => _SkyDemoState();
}

class _SkyDemoState() extends State<SkyDemo> {
  final _motion = SwitchMotion(value: false, metrics: SkySwitch.metrics);

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      lines: [
        Line('Thumb', GlassColors.systemBlue, () {
          return _motion.thumb / _motion.travel;
        }),
        Line('Glass', GlassColors.systemPink, () {
          return _motion.lens.progress(_motion.now);
        }),
        Line('Color', GlassColors.systemOrange, () => _motion.color),
      ],
    ),
    child: SkySwitch(_motion),
  );
}
```

`LawStage`, `LawPlot` and `Line` are in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

A law is the movement of one iOS control as a plain Dart class, with no widget and no look. You tell it
that a finger landed, moved or lifted, and when. It tells you where everything is at that moment, and you
draw it.

Every switch in the library slides sideways. The one above goes up and down, and still has the timing of
an iPhone's, because it runs on the same law as `GlassSwitch`: a class called `SwitchMotion`. The plot
reads three values from it on every frame: where the thumb is, how far it has turned into glass, and how
much of the color has come in. However short the tap, the glass stays up for at least 0.22 seconds, and the color
takes about twice the time of the thumb.

The library has a law for nearly every control, bar and presentation it draws. They come in an import of
their own:

```dart
import 'package:apple_liquid_glass/motion_laws.dart';
```

## Do you need one

Often not. Start with the ready widget, which runs its law for you and brings the look, the keyboard and
the screen reader along. You can change a great deal before you get here:

| You want | Take |
| --- | --- |
| A switch, a sheet or a menu as iOS has it | The widget, such as [`GlassSwitch`](widgets/switch) |
| Other colors, sizes or springs | The widget and its [style](guide/customization) |
| To draw it yourself | The [raw widget](widgets/raw), such as `RawGlassSwitch`, which still hosts the law |
| Another direction, another input, a painter or a game | The law |
| To know where a menu, popover or sheet would stand | The layout functions beside the laws |

With a law you get the movement alone. The touch area, the semantics and the drawing are yours.

## Run one

Most laws are a [`Motion`](motion/motions), so running one takes the three steps of any motion. Make it
once, in the `State` of the widget it moves.

**Feed it.** Each event has a method that takes the time of the event and a position. The switch measures
along its track, so a vertical one hands over the height, with up as on:

`website/demos/lib/demos/laws/sky_switch.dart`

```dart
class SkyInput(final SwitchMotion motion) extends PressInteraction {
  @override
  Set<Axis> get dragAxes => const {Axis.vertical};

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case ActivateInput():
        motion.setValue(input.time, value: !motion.value);
        return InteractionUpdate.activated(input);
      case PointerDownInput() when accepts(input):
        motion.pointerDown(input.time, -input.position.dy);
      case PointerMoveInput() when input.pointer == pointer:
        motion.pointerMove(input.time, -input.position.dy);
      case PointerUpInput() when input.pointer == pointer:
        motion.pointerUp(input.time, -input.position.dy);
      case PointerCancelInput() when input.pointer == pointer:
        motion.pointerCancel(input.time);
      default:
    }
    return super.handle(input);
  }
}
```

`ActivateInput` is the space bar or a screen reader. No finger travels there, and `SwitchMotion.setValue`
moves the thumb without lifting it.

**Read it.** Select what you draw. A `GlassFrame` takes the place, the size and the lift:

`website/demos/lib/demos/laws/sky_switch.dart`

```dart
late final _sun = widget.motion.select((motion) {
  final SwitchMotion(:metrics, :lens, :now) = motion;
  final size = lens.size(now);
  final along = metrics.inset + metrics.thumbSize.width / 2 + motion.thumb;
  return GlassFrame(
    shape: const LiquidOval(),
    rect: Rect.fromCenter(
      center: Offset(
        metrics.trackSize.height / 2,
        metrics.trackSize.width - along,
      ),
      width: size.height * lens.scaleY(now),
      height: size.width * lens.scaleX(now),
    ),
    lift: lens.progress(now).clamp(0.0, 1.0),
  );
});
```

The glass draws its child centered on that rect, which is how the icon rides on the bead. What should stay
where it is goes beside the glass, in a `Stack`.

**Keep it running.** Put a `MotionScope` around the part that shows it. The scope steps the law while it
moves, leaves it alone while it rests, and passes on the reader's Reduce Motion setting.

### Hear what it decides

A law knows when a drag has gone far enough to flip the switch. It tells you with an event:

```dart
final motion = SwitchMotion(
  value: false,
  onEvent: (event) {
    switch (event) {
      case SwitchChanged(:final on):
        save(daylight: on);
      case SwitchShown():
        MotionHaptic.lightImpact.play(context);
    }
  },
);
```

`SwitchShown` says that a drag has flipped what the switch shows, which can happen several times before
the finger lifts. `SwitchChanged` comes once, with the value to keep.

The slider, the lens and the page control call an `onEvent` too. `SheetMotion` and `MenuMotion` collect
their events instead, and you take them with `drainEvents` after each step. The other laws have nothing to
announce: you read them.

## Where the numbers come from

The dartdoc of each value says how it was found:

- **Measured** values were read off an iPhone, an iPad or the simulator.
- **Fitted** values belong to a curve laid through recorded frames.
- Values that are the **library's own** stand where iOS has nothing to measure, or where nobody has
  measured it yet.

The next three pages give the numbers in points and seconds. Springs are given as a response and a
damping ratio, the two arguments of `Spring.response`. At a damping of 1 the value never swings past its
target and has 99 % of the way behind it after 1.06 times the response; below 1 it swings past first.

The springs themselves stay inside the laws. A widget that lets you replace one has it in its style.

## Reduce Motion

Each law has its own reduced form. The switch keeps its thumb flat and small, a popover fades instead of
growing, a menu fades in where it will stand. `Motion.traits` tells the law which to run, and the scope
sets it. [Reduce Motion](motion/reduce-motion) covers the setting.

## Test without a screen

A law is a function of the times you give it. A test asks for second 0.2 and gets it at once:

```dart
test('a tap turns it on', () {
  final motion = SwitchMotion(value: false, clock: ManualMotionClock())
    ..pointerDown(0, 20)
    ..pointerUp(0.1, 20)
    ..advance(0.2);

  expect(motion.value, isTrue);
  expect(motion.thumb, inExclusiveRange(0, motion.travel));

  motion.advance(1);
  expect(motion.thumb, closeTo(motion.travel, 0.1));
});
```

## The laws

- [Controls and lenses](motion/laws-controls): presses, switches, sliders, selections, rows, spinners
  and pickers.
- [Bars, islands and pages](motion/laws-bars): bar layout, tab bars, search, pushes and zooms.
- [Menus, sheets and alerts](motion/laws-presentations): everything that comes over a page.
