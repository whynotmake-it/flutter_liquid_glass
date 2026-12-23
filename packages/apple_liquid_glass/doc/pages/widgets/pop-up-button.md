---
title: Pop-up button
words: DropdownButton, DropdownMenu, dropdown, combo box, select
names: GlassPopUpButton, GlassPopUpButtonBuilder, GlassPopUpButtonDetails
---

# Pop-up button

Shows the chosen one of a few options and lets people change it in a menu that grows out of the button.

*Recording: A glass button reads Every week. A tap opens its menu with a check on that row, and a tap on Once a month closes it with the new title in the button. Then a finger holds, slides to Every week and lifts.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const WateringPlan({super.key}) extends StatefulWidget {
  @override
  State<WateringPlan> createState() => _WateringPlanState();
}

class _WateringPlanState() extends State<WateringPlan> {
  var _days = 7;

  @override
  Widget build(BuildContext context) => GlassPopUpButton<int>(
    value: _days,
    onChanged: (days) => setState(() => _days = days),
    semanticLabel: 'Watering',
    menuChildren: const [
      GlassPopUpItem(value: 1, title: 'Every day'),
      GlassPopUpItem(value: 3, title: 'Every 3 days'),
      GlassPopUpItem(value: 7, title: 'Every week'),
      GlassPopUpItem(value: 30, title: 'Once a month'),
    ],
  );
}
```

## Use it

`GlassPopUpButton` is a [menu](widgets/menu) that keeps one choice. You give it the `value`, the
options and an `onChanged`:

- Each option is a `GlassPopUpItem` with a `value` of your type and a `title`.
- The option whose value equals `value` has the check, and its title is the button's label.
- `onChanged` gets the value of the row that was chosen, also when that row was already checked. Set
  `value` from it. Leave it null and the button is disabled.

Values are compared with `==`, so enums, numbers, strings and records work as they are. If no option
has the value, the button has no label, so make sure one does.

Everything a menu does works here too: hold the button, slide to an option and lift.

## When to use which

Use a pop-up button for one of three to about ten options, where seeing the current one is enough. For
two to four short options people switch between often, a
[segmented control](widgets/segmented-control) shows them all at once. For on and off, use a
[switch](widgets/switch).

## Put it in a list row

In settings a pop-up button stands at the end of a row and looks like text. Return a plain button from
`builder`, and share a `GlassMenuController` with the row so the whole row opens the menu.

*Recording: A list section titled Alarm. A tap on the Sound row opens a menu out of its value, and First light replaces Harbor. Then the menu brings Harbor back.*

```dart
GlassListRow(
  title: const Text('Sound'),
  onPressed: _menu.open,
  accessories: [
    GlassListAccessory.custom(
      GlassPopUpButton<String>(
        controller: _menu,
        value: _sound,
        onChanged: (sound) => setState(() => _sound = sound),
        semanticLabel: 'Sound',
        menuChildren: [
          for (final sound in const ['Harbor', 'First light', 'Rain'])
            GlassPopUpItem(value: sound, title: sound),
        ],
        builder: (context, details) => GlassButton.plain(
          onPressed: details.onPressed,
          statesController: details.statesController,
          focusNode: details.focusNode,
          child: details.label,
        ),
      ),
    ),
  ],
),
```

## Group the options

Options can stand in a `GlassMenuSection` or behind a `GlassSubmenu`. The button finds the chosen one
wherever it is.

*Recording: A unit button opens a menu with a submenu By volume and a section By weight. Cups is chosen in the submenu and shows in the button. Then Grams is chosen again.*

```dart
Widget build(BuildContext context) => GlassPopUpButton<Unit>(
  value: _unit,
  onChanged: (unit) => setState(() => _unit = unit),
  semanticLabel: 'Unit',
  menuChildren: const [
    GlassSubmenu(
      title: 'By volume',
      icon: Icon(CupertinoIcons.lab_flask),
      children: [
        GlassPopUpItem(value: Unit.cups, title: 'Cups'),
        GlassPopUpItem(value: Unit.spoons, title: 'Spoons'),
        GlassPopUpItem(value: Unit.pinches, title: 'Pinches'),
      ],
    ),
    GlassMenuSection(
      title: 'By weight',
      children: [
        GlassPopUpItem(value: Unit.grams, title: 'Grams'),
        GlassPopUpItem(value: Unit.ounces, title: 'Ounces'),
      ],
    ),
  ],
);
```

Ordinary `GlassMenuItem` rows may stand among them, for something like "Add a unit". They run their
own `onPressed` and leave the value alone.

Options in a `GlassMenuDeferred` are unknown until it has loaded, so the button has no label while its
value is one of them. Put the current option outside the deferred group.

## Change the button

`builder` returns the button. It gets the finished label with its chevrons, and what a button needs to
open the menu:

*Recording: Four pop-up buttons that read Normal: glass, gray, tinted, and plain text.*

```dart
_popUp(
  (context, details) => GlassButton.gray(
    onPressed: details.onPressed,
    statesController: details.statesController,
    focusNode: details.focusNode,
    child: details.label,
  ),
),
```

- `onPressed`: `VoidCallback?`. Opens the menu, or null while the button is disabled.
- `label`: `Widget`. The chosen value's title with the pop-up chevrons.
- `statesController`: `WidgetStatesController?`. The pop-up's `GlassPopUpButton.statesController`, for the button to take.
- `focusNode`: `FocusNode?`. The pop-up's `GlassPopUpButton.focusNode`, for the button to take.

Pass all of them on. Without `statesController` and `focusNode` the button still works, but the ones
you gave the pop-up button hear nothing.

A button of yours may ignore `label` and draw its own content. `style` is the menu's
`GlassMenuStyle`, the same as on a [menu](widgets/menu#make-it-yours).

## Accessibility

- **Screen reader.** The button reads the chosen title. `semanticLabel` names the open menu, which is
  called "Menu" without it. A title alone rarely says what is being chosen. Where no text beside the button does, set the label of
  the button itself in `builder`, such as "Watering, every week".
- **Keys.** Space and Enter open the menu, and the keys inside are those of a
  [menu](widgets/menu#accessibility).
- **Checks.** The chosen option reads as checked.

## Test it

```dart
testWidgets('watering can be set to daily', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: PlantPage()));
  await tester.pickGlassMenuItem(find.text('Every week'), 'Every day');
  expect(find.text('Every day'), findsOneWidget);
});
```

## Reference

- `value`: `T`. The chosen value; the option that holds it shows on the button.
- `menuChildren`: `List<GlassMenuEntry>`. The menu's entries, among them `GlassPopUpItem`s of `T`.
- `onChanged`: `ValueChanged<T>?`. Called with the value of an option chosen from the menu; null disables the button.
- `builder`: `GlassPopUpButtonBuilder?`. Builds the button around its label, or null for a `GlassButton`.
- `style`: `GlassMenuStyle?`. The look of the menu this button opens, over the theme's `GlassMenuStyle`.
- `order`: `GlassMenuOrder`, by default `GlassMenuOrder.automatic`. The order of the menu's entries when opening upward or downward.
- `controller`: `GlassMenuController?`. Opens and closes the button's menu from code, or null.
- `onOpen`: `VoidCallback?`. Called when the menu starts to show.
- `onClose`: `VoidCallback?`. Called when the menu has gone.
- `semanticLabel`: `String?`. What the menu is called for screen readers, or null for the button's label.
- `statesController`: `WidgetStatesController?`. The states of the button, which `builder` is given to hand to its control; the default `GlassButton` takes it. The app's to dispose.
- `focusNode`: `FocusNode?`. The focus node of the button, which `builder` is given to hand to its control; the default `GlassButton` takes it. The app's to dispose.

### GlassPopUpItem

- `value`: `T`. What the row stands for.
- `title`: `String`. The row's title; on a pop-up button, also the button's label while `value` is chosen.
- `subtitle`: `String?`. A second line under the title in the secondary color.
- `icon`: `Widget?`. The leading glyph, usually an [`Icon`](https://api.flutter.dev/flutter/widgets/Icon-class.html), if any; drawn at the menu's icon size in the row's text color unless it sets its own.
- `enabled`: `bool`, by default `true`. Whether the row can be chosen.

- GlassPopUpButton: A button that shows its chosen value and opens a menu of the others.
- GlassPopUpButtonBuilder: Builds the button of a `GlassPopUpButton` from `details`: its label and what opens the menu.
- GlassPopUpButtonDetails: What a `GlassPopUpButtonBuilder` builds the button from.
