---
title: Search field
words: SearchBar, SearchAnchor, CupertinoSearchTextField
names: GlassCloseIcon, GlassSearchController, GlassSearchField, GlassSearchFieldBuilder, GlassSearchFieldDetails, GlassSearchFieldHost, GlassSearchFieldStyle, GlassSearchIcon, GlassSearchScope, RawGlassSearchField
---

# Search field

A glass capsule for a query. It stands alone, or in a navigation bar, a toolbar or a tab bar that opens around it.

*Recording: A glass search field over six photos side by side. Typing ca folds away every photo but one, and the clear button brings them back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const PlaceSearch({super.key}) extends StatefulWidget {
  @override
  State<PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState() extends State<PlaceSearch> {
  static const _places = {
    'Northern lights': Photo.aurora,
    'Lake Louise': Photo.alpine,
    'Tulip fields': Photo.bloom,
    'Cala Morell': Photo.coast,
    'Osaka': Photo.city,
    'Erg Chebbi': Photo.dunes,
  };
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    children: [
      ListenableBuilder(
        listenable: _query,
        builder: (context, _) {
          final query = _query.text.trim().toLowerCase();
          return Row(
            children: [
              for (final MapEntry(key: name, value: photo) in _places.entries)
                PlaceStrip(photo, shows: name.toLowerCase().contains(query)),
            ],
          );
        },
      ),
      Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(20),
        child: GlassSearchField(
          controller: _query,
          placeholder: 'Search places',
        ),
      ),
    ],
  );
}

class const PlaceStrip(
  final Photo photo, {
  required final bool shows,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(end: shows ? 1.0 : 0.0),
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeInOutCubic,
    builder: (context, shown, image) =>
        Expanded(flex: 1 + (shown * 1000).round(), child: image!),
    child: Image(
      image: photo.image,
      fit: BoxFit.cover,
      height: double.infinity,
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

`GlassSearchField` takes text and nothing else: what you do with the query is yours. Listen to a
`controller` and filter as the reader types, or take `onChanged`, which runs on every edit and on a
tap of the clear button.

`onSubmitted` runs when the keyboard's Search key is pressed. The keyboard then closes.

Two things to know when you compare the text:

- The keyboard starts with a capital, so match without regard to case.
- Suggestions and corrections are off, as on iOS, and there is no parameter to turn them on.

If a query costs a request, wait for a pause in the typing:

```dart
class _StationsState extends State<Stations> {
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassSearchField(
    onChanged: (query) {
      _pause?.cancel();
      _pause = Timer(
        const Duration(milliseconds: 300),
        () => fetchStations(query),
      );
    },
  );
}
```

## Put it in a navigation bar

A field under a large title is the search of that page. Give it to the bar as `searchField`:

*Recording: A page of places with a search field under its large title. A tap raises the field to the top beside a close button, and three places stay as may is typed.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    largeTitle: const Text('Places'),
    searchField: GlassSearchField(
      controller: _query,
      placeholder: 'Name, country or month',
    ),
  ),
  child: GlassContentScroll(
    child: ListenableBuilder(
      listenable: _query,
      builder: (context, _) => ListView(
        children: [
          for (final place in Place.values)
            if (place.matches(_query.text)) PlaceCard(place),
        ],
      ),
    ),
  ),
);
```

`Place` and `PlaceCard` are in a file beside this one.

With the focus the page moves up, the title fades and a close button appears beside the field. The
close button clears the query and lets the keyboard go. While the page scrolls, the field folds away
under the title.

A plain `TextEditingController` is enough here, because the page around the bar owns the list.

## Put it in a toolbar

`GlassBarItem.search` makes the field one of the toolbar's items. It fills the room between its
neighbors, rides up on the keyboard when it takes the focus, and sends the other items away.

*Recording: A search field between two round buttons at the bottom of a page. With the focus it widens, the buttons fade and a close button comes in.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  navigationBar: const GlassNavigationBar(largeTitle: Text('Places')),
  toolbar: GlassToolbar(
    items: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
        semanticLabel: 'Filter',
        onPressed: () {},
      ),
      GlassBarItem.search(
        controller: _search,
        field: GlassSearchField(controller: _search),
      ),
      GlassBarItem(
        icon: const Icon(CupertinoIcons.camera),
        semanticLabel: 'Add a photo',
        onPressed: () {},
      ),
    ],
  ),
  child: GlassContentScroll(
    child: ListenableBuilder(
      listenable: _search,
      builder: (context, _) => ListView(
        children: [
          for (final place in Place.values)
            if (place.matches(_search.text)) PlaceCard(place),
        ],
      ),
    ),
  ),
);
```

`Place` and `PlaceCard` are in a file beside this one.

The item and its field take the same `GlassSearchController`. Leave `field` out and the bar makes one.

**An open search leaves a gap below the page** While the search of a navigation bar is open, the page stands higher by the height of the bar and
  its title, and nothing fills the space it left: the content ends early, above the keyboard or at the
  bottom of the window. A toolbar's search does the same on a page with a navigation bar. The gap shows
  `GlassPageScaffold.backgroundColor`, so give the page the color of its content.

## Search the whole app

In a tab bar the search is a round tab of its own at the trailing end. A tap turns it into the
field, folds the tabs into one, and shows the page `searchBuilder` builds.

*Recording: A tap on the round search tab opens a search page and stretches the tab into a field along the bottom.*

```dart
Widget build(BuildContext context) => GlassTabScaffold(
  search: GlassTabBarSearch(
    controller: _search,
    field: GlassSearchField(
      controller: _search,
      placeholder: 'Search places',
    ),
  ),
  searchBuilder: (context) => const PlaceResults(),
  tabs: [
    GlassTab(
      id: 'places',
      icon: const Icon(CupertinoIcons.compass),
      label: const Text('Places'),
      builder: (context) => const PlacesPage(),
    ),
    GlassTab(
      id: 'trips',
      icon: const Icon(CupertinoIcons.airplane),
      label: const Text('Trips'),
      builder: (context) => const PlacesPage(),
    ),
  ],
);
```

The close button clears the query and stays on the search page. The round tab beside the field brings
the tabs back.

The page of results needs no wiring to the bar. It asks for `GlassSearchController.of(context).text`
in its `build`, and rebuilds as the query changes.

## Open and close it yourself

A `GlassSearchController` is a `TextEditingController` that also knows whether the search is open:

- `isOpen` says so, and its listeners hear it change.
- `openView` opens it. A tab bar then gives its field the focus. A navigation bar and a toolbar leave
  that to a tap; to raise the keyboard as well, give the field a `focusNode` and request the focus,
  which opens the search by itself.
- `closeView` ends it, and the bar clears the query. Call it when the reader picks a result.

`GlassSearchController.of` returns the one around a page and throws where there is none;
`GlassSearchController.maybeOf` returns null. `GlassTabScaffold` provides its own. For another
layout, put a `GlassSearchScope` above the pages that should find it:

```dart
GlassSearchScope(controller: search, child: results)
```

## Disable it

*Recording: Two search fields: one of glass, and a disabled one as a flat gray capsule.*

```dart
Widget build(BuildContext context) => const Column(
  mainAxisSize: MainAxisSize.min,
  spacing: 16,
  children: [
    GlassSearchField(placeholder: 'Search stations'),
    GlassSearchField(placeholder: 'Offline', enabled: false),
  ],
);
```

A disabled field gives up its glass for a flat gray fill. A `readOnly` one keeps it, takes the focus
and lets the query be copied, but shows no keyboard. Over a query both still draw the clear button,
and a tap on it does nothing.

## Make it yours

As iOS draws it:

```dart
child: GlassSearchField(
  controller: _query,
  placeholder: 'Search places',
),
```

Style:

```dart
Widget build(BuildContext context) => GlassSearchField(
  placeholder: 'What do you have?',
  style: GlassSearchField.styleFrom(
    backgroundColor: const Color(0xFFE0561B),
    foregroundColor: const Color(0xFFFFFFFF),
    placeholderColor: const Color(0xCCFFFFFF),
    iconColor: const Color(0xFFFFE9A8),
    cursorColor: const Color(0xFFFFE9A8),
  ),
);
```

Your parts:

```dart
static Widget _lens(BuildContext context, GlassSearchFieldDetails details) {
  const ink = Color(0xFFFFFFFF);
  const role = GlassTextRole.title3;
  final scale = GlassTextScale.of(context, role: role, max: 1.2);
  final style = scale.resolve(
    GlassTheme.textStyleOf(context, role).copyWith(color: ink),
  );
  return GlassSurface.live(
    frame: details.frame,
    states: details.statesListenable,
    glass: const Glass.clear(),
    child: ListenableBuilder(
      listenable: details.controller,
      builder: (context, text) => Row(
        children: [
          const SizedBox(width: 14),
          const Icon(CupertinoIcons.location_fill, size: 20, color: ink),
          const SizedBox(width: 10),
          Expanded(
            child: Stack(
              children: [
                if (details.controller.text.isEmpty)
                  Text('Where to?', style: style),
                text!,
              ],
            ),
          ),
          if (details.controller.text.isNotEmpty)
            GlassClearButton.searchField(
              onPressed: details.clear,
              fill: ink,
              cross: const Color(0xFF5B2A08),
            ),
          const SizedBox(width: 14),
        ],
      ),
      child: details.text(
        style: style,
        scale: scale,
        cursorColor: ink,
        loupeBuilder: GlassTextLoupe.builder,
      ),
    ),
  );
}
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassSearchField(
  semanticLabel: 'Station',
  textCapitalization: TextCapitalization.characters,
  builder: (context, details) {
    final scale = GlassTextScale.fixed(context);
    final style = scale.resolve(
      const TextStyle(
        color: _amber,
        fontSize: 24,
        letterSpacing: 6,
        fontWeight: FontWeight.w600,
      ),
    );
    return ColoredBox(
      color: const Color(0xFF14130F),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Text('TO', style: style.copyWith(color: const Color(0x66FFB800))),
            const SizedBox(width: 12),
            Expanded(
              child: details.text(
                style: style,
                scale: scale,
                cursorColor: _amber,
              ),
            ),
          ],
        ),
      ),
    );
  },
);
```

`GlassSearchField.styleFrom` takes plain colors and builds a `GlassSearchFieldStyle`.
`backgroundColor` tints the glass, and `disabledBackgroundColor` is the flat fill of a disabled
field. In the style itself both are one `WidgetStateProperty`:

- `backgroundColor`: `WidgetStateProperty<Color?>?`. A tint over the field's glass, or, disabled, the plain fill that replaces it; by default no tint, and disabled 0x767680 at 6 percent in light and 12 percent in dark.
- `foregroundColor`: `WidgetStateProperty<Color?>?`. The color of the text; the label of `GlassTheme.colorsOf` by default.
- `placeholderColor`: `WidgetStateProperty<Color?>?`. The color of the placeholder; by default secondaryLabel while the field has the focus, and lighter on the glass without it.
- `iconColor`: `WidgetStateProperty<Color?>?`. The color of the magnifier and of the clear button's disc; the label of `GlassTheme.colorsOf` by default.
- `cursorColor`: `WidgetStateProperty<Color?>?`. The color of the text cursor; by default the tint's, 66, 107, 242 in light and dark with the default system tint (`GlassTheme.caretColorOf`).
- `textStyle`: `WidgetStateProperty<TextStyle?>?`. The text style of the text and the placeholder: 17 points, medium, by default.
- `focusColor`: `Color?`. The ring around the clear button focused from the keyboard; null derives it from systemBlue as Flutter's Cupertino controls do, and a transparent color draws none.
- `hoverColor`: `Color?`. What a mouse over the field adds to its glass, and over the clear button to its disc; null for a pressed glass's wash at half strength, and a transparent color shows none.
- `builder`: `GlassSearchFieldBuilder?`. Builds the field in place of its default look, which then ignores the other fields.

`GlassSearchFieldStyle.builder` replaces the look and may live in the theme; `RawGlassSearchField`
has none and asks for one. The magnifier, the placeholder and the clear button are part of the look,
so yours draws them or leaves them out. A `GlassSearchFieldBuilder` gets a `GlassSearchFieldDetails`:

- `frame`: `MotionSelection<GlassFrame>`. The frame of the field's glass as a touch lifts it; under a navigation bar's large title its opacity follows the glass's presence, and the field's text and glyphs stay.
- `states`: `Set<WidgetState>`. The states the field is in: focused, pressed, hovered, disabled.
- `controller`: `TextEditingController`. The field's text; a look listens to it to show a placeholder or a clear button.
- `clear`: `VoidCallback?`. Clears the text and reports it, or null while the field is disabled or read only.
- `statesListenable`: `ValueListenable<Set<WidgetState>>?`. The field's states as they change: a look hands it to the `GlassSurface` of its glass, whose renderer then draws the hover response (and a focus ring, unless the look turns it off).

`frame` changes every frame of a touch and the builder does not run for it. Hand it to
`GlassSurface.live` and your glass lifts under the finger as the stock one does. The rest works as in
a [text field](widgets/text-field#make-it-yours): place `details.text` once, listen to
`details.controller` for what follows the query.

`GlassSearchIcon` and `GlassCloseIcon` are the glyphs of the field and of the bars' close button, for
a look of your own.

**A look inside a bar** A bar tells its field how tall to be and draws the glass itself where it has a capsule for it.
  `RawGlassSearchField` reads that from a `GlassSearchFieldHost`, so the same builder fits alone and
  in a bar. You need the host only for a bar of your own.

## Accessibility

- **Screen reader.** The field is named by `semanticLabel`, or by the localized "Search". The clear
  button says "Clear text" unless you set `clearSemanticLabel`.
- **Text size.** Text stops growing at 1.5 times, and the field stays as tall as it is: 48 points on
  its own, 44 under a navigation bar's title.
- **Keys.** Tab reaches the field, then the clear button. In any of the three bars Escape does what
  the close button does.
- **Focus.** The field draws no ring, as on iOS: the cursor shows where you are. `focusColor` rings
  the clear button.
- **Touch.** The capsule lifts under a finger without stretching. On iOS a finger held on the text
  focuses the field and raises the [loupe](widgets/edit-menu). On Android a tap has to focus the
  field first; until then a hold only lifts it.

## Test it

`openGlassSearch` taps the field or the search tab that shows, and `closeGlassSearch` taps the close
button, and in a tab bar then the round tab that brings the tabs back. Both wait for the bar to come
to rest:

```dart
testWidgets('search finds a lake', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: PlacesPage()));
  await tester.openGlassSearch();
  await tester.enterGlassText(find.byType(GlassSearchField), 'lake');
  expect(find.text('Lake Louise'), findsOneWidget);
  expect(find.text('Cala Morell'), findsNothing);
  await tester.closeGlassSearch();
  expect(find.text('Cala Morell'), findsOneWidget);
});
```

## Reference

- `controller`: `TextEditingController?`. The text, or null for the field's own.
- `focusNode`: `FocusNode?`. The field's focus node, or null for its own.
- `placeholder`: `String?`. What the empty field shows, in the style's placeholder color and text style; the localized "Search" when null.
- `onChanged`: `ValueChanged<String>?`. Called with the text as the user edits it or clears it.
- `onEditingComplete`: `VoidCallback?`. Called when the user finishes editing with the keyboard's action key, before `onSubmitted`; null lets the field submit and give up the focus.
- `onSubmitted`: `ValueChanged<String>?`. Called with the text when the user submits it from the keyboard.
- `onTapOutside`: `TapRegionCallback?`. Called for a pointer down outside the field while it has the focus; null gives up the focus where the platform does.
- `onTap`: `VoidCallback?`. Called for a tap on the field while it takes input, focused or not: on the text the first tap of a series, as `TextField.onTap` hears it, and around the text each tap that no button in the field takes; null for nothing.
- `keyboardType`: `TextInputType?`. The keyboard, or null for text.
- `textInputAction`: `TextInputAction`, by default `TextInputAction.search`. The keyboard's action key.
- `textCapitalization`: `TextCapitalization`, by default `TextCapitalization.sentences`. How the keyboard capitalizes what the user types: sentences by default, as UIKit's search field does.
- `autofillHints`: `Iterable<String>?`. What the platform's autofill may fill the field with, or null for nothing.
- `inputFormatters`: `List<TextInputFormatter>?`. What the field passes its text through as the user edits it.
- `maxLength`: `int?`. The most characters the user can type, or null for any number.
- `enabled`: `bool`, by default `true`. Whether the field takes input.
- `readOnly`: `bool`, by default `false`. Whether the query shows unchanged by the user: it still takes the focus and a selection to copy, the keyboard does not show, and the clear button does nothing.
- `autofocus`: `bool`, by default `false`. Whether the field takes focus when it first appears.
- `keyboardAppearance`: `Brightness?`. The keyboard's brightness, or null for the traits'; the field keeps its own look.
- `smartDashesType`: `SmartDashesType?`. Whether the keyboard turns two hyphens into a dash, or null for yes.
- `smartQuotesType`: `SmartQuotesType?`. Whether the keyboard turns straight quotes into curly ones, or null for yes.
- `spellCheckConfiguration`: `SpellCheckConfiguration?`. How the field checks its spelling, or null for none.
- `undoController`: `UndoHistoryController?`. The undo and redo history of the query, or null for the field's own.
- `scrollController`: `ScrollController?`. The controller of the query's own scroll, or null for its own; the field never disposes a given one.
- `selectionControls`: `TextSelectionControls?`. The handles of a selection, or null for UIKit's on a touch platform and none elsewhere.
- `cursorWidth`: `double`, by default `2`. The width of the cursor.
- `cursorRadius`: `Radius?`. The radius of the cursor's corners, or null for square ones.
- `mouseCursor`: `MouseCursor?`. The cursor over the field, or null for the text cursor, and the arrow while it is disabled.
- `style`: `GlassSearchFieldStyle?`. The look, over the theme's and the field's defaults.
- `semanticLabel`: `String?`. What accessibility reads for the field; the localized "Search" when null.
- `restorationId`: `String?`. Restores the field's own text, with no `controller`, under this id; null restores nothing.
- `clearSemanticLabel`: `String?`. What accessibility reads for the clear button; the localized "Clear text" when null.
- `statesController`: `WidgetStatesController?`. The field's states, or null for its own: the field writes focused, pressed, hovered and disabled to it.
- `contextMenuBuilder`: `EditableTextContextMenuBuilder?`. Builds the edit menu of the field's selection: by default `GlassEditMenu.editableText`, the platform's own menu.

- GlassCloseIcon: The cross of a search's close button, `size` points across.
- GlassSearchController: The query of a search and whether the search is open, like Flutter's `SearchController`.
- GlassSearchField: An iOS 27 search field: a glass capsule with a magnifier, the query and a clear button.
- GlassSearchFieldBuilder: Builds a search field from `details`; it runs when the field builds, such as when its states change, never on a frame of its motion.
- GlassSearchFieldDetails: What a `GlassSearchFieldBuilder` builds a search field from.
- GlassSearchFieldHost: What a bar that hosts search fields tells the `RawGlassSearchField`s below it.
- GlassSearchFieldStyle: The look of a `GlassSearchField`, like Flutter's `ButtonStyle`.
- GlassSearchIcon: The search magnifier of iOS 27, scaled to its `size`.
- GlassSearchScope: Gives the widgets below it `GlassSearchController.of`, for a search an app shows itself; a `GlassTabScaffold` gives its pages its search.
- RawGlassSearchField: A search field with the measured lift of iOS 27's `UISearchTextField` and no look of its own: `builder` decides how it looks and places the editable text it gets from `GlassSearchFieldDetails.text`.
