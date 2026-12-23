---
title: Keys, commands and zones
words: viewInsets, resizeToAvoidBottomInset, soft keyboard
names: AdjustRange, AdjustValueIntent, ContextMenuIntent, ControlStates, InputCommands, InputZone, InputZoneArrows, InputZoneFrame, InputZoneStops, InputZones, InputZonesController, KeyboardUse, ScopeCommands
---

# Keys, commands and zones

The keys a control answers without extra code, how arrows move among the parts of one control, and how a page gets keys of its own.

*Recording: Six glass tiles for the lights of a room, in two rows. A white ring moves over them with the arrow keys, and Enter turns the ringed tile orange.*

```dart
@override
Widget build(BuildContext context) => InputZones<Scene>(
  controller: _zones,
  arrows: InputZoneArrows.grid,
  stops: InputZoneStops.one,
  current: _on,
  zones: [
    for (final scene in Scene.values)
      InputZone(
        id: scene,
        states: {if (scene == _on) WidgetState.selected},
        interactions: [
          PressInteraction(onTap: (t) => setState(() => _on = scene)),
        ],
        semantics: SemanticsProperties(
          label: scene.title,
          button: true,
          selected: scene == _on,
        ),
      ),
  ],
  frames: _still,
  frameOf: (scene) => InputZoneFrame(_rectOf(scene)),
  child: SizedBox(
    width: 3 * _tile.width + 2 * _gap,
    height: 2 * _tile.height + _gap,
    child: Stack(
      children: [
        for (final scene in Scene.values)
          Positioned.fromRect(
            rect: _rectOf(scene),
            child: _zones.withStates(
              scene,
              (context, states) => SceneTile(scene, states: states),
            ),
          ),
      ],
    ),
  ),
);
```

## The keys you get

An [`InputRegion`](motion/input) binds keys for what its interactions can do. You name no key
yourself:

| The region has | Keys | Input |
| --- | --- | --- |
| A press or a tap | Space, Enter | `ActivateInput` |
| An interaction that takes `InputKind.adjustment` | Arrows, Home, End, Page Up, Page Down | `AdjustInput` |
| A `SecondaryClickInteraction` | The context menu key, Shift+F10 | `ContextMenuInput` |

The keys arrive while the region has the focus. Each goes through a Flutter `Intent`, so an app can bind
more keys to it with `Shortcuts` above the control, or answer it with `Actions` above. Space and Enter are
the app's own shortcuts. The other keys in the table the region binds itself, and its binding comes
before one further out.

### Keys that change a value

`AdjustValueIntent` carries a `ValueCommand`:

- `increase`: One step up.
- `decrease`: One step down.
- `increaseLarge`: A larger step up, such as a page.
- `decreaseLarge`: A larger step down, such as a page.
- `toMinimum`: To the smallest value.
- `toMaximum`: To the largest value.

Right and up increase, left and down decrease. In a right-to-left layout left and right swap. Home goes
to the minimum and End to the maximum, Page Up and Page Down take the larger step. Set
`InputRegion.adjustGrows` to `VerticalDirection.down` where the next value lies below, as in a list. Up
and down then swap, and so do Page Up and Page Down.

Where the focus moves by arrows alone, as with a TV remote, only the horizontal arrows change the value,
so up and down can still leave the control.

`AdjustRange` tells the region which ways are open. At the maximum a screen reader stops offering an
increase, and the region leaves the keys for it alone. They go on to what lies around, so an arrow may
move the focus or scroll the page there:

```dart
InputRegion(
  adjustRange: _volume.select((v) => AdjustRange.of(v, min: 0, max: 10)),
  interactions: _interactions,
  child: const VolumeBar(),
)
```

Without one, or with `AdjustRange.open`, the region takes the keys both ways at any value.

`ContextMenuIntent` asks for the menu of the focused control. If the focused part has none, the nearest
one around it that has a menu answers.

## Show the focus only to people who use keys

A focused region is `WidgetState.focused` only while the keyboard is in use, so a click lights no ring.
`KeyboardUse.inUse` is that rule: a key was pressed after the last finger or mouse button went down.
Moving the mouse changes nothing. Shortcuts don't count as keys, and neither does Shift alone. An app that
sets `FocusManager.highlightStrategy` decides it for all.

Read it in a widget of your own while you listen to `KeyboardUse.changes`. It keeps count only while
somebody listens, as every region does. `KeyboardUse.isShortcut` says whether Control, Alt or Meta is
held.

```dart
ListenableBuilder(
  listenable: KeyboardUse.changes,
  builder: (context, child) => Visibility(
    visible: KeyboardUse.inUse,
    child: const ShortcutHints(),
  ),
)
```

## Many parts, one control

A row of segments or a month of days is one control with many targets. An `InputZones` gives each its
own interactions, focus, states and semantics, with no widget per part. The tiles above are one host
with six `InputZone`s.

You tell it three things. `zones` lists the parts in reading order, each with an id. `frameOf` says where
a part lies now. `frames` says when that changed. Parts that never move still need one, such as the
`AlwaysStoppedAnimation` in the whole demo.

A screen reader hears what each `InputZone.semantics` says and nothing of the child. `Text` inside the
host is silent, so give every zone its label there. Set `InputZones.excludeChildSemantics` to false where
the child has more to say than its parts.

`frameOf` answers with an `InputZoneFrame`: a rect, an opacity, corners, and whether the part takes
input. The host asks at the moment of the touch, so a part that moves is hit where it is painted. A part
fainter than `PressReach.minimumOpacity`, one hundredth, takes nothing.

Where a control scrolls its parts, `clip` is the box it scrolls them in. A finger finds only what shows
in it. The keyboard and a screen reader reach a part past the edge too, and `InputZones.onReveal` then
asks you to scroll there.

- `rect`: `Rect`. The zone's box as painted, in the coordinates of the `InputZones` host, which are those of its child.
- `opacity`: `double`, by default `1`. How opaque the zone is painted, from 0 to 1.
- `interactive`: `bool`, by default `true`. Whether the control lets the zone take input in this frame: false for a zone that is leaving, covered or not yet shown.
- `borderRadius`: `BorderRadius`, by default `BorderRadius.zero`. The corners of the zone as painted: the shape a presentation that grows out of the zone starts from.
- `clip`: `Rect?`. What cuts the zone, such as the box its control scrolls it in, in the host's coordinates, or null for nothing.

### Move with the arrows

`InputZoneArrows` says how the arrows go from part to part:

- `horizontal`: Left and right move along the zones in their order, mirrored in right-to-left: a toolbar, a segmented control.
- `vertical`: Up and down move along the zones in their order: a menu, a list.
- `grid`: Every arrow moves to the nearest zone it points at in the same row or column, one that overlaps the focused zone across the arrow by more than half.

Home and End go to the first and the last part. A part that has a value of its own keeps the arrows, Home
and End for that value.

An arrow with nowhere to go calls `InputZones.onEdge`. A calendar turns its month there and returns true.
Return false and Flutter moves the focus out of the control.

`InputZoneStops` says where Tab stops:

- `each`: Every zone that takes a key is a stop of its own: the buttons of a dialog, the items of a toolbar.
- `one`: The host is one stop: Tab enters at `InputZones.current` (the selected item), else at the zone focused last, else at the first, and the next Tab leaves the group; the arrows, Home and End move among the zones.

With one stop, Tab enters at `InputZones.current`, the selected part. Without one it enters at the part
that had the focus last, and the first time at the first part. Set `activatesOnMove` where moving is
choosing, as in a segmented control. A letter goes to `onType`, for a menu that jumps to the row that
starts with it.

### Follow the states

An `InputZonesController` holds what the parts show. `InputZonesController.withStates` rebuilds one look
when its part is pressed, hovered or focused, and nothing else. Make the controller in your state and
dispose it there.

It also answers questions about the parts:

- `InputZonesController.zoneAt` finds the part under a position.
- `InputZonesController.focusedZone` and `InputZonesController.showsFocus` tell where the focus is and
  whether to draw it.
- `InputZonesController.requestFocus` moves it.
- `InputZonesController.sourceOf` gives the `MotionSource` of a part, for a menu that grows out of it.
  Leave the part out of your painting while `InputZonesController.isSourceHidden` says so.

### Slide across the parts

Set `slides` and a finger that lands on one part passes its touch to the next one it moves onto, as in a
menu. Each part it leaves hears a cancel and each new one a down. A part then holds the finger only while
it is on it: the `PressReach.holdMargin` of its reach counts for nothing. Leave `slides` off where the
finger drags one thing across all of them, such as a lens.

`InputZones.interactions` hear every touch on the host beside the parts, in the host's coordinates.

- `zones`: `List<InputZone<T>>`. The zones, in their reading order.
- `frameOf`: `InputZoneFrame? Function(T zone)`. Where a zone lies now, in the host's coordinates, or null when it is not shown.
- `frames`: `Listenable`. Notifies when what `frameOf` answers changes: the motion the control paints with.
- `child`: `Widget`. What paints the zones.
- `controller`: `InputZonesController<T>?`. Where the host writes the zones' states and keeps their focus, or null for one of its own.
- `arrows`: `InputZoneArrows`, by default `InputZoneArrows.horizontal`. How the arrow keys move focus among the zones.
- `stops`: `InputZoneStops`, by default `InputZoneStops.each`. Whether every zone that takes a key is a Tab stop, or the host is one.
- `current`: `T?`. The zone Tab enters a host of `InputZoneStops.one` at, such as the selected item; null, or a zone that cannot take focus now, enters at the zone focused last, else at the first.
- `focusNode`: `FocusNode?`. A node that stands for the host as a whole, such as the control's own `focusNode`, or null.
- `activatesOnMove`: `bool`, by default `false`. Whether the zone an arrow, Home or End moves focus to is activated too, as a keyboard activation: a selection that follows focus, as in a radio group or a segmented control.
- `slides`: `bool`, by default `false`. Whether a finger moves its touch onto the zone it slides onto.
- `slidesFrom`: `bool Function(Offset position)?`. Where a touch that lands on no zone still slides, in the host's coordinates, when `slides`; null for nowhere.
- `zoneAt`: `T? Function(Offset position)?`. Which zone lies at a position in the host's coordinates, when the control answers that itself; null finds it from the zones' frames.
- `feedback`: `MotionHaptic? Function(T zone, InteractionEvent event)?`. The haptic for an event of a zone, or null for none.
- `onEdge`: `bool Function(T zone, TraversalDirection direction)?`. Called when an arrow finds no zone in its direction, with the focused zone; true when the control handled it (a calendar turning its month), false to let Flutter's directional focus move on.
- `onReveal`: `ValueChanged<T>?`. Called with a zone its `InputZoneFrame.clip` cuts, to scroll it into view: as it takes the focus while the keyboard is in use, other than by its `InputZone.autofocus`, and as a screen reader comes to it.
- `onType`: `bool Function(T zone, String character, double time)?`. Called with the focused zone, a printable `character` typed there and the key's time in seconds on the motion clock; true when the control handled it (a menu moving the focus to the row the letters start, as UIKit's type select).
- `port`: `InputPort?`. Where touches handed on from another region arrive, or null.
- `excludeChildSemantics`: `bool`, by default `true`. Whether the semantics of `child` are dropped, leaving the zones'.
- `interactions`: `List<Interaction>`, by default `const []`. What hears the touches on the host as a whole, in the host's coordinates; when two recognize on one input, the first wins. A rebuilt list takes over as `InputRegion.interactions` says.

- `id`: `T`. What the zone stands for; unique among the host's zones.
- `interactions`: `List<Interaction>`, by default `const []`. The zone's interactions; when two recognize on one input, the first wins.
- `enabled`: `bool`, by default `true`. Whether the zone takes input.
- `states`: `Set<WidgetState>`, by default `const {}`. What the zone's control says of it, such as selected: never disabled, which is `enabled`, nor a state input keeps.
- `mouseCursor`: `MouseCursor?`. The cursor over the zone, or null for the default.
- `reach`: `PressReach`, by default `PressReach.box`. Where the zone takes pointers and where a press on it holds the finger, as `InputRegion.reach`.
- `autofocus`: `bool`, by default `false`. Whether the zone takes focus when it first appears.
- `focusNode`: `FocusNode?`. The focus node the zone takes focus with, or null for one of its own.
- `focusable`: `bool`, by default `true`. Whether the zone is a focus target of its own.
- `semantics`: `SemanticsProperties?`. What accessibility reads for the zone, or null for a node with only what the zone does: Flutter's description of a rectangle that has no widget, as `CustomPainterSemantics.properties` and `Semantics`.
- `adjustRange`: `ValueListenable<AdjustRange>?`. Which ways the value of a zone that adjusts can move now, or null when it always can; as `InputRegion.adjustRange`, followed without a rebuild.

## Keys for a page

*Recording: A glass player card over a coast with three key caps below it. Space starts and pauses the song, L goes to the next one, J back.*

```dart
@override
Widget build(BuildContext context) => ScopeCommands(
  shortcuts: const {
    SingleActivator(LogicalKeyboardKey.space): PlayPauseIntent(),
    SingleActivator(LogicalKeyboardKey.keyJ): SkipIntent(-1),
    SingleActivator(LogicalKeyboardKey.keyL): SkipIntent(1),
  },
  actions: {
    PlayPauseIntent: CallbackAction<PlayPauseIntent>(
      onInvoke: (intent) => setState(() => _playing = !_playing),
    ),
    SkipIntent: CallbackAction<SkipIntent>(
      onInvoke: (intent) => _skip(intent.songs),
    ),
  },
  child: PlayerCard(song: _songs[_song], playing: _playing),
);
```

`ScopeCommands` answers its keys while the focus is anywhere in the page, or nowhere in particular. That
second part is what `Shortcuts` alone misses: a page that has just opened has focused nothing, and its
keys do nothing.

It steps aside for text. While a field has the focus every key goes on to the field. A key whose action is
disabled goes on as well.

`InputCommands` is for one part of the page. Its keys work while the focus is inside that part and are
silent otherwise. An action you leave in but disable stops the key here, as in Flutter, so leave out what
you can't do.

```dart
InputCommands(
  shortcuts: const {
    SingleActivator(LogicalKeyboardKey.delete): DeleteIntent(),
  },
  actions: {
    if (_selected != null)
      DeleteIntent: CallbackAction<DeleteIntent>(onInvoke: (_) => _delete()),
  },
  child: const PlantList(),
)
```

## States without zones

A control with one target keeps its states with the `ControlStates` mixin. It makes a
`WidgetStatesController` unless the widget was given one, and disposes only its own:

```dart
class _FanButtonState extends State<FanButton> with ControlStates<FanButton> {
  late final _interactions = <Interaction>[
    PressInteraction(onTap: (t) => widget.onPressed()),
  ];

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    statesController: widgetStates,
    child: withStates(
      (context, states) => FanIcon(lit: states.contains(WidgetState.pressed)),
    ),
  );
}
```

Pass `ControlStates.widgetStates` to the region, which writes them, and build the look inside
`ControlStates.withStates`, which reads them. Only the look is rebuilt.

## All names

- AdjustRange: Which ways an adjustable value can move now: a value at its maximum cannot increase, one at its minimum cannot decrease.
- AdjustValueIntent: Asks the focused region to step its value, through `defaultShortcuts` or an app's own keys, on a slider, a stepper or a page control.
- ContextMenuIntent: Asks the focused control for its context menu, through `defaultShortcuts` or an app's own keys.
- ControlStates: Holds a control's [`WidgetState`](https://api.flutter.dev/flutter/widgets/WidgetState.html) set in one [`WidgetStatesController`](https://api.flutter.dev/flutter/widgets/WidgetStatesController-class.html): the one the control's widget gives (`statesController`) or one of the state's own.
- InputCommands: The commands of a part of the screen while the focus is in it, such as a shell's key to show its sidebar.
- InputZone: One interactive part of a control that paints many parts in one render object: a bar item, an alert action, a segment, a menu row, a day.
- InputZoneArrows: How the arrow keys move focus among the zones of an `InputZones`.
- InputZoneFrame: Where an `InputZone` lies in one frame, as its control reads it from the motion it paints with.
- InputZoneStops: Where Tab stops among the zones of an `InputZones` host.
- InputZones: Gives each of the interactive `zones` a control paints inside `child` what an `InputRegion` gives a box: touch, mouse, focus, keys, semantics, states and haptics, while the zones move every frame.
- InputZonesController: The states of an `InputZones` host's zones, and its focus.
- KeyboardUse: Whether the keyboard is what the person uses now: a key went down since the last pointer did.
- ScopeCommands: Commands that answer keys while the focus is anywhere in the focus scope around them, the scope's own node included, such as a page's key to go back.
