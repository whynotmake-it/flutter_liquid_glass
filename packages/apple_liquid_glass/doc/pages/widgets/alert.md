---
title: Alert and action sheet
words: showDialog, AlertDialog, CupertinoAlertDialog, dialog, CupertinoActionSheet, action sheet, confirm
names: GlassAlert, GlassAlertAction, GlassAlertActions, GlassAlertBuilder, GlassAlertDetails, GlassAlertFields, GlassAlertForm, GlassAlertMetrics, GlassAlertStyle, GlassAlertTextField, glassActionSheetRoute, glassAlertRoute, showGlassActionSheet, showGlassAlert
---

# Alert and action sheet

An alert stops the app with a question that needs an answer. An action sheet springs from a button and offers what to do with one thing.

*Recording: A tap on Delete trip dims the page and a glass alert settles in the middle. A finger that rests on Delete slides over to Cancel and lifts, and the alert fades.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const DeleteTrip({super.key}) extends StatelessWidget {
  Future<void> _ask(BuildContext context) async {
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('Delete this trip?'),
      message: const Text('Its 48 photos stay in your library.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction.destructive(child: Text('Delete')),
      ],
    );
    if (chosen?.isDestructive ?? false) debugPrint('The trip is gone.');
  }

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => _ask(context),
    child: const Text('Delete trip'),
  );
}
```

## Use it

`showGlassAlert` shows the alert over the whole window. It takes a `title`, a `message`, and a list of
`actions`, all optional, and returns a future of the `GlassAlertAction` the user chose:

- `GlassAlertAction` is a plain button.
- `GlassAlertAction.destructive` is red, for what can't be undone.
- `GlassAlertAction.cancel` is the way out. Escape, Android's back and a screen reader's dismiss choose
  it for the user. In an alert without one they do nothing, and neither does a tap beside any alert, so
  give it at least one action.

There are two places to put what happens next. Read the returned action, as above, or give the action
an `onPressed`. Either way your code can show the next thing: the future completes as the alert starts
to fade, and `onPressed` runs once it has gone.

A `Navigator.pop` of yours closes the alert too. With no result it counts as the cancel action, whose
`onPressed` runs. The future gives null only when there is no cancel action to choose.

The alert goes on the app's outermost navigator, over every bar and tab. Its glass comes from a
`GlassScope` [above that navigator](guide/scope#put-it-above-the-navigator); with none there it draws
flat. While it is up, the accent of everything under it [turns gray](guide/colors).

## Name the way forward

`isDefaultAction` fills one button with the accent and sets its label semibold. It takes the keyboard
focus, so Return chooses it.

*Recording: An alert with three stacked buttons: a blue Save, a red Discard changes and Keep drawing. A finger slides down across them, each button lifting under it, and lifts on the last.*

```dart
void _ask(BuildContext context) => showGlassAlert(
  context: context,
  title: const Text('Save the drawing?'),
  message: const Text('You changed it 3 minutes ago.'),
  actions: [
    GlassAlertAction(
      isDefaultAction: true,
      onPressed: _save,
      child: const Text('Save'),
    ),
    GlassAlertAction.destructive(
      onPressed: _discard,
      child: const Text('Discard changes'),
    ),
    const GlassAlertAction.cancel(child: Text('Keep drawing')),
  ],
);
```

Two actions stand side by side, with cancel first, when both labels fit half the width. Any other
number, or a longer label, makes a column with cancel at the bottom. You list them in the order that
reads best in code; the alert puts cancel in its place. A label that isn't a `Text` can't be measured
ahead, so it makes a column too.

The buttons are one target. A finger may land on one, slide to another and lift there, with a tick of
haptics at each change. Lift outside all of them and nothing is chosen.

A destructive action can be the default as well. It keeps its red label on a gray fill, in semibold.

## Disable an action

`enabled: false` grays an action out. When it depends on something that changes while the alert is up,
pass an `enabledListenable`, since the alert's content doesn't rebuild with your page.

A disabled cancel holds the alert: Escape and back wait until it is enabled.

## Ask for text

`textFields` puts one or more fields under the message. The first takes the focus as the alert opens,
so the keyboard comes up with it, and the alert stays clear of the keyboard.

*Recording: An alert asks for the name of a new album. While the field is empty its Create button is gray; a name typed in turns it blue, and a tap on it closes the alert.*

```dart
Future<void> _create() async {
  _name.clear();
  final chosen = await showGlassAlert(
    context: context,
    title: const Text('New album'),
    message: const Text('Name it, you can change it later.'),
    textFields: [GlassAlertTextField(controller: _name, placeholder: 'Name')],
    actions: [
      const GlassAlertAction.cancel(child: Text('Cancel')),
      GlassAlertAction(
        isDefaultAction: true,
        enabledListenable: _hasName,
        child: const Text('Create'),
      ),
    ],
  );
  if (chosen == null || chosen.isCancel) return;
  debugPrint('Created ${_name.text}.');
}
```

You own each `TextEditingController`, and read it after the alert has closed. The keyboard's Return key
only ends the typing. To make it answer the alert, give the field an `onSubmitted` that pops the alert
with an action. Two fields stand as one group, as a sign-in does:

```dart
showGlassAlert(
  context: context,
  title: const Text('Sign in to the library'),
  textFields: [
    GlassAlertTextField(controller: name, placeholder: 'Card number'),
    GlassAlertTextField(controller: code, placeholder: 'PIN', obscureText: true),
  ],
  actions: const [cancel, signIn],
)
```

A touch elsewhere on the alert leaves the keyboard up. The rest of what a field takes:

- `controller`: `TextEditingController?`. The text, or null for the field's own.
- `focusNode`: `FocusNode?`. The field's focus, or null for its own: an app moves the focus to a field with it, as after a check of what was typed. The first field takes the focus when the alert opens either way.
- `placeholder`: `String?`. What the empty field shows, and what accessibility reads after its value; null for nothing.
- `obscureText`: `bool`, by default `false`. Whether the text shows as dots, as a password does.
- `keyboardType`: `TextInputType?`. The keyboard, or null for text.
- `textInputAction`: `TextInputAction?`. The keyboard's action key, or null for the platform's default.
- `textCapitalization`: `TextCapitalization`, by default `TextCapitalization.sentences`. How the keyboard capitalizes what the user types.
- `autocorrect`: `bool`, by default `true`. Whether the keyboard corrects what the user types.
- `enableSuggestions`: `bool`, by default `true`. Whether the keyboard suggests words.
- `autofillHints`: `Iterable<String>?`. What the platform's autofill may fill the field with, or null.
- `inputFormatters`: `List<TextInputFormatter>?`. What the field passes its text through as the user edits it.
- `onChanged`: `ValueChanged<String>?`. Called with the text as the user edits it.
- `onSubmitted`: `ValueChanged<String>?`. Called with the text when the user submits it from the keyboard.
- `semanticLabel`: `String?`. What accessibility reads for the field, or null for its placeholder.

## Offer choices from a button

An action sheet is for choices about one thing: what to do with this photo, how to remove this song.
Hand `showGlassActionSheet` an `anchor` and it grows out of the button with an arrow that points at it.

*Recording: A tap on a round trash button makes a glass panel grow up out of it with two choices, one of them red. A tap beside it sends the panel back into the button.*

```dart
void _ask(BuildContext button) => showGlassActionSheet(
  context: button,
  anchor: GlassAnchor.context(button),
  message: const Text('Remove "Slow tide"?'),
  actions: const [
    GlassAlertAction(child: Text('Remove download')),
    GlassAlertAction.destructive(child: Text('Delete from library')),
    GlassAlertAction.cancel(child: Text('Cancel')),
  ],
);

@override
Widget build(BuildContext context) => Builder(
  builder: (button) => GlassButton(
    semanticLabel: 'Remove',
    onPressed: () => _ask(button),
    child: const Icon(CupertinoIcons.trash),
  ),
);
```

`GlassAnchor.context` takes the context of the button itself, which is what the `Builder` is for. The
panel follows the button if the page moves, and stands on whichever side has room;
`permittedArrowDirections` narrows that down.

It shows no cancel button, since a tap beside it cancels. List a `GlassAlertAction.cancel` anyway: it is
what the future returns for that tap.

Without an `anchor` the action sheet stands in the middle of the window, looks like an alert and stacks
its actions in a column, cancel included. A tap on the dimmed page chooses cancel there too, or closes
the sheet when there is none. A tap beside an alert does nothing.

For commands rather than a decision, a [menu](widgets/menu) is quicker: it opens under the finger.

## Long text and large text

An alert is 320 points wide, less on a screen that leaves no 20 points at its sides. Above and below it
stays 27 points inside the safe area. When it would be taller than that,
its text scrolls and the buttons stay in reach. Text grows with the system's setting up to 2.4 times.

On a phone with a fold, `anchorPoint` says which half of the screen to stand in, as it does for
Flutter's `showDialog`.

## Make it yours

As iOS draws it:

```dart
Future<void> _ask(BuildContext context) async {
  final chosen = await showGlassAlert(
    context: context,
    title: const Text('Delete this trip?'),
    message: const Text('Its 48 photos stay in your library.'),
    actions: const [
      GlassAlertAction.cancel(child: Text('Cancel')),
      GlassAlertAction.destructive(child: Text('Delete')),
    ],
  );
  if (chosen?.isDestructive ?? false) debugPrint('The trip is gone.');
}
```

Style:

```dart
static const _coral = Color(0xFFE5533D);

void _ask(BuildContext context) => showGlassAlert(
  context: context,
  title: const Text('Leave the queue?'),
  message: const Text('You are fourth in line.'),
  style: const GlassAlertStyle(
    titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
    actionColor: _coral,
    defaultActionColor: Color(0xFFFFFFFF),
    defaultActionFillColor: _coral,
    metrics: GlassAlertMetrics(cornerRadius: 22, buttonHeight: 44),
  ),
  actions: const [
    GlassAlertAction.cancel(child: Text('Leave')),
    GlassAlertAction(isDefaultAction: true, child: Text('Stay')),
  ],
);
```

Your parts:

```dart
void _ring(BuildContext context) => showGlassAlert(
  context: context,
  title: const Text('Eggs are done'),
  message: const Text('Six minutes, soft in the middle.'),
  style: GlassAlertStyle(
    builder: (context, details) => EggAlert(details: details),
  ),
  actions: const [
    GlassAlertAction(child: Text('One more')),
    GlassAlertAction(isDefaultAction: true, child: Text('Stop')),
  ],
);
```

- `titleTextStyle`: `TextStyle?`. The title, over the theme's headline style, 17 points in label, semibold above a message and regular alone.
- `messageTextStyle`: `TextStyle?`. The message, over the theme's subheadline style, 15 points in secondaryLabel, under a title, or its body style, 17 points in label, without one.
- `actionTextStyle`: `TextStyle?`. The action labels, over the theme's body style, 17 points, in medium.
- `actionColor`: `Color?`. The label of an action; label by default.
- `destructiveActionColor`: `Color?`. The label of a destructive action; systemRed by default.
- `defaultActionColor`: `Color?`. The label of the default action; by default the color that reads on `defaultActionFillColor`, as a prominent glass button's label (`GlassThemeData.primaryContrastingColor`, not measured on an alert).
- `actionFillColor`: `Color?`. The capsule behind an action; tertiarySystemFill by default.
- `defaultActionFillColor`: `Color?`. The capsule behind the default action; the theme's primary color, then systemBlue, by default.
- `metrics`: `GlassAlertMetrics?`. The geometry of the platter, its text, fields and buttons, and of its place on the screen; null leaves it to the theme, then `GlassAlertMetrics.ios`.
- `builder`: `GlassAlertBuilder?`. Builds the body in place of `GlassAlert`, or null for `GlassAlert`.

Pass it as `style` for one alert, or put it in `GlassThemeData.styles` and every alert and action sheet
takes it. The measures are a value of their own, so you can change one and keep the rest:

- `width`: `double`. The width of an alert's platter, 320 by default.
- `popoverWidth`: `double`. The width of an action sheet shown as a popover, 240 by default.
- `cornerRadius`: `double`. The radius of the platter's corners, 34 by default.
- `screenMargin`: `double`. The least space between the platter and the screen's sides, 20 by default: an engineering layout default, not measured.
- `safeAreaInset`: `double`. How far inside the safe area an alert too tall for it stops, at its top and its bottom, 27 by default: 724 tall on an 874 point screen with insets of 62 and 34.
- `headerTop`: `double`. The space between the platter's top and its first text label, 22 by default.
- `textInset`: `double`. The space between the platter's sides and its text, 30 by default.
- `titleGap`: `double`. The space between the title and the message, 22 pixels at 3x by default.
- `headerBottom`: `double`. The space below the text when both a title and a message show, 13 pixels at 3x by default.
- `singleHeaderBottom`: `double`. The space below the text when a title or a message shows alone, 11 pixels at 3x by default.
- `buttonInset`: `double`. The space between the platter's sides and its buttons, and below the last button, 16 by default.
- `buttonHeight`: `double`. The height of a button, 48 by default.
- `buttonGap`: `double`. The space between two buttons, 8 by default.
- `buttonTextInset`: `double`. The space between a button's sides and its label, 12 by default (UIKit layout captures).
- `fieldInset`: `double`. The space between the platter's sides and its group of text fields, 15 by default.
- `fieldsTop`: `double`. The space between the message and the first text field, 16.33 by default.
- `buttonsBelowFields`: `double`. The space between the last text field and the buttons, 20 by default.

### A body of your own

`GlassAlertStyle.builder` replaces everything inside the alert. The dimming, the place on the screen, the
scale it settles from and the closing stay, and you get a `GlassAlertDetails`:

- `actions`: `List<GlassAlertAction>`. The actions as the app gave them, in its order; `GlassAlertActions` orders and stands them as `form` says.
- `form`: `GlassAlertForm`. The form the presentation shows: `GlassAlertForm.popover` at an anchor.
- `opacity`: `MotionSelection<double>`. The presentation's opacity, from 0 hidden to 1 shown, which the default body fades its glass and content by; the presentation dims what lies under the body by it.
- `onChosen`: `ValueChanged<GlassAlertAction>`. Chooses an action: the presentation closes and completes with it, then runs its `onPressed`. A disabled action is not chosen.
- `title`: `Widget?`. The title, or null for none.
- `message`: `Widget?`. The message, or null for none.
- `textFields`: `List<GlassAlertTextField>`. The text fields of an alert, in order; an action sheet has none.

Your body fades itself by `opacity`. The demo writes it into the frame of a `GlassSurface.live`, and what
stands on that glass fades with it. Leave the buttons to `GlassAlertActions` and the fields to
`GlassAlertFields`, which keep the slide between buttons, the keys and the order. If you draw your own,
call `onChosen` with the action.

The same builder serves both, and `GlassAlertDetails.form` tells you which one is asking:

- `alert`: An alert: two actions whose labels fit stand side by side, the cancel action first; more, or longer ones, stand in a column, the cancel action last.
- `actionSheet`: An action sheet without an anchor: its actions stand in a column, the cancel action last.
- `popover`: An action sheet in a popover: its actions stand in a column without the cancel action, which a tap outside the popover chooses, and the body draws no platter and does not lift, since the popover is its glass.

### In a page

`GlassAlert` is the body by itself, for a card that doesn't stop anyone. It stands where you put it and
calls `onChosen` with the action. Nothing closes it and no `onPressed` runs: what follows is up to you.
Its default action, or its first text field, still takes the focus as the card is first built.

*Recording: A glass card with the title Trains are late, a line of text and two buttons, Hide and Reroute, stands on a mountain photo.*

```dart
Widget build(BuildContext context) => GlassAlert(
  title: const Text('Trains are late'),
  message: const Text('Line 4 runs every 20 minutes until noon.'),
  actions: const [
    GlassAlertAction(child: Text('Hide')),
    GlassAlertAction(isDefaultAction: true, child: Text('Reroute')),
  ],
  onChosen: (action) => debugPrint('Reroute: ${action.isDefaultAction}'),
);
```

## Accessibility

- **Screen reader.** An alert is announced by its title, by its message where there is no title, or as
  "Alert" where there is neither. The page below is out of reach. An action sheet reads as a dialog, and
  the area beside it as a button that says "Dismiss action sheet".
- **Keys.** Tab and the arrows move between buttons, Return and Space choose, Escape cancels. The default
  action has the focus from the start, unless there is a text field, which takes it first.
- **Reduce Motion.** The alert fades in place, without settling from a larger size. An action sheet
  doesn't grow out of its button.
- **Right to left.** Side by side, cancel stands on the right.

## Test it

`apple_liquid_glass_test` chooses an action by its label and waits until the alert has gone:

```dart
testWidgets('a trip can be deleted', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TripPage()));
  await tester.tap(find.text('Delete trip'));
  await tester.settleMotion();

  await tester.pickGlassAlertAction('Delete');
  expect(find.text('Delete trip'), findsNothing);
});
```

`dismissGlassPresentation` taps beside an action sheet.

## Reference

### showGlassAlert

- `context`: `BuildContext`
- `title`: `Widget?`
- `message`: `Widget?`
- `textFields`: `List<GlassAlertTextField>`, by default `const []`
- `actions`: `List<GlassAlertAction>`, by default `const []`
- `style`: `GlassAlertStyle?`
- `anchorPoint`: `Offset?`
- `onDismissed`: `VoidCallback?`
- `routeSettings`: `RouteSettings?`
- `level`: `PresentationLevel`, by default `PresentationLevel.window`

### showGlassActionSheet

- `context`: `BuildContext`
- `title`: `Widget?`
- `message`: `Widget?`
- `actions`: `List<GlassAlertAction>`, by default `const []`
- `anchor`: `GlassAnchor?`
- `style`: `GlassAlertStyle?`
- `anchorPoint`: `Offset?`
- `permittedArrowDirections`: `Set<GlassPopoverArrowDirection>`, by default `GlassPopoverArrowDirection.any`
- `onDismissed`: `VoidCallback?`
- `routeSettings`: `RouteSettings?`
- `level`: `PresentationLevel`, by default `PresentationLevel.window`

### GlassAlertAction

- `child`: `Widget`. The button's label.
- `onPressed`: `VoidCallback?`. Called once the alert has gone after the user chose this action, as UIKit calls an action's handler after the dismissal.
- `isDefaultAction`: `bool`, by default `false`. Whether this is the preferred action: its button is filled with the accent color, its label semibold, and it takes the focus when the alert opens, so Return chooses it.
- `enabled`: `bool`, by default `true`. Whether the button takes taps; a disabled one keeps its fill and draws its label in tertiary label color, and a disabled default one loses its accent fill.
- `enabledListenable`: `ValueListenable<bool>?`. Whether the button takes taps as it changes while the alert shows, in place of `enabled`: an OK that waits for a field's text (UIKit `isEnabled` set from a text field's handler).
- `statesController`: `WidgetStatesController?`. The button's states as it shows, for the app to follow: pressed while a finger holds it, hovered, focused while focus shows, and disabled while it takes no taps.
- `focusNode`: `FocusNode?`. The node the button takes focus with; null for one of the alert's own.

`glassAlertRoute` and `glassActionSheetRoute` give the same two as routes, for a router or for
`Navigator.restorablePush`.

- GlassAlert: The body of an iOS 27 alert or action sheet: the platter with the title, the message, the text fields and the actions, without the presentation around it.
- GlassAlertAction: One button of an alert or an action sheet.
- GlassAlertActions: The buttons of an alert or an action sheet, ordered, stood and answering as iOS 27's do.
- GlassAlertBuilder: Builds the body of an alert or an action sheet from `GlassAlertDetails`.
- GlassAlertDetails: What `showGlassAlert` and `showGlassActionSheet` give the builder of their body.
- GlassAlertFields: The text fields of an alert: one group of 48 point rows, each on its own fill, the group's outer corners round and the joints square, a hairline under every row but the last; the first takes the focus when the group is first built, as UIKit's raises the keyboard.
- GlassAlertForm: The form of an alert's body: how its actions stand, and whether it draws a platter of its own.
- GlassAlertMetrics: The geometry of an iOS 27 alert and action sheet: the platter, its text, its text fields and its buttons; iOS's by default.
- GlassAlertStyle: The look of alerts and action sheets; a null field leaves it to the theme's style, then the default.
- GlassAlertTextField: A text field of an alert: one row of the group of fields under the message.
- glassActionSheetRoute: The route `showGlassActionSheet` pushes, for a navigator that restores it: build it in the static builder `Navigator.restorablePush` takes, as `glassAlertRoute` is built, and the action sheet comes back after the app is restarted.
- glassAlertRoute: The route `showGlassAlert` pushes, for a navigator that restores it: build it in the static builder `Navigator.restorablePush` takes, and the alert comes back after the app is restarted.
- showGlassActionSheet: Shows an iOS 27 action sheet and completes with the action chosen.
- showGlassAlert: Shows an iOS 27 alert and completes with the action chosen.
