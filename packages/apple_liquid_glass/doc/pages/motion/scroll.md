---
title: Moving with a scroll
names: MotionFollow, MotionScroll, MotionScrollPhase, PagingPhysics, RenderMotionFollowMixin, ScrollDeceleration, ScrollStep, ScrollToTopCurve, WholePixelScrollPhysics, followsMotion, scrollOffsetOf
---

# Moving with a scroll

Read a scroll view as a motion, so headers, backgrounds and bars follow the content in the frame it moves in.

*Recording: A page about a mountain trail scrolls. Its tall photo shrinks into a slim, blurred bar and the big title into a small one; scrolled back past the top, the photo stretches.*

```dart
final _scroll = MotionScroll();

late final _height = _scroll.select(
  (scroll) => math.max(_short, _tall - (scroll.metrics?.pixels ?? 0)),
);
late final _title = _scroll.select((_) {
  final gone = Ramp.fraction(_height.value, _tall, _short);
  return MotionPose(scale: 1 - 0.42 * gone, offset: Offset(0, 6 * gone));
});
late final _mist = _scroll.select(
  (_) => 9 * Ramp.fraction(_height.value, 200, _short),
);

@override
Widget build(BuildContext context) => MotionScope(
  motion: _scroll,
  child: NotificationListener<Notification>(
    onNotification: _scroll.handle,
    child: Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(top: _tall),
          children: [for (var km = 1; km < 13; km++) _Stage(km)],
        ),
        MotionDriven(
          template: () => SizedBox(height: _height.value),
          child: _Header(title: _title, mist: _mist),
        ),
      ],
    ),
  ),
);
```

The height of the photo, its blur and the size of the title all come from one number: how far the
page is scrolled. `MotionScroll` gives you the scroll as a motion. Anything you can say about it is a
line of `select`, and moves without a build.

## Hear a scroll view

Make a `MotionScroll`, put its `handle` above the scroll view and hold it in a `MotionScope`:

```dart
final scroll = MotionScroll();
late final titleOpacity = scroll.select(
  (scroll) => Ramp.fraction(scroll.metrics?.pixels ?? 0, 40, 90),
);

Widget build(BuildContext context) => MotionScope(
  motion: scroll,
  child: NotificationListener<Notification>(
    onNotification: scroll.handle,
    child: Stack(
      children: [
        ListView(children: rows),
        MotionTransition(opacity: titleOpacity, child: title),
      ],
    ),
  ),
);
```

There is no `ScrollController` in it, so it works with a list that you don't own. It hears the
outermost scroll view under the listener; to follow an inner one, pass a `predicate`.

Write `NotificationListener<Notification>`, as above. A listener of `ScrollNotification` hears
nothing until the first scroll, since the size of the content comes in a notification of another type.

`metrics` is Flutter's `ScrollMetrics`: `pixels` is how far the content is scrolled and
`maxScrollExtent` where it ends. With bouncing physics `pixels` goes below 0 while the content is
pulled past the top. `metrics` is null until the first layout. `position` is the `ScrollPosition`
itself, for when you want to scroll the view.

The selections run in the frame the content moves in, before it paints. A header can't lag behind.

## Know who moves it

`phase` says what the content is doing:

- `idle`: At rest.
- `dragging`: A finger drags the content, or holds it after a drag.
- `decelerating`: The content glides on after a finger let go of it.
- `programmatic`: The app moves the content: `animateTo`, `jumpTo`, a scroll to the top.

`MotionScrollPhase.byUser` covers the two that a person causes, which is what a bar that shrinks on
the way down asks for: it shouldn't shrink because the app jumped to a message.

`glideTarget` is where a glide will end, known one frame after the finger leaves and null when nothing
glides. Decide then whether a header will be open or closed, and let it move along with the content. A
header that waits for the end of the scroll and corrects itself afterwards always looks late.

## Move things at their own speed

Each selection can turn the same number into something else. A row of cards with a fixed width
knows where every card is, so the photo in each can lag behind its frame:

*Recording: Postcards slide past sideways. The photo in each moves slower than its frame, as if it lay behind a window.*

```dart
final _scroll = MotionScroll();

late final _slides = [
  for (var i = 0; i < _photos.length; i++)
    _scroll.select((scroll) {
      final place = i * _pitch - (scroll.metrics?.pixels ?? 0);
      return Offset(-place * 0.28, 0);
    }),
];

@override
Widget build(BuildContext context) => MotionScope(
  motion: _scroll,
  child: NotificationListener<Notification>(
    onNotification: _scroll.handle,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(20),
      itemExtent: _pitch,
      itemCount: _photos.length,
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.only(right: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: OverflowBox(
            maxWidth: 620,
            child: MotionTransition(
              offset: _slides[i],
              child: Image(
                image: _photos[i].image,
                width: 620,
                height: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);
```

`image` is in a file beside this one.

Something that flies over a list, such as a photo on its way to a row, has to go along when the list
scrolls. `scrollOffsetOf` adds up how far the scroll views around a render object have scrolled. Add
it to a point on the screen and you have the point in the content, which a scroll doesn't move. Keep
the flight there, and take the offset away again when you paint. `Matched` does this for its own
flights.

## Paint from a motion

A render object can hear motion values by itself. With `RenderMotionFollowMixin` it names in
`motionFollow.hear` what it listens to, and the mixin listens while the object is attached and
`following` is on. The widget sets `following` to `followsMotion(context)`, which is false where
tickers are muted:

```dart
class const Dim({
  required final ValueListenable<double> amount,
  super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderDim createRenderObject(BuildContext context) =>
      RenderDim(amount)..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, RenderDim renderObject) =>
      renderObject
        ..amount = amount
        ..following = followsMotion(context);
}

class RenderDim(var ValueListenable<double> _amount)
    extends RenderProxyBox
    with RenderMotionFollowMixin {
  this {
    motionFollow.hear([(_amount, markNeedsPaint)]);
  }

  set amount(ValueListenable<double> value) {
    _amount = value;
    motionFollow.hear([(_amount, markNeedsPaint)]);
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final shade = Color.fromRGBO(0, 0, 0, _amount.value);
    context.canvas.drawRect(offset & size, Paint()..color = shade);
  }
}
```

An element or a `State` keeps a `MotionFollow` for the same job, and calls its `attach` and `detach`:
`MotionFollow.render` hears in time for paint, and `MotionFollow.widget` outside the build, where
`setState` is allowed.

## Scroll by the same laws

These are the numbers behind a native scroll, for a surface you scroll yourself: a canvas, a map, a
wheel. All are measured on iOS.

- `ScrollDeceleration` slows a flick down. `ScrollDeceleration.normal` is a list,
  `ScrollDeceleration.fast` stops sooner. `landingOffset` says where it will stop. `step` advances an
  offset and a speed by the seconds you give it, bounces at the ends unless you turn that off, and
  returns a `ScrollStep`.
- `PagingPhysics` picks the page a release goes to. Faster than 300 points a second turns the page,
  slower goes to the nearer one. `PagingPhysics.defaultSpring` takes it there.
- `ScrollToTopCurve` is the way back up at a tap on the status bar. It covers half of any distance in
  0.07 s and nine tenths in 0.24 s, and takes the rest of its 1.6 s to settle.

```dart
void scrollToTop() => controller.animateTo(
  0,
  duration: ScrollToTopCurve.duration,
  curve: const ScrollToTopCurve(),
);
```

```dart
const physics = PagingPhysics();
final page = physics.targetPage(
  offset: 410,
  velocity: 120,
  pageExtent: 390,
  pageCount: 5,
);
```

## Scroll by whole pixels

Flutter moves a list by fractions of a pixel, and iOS by whole ones. Glass cares: on a card that scrolls along
with it, a whole step shows the picture of the frame before, so the glass is moved and not drawn. A fraction
of a step changes every pixel under it.

The scroll views inside a `GlassContentScroll` and a `GlassPageView` move by whole pixels already. Give any
other one `WholePixelScrollPhysics`, over the physics it had:

```dart
ListView(
  physics: const WholePixelScrollPhysics(parent: BouncingScrollPhysics()),
  children: rows,
)
```

A list with physics of its own that answer a drag, such as `BouncingScrollPhysics`, keeps to those alone, inside
a `GlassContentScroll` too. So wrap them there as well.

What a finger moves short of a pixel counts toward its next step, and the content is never more than half a
pixel off the finger. `jumpTo`, `animateTo` and a mouse wheel move the content as they say.
[Keep glass for what floats](guide/performance#keep-glass-for-what-floats) has what it saves.

## Reference

### MotionScroll

- `predicate`: `ScrollNotificationPredicate`, by default `defaultScrollNotificationPredicate`. Which scroll notifications the motion follows.
- `clock`: `MotionClock?`. The clock that steps the root on screen; the ambient forms of its values read it too.

- MotionFollow: What a host hears of its motion: each listenable of its heard list by its callback, while the host is attached and `following`.
- MotionScroll: One scroll view as a motion: its metrics and phase as signals written as its notifications arrive, so a selection over it (a large title's fade, a bar that minimizes, an edge effect) follows the content without a listener of its own.
- MotionScrollPhase: What a scroll view's content is doing.
- PagingPhysics: UIKit `UIScrollView.isPagingEnabled` and `UIPageViewController` page target selection and settling spring.
- RenderMotionFollowMixin: A render object that hears its motion through `motionFollow` while it is attached and `following`: the follow attaches after the render object and detaches before it.
- ScrollDeceleration: UIKit `UIScrollView` exponential deceleration and unified edge-bounce physics (`UIScrollView.DecelerationRate`).
- ScrollStep: Result of a single `ScrollDeceleration.step`.
- ScrollToTopCurve: UIKit's status-bar tap scroll-to-top curve (`UIScrollView.scrollsToTop`).
- WholePixelScrollPhysics: Scroll physics that move the content by whole device pixels, on the physics they stand over.
- followsMotion: Whether what is built at `context` follows its motion: false under a muted `TickerMode`, where a host stops hearing its motion so that nothing it shows keeps the clock stepping, and reads it again when the ticker runs again.
- scrollOffsetOf: How far the scroll views `node` is in have scrolled their content from its start, `node` itself included where it is one, up to `ancestor` (left out) or the view when null.
