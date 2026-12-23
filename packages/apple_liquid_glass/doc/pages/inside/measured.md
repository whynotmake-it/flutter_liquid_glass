---
title: Measured on an iPhone
---

# Measured on an iPhone

How a movement in iOS becomes numbers, then a few lines of Dart, then a test that plays the recording back. With the ways it can go wrong.

You can copy the look of a switch from a screenshot. The movement is harder. You see that something is a
little off, and nothing on the screen tells you what. So people turn a knob, look again, turn it back, and
stop when they are tired of it.

The movements and colors here come from recordings of iOS 27 wherever one was made, and tests hold them to
those recordings. This page follows one of them, a finger that drags a switch, from the iPhone to the test.

*Recording: A large glass switch. Its thumb lifts, travels to the right, a little past the end, and back. A thin red outline lags a little when the thumb grows, then moves along its edge.*

The library's switch, played with the touches from a recording. The red outline is where the thumb was on the iPhone at that moment. It starts to grow later, because on the iPhone the thumb first grew 71 ms after this touch.

```dart
final _motion = SwitchMotion(value: false);
late double _began = _motion.clock.now + 0.5;
void Function()? _cancel;

void _play(double start) {
  _began = start;
  _motion.pointerDown(start, 0);
  _touch(1);
}

void _touch(int index) {
  final (:t, :x) = Recording.finger[index];
  _cancel = _motion.clock.schedule(_began + t, (now) {
    if (index < Recording.finger.length - 1) {
      _motion.pointerMove(now, x);
      _touch(index + 1);
    } else {
      _motion.pointerUp(now, x);
      _cancel = _motion.clock.schedule(_began + _length, _play);
    }
  });
}
```

`Recording` is in a file beside this one.

## Record it

The recording side is a small app with standard iOS controls in it, and scripted fingers that press and
drag them. A person's finger never does the same thing twice. A script does, so each drag can be repeated
and compared with itself.

While a finger moves, the app writes down two things for each frame: when it was shown, and where the
part of interest was and how big. It also writes down each touch, with the time stamp the system gave it.
Screenshots cover what positions can't, such as colors.

Many of the scripts ran twice. The simulator is there whenever you need it, but shows 60 frames a
second. An iPhone 16 Pro shows 120, and a touch takes its time to arrive there as it does for people.

What came of it lies next to the tests, in `test/fixtures` of apple_liquid_glass: 311 recordings with
over 80 thousand frames between them, from the switch to the sheet. Each is a text file with a line for
every touch and for what moved in every frame.

## Find the rule before the number

A recording shows what happened and hides why. A plot of one drag over a switch suggests that the thumb
follows the finger and the track turns green somewhere in the middle. It could be at 11 points, half the
way the thumb travels. It could depend on the speed.

Drags built to tell the candidates apart give the answer. All start on a switch that is off. Out by 20
points and back past the start: the switch ends on. Out by 40 and back to 5: on. Out by 40 and back to 10
before the start: off.

One rule explains them all. The switch flips when the finger has gone more than 25 points toward the other
side, and it counts anew from there. The second drag came back by 20 from the flip, so it stayed on, and
the third by 35. The first never flipped on the way, so it counted as a tap, and a tap turns the switch on.
Where the thumb is has nothing to do with it. It travels only 22 points, so a finger that carries it only
to the other end hasn't flipped anything yet.

That is the kind of thing a fitted curve never finds. A curve through one recording would have matched
that recording, and been wrong on the next.

## Fit the number, and distrust it

With the rule known, a few numbers are left, and for those a computer is better than an eye. The thumb
moves on a spring, and in the library that spring is 0.3 seconds long, fitted to recorded taps.

Here you can check it against a drag. The figure below isn't how the number was found. It is a calculation
made for this page, on one recording from an iPhone 16 Pro, in which a finger drags a switch 40 points out
and back past the start. It lets a spring follow that finger and compares it with the recorded thumb in
every second frame.

Leave the delay at 0 and try all durations. The smallest error is at 0.38 seconds, where the figure
starts, and it is half a point. That looks finished, and it is wrong.

A phone doesn't hear of a touch at the moment it happens. On an iPhone 16 Pro that took 10 to 25 ms, and
then the next frame has to come. A spring that starts late looks almost the same as a spring that is
slow. On the map you see it as a valley. Between 15 and 35 ms of delay, the best duration goes from 0.33
down to 0.27 seconds, and the error hardly moves.

So one recording can't say which of the two it was. But the delay can be measured by itself, from the
time stamps, and comes to about 15 ms and a frame, 23 ms together. Move the dot down to there. The best
spring is now 0.30 seconds long, and the error is a quarter smaller.

Not every drag comes out this close. The switch was dragged fifteen times for the tests, and each touch
had a delay of its own. With the delay held at 23 ms, the same calculation gives 0.30 to 0.36 seconds over
the fifteen. With both numbers free it gives 0.29 to 0.33.

Two things to take along to a fit of your own. Don't fit what you can measure. And if an error is small,
ask which other numbers would have made it as small.

## Keep the recording as a test

The law of the switch is a class without widgets. It takes touches with their times and says where the
thumb is ([How motion runs](inside/motion) explains why it can). So the recording can be played into it:

```text
for each frame of the recording:
    hand over the touches stamped before it
    move the law to the frame's time
    compare the thumb with the recorded one
```

The fifteen drags of the switch run this way, five kinds, three times each. The state at the end must
equal the recorded one. The thumb must come to rest within half a point of the recorded one. While the
finger drags it, it may be 1.2 points off, as a root mean square over all fifteen. Most of that is the
delay from above: the library starts its springs at the stamp, about 23 ms before iOS does.

Such a test has a property that a list of tuned constants lacks. When somebody changes the spring's code
to make it faster or simpler, the iPhone objects.

## Colors, the same way

Glass has its own table. Panes of iOS glass in three sizes, light and dark, tinted and plain, were
captured over pages of one flat color, on the simulator and on an iPhone. Over a flat color, blur and
refraction change nothing, so what is left is the face alone. A test draws the same panes and compares the
middle pixel. It allows 2 of 255 levels.

For how a whole pane looks, with its rim, its shadow and its bend, there are golden images. They compare
the library with itself. They notice a change and can't tell whether the picture was right to begin with.
The recordings can.

## What isn't copied

Some of what iOS does stays out, and the tests say so.

In a tab bar with four tabs, the lens grows late when it moves to the third or away from it. It did so in
22 of 22 recorded taps. The library doesn't copy that. But its test names the gap, 3.2 to 3.9 points of
size, and fails if the gap grows or closes, so the note about it can't go stale.

Other numbers never had a recording, and their documentation says that too. In the API you will find
"Measured" for what was measured on iOS directly and "Fitted to" for what came out of a search like the one
above. "NEAR" marks what comes close and isn't exact, and "approximation" or "not measured" a guess. If a movement
feels wrong to you, that line tells you how much to trust it, and where to start.
