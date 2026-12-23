---
title: Edit menu and loupe
words: copy paste, AdaptiveTextSelectionToolbar, text selection
names: GlassEditMenu, GlassTextLoupe, GlassTextLoupeBuilder, GlassTextLoupeDetails
---

# Edit menu and loupe

What selecting text brings up. Handles and a glass loupe under a finger, and the platform's own menu to cut, copy and paste.

*Recording: A finger held on a line of white text over a photo of the coast raises a glass loupe, which magnifies the text and follows the finger to the right.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const PhotoCaption({super.key}) extends StatefulWidget {
  @override
  State<PhotoCaption> createState() => _PhotoCaptionState();
}

class _PhotoCaptionState() extends State<PhotoCaption> {
  final _caption = TextEditingController(text: 'Last ferry at nine');

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTextField(
    controller: _caption,
    semanticLabel: 'Caption',
    textAlign: TextAlign.center,
    style: GlassTextField.styleFrom(
      foregroundColor: const Color(0xFFFFFFFF),
      cursorColor: const Color(0xFFFFFFFF),
      textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    ),
  );
}
```

## Use it

You get all of this without asking: `GlassTextField`, `GlassSearchField`, `GlassTextView` and the
fields of an alert come with selection, handles, the loupe and the edit menu. This page says what a
finger does, what each platform shows, and how to put your own in its place.

The handles, the loupe and the menu stand in an `Overlay`, which any navigator gives. A field with
no overlay above it still types, and shows none of them.

## Hold the text

Touch and hold on the text and the loupe comes up: 115 x 85 points, 75 above the line, with the text
1.25 times as large. It follows the finger and sinks back into the text when you let go.

On iOS the hold moves the cursor. It slides under the finger and settles between two letters when you
let go. The hold takes half a second, or 0.07 seconds when the finger lands within 40 points of the
cursor, so you can pick the cursor up and carry it. A field without the focus takes it on the way.

On Android, and in a read-only field on iOS, the hold selects the word under the finger, and sliding
on adds words, as in Flutter's own fields. A mouse raises no loupe anywhere.

## Select

*Recording: A double tap selects a word of a recipe between two round handles. A handle is dragged to the right under the loupe, and the selection grows with it.*

```dart
Widget build(BuildContext context) => GlassTextField(
  controller: _step,
  maxLines: null,
  style: GlassTextField.styleFrom(
    borderStyle: GlassTextFieldBorderStyle.roundedRect,
    textStyle: const TextStyle(fontSize: 20),
  ),
);
```

A double tap selects a word. A finger then finds two handles to drag, each with the loupe above it;
a mouse selects by dragging and gets none.

To select from code, set the controller's selection. The text is highlighted, but the handles belong to
a touch and may stay away:

```dart
controller.selection = TextSelection(
  baseOffset: 0,
  extentOffset: controller.text.length,
);
```

## The menu each platform shows

The package never draws the menu. It shows the system's:

| Platform | Menu |
| --- | --- |
| iOS 16 and later | UIKit's edit menu, with the actions iOS adds, such as Look Up and Live Text. Its Paste asks for no permission. |
| iOS before 16 | None |
| Android | The floating text toolbar, which follows the text as it scrolls |
| macOS | A native context menu at the pointer, on a secondary click |
| Windows | A native context menu at the pointer, on a secondary click |
| Linux | A GTK menu at the pointer, on a secondary click |
| Web | The browser's own menu |

On iOS a read-only field gets the system's menu too, where Flutter's `SystemContextMenu` alone would
show nothing.

iOS, Android and Linux name their own actions in the reader's language. On macOS and Windows the
words come from your app's `WidgetsLocalizations`, which are English until you add
`flutter_localizations`.

**An open menu holds timers up on macOS** While a menu is open on macOS, frames go on but timers and platform messages wait until it closes.

## Add your own action

Text fields and search fields take a `contextMenuBuilder`. Return a `GlassEditMenu.editableText` with
the items you want, and the platform still draws the menu:

```dart {4-13}
GlassTextField(
  contextMenuBuilder: (context, field) => GlassEditMenu.editableText(
    editableTextState: field,
    buttonItems: [
      ...field.contextMenuButtonItems,
      ContextMenuButtonItem(
        label: 'Define',
        onPressed: () {
          field.hideToolbar();
          define(field.textEditingValue);
        },
      ),
    ],
  ),
)
```

`contextMenuButtonItems` holds what applies right now: no Paste with an empty clipboard, no Copy
without a selection. Leave an item out to take the action away. An item whose `onPressed` is null is
not shown.

Call `EditableTextState.hideToolbar` in your action, as above: Android's toolbar stays up after an
item of yours. A `GlassTextView` has no `contextMenuBuilder`; use a text field that
[fills a box](widgets/text-view#ask-for-a-placeholder-or-a-limit).

To give a field no menu at all, return `const SizedBox.shrink()`. Null won't do it: where Flutter's
own fields then show no menu, these show the platform's.

## Draw a menu of your own

`contextMenuBuilder` may return any widget, laid out over the whole overlay. Flutter's
`TextSelectionToolbarLayoutDelegate` places it by the selection:

*Recording: A double tap on a word brings up a glass bar with three colored dots and Copy. A tap on the yellow dot highlights the word.*

```dart
Widget _menu(BuildContext context, EditableTextState field) {
  final anchors = field.contextMenuAnchors;
  void act(VoidCallback action) {
    action();
    field.hideToolbar();
  }

  return CustomSingleChildLayout(
    delegate: TextSelectionToolbarLayoutDelegate(
      anchorAbove: anchors.primaryAnchor,
      anchorBelow: anchors.secondaryAnchor ?? anchors.primaryAnchor,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      child: GlassSurface(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final color in const [
              Color(0xFFFFD23F),
              Color(0xFF7BE0AD),
              Color(0xFFFF9EC4),
            ])
              GlassButton.plain(
                onPressed: () => act(() => _text.mark(color)),
                semanticLabel: 'Highlight',
                child: Icon(CupertinoIcons.circle_fill, color: color),
              ),
            GlassButton.plain(
              onPressed: () => act(
                () => field.copySelection(SelectionChangedCause.toolbar),
              ),
              style: GlassButton.styleFrom(
                foregroundColor: const Color(0xFFFFFFFF),
              ),
              child: const Text('Copy'),
            ),
          ],
        ),
      ),
    ),
  );
}
```

You give up more than the look. Only the system's Paste reads the clipboard without asking on iOS,
and only its menu carries the actions of the system. A menu of your own suits a field nobody pastes
into, like a page to read.

Close it yourself with `EditableTextState.hideToolbar` once an action ran.

`GlassEditMenu.isShownFor` says whether the platform has a menu for a field, to decide between the
two. On the web the browser's menu wins over yours until you call
`BrowserContextMenu.disableContextMenu`.

## Change the loupe

The stock fields always raise the stock loupe. In a look of your own, `details.text` takes a
`loupeBuilder`: `GlassTextLoupe.builder` for the same one, null for none, or yours.

*Recording: A finger held on a catalog number raises a clear loupe with a thick brass rim.*

```dart
static Widget _loupe(BuildContext context, GlassTextLoupeDetails details) =>
    Stack(
      fit: StackFit.expand,
      children: [
        GlassMagnifier(
          frame: details.frame,
          lens: details.lens,
          origin: details.origin,
        ),
        CustomPaint(painter: BrassRim(details.frame)),
      ],
    );
```

A `GlassTextLoupeBuilder` fills the overlay and gets a `GlassTextLoupeDetails`:

- `frame`: `MotionSelection<GlassFrame>`. The frames of the loupe's body as `TextLoupeMotion` moves it: a lifted lens, for a body of `GlassRole.lens`, that fades in and out with `GlassFrame.opacity`.
- `lens`: `MotionSelection<Matrix4>`. The magnification of the caret's line into the body, in the view's coordinates, for a `GlassMagnifier` laid under the loupe's glass: it magnifies what is drawn before it, so the glass goes after it.
- `origin`: `Offset`. Where the overlay the loupe stands in lies in the view, which `lens` counts and `frame` does not.

Lay the `GlassMagnifier` first and draw over it, since it magnifies what was painted before it. Both
`frame` and `lens` change every frame, and the builder does not run for them: paint from `frame`, as
the brass rim does with `repaint`, or hand it to `GlassSurface.live`.

## Accessibility

- **Screen reader.** On iOS and Android cut, copy and paste are also actions of the focused field, so
  nobody has to raise the menu for them. The loupe is silent.
- **Keys.** The platform's shortcuts for select all, cut, copy, paste and undo work in every field.
- **Reduce Motion.** The loupe follows the finger without stretching.

## Test it

No edit menu shows in a widget test, on any platform, so test the callback of your item instead. The
loupe needs a touch platform:

```dart
testWidgets('the loupe comes up', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: CaptionPage()));
  final finger = await tester.raiseGlassLoupe(find.byType(GlassTextField));
  expect(find.byType(GlassTextLoupe), findsOneWidget);
  await finger.up();
  await tester.settleMotion();
  expect(find.byType(GlassTextLoupe), findsNothing);
}, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
```

## Reference

- `editableTextState`: `EditableTextState`. The input whose selection the menu points at.
- `buttonItems`: `List<ContextMenuButtonItem>?`. The actions, in order: on iOS Cut, Copy, Paste, Select All, Look Up, Search Web, Share and Live Text as the system's own (over a read-only input Cut, Copy, Paste and Select All, the others by their labels), on Android the first four in the system's words and the others by their labels, and any other with a label as an item of the app's; one without an action is left out, as the system menus show no disabled item.

- GlassEditMenu: The edit menu of a text input, drawn by the platform: UIKit's own, which Flutter shows on iOS (`SystemContextMenu`), so Paste asks nothing and the system's actions come with it, and which the package shows over a read-only input from a responder of its own; on Android the floating text toolbar a `TextView` shows, which names Cut, Copy, Paste and Select All in the system's words; on macOS, Windows and Linux the context menu a secondary click opens where it clicked, GTK's naming its entry's actions in its own words.
- GlassTextLoupe: The loupe of a text or search field as iOS 27 draws it: the caret's line magnified under the loupe's own glass (`GlassLens.loupe`), moved by its field through `details`.
- GlassTextLoupeBuilder: Builds the loupe of a text field from `details`: it runs when the loupe appears and when the field builds, never on a frame of its motion.
- GlassTextLoupeDetails: What a `GlassTextLoupeBuilder` builds a text field's loupe from.
