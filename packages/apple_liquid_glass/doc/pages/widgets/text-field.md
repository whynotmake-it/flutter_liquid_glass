---
title: Text field
words: TextFormField, CupertinoTextField, InputDecoration, input, password
names: GlassClearButtonMode, GlassTextField, GlassTextFieldBorderStyle, GlassTextFieldBuilder, GlassTextFieldDetails, GlassTextFieldStyle, RawGlassTextField
---

# Text field

Takes a line of text or a few. A finger held on the text raises a glass loupe over the cursor.

*Recording: A name is typed into a white field over a photo of dunes. A finger held on the text raises a glass loupe that follows it, and a tap on the clear button empties the field.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const TripName({super.key}) extends StatefulWidget {
  @override
  State<TripName> createState() => _TripNameState();
}

class _TripNameState() extends State<TripName> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTextField(
    controller: _name,
    placeholder: 'Name your trip',
    clearButtonMode: GlassClearButtonMode.whileEditing,
    style: GlassTextField.styleFrom(
      borderStyle: GlassTextFieldBorderStyle.roundedRect,
    ),
  );
}
```

## Use it

A `GlassTextField` keeps its own text, so you don't pass it back on every change. Read it where you
need it:

- `onChanged` gets the text after every edit by the user, the clear button included. Text you set
  from code doesn't call it.
- `onSubmitted` gets the text when the keyboard's action key is pressed.
- `controller` is a `TextEditingController` of yours, for a field you fill, clear or read from code.
  Dispose it with the state that made it.

A field takes the width it is given. `focusNode`, `autofocus`, `enabled` and `readOnly` work as on
Flutter's own fields. A read-only field still takes the focus, and its text can be selected and
copied, but it raises no keyboard.

## Pick a border

With no style set the field is bare text, as in UIKit and SwiftUI: 22 points tall, no line, no fill.
Most forms want `roundedRect`.

*Recording: Five empty fields, one above the other: no border, a line, a bezel, a rounded rectangle and a filled capsule.*

```dart
for (final border in GlassTextFieldBorderStyle.values)
  GlassTextField(
    placeholder: border.name,
    style: GlassTextField.styleFrom(borderStyle: border),
  ),
```

- `none`: No border and no fill, UIKit's and SwiftUI's default: the text alone, 22 points tall.
- `line`: A one point line in the label's black or white, 30 points tall, the text 2 points inside it.
- `bezel`: A sunken bezel, a one point gray line outside a lighter one, 32 points tall, the text 7 points inside it.
- `roundedRect`: A fill with a hairline and corners of 5 points, 34 points tall, the text 7 points inside it.
- `filled`: The capsule of an alert's text field: a tertiary system fill with no line, 48 points tall, the text 15 points inside it.

`filled` is the capsule of an alert's text field. Heights are for one line at the default text size;
a field grows with the reader's text size and with its lines.

Set the border once for a whole form or app in the theme:

```dart {3}
GlassScope(
  theme: GlassThemeData(
    styles: [GlassTextField.styleFrom(borderStyle: GlassTextFieldBorderStyle.roundedRect)],
  ),
  child: app,
)
```

## Say what goes in

*Recording: A price field: a label above, EUR before the number, per night after it and a line of help below.*

```dart
Widget build(BuildContext context) => GlassTextField(
  controller: _rate,
  labelText: 'Price',
  helperText: 'Guests see it with the cleaning fee added.',
  prefix: const _Side(EdgeInsetsDirectional.only(start: 12), 'EUR'),
  suffix: const _Side(EdgeInsetsDirectional.only(end: 12), 'per night'),
  keyboardType: TextInputType.number,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  maxLength: 4,
  style: GlassTextField.styleFrom(
    borderStyle: GlassTextFieldBorderStyle.roundedRect,
  ),
);
```

`labelText` stands above the field and is the name a screen reader gives it. `helperText` stands
below, and `errorText` takes its place in red. A `placeholder` goes with the first character, so
don't let it carry the only explanation.

`prefix` and `suffix` take any widget. They sit flush against the field's edges and bring their own
padding.

`clearButtonMode` puts a clear button before the suffix. `GlassClearButtonMode.whileEditing` shows it
while the field has the focus, `unlessEditing` while it hasn't, and `always` in both. The default is
`never`. An empty, read-only or disabled field shows none.

## Set the keyboard up

The defaults suit prose: the keyboard starts sentences with a capital and corrects words. Turn that
off for anything that isn't prose, or an email address starts with a capital.

| Input | Set |
| --- | --- |
| Email | `keyboardType: TextInputType.emailAddress`, `textCapitalization: TextCapitalization.none`, `autocorrect: false` |
| Name | `textCapitalization: TextCapitalization.words`, `autocorrect: false`, `autofillHints: [AutofillHints.name]` |
| Number | `keyboardType: TextInputType.number` and a `FilteringTextInputFormatter`: a keyboard type alone keeps nothing out |
| Code from a message | `keyboardType: TextInputType.number`, `autofillHints: [AutofillHints.oneTimeCode]` |
| Password | `obscureText: true`, `autofillHints: [AutofillHints.password]` |

`maxLength` stops typing and pasting at that many characters; text you set through the controller can
be longer. It shows no counter; put one in `helperText`.

Misspelled words are not marked by default. On iOS and Android, where Flutter has a service for it,
pass a `SpellCheckConfiguration`. It needs a `misspelledTextStyle`, or Flutter's assert stops you.

## Format while typing

`inputFormatters` see every edit before the field shows it. This one keeps a booking code in shape,
and places the cursor by counting what stands before it, so an edit in the middle stays there.

*Recording: kx492b typed in lower case appears as KX4-92B, and further letters are ignored.*

```dart
/// Capitals in two groups of three: `kx492b` turns into `KX4-92B`.
class const BookingCodeFormatter() extends TextInputFormatter {
  static final _others = RegExp('[^A-Z0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String format(String text) {
      final code = text.toUpperCase().replaceAll(_others, '');
      if (code.length <= 3) return code;
      return '${code.substring(0, 3)}-${code.substring(3).characters.take(3)}';
    }

    final cursor = newValue.selection.extentOffset.clamp(
      0,
      newValue.text.length,
    );
    final before = format(newValue.text.substring(0, cursor));
    return TextEditingValue(
      text: format(newValue.text),
      selection: TextSelection.collapsed(offset: before.length),
    );
  }
}
```

## Check a form

The field has no validator of its own. Wrap it in Flutter's `FormField` and hand the error over:

*Recording: A sign-in card. Leaving the email field with half an address shows an error under it, and an eye button reveals the password.*

```dart
FormField<String>(
  initialValue: '',
  autovalidateMode: AutovalidateMode.onUnfocus,
  validator: (email) =>
      email!.contains('@') ? null : 'Enter your full email.',
  builder: (field) => GlassTextField(
    onChanged: field.didChange,
    errorText: field.errorText,
    placeholder: 'Email',
    keyboardType: TextInputType.emailAddress,
    textCapitalization: TextCapitalization.none,
    autocorrect: false,
    autofillHints: const [AutofillHints.username],
    textInputAction: TextInputAction.next,
    style: _style,
  ),
),
```

Then `Form.validate`, `Form.save` and `AutovalidateMode` work as for any field. `Form.reset` resets
the `FormField`, not the text, so clear the field's controller with it.

For a password manager to fill both fields and offer to save them, put them in one `AutofillGroup`,
give each its `autofillHints`, and call `TextInput.finishAutofillContext` once the sign-in worked.

Red text is hard to read on plain glass. The card's glass has a white tint in light and a black one in
dark, so the error stands out in both.

The eye is a `suffix` that flips `obscureText`. An obscured field is one line, and the keyboard's
smart dashes and quotes are off in it.

## Move on, and let the keyboard go

`textInputAction` names the action key. `TextInputAction.next` moves the focus to the next field and
`done`, `go`, `search` and `send` give it up, with nothing to wire.

**Next can stop at a button** Next goes to whatever takes the focus next, and a clear button or a button in `suffix` does. The
  keyboard then closes, or, with `GlassClearButtonMode.whileEditing`, the focus falls back into the
  same field. In such a field say where to go: `onEditingComplete: passwordFocus.requestFocus`.

On a phone a tap beside the field leaves the keyboard up, as with Flutter's own fields; on a desktop
a click beside it drops the focus. To close the keyboard on any tap outside:

```dart
GlassTextField(
  onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
)
```

In a page that scrolls, let the drag do it: `GlassContentScroll` takes a `keyboardDismissBehavior`.
With `GlassKeyboardDismissBehavior.interactive` the finger pulls the keyboard down on iOS, and any
drag closes it elsewhere. For buttons that ride on top of the keyboard, such as Done over a number
pad, use a [keyboard bar](widgets/safe-area-bar).

## Let it grow

Set `minLines: 1` and a `maxLines` over one, and the field grows with its text from one line up to
that many, then scrolls. Without `minLines` it is `maxLines` tall from the start. `maxLines: null`
grows without end. Return starts a new line in such a field, so give it a button to send.

*Recording: A message grows from one line to three inside a glass capsule. The send button turns blue once there is text.*

```dart
Widget build(BuildContext context) => GlassSurface(
  shape: const LiquidRoundedSuperellipse(radius: 24),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 13, 8, 13),
          child: GlassTextField(
            controller: _message,
            placeholder: 'Message',
            minLines: 1,
            maxLines: 4,
          ),
        ),
      ),
      ListenableBuilder(
        listenable: _message,
        builder: (context, _) => GlassButton.plain(
          onPressed: _message.text.isEmpty ? null : _message.clear,
          semanticLabel: 'Send',
          child: const Icon(CupertinoIcons.arrow_up_circle_fill, size: 32),
        ),
      ),
    ],
  ),
);
```

A bare field inside a `GlassSurface` is how you put text on glass: the surface draws, the field
types. For long text that scrolls in a box of a fixed height, take a [text view](widgets/text-view).

## Make it yours

As iOS draws it:

```dart
Widget build(BuildContext context) => GlassTextField(
  controller: _name,
  placeholder: 'Name your trip',
  clearButtonMode: GlassClearButtonMode.whileEditing,
  style: GlassTextField.styleFrom(
    borderStyle: GlassTextFieldBorderStyle.roundedRect,
  ),
);
```

Style:

```dart
Widget build(BuildContext context) => GlassTextField(
  placeholder: 'Lemon cake',
  style: GlassTextField.styleFrom(
    borderStyle: GlassTextFieldBorderStyle.filled,
    backgroundColor: const Color(0xFFFFE9A8),
    foregroundColor: const Color(0xFF4A2B00),
    placeholderColor: const Color(0x804A2B00),
    cursorColor: const Color(0xFFE0561B),
    textStyle: const TextStyle(fontWeight: FontWeight.w600),
  ),
);
```

Your parts:

```dart
static Widget _underlined(
  BuildContext context,
  GlassTextFieldDetails details,
) {
  const role = GlassTextRole.title1;
  final scale = GlassTextScale.of(context, role: role);
  final focused = details.states.contains(WidgetState.focused);
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Row(
        children: [
          Expanded(
            child: details.text(
              style: scale.resolve(
                GlassTheme.textStyleOf(
                  context,
                  role,
                ).copyWith(color: _ink, fontWeight: FontWeight.w700),
              ),
              scale: scale,
              cursorColor: _ink,
              loupeBuilder: GlassTextLoupe.builder,
            ),
          ),
          ListenableBuilder(
            listenable: details.controller,
            builder: (context, _) =>
                focused && details.controller.text.isNotEmpty
                ? GlassClearButton.searchField(
                    onPressed: details.clear,
                    fill: _ink,
                    cross: const Color(0xFF10222B),
                  )
                : const SizedBox.square(dimension: 20),
          ),
        ],
      ),
      AnimatedFractionallySizedBox(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: AlignmentDirectional.centerStart,
        widthFactor: focused ? 1 : 0.15,
        child: const SizedBox(height: 3, child: ColoredBox(color: _ink)),
      ),
    ],
  );
}

static const _ink = Color(0xFFFFFFFF);
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassTextField(
  semanticLabel: 'Code from the message',
  keyboardType: TextInputType.number,
  autofillHints: const [AutofillHints.oneTimeCode],
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  maxLength: _length,
  builder: (context, details) => Stack(
    alignment: Alignment.center,
    children: [
      ValueListenableBuilder(
        valueListenable: details.controller,
        builder: (context, value, _) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            for (var i = 0; i < _length; i++)
              _Digit(
                value.text.characters.elementAtOrNull(i) ?? '',
                isDone: value.text.length == _length,
              ),
          ],
        ),
      ),
      Positioned.fill(
        child: details.text(
          style: const TextStyle(color: _none),
          cursorColor: _none,
          selectionColor: _none,
          handleColor: _none,
          scale: GlassTextScale.fixed(context),
        ),
      ),
    ],
  ),
);
```

`GlassTextField.styleFrom` builds a `GlassTextFieldStyle` from plain values, with a second fill,
border and text color for a disabled field. In the style itself the text style and the colors of the
fill, border, text, placeholder and cursor are a `WidgetStateProperty` each, over `focused`,
`hovered`, `disabled` and `error`. A state you give null for falls through to the theme, then to iOS.

- `backgroundColor`: `WidgetStateProperty<Color?>?`. The fill of the field; by default the `borderStyle`'s: none without a border, for a line and for a bezel, `GlassColors.systemBackground` for a rounded rect (disabled, a gray of 250 in light and 5 in dark), and `GlassColors.tertiarySystemFill` for a filled field.
- `borderColor`: `WidgetStateProperty<Color?>?`. The line around the field, for a `borderStyle` that draws one; by default black in light and white in dark, at a fifth for a rounded rect, a gray of 128 for a bezel's outer line, and `errorColor` with an error.
- `foregroundColor`: `WidgetStateProperty<Color?>?`. The color of the text; the label of `GlassTheme.colorsOf` by default.
- `placeholderColor`: `WidgetStateProperty<Color?>?`. The color of the placeholder; by default UIKit's placeholderText at standard contrast, whatever the contrast.
- `cursorColor`: `WidgetStateProperty<Color?>?`. The color of the text cursor, of the selection's grabbers, and at a fifth of its alpha (0.35 in dark) of the selection; by default the tint's, UIKit's legacy blues with the default system tint (`GlassTheme.caretColorOf`).
- `textStyle`: `WidgetStateProperty<TextStyle?>?`. The text style of the text and the placeholder: the theme's body style, 17 points regular, by default.
- `errorColor`: `Color?`. The color of the error text; `GlassColors.systemRed` by default.
- `borderStyle`: `GlassTextFieldBorderStyle?`. The field's border; `GlassTextFieldBorderStyle.none` by default, as UIKit's and SwiftUI's.
- `focusColor`: `Color?`. The ring around the field and its clear button focused from the keyboard; null derives it from systemBlue as every control's, and a transparent color draws none.
- `hoverColor`: `Color?`. What a mouse over the field adds to it, and over the clear button to its disc; null adds nothing over the field, as over a `UITextField`, and a pressed glass's wash at half strength over the clear button, and a transparent color shows none over either.
- `builder`: `GlassTextFieldBuilder?`. Builds the field in place of its default look, which then ignores the other fields.

`GlassTextFieldStyle.builder` replaces the whole look and can live in the theme. Label, placeholder,
sides, help, error and clear button are then yours to draw, though a screen reader still hears the
label and the placeholder, and an error still puts `WidgetState.error` into the states.
`RawGlassTextField` has no look to replace and asks you for one. Both call a
`GlassTextFieldBuilder` with a `GlassTextFieldDetails`:

- `states`: `Set<WidgetState>`. The states the field is in: focused, hovered, disabled, and those the field says of itself, such as error.
- `statesListenable`: `ValueListenable<Set<WidgetState>>`. The field's states as they change.
- `controller`: `TextEditingController`. The field's text; a look listens to it to show a placeholder.
- `maxLines`: `int?`. The most lines the text shows, or null for as many as it holds.
- `textAlign`: `TextAlign`. How the text aligns, for a placeholder to align the same way.
- `clear`: `VoidCallback?`. Clears the text as a clear button does, telling the field's `onChanged`; null while the field is disabled or read only.

Place `details.text` once, wherever your layout wants it. It is the editable text with its cursor,
selection and handles, and a tap anywhere on your look focuses it. It raises a loupe only if you
pass a `loupeBuilder`; `GlassTextLoupe.builder` is the stock one.

The builder runs again when the field's states change, not on every key. For what follows the text,
listen to `details.controller`, as the tiles do. The code tiles lay an invisible text over
themselves, so paste, autofill and the screen reader find one field, not five.

## Accessibility

- **Screen reader.** The field is named by `semanticLabel`, or by `labelText` without one. The
  placeholder is its hint, and the error is read after it.
- **Keys.** Tab moves in, then to the clear button and the suffix. Focus from a keyboard draws a
  ring in `focusColor`. With `GlassClearButtonMode.whileEditing` Tab can't leave a field that holds
  text: the clear button goes away as it takes the focus, and the focus falls back into the field.
  Where people work with a keyboard, use `always`.
- **Mouse.** The pointer turns into a text cursor. Nothing lights up under it unless you set
  `hoverColor`.
- **Text size.** Text, field and clear button grow with it, without a cap.
- **Reduce Motion.** The loupe follows the finger without stretching.

What the selection, the loupe and the edit menu do on each platform is on the page
[Edit menu and loupe](widgets/edit-menu).

## Test it

`enterGlassText` types, `submitGlassText` types and presses the action key, and `clearGlassField`
taps the clear button:

```dart
testWidgets('a short code is refused', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: BookingPage()));
  await tester.submitGlassText(find.byType(GlassTextField), 'KX4');
  expect(find.text('Codes have six characters.'), findsOneWidget);
});
```

## Reference

- `controller`: `TextEditingController?`. The text, or null for the field's own.
- `focusNode`: `FocusNode?`. The field's focus node, or null for its own.
- `labelText`: `String?`. What stands above the field, naming it, and what accessibility reads for it unless `semanticLabel` says otherwise; null for nothing.
- `placeholder`: `String?`. What the empty field shows, and what accessibility reads after its value; null for nothing.
- `helperText`: `String?`. What stands under the field, saying what it takes, unless `errorText` stands there; null for nothing.
- `errorText`: `String?`. What is wrong with the text, shown under the field in place of `helperText`; null for nothing.
- `prefix`: `Widget?`. What stands at the field's leading edge, or null for nothing.
- `suffix`: `Widget?`. What stands at the field's trailing edge, such as a button that shows a password, or null for nothing.
- `clearButtonMode`: `GlassClearButtonMode`, by default `GlassClearButtonMode.never`. When the clear button shows, before `suffix`: a disc with a cross cut out, which clears the text and tells `onChanged`.
- `obscureText`: `bool`, by default `false`. Whether the text shows as dots, as a password does.
- `maxLines`: `int?`, by default `1`. The most lines the text shows before it scrolls, or null for as many as it holds.
- `minLines`: `int?`. The fewest lines the field is tall, or null for `maxLines`: such a field is always `maxLines` tall, or as tall as its text without them.
- `maxLength`: `int?`. The most characters the user can type, or null for any number.
- `textAlign`: `TextAlign`, by default `TextAlign.start`. How the text and the placeholder align in the field.
- `scrollPhysics`: `ScrollPhysics?`. How the text scrolls past `maxLines`, or null for the platform's.
- `scrollController`: `ScrollController?`. The controller of the text's own scroll past `maxLines`, or null for the text's own; the field never disposes a given one.
- `expands`: `bool`, by default `false`. Whether the text fills the field's height, scrolling within it, as a text view's does; it needs `maxLines` and `minLines` null, and a field whose height its parent bounds.
- `contextMenuBuilder`: `EditableTextContextMenuBuilder?`. Builds the edit menu of the field's selection: by default `GlassEditMenu.editableText`, the platform's own menu.
- `keyboardType`: `TextInputType?`. The keyboard, or null for text on one line and multiline text on more.
- `textInputAction`: `TextInputAction?`. The keyboard's action key, or null for the platform's default.
- `textCapitalization`: `TextCapitalization`, by default `TextCapitalization.sentences`. How the keyboard capitalizes what the user types.
- `autocorrect`: `bool`, by default `true`. Whether the keyboard corrects what the user types.
- `enableSuggestions`: `bool`, by default `true`. Whether the keyboard suggests words.
- `autofillHints`: `Iterable<String>?`. What the platform's autofill may fill the field with, such as `AutofillHints.password`, or null for nothing.
- `inputFormatters`: `List<TextInputFormatter>?`. What the field passes its text through as the user edits it.
- `keyboardAppearance`: `Brightness?`. The keyboard's brightness, or null for the traits'; the field keeps its own look.
- `smartDashesType`: `SmartDashesType?`. Whether the keyboard turns two hyphens into a dash, or null for yes unless the text is obscured.
- `smartQuotesType`: `SmartQuotesType?`. Whether the keyboard turns straight quotes into curly ones, or null for yes unless the text is obscured.
- `spellCheckConfiguration`: `SpellCheckConfiguration?`. How the field checks its spelling, or null for none.
- `undoController`: `UndoHistoryController?`. The undo and redo history of the text, or null for the field's own.
- `selectionControls`: `TextSelectionControls?`. The handles of a selection, or null for UIKit's on a touch platform and none elsewhere.
- `cursorWidth`: `double`, by default `2`. The width of the cursor.
- `cursorRadius`: `Radius?`. The radius of the cursor's corners, or null for square ones.
- `mouseCursor`: `MouseCursor?`. The cursor over the field, or null for the text cursor, and the arrow while it is disabled.
- `onChanged`: `ValueChanged<String>?`. Called with the text as the user edits it.
- `onEditingComplete`: `VoidCallback?`. Called when the user finishes editing with the keyboard's action key, before `onSubmitted`; null lets the field submit and give up the focus.
- `onSubmitted`: `ValueChanged<String>?`. Called with the text when the user submits it from the keyboard.
- `onTapOutside`: `TapRegionCallback?`. Called for a pointer down outside the field while it has the focus; null gives up the focus where the platform does.
- `onTap`: `VoidCallback?`. Called for a tap on the field while it takes input, focused or not: on the text the first tap of a series, as `TextField.onTap` hears it, and around the text each tap that no button in the field takes; null for nothing.
- `enabled`: `bool`, by default `true`. Whether the field takes input.
- `readOnly`: `bool`, by default `false`. Whether the text shows unchanged by the user: it still takes the focus and a selection to copy, and the keyboard does not show.
- `autofocus`: `bool`, by default `false`. Whether the field takes focus when it first appears.
- `style`: `GlassTextFieldStyle?`. The look, over the theme's and the field's defaults.
- `semanticLabel`: `String?`. What accessibility reads for the field, or null for nothing.
- `restorationId`: `String?`. Restores the field's own text and selection, with no `controller`, under this id, as a `TextField`'s; null restores nothing.
- `statesController`: `WidgetStatesController?`. The field's states, or null for its own: the field writes focused, hovered, disabled and error to it.

- GlassClearButtonMode: When a `GlassTextField` shows its clear button, which shows only over text.
- GlassTextField: An iOS text field: the text, a placeholder while it is empty, and an error under it, in one of iOS's borders or, by default, in none.
- GlassTextFieldBorderStyle: The border of a `GlassTextField`, as iOS draws each style.
- GlassTextFieldBuilder: Builds a text field from `details`; it runs when the field builds, such as when its states change.
- GlassTextFieldDetails: What a `GlassTextFieldBuilder` builds a text field from.
- GlassTextFieldStyle: The look of a `GlassTextField`, like Flutter's `ButtonStyle`.
- RawGlassTextField: A text field with no look of its own: `builder` decides how it looks and places the editable text it gets from `GlassTextFieldDetails.text`.
