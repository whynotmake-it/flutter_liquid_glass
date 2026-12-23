---
title: How motion runs
---

# How motion runs

A spring here isn't pushed along frame by frame. It is a formula you can ask about any moment, and most of what's good about the motion follows from that.

There are two ways to move something on a spring. You can push it along: at each frame, work out the
force, add it to the speed, add the speed to the place. Games do it that way, and it is ten lines of
code. Or you can solve the equation once, on paper, and ask the solution where the thing is right now.

Pushing has a flaw that is easy to miss on the machine you wrote it on.

The pushed spring depends on how often it is pushed. At 30 frames a second it runs ahead and hardly
overshoots, at 120 it is closer, and at every rate it is a slightly different animation. When a phone
drops a frame, the movement changes.

The formula doesn't know about frames. It gives the same place for the same moment, and a dropped frame
is a point nobody asked for.

## The formula

A spring pulls harder the farther away it is and brakes harder the faster it goes. That equation has had
a known solution for a few hundred years. For a spring that overshoots, it is a swing that fades:

```text
place(t) = target + e^(-z w t) * (A cos(d t) + B sin(d t))

w = 2 pi / duration        how fast it wants to swing
z = 1 - bounce             how much it brakes
d = w * sqrt(1 - z^2)      how fast it swings while braking
A, B                       from the place and the speed at t = 0
```

`Spring(duration:, bounce:)` holds the first two numbers. `MotionValue` holds a spring and the rest: a
target, a moment when it began, and the place and the speed it had then. That is its whole state. Reading
`MotionValue.value` puts the current time into the formula.

The value isn't told about frames, so you can ask it anything. `valueAt` with a time in the future tells
you where it will be, as long as nobody turns it. The charts on [the springs page](motion/springs) read
hundreds of moments of one spring to draw a line.

And the formula knows its own end. The fading part falls below what the eye can see at a time you can
compute when the spring starts. So the clock knows from the start when it may stop asking for frames.

## Changing course

People interrupt animations all the time. They tap a switch twice, or catch a sheet on its way up. A
movement that can only run to its end has to make them wait or jump.

With a formula, a change of course is small. At the moment of the turn, ask for the place and the speed.
Those two become the new start, with the new target.

Nothing is blended, and there's no second animation running beside the first. The new curve starts in
the direction the old one was going, because that is what its formula was given. You can turn it ten
times in half a second, and the state is still one target, one moment, one place and one speed.

An easing curve can't do this. It is a drawing of one movement from its start to its end, with no place to
put the speed you already have. `MotionValue` runs curves too, and an additive one (`TimingCurve.additive`)
lets the old curve run out under the new. But that is a trick to hide a corner, and a spring has no corner
to hide.

## When does it start

The formula wants a start time, and the obvious answer is wrong. An app hears of a touch some time after
the finger landed. Measured on an iPhone 16 Pro, 10 to 25 ms lay between the time stamped on a touch and
the moment the app got it, with a median of about 15. Then the next frame has to come.

If the spring starts at that frame, all of this shows as delay. But every touch carries a time stamp,
and a formula can start in the past.

The first frame that shows the movement shows it already under way, exactly as far as it would be had
the app known at once. The delay is still there, and the eye doesn't see a slow start on top of it.

This is what `MotionClock.now` returns inside a callback of an `InputRegion`: the time of the touch.
Everything you start there with `withSpring` starts at the stamp, without a line of code for it. In a
`GestureDetector` it is the time of the frame, unless you [hand the clock the stamp](motion/clock)
yourself.

## One clock

A value rarely moves alone. A label follows a thumb, a shadow follows a card. In Flutter, each
`AnimationController` ticks by itself, in the order the controllers were started. If the label's ticks
before the thumb's, the label reads the thumb's last frame. At 120 frames a second and 600 points a
second it trails by 5 points, and it looks like jelly.

So all values share one `MotionClock`, and a frame goes through it in a fixed order. First every value
moves to the frame's time. Only then are listeners told. A listener that sets another value isn't too
late: that value joins the same frame, before anything is built. Layouts get a turn of their own after
layout and before paint, for things that must know where they landed. [The clock's page](motion/clock)
lists the steps.

The time of a frame needs a little care as well. The stamps the display sends wobble by tens of
microseconds around its beat. The clock moves each to the nearest beat, as long as it is within a
millisecond.

When nothing moves, the clock asks for no frames at all. If the next thing to happen is a delayed change
in two seconds, it sets a timer and sleeps until then.

It also sleeps while something moves too slowly to see. A bar that fills over three minutes has hardly
grown by the next frame. Its course is a line, so the moment when it will be a pixel longer can be worked
out, and the clock sets its timer for that. A bar of 300 points takes 5 frames a second. A display of 60 Hz
is spared the other 55, with all the glass that would be drawn again in each.

## Reactions that keep their time

A control does things one after another. A switch flips under the finger, and 0.09 seconds later its track
begins to change color. Written with a delayed callback, that color change starts in whichever frame
happens to be next.

`Motion` holds the values of one such movement together with what is still to come:

```dart
final class CardMotion extends Motion {
  late final offset = own(MotionValue(Offset.zero));
  late final opacity = own(
    MotionValue(0.0, converter: MotionConverter.opacity),
  );

  void show(double t) {
    opacity.retarget(t, 1);
    at(t + 0.2, (t) => offset.retarget(t, const Offset(0, 40)));
  }
}
```

If the frame at 0.2 seconds is dropped and the next one comes at 0.216, the reaction still runs with
`t` at 0.2, and the offset starts from there. In the frame on the screen it is 16 ms into its spring.

Look at what the class doesn't have. There is no ticker in it and no widget, and it never asks what time
it is: every command says when it happens. The same commands at the same times give the same movement, on
any machine, at any frame rate.

That sounds like tidiness and is worth much more. A test can take the touches of a drag recorded on an
iPhone, with their times, play them into the class that moves a switch, and compare each frame of the
result with what iOS showed. [Measured on an iPhone](inside/measured) is about that.
