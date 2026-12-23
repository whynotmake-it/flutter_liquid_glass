---
title: Input regions
names: ActivateInput, ActivationEvent, AdjustInput, ContextMenuInput, DismissInput, InputCapture, InputKind, InputPort, InputRegion, InputSource, Interaction, InteractionEvent, InteractionInput, InteractionRole, InteractionSession, InteractionUpdate, InteractionVerdict, LongPressArmEvent, LongPressInput, LongPressStartEvent, PointerAcceptedInput, PointerCancelInput, PointerCancelReason, PointerDownInput, PointerHoverInput, PointerMoveInput, PointerScrollInput, PointerUpInput, PressReach, ReadingMirror, ScrubChangeEvent, SessionOutput, TouchInput, ValueCommand
---

# Input regions

InputRegion turns touches, the mouse, keys and screen reader actions into the input of the gestures you give it, and settles which one gets the finger.

*Recording: A round glass shutter over a mountain lake. A tap saves a photo. A finger that stays down turns the white disc into a red square and films until it leaves.*

```dart
late final List<Interaction> _interactions = [
  PressInteraction(
    onHighlightChanged: (t, {required highlighted}) => withSpring(
      Spring.snappy,
      () => _scale.target = highlighted ? 0.86 : 1,
    ),
    onTap: (t) => _say('Photo saved'),
  ),
  LongPressInteraction(
    onStart: (t) => _film(1, 'Filming'),
    onCommit: (t) => _film(0, 'Film saved'),
    onCancel: (t) => _film(0, 'Tap or hold'),
  ),
];
```

## Give a box its input

The library's own controls bring their input with them. For a control you draw yourself, put an
`InputRegion` around it. The region holds a list of interactions, one per gesture. The shutter above
has two: a press and a hold. Nothing in it times the hold or checks whether the press still counts.
Each `Interaction` watches the finger for itself, and the region cancels the press the moment the hold
is recognized.

```dart
InputRegion(
  interactions: _interactions,
  semantics: const SemanticsProperties(label: 'Shutter', button: true),
  child: const ShutterFace(),
)
```

Keep the list in a `late final` field of your `State`. An interaction remembers the touch it is
following, as a Flutter `GestureRecognizer` does. If a build does make a new list with the same kinds
in the same order, the region takes it over once no touch is under way. Any other list ends the touch at
once.

One region covers every way in:

- **Pointers.** The finger, the mouse and the stylus, each input stamped with its own time.
- **Keys.** Space and Enter activate the focused region, and the arrow keys change its value. Tab stops
  only at a region that has one of these to do. Space and Enter come from the shortcuts of a
  `WidgetsApp`, which every app widget builds.
- **Screen readers.** `semantics` says what the region is. What it can do comes from its interactions.
- **States.** The region writes `pressed`, `dragged`, `hovered` and `focused` into the
  `statesController` you give it, so your look can follow them.
- **Haptics.** `feedback` picks one for an event, and only a pointer's events play it.

A region whose interactions take no pointer lets touches through to what lies below, its child
included. A region with `enabled: false` hears nothing, and turning it off ends a touch that is under
way. The [gestures page](motion/gestures) has the interactions that come with the library.

- `interactions`: `List<Interaction>`. The interactions; when two recognize on one input, the first wins.
- `child`: `Widget`. The widget the region covers.
- `statesController`: `WidgetStatesController?`. Where the region publishes its states, or null.
- `states`: `Set<WidgetState>`, by default `const {}`. What the region's control says of itself, such as selected: never disabled, which is `enabled`, nor a state input keeps.
- `isFocused`: `bool?`. Whether the focused state shows, for a control whose focus is not the region's, such as a text field's editor; null shows the region's own focus while the keyboard is in use.
- `feedback`: `MotionHaptic? Function(InteractionEvent event)?`. The haptic for an event, or null for none.
- `enabled`: `bool`, by default `true`. Whether the region takes input; disabling it ends a touch.
- `mouseCursor`: `MouseCursor?`. The cursor over the region, or null for the default.
- `focusNode`: `FocusNode?`. The region's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the region takes focus when it first appears.
- `semantics`: `SemanticsProperties?`. What accessibility reads for the region, or null for a node with only what the region does: the properties of a `Semantics` widget, written on the region's own node, whose rectangle is the region's hit area.
- `port`: `InputPort?`. Where touches handed on from another region arrive, or null.
- `reach`: `PressReach`, by default `PressReach.box`. Where the region takes pointers and where a press on it holds the finger, stamped on every touch's `PointerDownInput.reach`.
- `adjustRange`: `ValueListenable<AdjustRange>?`. Which ways the value of a region that adjusts can move now, or null when it always can.
- `adjustGrows`: `VerticalDirection`, by default `VerticalDirection.up`. Which way along the vertical the region's value grows, for its arrow keys: up, as a slider's, so the up arrow raises it; down, as a list's next row lies below, so the down arrow does.

## Take a finger beyond the body

A 28 point heart is hard to hit. `PressReach` makes the target larger than the picture: this one takes
a finger anywhere in the inner 44 point square, and keeps the press while the finger stays within 40
points of the body.

*Recording: A small glass heart inside two outlined squares. A tap at the corner of the inner square turns it on. A press that slides out stays lit up to the outer square and goes dark past it.*

```dart
InputRegion(
  interactions: _interactions,
  statesController: widgetStates,
  reach: _reach,
  semantics: SemanticsProperties(label: 'Like', toggled: _liked),
  child: withStates(
    (context, states) => GlassSurface(
      glass: states.contains(WidgetState.pressed)
          ? const Glass.regular(tint: Color(0xFFFF2D55))
          : const Glass.regular(),
      child: SizedBox.square(
        dimension: 28,
        child: Icon(
          _liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
          size: 16,
        ),
      ),
    ),
  ),
),
```

`PressReach.minimumHit` grows the box about its center and never shrinks it. `PressReach.holdMargin`
counts from the body, not from the larger target. The library's own glass buttons take a finger in 44
points, the smallest target Apple's guidelines ask for, and hold it for 70 points, which is measured.

The extra area has to lie inside the parent, because Flutter asks a parent before it asks a child. Put
the region in a box that leaves the room, or give the padding to the region's own child.

## Who gets the finger

A region joins Flutter's gesture arena like any recognizer, and only for a touch one of its
interactions accepts. An interaction then does one of three things. It waits. It claims, and the
region holds the touch against everything around it. Or it recognizes its gesture, and the region's
other interactions are cancelled for the rest of the touch.

*Recording: A list of glass trip cards over dunes. A sideways drag pulls one card along and lets it spring back. An upward drag that starts on a card scrolls the list.*

```dart
class const TripCard({
  required final String city,
  required final String time,
  super.key,
}) extends StatefulWidget {
  @override
  State<TripCard> createState() => _TripCardState();
}

class _TripCardState() extends State<TripCard> {
  final _x = MotionValue<double>(0);
  late final List<Interaction> _interactions = [
    DragInteraction(
      axis: Axis.horizontal,
      onUpdate: (drag) => _x.target = drag.translation.dx,
      onEnd: (drag) {
        _x.velocity = drag.velocity.dx;
        withSpring(Spring.bouncy, () => _x.target = 0);
      },
      onCancel: (t) => withSpring(Spring.smooth, () => _x.target = 0),
    ),
  ];

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    child: MotionTransition(
      translateX: _x,
      child: GlassSurface(
        shape: const LiquidRoundedSuperellipse(radius: 20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 12,
            children: [
              const Icon(CupertinoIcons.airplane, size: 20),
              Expanded(child: Text(widget.city)),
              Text(widget.time),
            ],
          ),
        ),
      ),
    ),
  );
}
```

The card asks for a horizontal drag, and the list around it scrolls vertically, so the direction of the
finger decides. Neither side knows about the other. This is how the common pairs end:

| Two that want the finger | Who gets it |
| --- | --- |
| A press in a scroll view | The scroll view, if the finger scrolls within 0.15 s of contact. The press never showed. After that the press lights up and holds the touch. |
| A press with the `content` role in a scroll view | The same wait, but the scroll view can still take the finger later and the press is cancelled. |
| A drag across the scroll direction | The drag, once the finger has gone 10 points along its axis. |
| A drag along the scroll direction | The scroll view. The drag starts at 10 points and is cancelled at 18, where Flutter's scroll view takes the finger. |
| A button inside a region with a drag | The button, from contact. |
| The same, and the drag has `contendsWithControls` | The button lights up and a short tap still works. Past Flutter's touch slop, 18 points for a finger by default, the drag takes over. |
| A press and a hold in one region | Whichever recognizes first. If one input completes both, the first in the list. |
| A Flutter `GestureDetector` around a press | The press, because it claims the touch as soon as it hears it. |
| An interaction with the `observer` role | Everyone else as before. It hears the finger beside them. |

The wait of 0.15 s and the 10 points are measured, and stand in the code as
`InteractionSession.scrollDelay` and `InteractionSession.panHysteresis`. A tap shorter than the wait is
not lost: the press gets the down and the release together.

### The role says how to wait

Every interaction has an `InteractionRole`:

- `control`: Hears the touch at once outside a scroll view and `InteractionSession.scrollDelay` after contact inside one, or as soon as the finger drags along one of its `Interaction.dragAxes` that the scroll view does not scroll; its claims hold the touch against the scroll.
- `content`: Hears the touch as a control does, but its claims are ignored: a scroll that starts later takes the touch.
- `gesture`: Hears the touch at contact; its claims hold the touch.
- `observer`: Hears every pointer input of each touch on the region at once, at its stamp, outside the gesture arena: its claims are ignored, a gesture that takes the touch does not cancel it, and it hears the release or the platform's cancel however the arena decided.

`PressInteraction` is a control unless you say otherwise. Give it `InteractionRole.content` for a row
of a list, where a scroll should win even after the row lit up.

## Make one gesture wait for another

Two methods join interactions into one:

```dart
late final List<Interaction> _photo = [
  TapInteraction(count: 2, onTap: (t) => _like())
      .exclusively(TapInteraction(onTap: (t) => _open())),
];
```

`Interaction.exclusively` holds the second back until the first has failed. A single tap here opens the
photo 0.3 s after the finger left, when no second tap came. The time that `_open` hears is still the
release's.

Keys and screen readers don't tap twice. Space, Enter and a screen reader's tap go to the first of the
two, here `_like`, and reach `_open` only after a touch that ended as a single tap. Give people who use
them a button for each.

`Interaction.sequenced` runs one after the other: once the first recognizes, the next hears the rest
of the same touch, starting with a down where the finger is.

## Hand the finger to something new

A hold opens a bar, and the finger that opened it slides on to an icon. The bar was not there when the
finger came down, so Flutter would never send it that touch. An `InputPort` carries it across.

*Recording: A finger holds a round glass heart. A bar with five icons opens above it, the finger slides along the icons, each growing as it passes, and lets go on the sun, which becomes the button's icon.*

```dart
final _port = InputPort();
late final List<Interaction> _hold = [
  LongPressInteraction(
    duration: 0.3,
    onStart: _bar.open,
  ).sequenced(_port.forward),
];
```

The hold is sequenced with `InputPort.forward`. The bar's `InputZones` names the same port, and so
could an `InputRegion`. The button keeps the touch, so nothing is cancelled when the bar appears over
it. Inputs that come before the bar is built wait for it with their times unchanged. If the finger
leaves before then, they are dropped.

The receiver places a touch by where it stood when the touch was handed over, and doesn't look again.
A bar that scales or slides in as a whole would miss its zones. So let the bar grow inside its
`InputZones`, as the demo does, and move the zones with `frameOf`.

## Listen to the whole view

`InputCapture` hears touches wherever they land. Use it to close a bubble when a finger comes down, or
to catch a touch that lands before your menu is there to take it. It stays out of the arena, so what
lies under the finger works as before.

```dart
late final _anywhere = InputCapture(
  context: context,
  interactions: [
    PressInteraction(
      onHighlightChanged: (t, {required highlighted}) {
        if (highlighted) _close();
      },
    ),
  ],
);

void _show() => _anywhere.arm();

void _close() {
  _anywhere.disarm();
  _hide();
}
```

It hears nothing until `InputCapture.arm`, and then each new touch, one at a time, until
`InputCapture.disarm`. A touch that has begun still runs to its end. A touch on the bubble itself counts
too, so compare positions if that one should not close it. They are global, and the region an
interaction sees is the whole view. Call `InputCapture.dispose` with your state.

## Write a gesture of your own

An interaction is a class that answers one input at a time. This one recognizes rubbing, a finger that
turns back four times, to erase a sketch:

```dart
class RubInteraction({required final VoidCallback onRub}) extends Interaction {
  double? _turn;
  var _direction = 0.0;
  var _turns = 0;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _turn = input.position.dx;
        _direction = 0;
        _turns = 0;
      case PointerMoveInput(:final position):
        final travel = position.dx - (_turn ?? position.dx);
        if (travel.abs() < 12) break;
        _turn = position.dx;
        if (travel.sign == _direction) break;
        _direction = travel.sign;
        if (++_turns != 5) break;
        onRub();
        return const InteractionUpdate(verdict: InteractionVerdict.recognized);
      case PointerUpInput() || PointerCancelInput():
        return const InteractionUpdate(fails: true);
      default:
    }
    return InteractionUpdate.none;
  }
}
```

The first stroke counts as a turn too, so the fifth is the fourth time back.

The `InteractionUpdate` is the whole answer:

- `InteractionUpdate.verdict` says what the input made of the gesture.
- `InteractionUpdate.fails` gives up, which lets an interaction joined with `exclusively` start.
- `InteractionUpdate.events` lists what happened, for `feedback` to answer.

- `none`: It has not taken the touch.
- `claimed`: It holds the touch against other gestures, as a tap waiting for its second tap does.
- `recognized`: It recognized its gesture: it holds the touch, and the others in its region stop hearing it.

An event is a class that extends `InteractionEvent`. Write one for whatever your gesture has to say, as the
[knob](motion/own-control) does for a step. The library's own:

| Event | Comes from |
| --- | --- |
| `ActivationEvent` | A tap, a click, Space or Enter, or a screen reader's tap |
| `LongPressArmEvent` | A hold after which a release already counts |
| `LongPressStartEvent` | A hold that went the whole way |
| `ScrubChangeEvent` | A finger that slides onto the next of several [zones](motion/keyboard) |

More members matter once a gesture has a clock or a look. `Interaction.nextDue` names the time of the
next thing that happens without input, and `Interaction.advance` runs it. That is how a hold fires while
the finger lies still. `Interaction.pressed` and `Interaction.dragged` put the region in those states.
A control that follows a finger along one axis names it in `Interaction.dragAxes`. Inside a scroll view
that goes the other way, it then hears the touch after 10 points of travel and doesn't wait out the
0.15 s.

### What it can hear

`Interaction.takes` lists the kinds of input that should arrive. The default is pointers alone.

- `pointer`: Touches, the mouse and the stylus: `PointerDownInput` and the inputs of its touch.
- `wheel`: The scroll wheel and the trackpad's scrolls, as `PointerScrollInput`s.
- `activation`: Space, Enter and the accessibility tap, as `ActivateInput`s.
- `adjustment`: The value keys of `AdjustValueIntent.defaultShortcuts` and the accessibility increase and decrease, as `AdjustInput`s.
- `contextMenu`: A request for the context menu that comes without a pointer (the keys of `ContextMenuIntent.defaultShortcuts`), as a `ContextMenuInput`.
- `longPress`: The accessibility long press, as a `LongPressInput`.
- `dismiss`: The accessibility dismiss (`SemanticsAction.dismiss`, the escape gesture of VoiceOver), as a `DismissInput`.

Each input is a value with a `time` in seconds and a source, an `InputSource`. Leave a `default` in
your switch, since kinds may be added.

- ActivateInput: The region was activated without a touch.
- AdjustInput: The region's value was asked to step without a touch: by a key or an accessibility action.
- ContextMenuInput: The region was asked for its context menu without a pointer: a key of `ContextMenuIntent.defaultShortcuts` or an app's own key for it.
- DismissInput: The region was asked to dismiss what it shows without a touch: by an assistive action.
- LongPressInput: The region was long pressed without a touch: by an assistive action.
- PointerHoverInput: The mouse moved over the region, or left it.
- PointerScrollInput: A scroll wheel or a trackpad scrolled over the region.
- TouchInput: An input of one touch, from its `PointerDownInput` to its `PointerUpInput` or `PointerCancelInput`: the touch of `pointer`.

`PointerDownInput` knows the most. `PointerDownInput.contactTime` is when the finger touched, even if
the region waited for a scroll view before it passed the touch on. Its `ReadingMirror` flips a touch in a
right-to-left layout, so one gesture serves both directions.

A `PointerCancelInput` says why the touch ended:

- `platform`: The platform cancelled it.
- `taken`: Another gesture, such as a scroll, took it.
- `disabled`: The region was disabled.

## Test a gesture without widgets

An `InteractionSession` is the region's judgment without the region: who hears what, the wait, the
claims. It takes the same inputs and has no clock of its own, so a test states the times.

```dart
test('a press in a list lights up after 0.15 s', () {
  var pressed = false;
  final session = InteractionSession([
    PressInteraction(
      onHighlightChanged: (t, {required highlighted}) => pressed = highlighted,
    ),
  ]);
  session.handle(
    const PointerDownInput(
      time: 0,
      pointer: 1,
      position: Offset(20, 20),
      regionSize: Size(200, 44),
      scrollAxes: {Axis.vertical},
    ),
  );
  session.advance(0.1);
  expect(pressed, isFalse);

  session.advance(0.15);
  expect(pressed, isTrue);
});
```

`scrollAxes` puts the row in a vertical list. Leave it out and the press lights up at once.

`InteractionSession.handle` answers with a `SessionOutput`: what the region would tell the arena, and
the events. `InteractionSession.nextDue` is the next time worth calling `advance` at.

**Every input carries its time** A callback's `t` is when the finger did it, on the clock of the nearest `MotionClockScope`, not when
  the frame ran. Pass it on to your motion and a late frame changes nothing in the result.

## All names

- ActivateInput: The region was activated without a touch.
- ActivationEvent: The region was activated: a tap, a click or an activation input.
- AdjustInput: The region's value was asked to step without a touch: by a key or an accessibility action.
- ContextMenuInput: The region was asked for its context menu without a pointer: a key of `ContextMenuIntent.defaultShortcuts` or an app's own key for it.
- DismissInput: The region was asked to dismiss what it shows without a touch: by an assistive action.
- InputCapture: Takes the touches that land where no input host of a control lies yet, anywhere on the screen, while it is `armed`.
- InputKind: A kind of input an `Interaction` takes (`Interaction.takes`).
- InputPort: Where the rest of a touch goes after a hand-off: a receiving region in another subtree or an overlay (`InputRegion(port:)`).
- InputRegion: Turns pointer, keyboard, hover and accessibility input into the input of its `interactions`.
- InputSource: Where an input came from: the device or the system path that sent it.
- Interaction: One way a region answers input, such as a press, a long press, a drag, a tap, a dwell or a followed pointer, without widgets, clocks or I/O.
- InteractionEvent: Something an interaction did at a modelled time, which a control may answer with a haptic.
- InteractionInput: One stamped input to an `InteractionSession`, at `time` on the motion clock.
- InteractionRole: How a region takes part in a touch that may also scroll.
- InteractionSession: One region's input policy without widgets: who hears which input when, the scroll delay, claims and loss.
- InteractionUpdate: What an interaction made of an input.
- InteractionVerdict: How far an interaction has taken a touch, each one holding what the one before it holds.
- LongPressArmEvent: A long press with an arming stage armed: a release from now on recognizes it (`LongPressInteraction.armAfter`).
- LongPressInput: The region was long pressed without a touch: by an assistive action.
- LongPressStartEvent: A long press was recognized.
- PointerAcceptedInput: The gesture arena gave the region the touch of `pointer`: no other gesture competes for it any more.
- PointerCancelInput: A tracked pointer ended without a release.
- PointerCancelReason: Why a touch ended without a release.
- PointerDownInput: A pointer touched the region.
- PointerHoverInput: The mouse moved over the region, or left it.
- PointerMoveInput: A tracked pointer moved.
- PointerScrollInput: A scroll wheel or a trackpad scrolled over the region.
- PointerUpInput: A tracked pointer lifted.
- PressReach: Where a press counts: the area a region takes a finger in, and how far beyond its body the finger may stray and still count as inside.
- ReadingMirror: How the inputs of one touch are heard where its travel follows the reading direction, so a control laid out left to right reads its travel the same both ways.
- ScrubChangeEvent: A finger that slides across the targets of a control moved onto another one: what `InputZones(slides:)` reports to its feedback for each zone the finger slides onto, never for the one it lands on.
- SessionOutput: What a session made of an input: whether the region holds or gives up the touch, and the interactions' events.
- TouchInput: An input of one touch, from its `PointerDownInput` to its `PointerUpInput` or `PointerCancelInput`: the touch of `pointer`.
- ValueCommand: A step a keyboard key or an accessibility action asks of a value: what a slider, a stepper or a page control does with the keys of `AdjustValueIntent.defaultShortcuts`.
