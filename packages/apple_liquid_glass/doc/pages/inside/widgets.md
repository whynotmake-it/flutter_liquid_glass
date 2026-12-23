---
title: How a control is put together
---

# How a control is put together

A switch taken apart into three pieces that hardly know each other. What each one knows, and what the split makes possible.

A switch is the smallest control there is. It's on or it's off. Here is what the one in iOS 27 does when
you touch it.

The thumb grows from 37 to 58 points and turns into a lens. If the finger moves, the thumb follows on a
spring, but not in the first 5 points if you were quick. Past the ends it gets heavy, like a rubber band.
After 25 points toward the other side the switch flips, still under the finger, and 0.09 seconds later
the track begins to change color, slowly toward green and faster back. Let go, and the thumb runs to its
end while the lens shrinks. If nothing flipped on the way, the whole thing counts as a tap, and a tap
flips the switch.

Written straight into a widget, that is an animation controller for each movement, a gesture detector, a
handful of flags and a painter, all in one `State`, all reading each other. It works, and nobody dares to
touch it. You can't test the 25 points without a screen, and a switch with another look starts from
nothing.

The switch here is three pieces: the motion, the input and the look. All the other controls are cut the
same way.

## The motion knows no widget

`SwitchMotion` holds everything in the paragraph above. It has a value for the thumb, one for the color
and one for the lens, and commands that say what the finger did and when:

```dart
final motion = SwitchMotion(value: false)
  ..pointerDown(0, 20)
  ..pointerUp(0.12, 20)
  ..advance(0.2);

print('${motion.thumb} points along, ${motion.color} of the way to green');
```

There's no `BuildContext` in it, no ticker and no pointer event. It is a function from touches to
numbers, as [How motion runs](inside/motion) describes. So anything can run it. This picture comes
from a loop that taps a switch, asks it at ten moments where its parts are, and draws the answers:

*Recording: Ten small switches with times from 0 to 0.8 seconds. The thumb grows, moves to the right while the track turns green, and shrinks again.*

A tap of 0.12 seconds. No switch widget is involved, and nothing here animates.

```dart
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/inside_measured/_ink.dart';

class const FilmOfATap({super.key}) extends StatelessWidget {
  static const _moments = [0.0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.8];
  static const _release = 0.12;

  static List<_Frame> _tap() {
    final motion = SwitchMotion(value: false)..pointerDown(0, 20);
    final frames = <_Frame>[];
    for (final t in _moments) {
      if (motion.isTouched && t > _release) motion.pointerUp(_release, 20);
      motion.advance(t);
      frames.add(_frameOf(motion, t));
    }
    return frames;
  }

  static _Frame _frameOf(SwitchMotion motion, double t) {
    final metrics = motion.metrics;
    final size = motion.lens.size(t);
    return (
      t: t,
      track: Offset.zero & metrics.trackSize,
      thumb: Rect.fromCenter(
        center: Offset(
          metrics.inset + metrics.thumbSize.width / 2 + motion.thumb,
          metrics.trackSize.height / 2,
        ),
        width: size.width,
        height: size.height,
      ),
      lift: motion.lens.progress(t),
      color: motion.color,
    );
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(620, 200),
    painter: _Film(_tap(), FigureInk.of(context)),
  );
}

typedef _Frame = ({
  double t,
  Rect track,
  Rect thumb,
  double lift,
  double color,
});

class _Film(final List<_Frame> frames, final FigureInk ink)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (final (index, frame) in frames.indexed) {
      canvas
        ..save()
        ..translate(size.width * (index % 5 + 0.5) / 5, 40 + index ~/ 5 * 104)
        ..scale(1.35)
        ..translate(-frame.track.width / 2, -frame.track.height / 2);
      _paintSwitch(canvas, frame);
      canvas.restore();
    }
  }

  void _paintSwitch(Canvas canvas, _Frame frame) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame.track, const Radius.circular(14)),
      Paint()..color = Color.lerp(ink.line, ink.edge, frame.color)!,
    );
    final thumb = RRect.fromRectAndRadius(
      frame.thumb,
      Radius.circular(frame.thumb.height / 2),
    );
    final face = const Color(0xFFFFFFFF).withValues(
      alpha: 1 - 0.7 * frame.lift.clamp(0, 1),
    );
    canvas
      ..drawRRect(thumb, Paint()..color = face)
      ..drawRRect(
        thumb,
        Paint()
          ..color = ink.ink
          ..style = PaintingStyle.stroke,
      );
    ink.write(
      canvas,
      '${frame.t.toStringAsFixed(2)} s',
      Offset(frame.track.width / 2, 40),
      size: 10,
      color: ink.quiet,
      anchor: Alignment.topCenter,
    );
  }

  @override
  bool shouldRepaint(_Film old) => old.ink != ink;
}
```

`FigureInk` is in a file beside this one.

For the same reason a test can [play a recording from an iPhone](inside/measured) into it, and check
the 25 points without building anything.

## The input turns fingers into commands

Between the screen and the motion sits a small class that knows what a touch means here. It decides
whether this finger is for the switch or for the list around it. It turns a finger's place into the
motion's coordinates and passes the time stamp along. It says that Space, Enter and a screen reader's tap
do what a tap does.

Those rules differ between controls and are about the same for any look, so they live in one place too.
`RawGlassSwitch` joins them with the motion. It keeps the motion running while the switch is on screen,
reports to accessibility and plays the haptic when a finger flips it. It takes touches in an area 44
points high where the layout leaves the room, though the switch itself has only 28.

What it doesn't do is draw. It calls a builder and hands over two things that move: the frame of the
thumb, and how far the color has come.

## The look only reads

`GlassSwitch` is `RawGlassSwitch` with a builder of three layers: the colored track, the small on and off
marks for people who have them switched on, and the thumb, which turns into glass as it lifts. Each reads
the numbers it needs.

A look can't break the behavior, because it has no way to change it. That makes other looks cheap. All
three of these are the same control, and only the first has any glass in it:

*Recording: Three switches in a row: an iOS switch, a gauge with a needle, and the words off and on with a black box over one of them. A drag on the gauge swings the needle past its end and back, and the box and the iOS thumb follow when it is released.*

Drag the gauge and the needle swings past the end of its scale. The rubber band is in the motion, and nobody had to build it for a needle.

```dart
@override
Widget build(BuildContext context) {
  final ink = FigureInk.of(context);
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 34,
    children: [
      GlassSwitch(value: _on, onChanged: _set, semanticLabel: 'Glass'),
      RawGlassSwitch(
        value: _on,
        onChanged: _set,
        semanticLabel: 'Needle',
        builder: (context, details) =>
            CustomPaint(painter: _Needle(details, ink)),
      ),
      RawGlassSwitch(
        value: _on,
        onChanged: _set,
        semanticLabel: 'Words',
        builder: (context, details) =>
            CustomPaint(painter: _Words(details, ink)),
      ),
    ],
  );
}
```

`FigureInk` is in a file beside this one.

[Raw controls](widgets/raw) is about writing your own.

## Nothing rebuilds

What the builder gets are listenables, and that decides what a frame costs.

If a switch rebuilt at each step of its springs, Flutter would run the builder, compare widgets and lay
out the track 120 times a second, to move a thumb by half a point. Here the thumb is a glass surface
that listens to its frame by itself. When the motion publishes a new one, the surface moves its glass and
asks for paint. The painter of the needle does the same through its `repaint`. The widgets built when the
finger came down are the ones that stand there when it leaves.

The builder does run when a state changes, such as pressed, focused or disabled, and when the switch gets
a new value. Those are rare, and a look may want to change its shape for them.

## A test keeps the pieces apart

A split like this wears off. One day a law of motion needs to know the text direction, somebody imports
the widgets library to get it, and from then on you need a screen to test it.

So the direction of imports is a test. The package is made of libraries: the motion libraries at the
bottom, then the measured laws, the glass surfaces, the raw controls and the widgets. A table names what
each may import, and all of it lies further down. `test/layer_rules_test.dart` reads the imports of each
file and fails when one isn't in the table. The raw controls may not import the surfaces, so no behavior
can depend on how glass is drawn. And the measured laws may not import Flutter's widgets, so that you
never need a screen to run one.

The most useful of its rules is about you. The controls may reach the motion libraries only through their
public files, the ones your app imports. If a control needs something the public API
can't do, the API has to grow. That is why [a control of your own](motion/own-control) can do whatever
the built-in ones do: they are written against the same few classes.
