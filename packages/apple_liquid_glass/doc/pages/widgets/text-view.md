---
title: Text view
names: GlassTextView, GlassTextViewStyle
---

# Text view

Text of any length in a box of a fixed height, scrolling inside it.

*Recording: A journal entry on a glass panel over a mountain lake scrolls under a finger. A finger held on the text raises a loupe and moves the cursor.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const TripJournal({super.key}) extends StatefulWidget {
  @override
  State<TripJournal> createState() => _TripJournalState();
}

class _TripJournalState() extends State<TripJournal> {
  final _entry = TextEditingController(
    text:
        'Day three. We left the car at the last farm and walked in with the '
        'tent.\n\n'
        'The lake was still. Ana counted eleven herons before breakfast, and '
        'by noon the wind had turned the whole shore silver.\n\n'
        'Tomorrow the north path, if the weather holds. ',
  );

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 28),
    child: SizedBox(
      height: 170,
      child: GlassTextView(
        controller: _entry,
        semanticLabel: 'Journal',
        style: const GlassTextViewStyle(padding: EdgeInsets.all(18)),
      ),
    ),
  );
}
```

## Use it

A `GlassTextView` fills the box you give it, so give it a height: a `SizedBox`, an `Expanded`, a
page. Straight in a column or a list it is as tall as its text and never scrolls.

It draws no border, no fill and no placeholder. The text stands 8 points inside the top and bottom
and 5 inside the sides, and scrolls when there is more of it than fits. A thin indicator shows while
it moves. On a desktop Flutter adds its own scrollbar to that one; a `ScrollConfiguration` around the
view takes it away, with a `ScrollBehavior` whose `buildScrollbar` returns its child.

Like a [text field](widgets/text-field), it keeps its own text. `onChanged` gets it after every
edit; pass a `controller` to fill it or read it from code, and a `scrollController` to scroll it.

## Fill a page

For an editor, make it the page's child, in a `SafeArea` that keeps it out from under the bar. The
page ends at the keyboard, so the line being typed stays in view. Return starts a new line, which
leaves no key to close the keyboard: put a button in the bar while the view has the focus.

*Recording: A note fills a page. While it is edited, a Done button stands in the navigation bar.*

```dart
Widget build(BuildContext context) => ListenableBuilder(
  listenable: _focus,
  builder: (context, page) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Seedlings'),
      trailing: [
        if (_focus.hasFocus)
          GlassBarItem.prominent(
            label: const Text('Done'),
            onPressed: _focus.unfocus,
          ),
      ],
    ),
    child: page!,
  ),
  child: SafeArea(
    child: GlassTextView(
      controller: _note,
      focusNode: _focus,
      semanticLabel: 'Note',
      style: const GlassTextViewStyle(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    ),
  ),
);
```

## Ask for a placeholder or a limit

The text view leaves out what a short field needs: a placeholder, `maxLength`, `inputFormatters`, a
border, an error, `onTapOutside`, `contextMenuBuilder`. When you want one of them, let a text field
fill a box instead. `expands: true` with `maxLines: null` scrolls the same way, without the
indicator. Unlike the text view, it fails to lay out where nothing limits its height.

*Recording: Text typed into a tall bordered field, with the number of characters left counted down below it.*

```dart
Widget build(BuildContext context) => SizedBox(
  height: 130,
  child: ListenableBuilder(
    listenable: _text,
    builder: (context, _) => GlassTextField(
      controller: _text,
      placeholder: 'Write to Ana...',
      helperText: '${_limit - _text.text.characters.length} characters left',
      maxLength: _limit,
      maxLines: null,
      expands: true,
      keyboardType: TextInputType.multiline,
      style: GlassTextField.styleFrom(
        borderStyle: GlassTextFieldBorderStyle.roundedRect,
      ),
    ),
  ),
);
```

## Make it yours

As iOS draws it:

```dart
Widget build(BuildContext context) => GlassSurface(
  role: GlassRole.panel,
  shape: const LiquidRoundedSuperellipse(radius: 28),
  child: SizedBox(
    height: 170,
    child: GlassTextView(
      controller: _entry,
      semanticLabel: 'Journal',
      style: const GlassTextViewStyle(padding: EdgeInsets.all(18)),
    ),
  ),
);
```

Style:

```dart
Widget build(BuildContext context) => DecoratedBox(
  decoration: BoxDecoration(
    color: const Color(0xFF17132B),
    borderRadius: BorderRadius.circular(22),
  ),
  child: SizedBox(
    height: 150,
    child: GlassTextView(
      controller: _lyrics,
      style: const GlassTextViewStyle(
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            color: Color(0xFFFFC7E3),
            fontSize: 22,
            fontWeight: FontWeight.w600,
            height: 1.5,
          ),
        ),
        cursorColor: WidgetStatePropertyAll(Color(0xFFFF5CA8)),
        padding: EdgeInsets.fromLTRB(22, 20, 22, 20),
      ),
    ),
  ),
);
```

Raw:

```dart
Widget build(BuildContext context) {
  final scale = GlassTextScale.of(context);
  const style = TextStyle(
    fontSize: 18,
    height: 1.6,
    color: Color(0xFF26324A),
  );
  return SizedBox(
    height: 172,
    child: RawGlassTextField(
      controller: _text,
      scrollController: _scroll,
      maxLines: null,
      expands: true,
      semanticLabel: 'Recipe',
      builder: (context, details) => CustomPaint(
        painter: RuledPainter(_scroll, scale.scaler.scale(18) * 1.6),
        child: Padding(
          padding: const EdgeInsets.only(left: 52, right: 16),
          child: details.text(
            style: scale.resolve(style),
            scale: scale,
            cursorColor: RuledPainter.margin,
            loupeBuilder: GlassTextLoupe.builder,
          ),
        ),
      ),
    ),
  );
}
```

`GlassTextViewStyle` holds the text's style, the cursor and the padding. The first two are a
`WidgetStateProperty` over `focused`, `hovered` and `disabled`; a state you give null for falls
through to the theme, then to iOS: body text in the label color, a cursor in the tint.

- `textStyle`: `WidgetStateProperty<TextStyle?>?`. The text style of the text: the theme's body style, 17 points regular, in the label of `GlassTheme.colorsOf`, by default.
- `cursorColor`: `WidgetStateProperty<Color?>?`. The color of the text cursor, of the selection's grabbers, and at a fifth of its alpha (0.35 in dark) of the selection; by default the tint's, UIKit's legacy blues with the default system tint (`GlassTheme.caretColorOf`).
- `padding`: `EdgeInsetsGeometry?`. The space between the view's edges and its text; by default 8 at the top and the bottom and 5 at the sides.

There is no builder, because there is no look to replace. Whatever you put behind the view shows
through it. To draw along with the text, as the ruled paper does, build on `RawGlassTextField` with
`expands: true` and hand its `scrollController` to your painter.

## Accessibility

- **Screen reader.** It reads as an editable text of several lines. Nothing on it says what it is
  for, so give a `semanticLabel`.
- **Text size.** The text grows with the reader's setting, without a cap, and the box stays as you
  sized it.
- **Keys.** Tab moves in and out; it types no tab. Focus from a keyboard draws a ring around the
  box.

## Test it

```dart
testWidgets('a note is kept', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: NotePage()));
  await tester.enterGlassText(find.byType(GlassTextView), 'Water at dusk');
  await tester.tap(find.text('Done'));
  await tester.settleMotion();
  expect(find.text('Saved'), findsOneWidget);
});
```

## Reference

- `controller`: `TextEditingController?`. The text, or null for the view's own.
- `focusNode`: `FocusNode?`. The view's focus node, or null for its own.
- `scrollController`: `ScrollController?`. The controller of the text's scroll, which the scroll indicator follows, or null for the view's own.
- `onChanged`: `ValueChanged<String>?`. Called with the text as the user edits it.
- `keyboardType`: `TextInputType`, by default `TextInputType.multiline`. The keyboard the view raises: multiline by default.
- `textCapitalization`: `TextCapitalization`, by default `TextCapitalization.sentences`. What the keyboard capitalizes: sentences by default.
- `autocorrect`: `bool`, by default `true`. Whether the keyboard corrects spelling.
- `enableSuggestions`: `bool`, by default `true`. Whether the keyboard suggests words.
- `enabled`: `bool`, by default `true`. Whether the view takes input.
- `readOnly`: `bool`, by default `false`. Whether the text can be selected and copied but not edited.
- `autofocus`: `bool`, by default `false`. Whether the view takes focus when it first appears.
- `style`: `GlassTextViewStyle?`. The look, over the theme's and the view's defaults.
- `semanticLabel`: `String?`. What accessibility reads for the view, or null for nothing.
- `restorationId`: `String?`. Restores the view's own text, with no `controller`, under this id; null restores nothing.
- `statesController`: `WidgetStatesController?`. The view's states, or null for its own: the view writes focused, hovered and disabled to it.

- GlassTextView: An iOS text view: text of any length that fills its box with no border and scrolls within it, its scroll indicator showing while it scrolls.
- GlassTextViewStyle: The look of a `GlassTextView`, like Flutter's `ButtonStyle`.
