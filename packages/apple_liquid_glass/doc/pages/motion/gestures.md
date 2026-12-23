---
title: Presses, drags and holds
words: GestureDetector, drag
names: CommandInteraction, DragInteraction, DragInteractionDetails, DwellInteraction, LongPressInteraction, PressInteraction, SecondaryClickInteraction, TapInteraction, TravelLimit
---

# Presses, drags and holds

The gestures an input region runs, from a tap to a drag that starts on a button, with what each one waits for and when it lets go.

*Recording: A photo of a mountain lake. Two quick taps make a glass heart spring up and fade. A single tap raises a caption, another lowers it.*

```dart
late final List<Interaction> _interactions = [
  TapInteraction(
    count: 2,
    onTap: (t) => _heart
      ..open(t)
      ..leave(t, delay: 0.9),
  ).exclusively(
    TapInteraction(
      onTap: (t) {
        _captioned = !_captioned;
        _caption.turn(t, shown: _captioned);
      },
    ),
  ),
];
```

Each gesture is an `Interaction` that you put in the list of an [`InputRegion`](motion/input). Its
callbacks get `t`, the time of the input in seconds, so a motion can start when the finger did it and
not when the frame ran.

| You want | Use |
| --- | --- |
| A button that lights up under the finger | `PressInteraction` |
| One or more taps, with nothing shown before the release | `TapInteraction` |
| Something that follows the finger | `DragInteraction` |
| A press held still | `LongPressInteraction` |
| A pointer that rests, without taking the touch | `DwellInteraction` |
| A right click | `SecondaryClickInteraction` |
| Keys and screen readers only | `CommandInteraction` |

## Press

A `PressInteraction` lights up when the finger lands and goes dark when it slides out. It comes back
on if the finger returns, and activates on a release inside. Where inside ends is the region's
`PressReach`. Space, Enter and a screen reader's tap call `onTap` too, without lighting it up.

```dart
PressInteraction(
  onHighlightChanged: (t, {required highlighted}) => withSpring(
    Spring.snappy,
    () => _scale.target = highlighted ? 1.05 : 1,
  ),
  onTap: (t) => _water(),
)
```

It claims the touch at contact, so what lies around it can't take the finger afterwards, except a drag
that [asks for it](#drag). In a scroll view it first waits 0.15 s for a scroll to begin. Pass
`role: InteractionRole.content` for a list row, which a scroll may still take after it lit up.

- `role`: `InteractionRole`, by default `InteractionRole.control`. How the interaction takes part in a touch that may also scroll.
- `onHighlightChanged`: `void Function(double t, {required bool highlighted})?`. Called when the highlight turns on or off, with the input's time.
- `onTap`: `void Function(double t)?`. Called on a release inside, or an activation input, with its time.

## Tap

A `TapInteraction` shows nothing while the finger is down, and claims nothing until it has lifted. It
fails once the finger strays more than the touch slop, 18 points by default.

With `count: 2` the second tap has 0.3 s to land, and has to land within the same slop of the first.
A region that wants both a single and a double tap joins them with `Interaction.exclusively`, as the
photo above does. The single tap then waits out the 0.3 s. Leave the double tap away where the single
one should feel instant, or where keys and screen readers matter: a key can't tap twice, and Space
[runs the double tap](motion/input#make-one-gesture-wait-for-another).

- `role`: `InteractionRole`, by default `InteractionRole.gesture`. How the interaction takes part in a touch that may also scroll.
- `count`: `int`, by default `1`. How many taps make the gesture.
- `slop`: `TravelLimit`, by default `TravelLimit.touchSlop`. How far a finger may stray from where the first tap landed: while it taps, and where a later tap lands.
- `interval`: `double?`. The longest pause between taps, in seconds.
- `onTap`: `void Function(double t)?`. Called when the taps complete, or on an activation input, with the time.

## Drag

*Recording: A clear glass disc over a bed of flowers. A finger drags it left, the petals bending under it, and lets go, and it springs back past the middle and settles. A second drag flings it right.*

```dart
late final List<Interaction> _interactions = [
  DragInteraction(
    onStart: (drag) => _from = _offset.value,
    onUpdate: (drag) => _offset.target = _from + drag.translation,
    onEnd: (drag) => _home(drag.velocity),
    onCancel: (t) => _home(Offset.zero),
  ),
];

void _home(Offset velocity) {
  _offset.velocity = velocity;
  withSpring(Spring.bouncy, () => _offset.target = Offset.zero);
}
```

A `DragInteraction` starts after 10 points of travel, measured. That stretch is taken out of
`DragInteractionDetails.translation`, so the thing you move does not jump when the drag starts. Give it
an `axis` to follow only that part of the travel and to leave the other direction to a scroll view.
Keys don't drag. A control that only drags has nothing for them, so give it a
[`CommandInteraction`](#keys-and-screen-readers-alone) beside the drag.

The release carries `DragInteractionDetails.velocity`. Hand it to the value, then spring it home, and
the disc goes on at the speed it had. [Follow and throw](motion/follow) has the tools for where it
should land.

Positions stay in the coordinates the region had when the finger landed, so a drag may move its own region.
Two arguments measure the travel another way:

- `global` measures it on the screen. Set it where the region is drawn scaled, because the travel would
  be scaled with it.
- `followsTextDirection` mirrors it in a right-to-left layout, for a drag along a line of reading. A
  drag with `global` is not mirrored.

A drag has no opinion about buttons inside it: the button claims first and wins. Set
`contendsWithControls` for a card or a sheet that should come along even when the finger landed on one.
The button still shows its press and still takes a short tap.

- `role`: `InteractionRole`, by default `InteractionRole.gesture`. How the interaction takes part in a touch that may also scroll.
- `axis`: `Axis?`. The axis the drag follows, or null for any direction.
- `slop`: `double`, by default `InteractionSession.panHysteresis`. How far the finger travels before the drag starts, once the arena gave the region the touch (`PointerAcceptedInput`).
- `contendsWithControls`: `bool`, by default `false`. Whether the drag takes touches from the controls inside its region (`Interaction.contendsWithControls`): while another gesture still competes for the touch, it starts past the farther of `slop` and the arena's slop.
- `global`: `bool`, by default `false`. Whether the drag measures the finger in global coordinates (`PointerDownInput.globalPosition`) instead of its region's: for a region drawn scaled, whose scale at the touch would scale the travel.
- `followsTextDirection`: `bool`, by default `false`. Whether the travel follows the reading direction: the drag hears its touch through the touch's `PointerDownInput.readingMirror`, region positions only.
- `onStart`: `ValueChanged<DragInteractionDetails>?`. Called when the drag starts.
- `onUpdate`: `ValueChanged<DragInteractionDetails>?`. Called on every move of a started drag.
- `onEnd`: `ValueChanged<DragInteractionDetails>?`. Called on the release of a started drag.
- `onCancel`: `void Function(double t)?`. Called when a started drag ends without a release, with the time.

Every callback but `onCancel` gets the same details:

- `time`: `double`. The input's motion time.
- `translation`: `Offset`. The travel since the slop, along the drag's axis when it has one.
- `velocity`: `Offset`. The finger's velocity at the release, in logical pixels per second; zero before it.
- `heldStill`: `bool`. Whether the finger stayed still before the release (`PointerUpInput.heldStill`); false before it.

Once a drag has started, `onCancel` runs in place of `onEnd` when a scroll view or the system takes the
finger, or when the region is turned off. Send the value home there too, or it stays where the finger
left it.

## Hold

*Recording: A glass padlock over dunes with four chips below it. A long hold lights onArmed, onStart and, when the finger leaves, onCommit, and the padlock opens. A tap lights onFail. A second hold closes it.*

```dart
late final List<Interaction> _interactions = [
  LongPressInteraction(
    duration: 0.8,
    armAfter: 0.25,
    onArmed: (t) => _reach('onArmed', scale: 0.92),
    onStart: (t) => _reach('onStart', scale: 1.12),
    onCommit: (t) {
      _open = !_open;
      _reach('onCommit', scale: 1);
    },
    onFail: (t) => _reach('onFail', scale: 1),
    onCancel: (t) => _reach('onCancel', scale: 1),
  ),
];
```

A `LongPressInteraction` recognizes after 0.5 s and fails if the finger travels more than 10 points
before then. Both numbers are measured. The time counts from contact and not from the frame that ran
it, so a slow frame does not make the hold longer.

`armAfter` adds a stage before that. From then on the press owns the touch, which is the moment to
shrink the target a little and promise that something comes. A release while armed counts as the whole
hold. Leave it out and a release before the end fails.

| Callback | When |
| --- | --- |
| `onArmed` | `armAfter` seconds after contact |
| `onStart` | `duration` seconds after contact, or at the release of an armed press |
| `onCommit` | The release after `onStart` |
| `onCancel` | The touch ended without a release after `onStart` |
| `onFail` | The finger lifted before the press was armed, or travelled or was taken before `onStart` |

A screen reader's long press calls `onStart` and `onCommit` at once and skips `onArmed`. The keyboard has
no long press, so offer what the hold does a second way.

- `role`: `InteractionRole`, by default `InteractionRole.gesture`. How the interaction takes part in a touch that may also scroll.
- `duration`: `double`, by default `0.5`. How long the press is held, from contact, in seconds.
- `allowableMovement`: `TravelLimit`, by default `const TravelLimit.distance(10)`. How far the finger may travel from where it touched down before the press fails.
- `armAfter`: `double?`. When the press arms, in seconds from contact, or null for a press without that stage.
- `contendsWithControls`: `bool`, by default `false`. Whether the press takes touches from the controls inside its region (`Interaction.contendsWithControls`): their claims do not hold a touch below it, so the press holds it once it arms or is recognized, unless a control recognizes its gesture first.
- `onArmed`: `void Function(double t)?`. Called when the press arms, at its due time: `armAfter` after contact.
- `onStart`: `void Function(double t)?`. Called when the press is recognized: at its due time, `duration` after contact, or at the release of an armed press.
- `onCommit`: `void Function(double t)?`. Called on the release after the press was recognized, also when the release recognized it.
- `onCancel`: `void Function(double t)?`. Called when a recognized press ends without a release.
- `onFail`: `void Function(double t)?`. Called when a press the finger started fails before it is recognized: the finger travelled or lifted too early, or the touch was cancelled or taken.

### How far a finger may stray

`TapInteraction.slop` and `LongPressInteraction.allowableMovement` take a `TravelLimit`:

- `TravelLimit.touchSlop` follows the platform's own setting.
- `TravelLimit.distance` is a number of points from where the finger landed.
- `TravelLimit.reach` lets it go anywhere the region's `PressReach` holds a press.

## Rest on it

A `DwellInteraction` fires when a pointer has rested over the region for `duration` seconds, as a menu
row opens its submenu under the mouse. It never claims, so it sits beside a press and doesn't disturb
it.

```dart
InputRegion(
  interactions: [
    PressInteraction(onTap: (t) => _openSubmenu()),
    DwellInteraction(duration: 0.6, onDwell: (t) => _openSubmenu()),
  ],
  child: const ShareRow(),
)
```

A mouse that rests here and then clicks calls `_openSubmenu` twice, so let it do nothing when the submenu
is open. Moving inside the region keeps the wait, leaving ends it, and it fires once each time the
pointer comes in. Set `hovers: false` to wait for a finger alone and not for the mouse.

The region hears only touches that started on it. For rows that a finger slides over, put the dwell in the
[zones](motion/keyboard#slide-across-the-parts) of a host with `slides`.

## Right click

A `SecondaryClickInteraction` reports the press of the secondary button as it happens, with its
position, since that is when a context menu opens on a desktop. The other gestures take primary presses
only, so it can share a region with any of them. The context menu key and Shift+F10 reach it too, at the
region's center, while the region or something inside it has the focus. A right click alone doesn't make
the region a Tab stop.

```dart
SecondaryClickInteraction(onClick: (t, position) => _openMenu(position))
```

## Keys and screen readers alone

A `CommandInteraction` answers what no finger does. Use it for a part whose touches belong to something
larger, such as a handle on a card that the card's own drag moves:

```dart
CommandInteraction(
  onActivate: (input) => _toggle(),
  onAdjust: (input) => _step(input.command),
  onDismiss: (input) => _close(),
)
```

`onActivate` hears Space, Enter and a screen reader's tap, `onAdjust` the
[keys that change a value](motion/keyboard#keys-that-change-a-value) and a screen reader's swipe up or
down. `onDismiss` answers a screen reader's dismiss gesture alone, not the Escape key. A region that
holds nothing else lets every touch through to what lies below.

## All names

- CommandInteraction: An interaction that the keyboard and accessibility reach and no touch does: Space, Enter and the accessibility tap call `onActivate`, the value keys and the accessibility increase and decrease call `onAdjust`, the accessibility dismiss calls `onDismiss`.
- DragInteraction: A finger dragging past a slop.
- DragInteractionDetails: Details of a drag at one input.
- DwellInteraction: A pointer resting over the region for `duration`: how a submenu opens under a finger that slid onto its row, or under the mouse.
- LongPressInteraction: A press held still long enough.
- PressInteraction: A press that highlights while the finger is inside and activates on a release inside.
- SecondaryClickInteraction: A press of the secondary button: a right click, or a two-finger click on a trackpad.
- TapInteraction: Taps in a row.
- TravelLimit: How far a finger may stray from where a tap or a long press started and still count for it.
