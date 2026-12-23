---
title: Peek and reactions
---

# Peek and reactions

A card that grows out of its button and is thrown back into it, and a bar of reactions that opens under a finger that never lifts.

*Recording: A tap grows a button into a card with a photo, and a finger drags the card down to shrink it back. Then another button is held: a bar of reactions opens above it, the icon under the sliding finger swells, and letting go picks it.*

Two presentations that aren't in the library, built with what the library builds its own on.

The peek has one pane of glass from start to end. The button stops drawing, the card starts at the
button's rectangle, and the label fades while the photo comes in. Tap the button again while the card
is shrinking and it turns around where it is.

The reactions need something else: the finger that opened them has to go on and choose. Flutter's
`Navigator` cancels every touch when a route is pushed. `PresentationPortal` pushes none, so the touch
lives on.

## Worth taking

**Name what it grows out of.** A `MotionSourceBox` around the button and the same `MotionSource` on the
`Presentation` tie the two together. The motion hears where the button is, also when the page scrolls
under it:

```dart
PresentationPortal(
  controller: peek,
  presentation: presentation,
  child: MotionSourceBox(
    source: source,
    child: GlassButton(onPressed: peek.present, child: const Text('Peek')),
  ),
)
```

**Decide by where a throw would land.** On release `Projection` adds the speed to the position. A short
quick flick closes the card as a long slow drag does:

```dart
final exit = Projection.normal.exitFor(
  dragged,
  velocity.dy,
  [ProjectionExit(threshold: panel.height / 3)],
);
```

**Hand the finger on.** `Interaction.sequenced` starts a second interaction when the first one
recognizes, on the same touch. Here a long press opens the bar, and a follower takes it from there:

```dart
LongPressInteraction(onStart: (t) => reactions.present())
    .sequenced(FollowInteraction(follower))
```

The springs and sizes on this page are chosen by eye. Change them.

The file takes its photos, `Wallpaper`, and its white text, `PhotoText`, from the example app. Put your
own images and `Text` there.

`example/lib/motion/peek.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Two presentations of the app's own, on a `PresentationPortal`.
///
/// The peek grows out of its button (a `MotionSource`) on a `Presence` and
/// a `MotionRect`, its content fading in over the button's label, follows
/// a finger that drags it down and leaves when the release projects past a
/// third of it. A tap on the button while it shrinks back takes it over
/// where it is.
///
/// The reactions bar opens above the button a finger holds, and the finger
/// keeps sliding over its icons: the hold hands the rest of its touch on
/// (`Interaction.sequenced`) and the portal pushes no route, so the touch
/// is never cancelled. Lifting over an icon picks it, lifting anywhere
/// else closes the bar; its glass fades as it shrinks back to the button.
///
/// Not measured: the springs and the sizes are chosen by eye.
class const PeekSection({super.key}) extends StatefulWidget {
  @override
  State<PeekSection> createState() => _PeekSectionState();
}

class _PeekSectionState() extends State<PeekSection> {
  final _peekSource = MotionSource(debugLabel: 'peek');
  final _peek = PresentationPortalController();
  final _reactions = PresentationPortalController();
  final _reactionsKey = GlobalKey();
  late final List<Interaction> _hold = [
    LongPressInteraction(
      onStart: (t) => _reactions.present(),
    ).sequenced(FollowInteraction(_ReactionsFollower(this))),
  ];
  _ReactionsMotion? _reactionsMotion;
  var _reaction = 'Hold the button, slide to a reaction';

  late final _peekPresentation = Presentation<Object?, _PeekMotion>(
    motion: (environment) => _PeekMotion(
      Rect.fromCenter(
        center: environment.bounds.center(Offset.zero),
        width: math.min(340, environment.bounds.width - 40),
        height: 380,
      ),
    ),
    source: _peekSource,
    dim: (motion) => 0.25 * motion.shown.progressAt(motion.now),
    modal: (motion) => motion.presence != PresenceStatus.leaving,
    builder: (context, motion) => _PeekPanel(motion: motion),
    semanticsLabel: 'Peek',
  );

  late final _reactionsPresentation = Presentation<Object?, _ReactionsMotion>(
    motion: (environment) => _reactionsMotion = _ReactionsMotion(
      _anchor(),
      bounds: environment.bounds,
      onHovered: () => MotionHaptic.selection.play(context),
    ),
    modal: (motion) => motion.presence != PresenceStatus.leaving,
    builder: (context, motion) => _ReactionsBar(motion: motion),
    semanticsLabel: 'Reactions',
  );

  Rect _anchor() {
    final box = _reactionsKey.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Offset? _global(Offset position) =>
      _reactions.isPresented ? _anchor().topLeft + position : null;

  void _picked(int index) {
    setState(
      () => _reaction = 'You reacted with ${_ReactionsMotion.names[index]}',
    );
    _reactions.dismiss(DismissTrigger.programmatic);
  }

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Your own presentation'),
    footer: const Text(
      'Drag the peek down to close it, and tap its button again while it '
      'closes: it comes back from where it is.',
    ),
    children: [
      ClipRect(
        child: SizedBox(
          height: 200,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(image: Wallpaper.dunes.image, fit: BoxFit.cover),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    PresentationPortal(
                      controller: _peek,
                      presentation: _peekPresentation,
                      child: MotionSourceBox(
                        source: _peekSource,
                        borderRadius: BorderRadius.circular(22),
                        child: GlassButton(
                          onPressed: _peek.present,
                          child: const Text('Peek'),
                        ),
                      ),
                    ),
                    PresentationPortal(
                      controller: _reactions,
                      presentation: _reactionsPresentation,
                      child: InputRegion(
                        key: _reactionsKey,
                        interactions: _hold,
                        semantics: const SemanticsProperties(
                          label: 'Reactions',
                        ),
                        child: const GlassSurface(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.heart,
                                  color: Color(0xFFFFFFFF),
                                ),
                                SizedBox(width: 8),
                                PhotoText('Hold to react', size: 17),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    PhotoText(_reaction),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

final class _PeekMotion(
  /// Where the open panel stands, in the overlay.
  final Rect panel,
) extends Motion with Presented, Sourced {
  late final shown = own(
    Presence(openAnimation: Spring.bouncy, leaveAnimation: Spring.smooth),
  );
  late final frame = own(
    MotionRect(Rect.zero, animation: const RectAnimation.all(Spring.snappy)),
  );
  late final drag = own(MotionValue<double>(0));
  Rect? _source;

  @override
  PresenceStatus get presence => shown.status;

  @override
  void sourceMoved(double t, SourceGeometry? geometry) {
    if (geometry == null) return;
    if (_source == null) frame.snap(t, geometry.rect);
    _source = geometry.rect;
  }

  @override
  void open(double t) {
    advance(t);
    shown.open(t);
    frame.retarget(t, panel);
    drag.retarget(t, 0, spring: Spring.snappy);
  }

  @override
  bool leave(double t) {
    advance(t);
    if (shown.isHidden) return false;
    shown.leave(t);
    frame.retarget(t, _source ?? panel);
    drag.retarget(t, 0, spring: Spring.smooth);
    return true;
  }

  void follow(double t, double offset) {
    advance(t);
    drag.snap(t, offset);
  }

  void release(double t, double velocity) {
    advance(t);
    drag.setVelocity(t, velocity);
    drag.retarget(t, 0, spring: Spring.snappy);
  }

  GlassFrame get body {
    final rect = frame.valueAt(now).shift(Offset(0, drag.valueAt(now)));
    final pull = (drag.valueAt(now) / panel.height).clamp(0.0, 1.0);
    return GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 34),
      rect: rect.shift(-panel.topLeft),
      scaleX: 1 - 0.1 * pull,
      scaleY: 1 - 0.1 * pull,
    );
  }
}

class const _PeekPanel({required final _PeekMotion motion})
    extends StatefulWidget {
  @override
  State<_PeekPanel> createState() => _PeekPanelState();
}

class _PeekPanelState() extends State<_PeekPanel> {
  late final _body = widget.motion.select((m) => m.body);
  late final _opacity = widget.motion.select(
    (m) => m.shown.progressAt(m.now).clamp(0.0, 1.0),
  );
  late final _label = widget.motion.select(
    (m) => 1 - m.shown.progressAt(m.now).clamp(0.0, 1.0),
  );
  late final _drag = DragInteraction(
    axis: Axis.vertical,
    onUpdate: _update,
    onEnd: _end,
    onCancel: (t) => widget.motion.release(t, 0),
  );
  late final List<Interaction> _interactions = [_drag];

  RubberBand get _band => RubberBand(
    0,
    widget.motion.panel.height,
    dimension: widget.motion.panel.height,
  );

  void _update(DragInteractionDetails details) =>
      widget.motion.follow(details.time, _band.apply(details.translation.dy));

  void _end(DragInteractionDetails details) {
    final motion = widget.motion;
    final dismissal = Projection.normal.exitFor(
      motion.drag.valueAt(details.time),
      details.velocity.dy,
      [ProjectionExit(threshold: motion.panel.height / 3)],
    );
    motion.release(details.time, details.velocity.dy);
    if (dismissal != null) {
      PresentationHandle.of(context).dismiss(DismissTrigger.interaction);
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fromRect(
        rect: widget.motion.panel,
        child: InputRegion(
          interactions: _interactions,
          child: GlassSurface.live(
            frame: _body,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // The button draws nothing while the peek holds it.
                MotionTransition(
                  opacity: _label,
                  child: const Center(
                    child: Text('Peek', style: TextStyle(fontSize: 17)),
                  ),
                ),
                MotionTransition(
                  opacity: _opacity,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRSuperellipse(
                            borderRadius: BorderRadius.circular(20),
                            child: Image(
                              image: Wallpaper.alpine.image,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const GlassDefaultTextStyle(
                          role: GlassTextRole.headline,
                          child: Text('Alpine'),
                        ),
                        const SizedBox(height: 4),
                        const Text('Drag me down to close.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

final class _ReactionsMotion(
  /// The button the bar grows out of, in the overlay.
  final Rect anchor, {
  required Size bounds,

  /// Called when the finger comes onto an icon.
  required final VoidCallback onHovered,
}) extends Motion with Presented {
  this : bar = _place(anchor, bounds);

  static const icons = [
    CupertinoIcons.heart_fill,
    CupertinoIcons.hand_thumbsup_fill,
    CupertinoIcons.hand_thumbsdown_fill,
    CupertinoIcons.star_fill,
    CupertinoIcons.flame_fill,
  ];
  static const names = [
    'a heart',
    'a thumbs up',
    'a thumbs down',
    'a star',
    'a flame',
  ];
  static const _item = 48.0;
  static const _inset = 6.0;

  /// Where the open bar stands, in the overlay.
  final Rect bar;

  late final shown = own(
    Presence(openAnimation: Spring.bouncy, leaveAnimation: Spring.snappy),
  );
  late final List<MotionValue<double>> _scales = [
    for (final _ in icons) own(MotionValue<double>(1)),
  ];

  /// The icon under the finger, or null.
  int? hovered;

  static Rect _place(Rect anchor, Size bounds) {
    final width = icons.length * _item + 2 * _inset;
    final left = (anchor.center.dx - width / 2)
        .clamp(8.0, math.max(8.0, bounds.width - width - 8.0))
        .toDouble();
    return Rect.fromLTWH(
      left,
      anchor.top - _item - 2 * _inset - 12,
      width,
      _item + 2 * _inset,
    );
  }

  @override
  PresenceStatus get presence => shown.status;

  @override
  void open(double t) {
    advance(t);
    shown.open(t);
  }

  @override
  bool leave(double t) {
    advance(t);
    hover(t, null);
    if (shown.isHidden) return false;
    shown.leave(t);
    return true;
  }

  /// The finger is at [position] in the overlay, or gone when null.
  void hover(double t, Offset? position) {
    advance(t);
    int? index;
    if (position != null && bar.inflate(24).contains(position)) {
      final i = ((position.dx - bar.left - _inset) / _item).floor();
      if (i >= 0 && i < icons.length) index = i;
    }
    if (index == hovered) return;
    hovered = index;
    for (final (i, scale) in _scales.indexed) {
      scale.retarget(t, i == index ? 1.4 : 1, spring: Spring.snappy);
    }
    if (index != null) onHovered();
  }

  double scaleOf(int index) => _scales[index].valueAt(now);

  GlassFrame get body {
    final progress = shown.progressAt(now);
    final from = anchor.shift(-bar.topLeft);
    final to = Offset.zero & bar.size;
    return GlassFrame(
      rect: Rect.lerp(from, to, progress),
      opacity: progress.clamp(0.0, 1.0),
    );
  }
}

class const _ReactionsBar({required final _ReactionsMotion motion})
    extends StatefulWidget {
  @override
  State<_ReactionsBar> createState() => _ReactionsBarState();
}

class _ReactionsBarState() extends State<_ReactionsBar> {
  late final _body = widget.motion.select((m) => m.body);
  late final _opacity = widget.motion.select(
    (m) => m.shown.progressAt(m.now).clamp(0.0, 1.0),
  );
  late final _scales = [
    for (final (i, _) in _ReactionsMotion.icons.indexed)
      widget.motion.select((m) => m.scaleOf(i)),
  ];

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fromRect(
        rect: widget.motion.bar,
        child: GlassSurface.live(
          frame: _body,
          child: MotionTransition(
            opacity: _opacity,
            child: Padding(
              padding: const EdgeInsets.all(_ReactionsMotion._inset),
              child: Row(
                children: [
                  for (final (i, icon) in _ReactionsMotion.icons.indexed)
                    SizedBox.square(
                      dimension: _ReactionsMotion._item,
                      child: MotionTransition(
                        scale: _scales[i],
                        child: Icon(icon, size: 28),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The finger after the hold: it hovers the reactions as it slides and
/// picks the one it lifts over.
final class _ReactionsFollower(final _PeekSectionState section)
    implements PointerFollower {
  @override
  void down(PointerDownInput input) {}

  @override
  void move(PointerMoveInput input) => section._reactionsMotion?.hover(
    input.time,
    section._global(input.position),
  );

  @override
  void up(PointerUpInput input) {
    final motion = section._reactionsMotion;
    if (motion == null || !section._reactions.isPresented) return;
    motion.hover(input.time, section._global(input.position));
    final picked = motion.hovered;
    if (picked != null) {
      section._picked(picked);
    } else {
      section._reactions.dismiss(DismissTrigger.interaction);
    }
  }

  @override
  void cancel(PointerCancelInput input) {
    section._reactionsMotion?.hover(input.time, null);
    if (section._reactions.isPresented) {
      section._reactions.dismiss(DismissTrigger.interaction);
    }
  }

  @override
  void hover(PointerHoverInput input) {}
}
```

See also: [Presenting over a page](motion/presentations), [Gestures](motion/gestures),
[Context menu](widgets/context-menu), [A control of your own](motion/own-control).
