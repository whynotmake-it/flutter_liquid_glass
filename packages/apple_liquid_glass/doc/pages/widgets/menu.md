---
title: Menu
words: PopupMenuButton, MenuAnchor, CupertinoMenuAnchor, menu background, menu background color, submenu
names: GlassContextMenu, GlassMenuAnchor, GlassMenuAnchorChildBuilder, GlassMenuCheckmark, GlassMenuController, GlassMenuDeferred, GlassMenuDivider, GlassMenuElementSize, GlassMenuEntry, GlassMenuHeaderBuilder, GlassMenuHeaderDetails, GlassMenuHighlight, GlassMenuHighlightBuilder, GlassMenuHighlightDetails, GlassMenuIconVisibility, GlassMenuItem, GlassMenuItemState, GlassMenuMetrics, GlassMenuMotionStyle, GlassMenuOrder, GlassMenuRow, GlassMenuRowBuilder, GlassMenuRowDetails, GlassMenuSection, GlassMenuSectionHeader, GlassMenuSelection, GlassMenuStyle, GlassMenuWidget, GlassPopUpItem, GlassSubmenu
---

# Menu

A list of actions that grows out of the control that opens it. A finger can open it, slide to an item and choose it in one movement.

*Recording: A finger holds a glass button, the menu grows out of it, and the finger slides down to Favorite and lifts. A heart appears in the button. A tap opens the menu again and Unfavorite takes the heart away.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const PhotoMenu({super.key}) extends StatefulWidget {
  @override
  State<PhotoMenu> createState() => _PhotoMenuState();
}

class _PhotoMenuState() extends State<PhotoMenu> {
  var _favorite = false;

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      GlassMenuItem(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Duplicate',
        icon: const Icon(CupertinoIcons.plus_square_on_square),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: _favorite ? 'Unfavorite' : 'Favorite',
        icon: Icon(
          _favorite ? CupertinoIcons.heart_slash : CupertinoIcons.heart,
        ),
        onPressed: () => setState(() => _favorite = !_favorite),
      ),
      GlassMenuItem(
        title: 'Delete',
        icon: const Icon(CupertinoIcons.trash),
        destructive: true,
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      style: const GlassButtonStyle(controlSize: GlassControlSize.large),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          const Text('Day 3'),
          Icon(
            _favorite ? CupertinoIcons.heart_fill : CupertinoIcons.ellipsis,
          ),
        ],
      ),
    ),
  );
}
```

## Use it

`GlassMenuAnchor` wraps the control that opens the menu. `menuChildren` are the rows, and `builder`
builds the control:

- Pass `controller.open` to the control's `onPressed`, and a tap opens the menu.
- Pass any other callback, and a tap runs it. The menu then opens on a hold.
- Leave the builder out and give a `child`. The menu opens on a hold.

The rows are values, so build them from your state in `build` as you would widgets. An item's
`onPressed` runs first and the menu closes after it. A title that changes in that frame rides back
into the button with the closing glass, as the heart does above.

To open or close a menu from elsewhere, give the anchor a `GlassMenuController` and call its `open`
and `close`:

```dart "controller: menu" "menu.open"
CallbackShortcuts(
  bindings: {const SingleActivator(LogicalKeyboardKey.f10): menu.open},
  child: GlassMenuAnchor(
    controller: menu,
    menuChildren: sortItems,
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Sort'),
    ),
  ),
)
```

A menu pushes no route. It shows on the app's root overlay, above bars and sheets. To keep it inside
part of the screen, put a `PresentationContext` with a navigator of its own around that part.

## One piece of glass

The button and its menu are one glass body. As the menu leaves, a neck joins the two until it
stretches thin and lets go. As it closes, the menu flows back into the button.

A `GlassButton` or a `RawGlassButton` hands the menu its own glass, so the menu starts in the
button's shape and tint, and the button's label fades on it. Around any other control, such as an
icon or a line of text, the menu grows untinted glass from the control's box. The open menu is untinted
either way, and [Color the glass](#color-the-glass) shows what an app can do about it.

The button is off the screen while its menu is open, and the menu draws it live in its place. If the
page scrolls or the button changes meanwhile, the menu closes onto the button where it then is.

The menu opens downward from a button in the upper half of the safe area and upward from one in the
lower half. It covers the button and is centered on it. Where that would bring it within 8 points of a
side of the safe area, it lines up with the button's nearer edge instead.

An open menu closes when the window changes its size or its safe area, as in a rotation. The keyboard
coming or going leaves it open.

## Hold, slide, lift

A tap opens the menu when the finger leaves. A finger that stays opens it after 0.22 seconds and
keeps going: it slides over the rows with a selection tick on each, and the row it lifts from is
chosen. Lift without leaving the button and the menu stays open for a second touch.

- A button smaller than 44 x 44 points takes a finger anywhere in that square around it. A tap still
  counts when the finger drifts up to 70 points outside.
- A finger dragged past the edge of the open menu pulls the glass after it.
- A touch outside closes the menu, and so does Back. Nothing under that touch gets a tap.
- In a list, a finger that holds the button belongs to the menu, and the list doesn't scroll.

The hold, the reach and the timing are measured on iOS 27.

## Say what an item does

A `GlassMenuItem` has a `title`, and can have a `subtitle`, an `icon` on its leading side and a
state. Set `destructive` for what can't be undone: the row turns red. Set `enabled` to false to dim a
row people should know about, and `hidden` to leave one out.

An item without an `onPressed` is not dimmed, unlike a Flutter button. It closes the menu and runs
nothing.

`GlassMenuSection` groups items. The gap between two groups is 21 points with a hairline in it, and a
section's `title` stands above its rows in small text. For a line between rows without a group, put a
`GlassMenuDivider` between them. It draws nothing inside a section.

*Recording: An open menu with three cells across its top, Scan, Pin and Lock, then a section titled Recipe with Move to folder and a dimmed Print.*

```dart
GlassMenuSection(
  elementSize: GlassMenuElementSize.medium,
  children: [
    for (final (title, icon) in const [
      ('Scan', CupertinoIcons.doc_text_viewfinder),
      ('Pin', CupertinoIcons.pin),
      ('Lock', CupertinoIcons.lock),
    ])
      GlassMenuItem(title: title, icon: Icon(icon), onPressed: () {}),
  ],
),
GlassMenuSection(
  title: 'Recipe',
  children: [
    GlassMenuItem(
      title: 'Move to folder',
      subtitle: 'Soups and stews',
      icon: const Icon(CupertinoIcons.folder),
      onPressed: () {},
    ),
    const GlassMenuItem(
      title: 'Print',
      icon: Icon(CupertinoIcons.printer),
      enabled: false,
    ),
  ],
),
```

Titles wrap to three lines, and a section's `maxTitleLines` changes that for its rows. The title of a
submenu row stays on one line.
`GlassMenuIconVisibility.hidden` drops an item's icon, and its column too when no other row of the
group has one.

### Order

A menu that opens upward turns its rows around, so the first one is still the one next to the button.
That is `GlassMenuOrder.automatic`, and it suits a list of actions. Use `GlassMenuOrder.fixed` where
the order carries meaning, such as text sizes from small to large.

- `automatic`: The first entry sits next to the button: a button's menu that opens upward reverses its entries, as UIKit's button menus do. A context menu keeps its order above its preview, as UIKit's does (iOS 27.2).
- `priority`: The first entry sits next to the button or the preview: a menu that opens upward reverses its entries.
- `fixed`: The entries keep their order whichever way the menu opens.

## Show what is on

An item's `state` draws a check or a dash before its title. As soon as one row has a mark, all rows
of the list move over to make room for it.

*Recording: A Layers menu with Traffic checked. A tap checks Cycling, a tap on All layers checks the rest and turns its own dash into a check, and two taps take Cycling and Transit off again.*

```dart
GlassMenuItemState get _all => _shown.isEmpty
    ? GlassMenuItemState.off
    : _shown.length == _layers.length
    ? GlassMenuItemState.on
    : GlassMenuItemState.mixed;

List<GlassMenuEntry> _menu() => [
  GlassMenuItem(
    title: 'All layers',
    state: _all,
    keepsMenuOpen: true,
    onPressed: () => setState(
      _all == GlassMenuItemState.on
          ? _shown.clear
          : () => _shown.addAll(_layers),
    ),
  ),
  const GlassMenuDivider(),
  for (final layer in _layers)
    GlassMenuItem(
      title: layer,
      state: _shown.contains(layer)
          ? GlassMenuItemState.on
          : GlassMenuItemState.off,
      keepsMenuOpen: true,
      onPressed: () => setState(() {
        if (!_shown.remove(layer)) _shown.add(layer);
      }),
    ),
];
```

`keepsMenuOpen` leaves the menu open after a tap, for rows people set several of. The menu holds no
state: change yours, rebuild, and the open menu shows it. Rows you add or remove make it grow or
shrink on a spring.

- `off`: No mark.
- `on`: A checkmark in the selection column.
- `mixed`: A dash in the selection column.

Where only one item of a group can be on, set `singleSelection` on the section. It keeps the column
for the check even while nothing is checked. If choosing is all the menu does, use a
[pop-up button](widgets/pop-up-button) and get the checks for free.

A button that chooses a value but shows something else, such as an icon, takes the same options: put
`GlassPopUpItem` rows in a `GlassMenuAnchor` and give its `selection` a `GlassMenuSelection`. Without a
`selection` those rows fail an assert in debug and are dimmed in release.

## Open a second card

A `GlassSubmenu` is a row that opens a card over the menu. Tap it, or rest a sliding finger on it for
0.53 seconds, and slide on into the card without lifting.

*Recording: A finger holds the Trips button, slides to Sort by and rests there. A card with Date, Name and Distance opens under it, and the finger slides on to Name and lifts.*

```dart
GlassSubmenu(
  title: 'Sort by',
  subtitle: _sort,
  icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
  children: [
    GlassMenuSection(
      singleSelection: true,
      children: [
        for (final sort in const ['Date', 'Name', 'Distance'])
          GlassMenuItem(
            title: sort,
            state: sort == _sort
                ? GlassMenuItemState.on
                : GlassMenuItemState.off,
            onPressed: () => setState(() => _sort = sort),
          ),
      ],
    ),
  ],
),
```

The card's header, a tap on the menu behind it, or Escape goes back. Its `subtitle` is a good place
for the current choice, so people can read it without opening the card. Submenus nest, and choosing an
item in any of them closes the whole menu, unless the item has `keepsMenuOpen`.

## Lay out small actions in a row

`elementSize` turns the first items of a section into cells. `GlassMenuElementSize.small` puts four
icons across and `GlassMenuElementSize.medium` three icons with a label under each. Only the first
line becomes cells, so a fifth small item is an ordinary row.

A section with `palette` set is one line of swatches or symbols. Its checked item stands on a plate,
and `iconColor` gives each its own color.

*Recording: A Letter menu with four icon cells across the top and five flags in a row. Taps choose the blue flag, then the orange one.*

```dart
List<GlassMenuEntry> _menu() => [
  GlassMenuSection(
    elementSize: GlassMenuElementSize.small,
    children: [
      for (final (title, icon) in const [
        ('Reply', CupertinoIcons.arrowshape_turn_up_left),
        ('Reply all', CupertinoIcons.arrowshape_turn_up_left_2),
        ('Forward', CupertinoIcons.arrowshape_turn_up_right),
        ('Archive', CupertinoIcons.archivebox),
      ])
        GlassMenuItem(title: title, icon: Icon(icon), onPressed: () {}),
    ],
  ),
  GlassMenuSection(
    palette: true,
    children: [
      for (final MapEntry(key: name, value: color) in _flags.entries)
        GlassMenuItem(
          title: name,
          icon: const Icon(CupertinoIcons.flag_fill),
          iconColor: GlassDynamicColor.resolve(color, context),
          state: name == _flag
              ? GlassMenuItemState.on
              : GlassMenuItemState.off,
          keepsMenuOpen: true,
          onPressed: () => setState(() => _flag = name),
        ),
    ],
  ),
  GlassMenuItem(
    title: 'Mute this thread',
    icon: const Icon(CupertinoIcons.bell_slash),
    onPressed: () {},
  ),
];
```

Small and medium cells draw no check. Give such an item a `selectedIcon`, and it stands in for `icon`
while the item is on.

Give every cell a `title` even where it shows only an icon: it is what a screen reader says.

- `small`: Icon-only cells, four across (58.5 x 51.67 pt).
- `medium`: Icon over a 12 pt label, three across (78 x 77 pt).
- `large`: Full-width rows.
- `automatic`: The system's choice, which is full-width rows.

## Let a long menu scroll

A menu is at most 520 points tall, less where the safe area is shorter. A longer one scrolls, and a
row under the finger that starts to scroll isn't chosen. `maxHeight` in the style's metrics makes it
scroll sooner, here at 300 points.

Only the menu itself scrolls. A submenu's card has the same limit and cuts off what is past it, so keep
a submenu short: about ten rows fit in 520 points.

*Recording: A long menu of cities under the headers Europe, Asia and Oceania scrolls under a finger.*

```dart
Widget build(BuildContext context) => GlassMenuAnchor(
  style: const GlassMenuStyle(metrics: GlassMenuMetrics(maxHeight: 300)),
  menuChildren: [
    for (final (region, cities) in const [
      ('Europe', ['Lisbon', 'London', 'Madrid', 'Oslo', 'Paris', 'Rome']),
      ('Asia', ['Hanoi', 'Osaka', 'Seoul', 'Taipei', 'Tokyo']),
      ('Oceania', ['Auckland', 'Perth', 'Sydney']),
    ])
      GlassMenuSection(
        title: region,
        children: [
          for (final city in cities)
            GlassMenuItem(title: city, onPressed: () {}),
        ],
      ),
  ],
  builder: (context, controller, child) => GlassButton(
    onPressed: controller.open,
    child: const Text('Add a city'),
  ),
);
```

People have to read a menu before they can use it. Past ten rows or so, a
[sheet](widgets/sheet) with a list and a search field is easier on them.

## Load rows as the menu opens

`GlassMenuDeferred` shows a loading row, calls your function and puts what it returns in the row's
place. The call comes as soon as a finger touches the button, before the menu shows. A group inside a
submenu loads when its card opens.

*Recording: A Play on menu opens with This phone and a loading row. After a moment the menu grows to show three speakers.*

```dart
static Future<List<GlassMenuEntry>> _nearby() async {
  await Future<void>.delayed(const Duration(milliseconds: 1400));
  return [
    for (final (room, state) in const [
      ('Kitchen', 'Playing'),
      ('Workshop', 'Idle'),
      ('Balcony', 'Idle'),
    ])
      GlassMenuItem(
        title: room,
        subtitle: state,
        icon: const Icon(CupertinoIcons.hifispeaker),
        onPressed: () {},
      ),
  ];
}

@override
Widget build(BuildContext context) => GlassMenuAnchor(
  menuChildren: [
    GlassMenuItem(
      title: 'This phone',
      icon: const Icon(CupertinoIcons.device_phone_portrait),
      onPressed: () {},
    ),
    const GlassMenuDivider(),
    const GlassMenuDeferred(
      _nearby,
      cache: false,
      loadingTitle: 'Looking around',
    ),
  ],
  builder: (context, controller, child) => GlassButton(
    onPressed: controller.open,
    child: const Text('Play on'),
  ),
);
```

The answer is kept for the next open. Set `cache` to false to ask each time. The menu tells one
deferred group from another by its function, so a closure written in `build` needs an `id`, or every
rebuild starts the load again.

A load that throws reports to `FlutterError` and counts as an empty answer, which is kept like any
other. Catch what can fail, return a disabled item that says so, and set `cache` to false so the next
open tries again.

## Put a control in a menu

`GlassMenuWidget` is a row with a widget of yours in it, 16 points in from each side. It takes its own
touches: the menu neither highlights the row nor closes for it.

*Recording: A Table lamp menu with Reading, Dinner and a slider. A tap on Reading moves the slider up, then a finger drags it back down.*

```dart
GlassMenuWidget(
  id: #light,
  builder: (context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: ValueListenableBuilder(
      valueListenable: _light,
      builder: (context, light, _) => GlassSlider(
        value: light,
        semanticLabel: 'Brightness',
        onChanged: (light) => _light.value = light,
      ),
    ),
  ),
),
```

## Make it yours

A menu has no raw level. Its rows are drawn by builders you can replace, and its motion is one
object, `MenuMotion`, described with the [motion laws](motion/laws-presentations).

As iOS draws it:

```dart
class const PhotoMenu({super.key}) extends StatefulWidget {
  @override
  State<PhotoMenu> createState() => _PhotoMenuState();
}

class _PhotoMenuState() extends State<PhotoMenu> {
  var _favorite = false;

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      GlassMenuItem(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Duplicate',
        icon: const Icon(CupertinoIcons.plus_square_on_square),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: _favorite ? 'Unfavorite' : 'Favorite',
        icon: Icon(
          _favorite ? CupertinoIcons.heart_slash : CupertinoIcons.heart,
        ),
        onPressed: () => setState(() => _favorite = !_favorite),
      ),
      GlassMenuItem(
        title: 'Delete',
        icon: const Icon(CupertinoIcons.trash),
        destructive: true,
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      style: const GlassButtonStyle(controlSize: GlassControlSize.large),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          const Text('Day 3'),
          Icon(
            _favorite ? CupertinoIcons.heart_fill : CupertinoIcons.ellipsis,
          ),
        ],
      ),
    ),
  );
}
```

Style:

```dart
static const _plum = GlassDynamicColor.withBrightness(
  color: Color(0xFF4A1D8C),
  darkColor: Color(0xFFEFE4FF),
);
static const _rose = GlassDynamicColor.withBrightness(
  color: Color(0xFFB4235A),
  darkColor: Color(0xFFFFC2D6),
);

@override
Widget build(BuildContext context) => GlassMenuAnchor(
  style: const GlassMenuStyle(
    textStyle: TextStyle(
      color: _plum,
      fontSize: 17,
      fontWeight: FontWeight.w600,
    ),
    highlightColor: Color(0x598E5BD0),
    separatorColor: Color(0x998E5BD0),
    destructiveColor: _rose,
  ),
```

Your parts:

```dart
class const KeyedItem({
  required super.title,
  required super.icon,
  required super.onPressed,
  required final SingleActivator keys,
  super.destructive,
}) extends GlassMenuItem {
  String get hint => [
    if (keys.meta) 'Cmd ',
    keys.trigger.keyLabel,
  ].join();
}

final _keyHints = GlassMenuStyle(
  rowBuilder: (context, details) => Stack(
    fit: StackFit.expand,
    children: [
      GlassMenuRow(details: details),
      if (details.entry case KeyedItem(:final hint))
        PositionedDirectional(
          end: 24,
          top: 0,
          bottom: 0,
          child: Center(
            child: Text(
              hint,
              style: details.style.textStyle?.copyWith(
                fontSize: 13,
                color: details.style.secondaryColor,
              ),
            ),
          ),
        ),
    ],
  ),
);
```

Set a `GlassMenuStyle` on one anchor with `style`, or on every menu of the app through the theme. A brand
usually needs three colors, each for light and dark: titles and icons, the plate under the finger, and what
can't be undone.

```dart
GlassScope(
  theme: const GlassThemeData(
    styles: [
      GlassMenuStyle(
        textStyle: TextStyle(
          color: GlassDynamicColor.withBrightness(
            color: Color(0xFF17483A),
            darkColor: Color(0xFFD6F2E6),
          ),
        ),
        highlightColor: GlassDynamicColor.withBrightness(
          color: Color(0x332E7D6B),
          darkColor: Color(0x4D7FD1B9),
        ),
        destructiveColor: GlassDynamicColor.withBrightness(
          color: Color(0xFFB4235A),
          darkColor: Color(0xFFFF9DBD),
        ),
      ),
    ],
  ),
  child: app,
)
```

What you leave out stays as iOS has it, the size and weight of the text included.

- `textStyle`: `TextStyle?`. The row titles, whose color also draws row glyphs, over the default 17 points in label at 96 percent.
- `destructiveColor`: `Color?`. The titles and glyphs of destructive rows; systemRed by default.
- `highlightColor`: `Color?`. The pill under the highlighted row.
- `secondaryColor`: `Color?`. Subtitles and section headers; secondaryLabel by default.
- `disabledColor`: `Color?`. Disabled rows and the loading row; tertiaryLabel by default.
- `separatorColor`: `Color?`. The hairline between groups of rows.
- `paletteSelectionColor`: `Color?`. The platter under the selected palette cell.
- `metrics`: `GlassMenuMetrics?`. The layout of the menu's inside: its width, its rows, its header, its separators and its cells; `GlassMenuMetrics.standard`, the measured iOS 27 menu, by default.
- `rowBuilder`: `GlassMenuRowBuilder?`. Builds a row or a cell of an item or a submenu in place of `GlassMenuRow`.
- `headerBuilder`: `GlassMenuHeaderBuilder?`. Builds a section's header in place of `GlassMenuSectionHeader`.
- `highlightBuilder`: `GlassMenuHighlightBuilder?`. Builds the highlight under the highlighted row in place of `GlassMenuHighlight`.
- `motion`: `GlassMenuMotionStyle?`. The springs and the hold the menu moves on in place of the measured ones.

### Color the glass

`GlassMenuStyle` has no field for the glass. An open menu is untinted, as on iOS, and one that grows out of a
prominent button loses the button's tint as the label fades. The nearest way to a color of yours is a
renderer that tints panels, set around the control that opens the menu:

```dart
final class const TintedPanels(final Color tint) extends LiquidGlassRenderer {
  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) {
    if (details.role != GlassRole.panel) {
      return super.buildSurface(context, details);
    }
    return super.buildSurface(
      context,
      GlassSurfaceDetails(
        role: details.role,
        glass: Glass.regular(tint: tint),
        frame: details.frame,
        child: details.child,
      ),
    );
  }

  @override
  bool operator ==(Object other) => other is TintedPanels && other.tint == tint;

  @override
  int get hashCode => tint.hashCode;
}

Widget tinted(GlassMenuAnchor menu) => GlassRendererScope(
  renderer: const AdaptiveGlassRenderer(
    capable: TintedPanels(Color(0x668E5BD0)),
  ),
  child: menu,
);
```

The menu and its submenus take the renderer of the place they open from. Sheets, alerts and popovers are
panels too, so around a whole app this colors them all. The glass has its color from the first frame, even
when the button has none. Where the adaptive renderer falls back to fake glass, as on the web, the menu stays
untinted. [A renderer of your own](glass/custom-renderer) has the rest.

### Draw the rows yourself

`rowBuilder` draws each row and cell, `headerBuilder` each section title and `highlightBuilder` the
plate that slides under the finger. The menu keeps the layout, touch, keys and semantics, so a
builder only paints. It runs when the rows are built, not as the menu moves: listen to `highlighted`
or `rrect` for what changes while the menu is open. The loading row and the header of a submenu's card
are always the stock ones.

Draw on top of the stock parts or in their place:

- `GlassMenuRow` is the whole row, with its icon, title, subtitle and mark.
- `GlassMenuCheckmark` is the mark alone.
- `GlassMenuSectionHeader` is a section's title.
- `GlassMenuHighlight` is the plate.

`GlassMenuItem` can be extended, and the row builder gets your entry back in `details.entry`. That is
how the demo above carries a key for each item. A menu draws no key hints of its own and doesn't bind
them either: `CallbackShortcuts` does that in the demo.

- `entry`: `GlassMenuEntry`. The entry the row draws: a `GlassMenuItem` or a `GlassSubmenu`.
- `element`: `MenuPlaced`. The row as the menu laid it out: its kind (a row or a palette, small or medium cell), its frame and the columns of its mark, glyph and title from the leading edge.
- `enabled`: `bool`. Whether the row can be chosen.
- `highlighted`: `ValueListenable<bool>`. Whether the highlight shows on the row, as it moves under a finger, the keyboard or the pointer.
- `metrics`: `GlassMenuMetrics`. The layout of the menu's inside, grown with the text size.
- `textDirection`: `TextDirection`. The direction the menu was laid out in; `element`'s columns run from its leading edge.
- `style`: `GlassMenuStyle`. The look the menu draws with: its own style over the theme's and the defaults, every field set.

`element` is a `MenuPlaced`: where the entry stands and whether it is a row, a cell or a palette
swatch. `GlassMenuHeaderDetails` has the same for a header, and `GlassMenuHighlightDetails` has the
plate's `rrect`. The [leaf menu](gallery/leaf-menu) in the gallery is drawn this way from top to
bottom.

### Another size

*Recording: A compact Edit menu, 190 points wide, with four short rows: Cut, Copy, Paste and Select all.*

```dart
Widget build(BuildContext context) => GlassMenuAnchor(
  style: const GlassMenuStyle(
    textStyle: TextStyle(fontSize: 15),
    metrics: GlassMenuMetrics(
      width: 190,
      rowHeight: 32,
      imageCenter: 32,
      titleStart: 52,
      titleEnd: 172,
      chevronCenter: 168,
    ),
  ),
```

`GlassMenuMetrics` holds every measure of the menu. The defaults are iOS's: 250 points wide with rows
of 42. Titles and icons stand at fixed places across the row, so a narrower menu has to move
`titleEnd` and `chevronCenter` too.

- `titleEnd`: `double`. The end of a row's title, before the trailing chevron.
- `topInset`: `double`. The space above the first row.
- `bottomInset`: `double`. The space below the last row.
- `rowHeight`: `double`. The height of a row.
- `subtitleRowHeight`: `double`. The height of a row with a subtitle (title 17 pt, subtitle 13 pt 23 pt below the title's top).
- `extraLineHeight`: `double`. The height a row gains per extra title line: 42, 62 and 82 for one to three lines.
- `extraSubtitleLineHeight`: `double`. The height a row gains per extra subtitle line: with a subtitle 60, 98 and 136 for one to three lines of each.
- `imageCenter`: `double`. The center of a row's glyph.
- `titleStart`: `double`. The start of a row's title.
- `selectionCheckCenter`: `double`. The center of the checkmark in a menu with a selection column.
- `selectionImageCenter`: `double`. The center of a row's glyph in a menu with a selection column.
- `selectionTitleStart`: `double`. The start of a row's title in a menu with a selection column.
- `selectionOnlyTitleStart`: `double`. The start of a row's title in a menu with a selection column and no glyphs, checked or not.
- `plainTitleStart`: `double`. The start of a row's title in a menu without glyphs.
- `titleLines`: `int`. The most lines a row's title, and separately its subtitle, wraps to where its section sets none: three, and as many as it takes at the accessibility text sizes.
- `width`: `double`. The width of the menu.
- `chevronCenter`: `double`. The center of a submenu row's chevron and of a card header's.
- `headerHeight`: `double`. The height of a section header.
- `headerLabelTop`: `double`. The top of a section header's 13 pt label.
- `headerStart`: `double`. The start of a section header's label.
- `selectionHeaderStart`: `double`. The start of a section header's label in a menu with a selection column.
- `rowsAfterHeader`: `double`. The distance from a section header's top to its first row: the rows overlap the header's lower part.
- `cellsAfterHeader`: `double`. The distance from a section header's top to a row of cells.
- `sectionInset`: `double`. The space a group keeps above and below its rows, but where cells start or end it, and above a section header, which stands at the group's top: two groups of rows stand 21 apart, cells after rows 11, two groups of cells 1.
- `separatorHeight`: `double`. The hairline between two groups, below the upper one's `sectionInset`; a palette is followed by no gap and no line.
- `separatorInset`: `double`. The inset of the group hairline from both sides of the menu.
- `paletteCellWidth`: `double`. The width of each of five palette cells; the row keeps five cells' width, so fewer cells widen and more narrow.
- `paletteMaxCellWidth`: `double`. The widest palette cell (three cells, SwiftUI's palette picker).
- `paletteCellHeight`: `double`. The height of a palette cell.
- `maxHeight`: `double`. The tallest a menu gets; taller content scrolls inside it.
- `palettePlatter`: `double`. The side of the platter under the selected palette cell, read from a screenshot.
- `palettePlatterRadius`: `double`. The corner radius of the palette platter; not measured.
- `cellInset`: `double`. The inset of small and medium cells from the menu's sides.
- `smallCellHeight`: `double`. The height of a small cell.
- `smallPerRow`: `int`. Small cells per line.
- `mediumCellHeight`: `double`. The height of a medium cell.
- `mediumPerRow`: `int`. Medium cells per line.
- `mediumLabelTop`: `double`. The top of a medium cell's 12 pt label.
- `cardHeaderHeight`: `double`. The height of a submenu card's header.
- `widgetInset`: `double`. The inset of a free-form row from the menu's sides; this package's own (no native element).
- `paletteImageSize`: `double`. The size of a palette cell's glyph.

### Another motion

`GlassMenuMotionStyle` replaces the springs of the morph, the submenu cards and the highlight, and the
time a finger holds before the menu opens. Under Reduce Motion the menu fades on springs of its own,
and `open` and `close` have no effect.

- `open`: `Spring?`. The spring the menu opens on, out of its source, unless Reduce Motion is on.
- `close`: `Spring?`. The spring the menu closes on, back into its source, unless Reduce Motion is on.
- `holdDelay`: `double?`. Seconds a finger rests on a menu's button before the menu opens under it without a release; 0.22 by default.
- `submenu`: `Spring?`. The spring a submenu card grows out of its row on and goes back into it on, at every depth.
- `highlight`: `Spring?`. The spring the highlight slides on from one row to the next.

## Accessibility

- **Screen reader.** The control reads as a button that expands. Rows read as menu items, and those with
  a mark as checked or mixed. Focus moves into the menu as it opens and back to the control as it closes.
- **Keys.** Arrows, Home and End move between rows, Space and Enter choose. The arrow toward the
  trailing edge opens a submenu, the other one or Escape goes back, and Escape closes the menu. Typing
  the first letters of a title jumps to it.
- **Mouse.** Hovering highlights a row. A submenu opens on a click.
- **Large text.** Rows grow and titles wrap. At the accessibility sizes the menu widens to the window,
  less 16 points a side.
- **Right to left.** Icons, marks and submenu arrows change sides, and so do the arrow keys.
- **Reduce Motion.** The menu fades in where it stands and the button fades out. A submenu's card still
  grows out of its row.

**Name an icon button** A button that shows only an icon has no words to read out. Set `semanticLabel` on the button and the
  menu takes the same name. The anchor's own `semanticLabel` names the menu alone.

## Test it

`apple_liquid_glass_test` opens a menu, walks into its submenus and chooses:

```dart
testWidgets('trips sort by distance', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TripsPage()));
  await tester.pickGlassMenuItem(
    find.text('Trips'),
    'Distance',
    submenus: ['Sort by'],
  );
  expect(find.text('Nearest first'), findsOneWidget);
});
```

`holdAndSlideGlassMenu` does the same with one finger that never lifts on the way.
`dismissGlassPresentation` closes an open menu.

## Reference

- `menuChildren`: `List<GlassMenuEntry>`. The menu's entries.
- `builder`: `GlassMenuAnchorChildBuilder?`. Builds the control the menu grows out of; null shows `child`.
- `child`: `Widget?`. What `builder` is given to place, or the control itself without a builder.
- `controller`: `GlassMenuController?`. Opens and closes the menu from code; null for the anchor's own, which `builder` is given either way.
- `onOpen`: `VoidCallback?`. Called when the menu starts to show.
- `onClose`: `VoidCallback?`. Called when the menu has gone.
- `enabled`: `bool`, by default `true`. Whether a hold and the controller open the menu.
- `semanticLabel`: `String?`. What accessibility calls the menu; null names it after the control's `GlassSourceDescription.semanticLabel`, or the menu's default name.
- `order`: `GlassMenuOrder`, by default `GlassMenuOrder.automatic`. How the rows order in a menu that opens upward.
- `style`: `GlassMenuStyle?`. The look of the menu's rows, over the theme's.
- `sourceOf`: `MenuSource? Function(RenderBox overlay)?`. What the menu grows out of, in the coordinates of the overlay it is given, when that is not the control; null, or a call that returns null, grows it out of the control. It is read where the menu lays out, before it shows (`heldSource` carries it along after that).
- `sourceLook`: `Widget?`. A picture of what `sourceOf` grows the menu out of, which the menu's glass carries as it grows out of it, such as the glyphs of a bar's capsule; null draws the control live.
- `heldSource`: `MotionSource?`. What the open menu holds in place of the control, which then stays in view: whatever shows it hides it, as a bar hides the capsule of the item whose zone's source this is; null holds the control.
- `scalesOnPress`: `bool`, by default `true`. Whether the control scales under a finger; false when something around it already does, as a bar's capsule does.
- `selection`: `GlassMenuSelection?`. The value the menu's rows stand for and what a choice reports, as a pop-up button gives its menu; null for a menu of actions.

`sourceOf`, `sourceLook` and `heldSource` are for a control that is part of a larger piece of glass,
as a bar's button is part of its capsule. `sourceOf` gives a `MenuSource`, the shape the menu grows
out of. The bars set them for you.

### GlassMenuItem

- `title`: `String`. The row's title.
- `subtitle`: `String?`. A second line under the title in the secondary color; the row is 60 pt tall with one.
- `icon`: `Widget?`. The leading glyph, usually an [`Icon`](https://api.flutter.dev/flutter/widgets/Icon-class.html), if any; drawn at the menu's icon size in the row's text color unless it sets its own.
- `selectedIcon`: `Widget?`. The glyph shown instead of `icon` while `state` is not `GlassMenuItemState.off`.
- `iconColor`: `Color?`. The color of the glyph, for glyphs that carry their own color (a palette of colors); the row's text color when null.
- `iconVisibility`: `GlassMenuIconVisibility`, by default `GlassMenuIconVisibility.automatic`. Whether the glyph shows.
- `enabled`: `bool`, by default `true`. Whether the row can be chosen; a disabled row is drawn in the tertiary color and ignores touches.
- `destructive`: `bool`, by default `false`. Whether the row is drawn in the destructive color.
- `hidden`: `bool`, by default `false`. Whether the row is left out of the menu.
- `keepsMenuOpen`: `bool`, by default `false`. Whether the menu stays open after the row is chosen.
- `state`: `GlassMenuItemState`, by default `GlassMenuItemState.off`. The selection mark.
- `onPressed`: `VoidCallback?`. Called when the row is chosen; before the menu starts closing.
- `onHighlightChanged`: `ValueChanged<bool>?`. Called when the row gains or loses the highlight under a finger or the keyboard.
- `statesController`: `WidgetStatesController?`. The row's states as it shows while its card is on top, for the app to follow: pressed while a finger holds it, hovered, focused while focus shows, and disabled while it cannot be chosen.
- `focusNode`: `FocusNode?`. The node the row takes focus with while its card is on top; null for one of the menu's own.

### GlassMenuSection

- `children`: `List<GlassMenuEntry>`. The entries of the section.
- `title`: `String?`. A header above the rows in the secondary color, or none.
- `singleSelection`: `bool`, by default `false`. Whether the rows form one choice; the menu keeps a selection column for their marks.
- `elementSize`: `GlassMenuElementSize`, by default `GlassMenuElementSize.large`. How the rows are laid out.
- `palette`: `bool`, by default `false`. Whether the rows are one row of glyph cells, the selected one on a platter: `displayAsPalette`.
- `maxTitleLines`: `int?`. The most lines a row title, and separately its subtitle, wraps to; three when null, as iOS 27 menus wrap.

### GlassSubmenu

- `title`: `String`. The row's title, also the bold title of the card's header.
- `children`: `List<GlassMenuEntry>`. The entries of the nested menu.
- `subtitle`: `String?`. A second line under the title.
- `icon`: `Widget?`. The leading glyph, usually an [`Icon`](https://api.flutter.dev/flutter/widgets/Icon-class.html), if any; drawn at the menu's icon size in the row's text color unless it sets its own.
- `destructive`: `bool`, by default `false`. Whether the row is drawn in the destructive color.
- `enabled`: `bool`, by default `true`. Whether the submenu can be opened.
- `hidden`: `bool`, by default `false`. Whether the row is left out of the menu.

### GlassMenuDeferred

- `load`: `Future<List<GlassMenuEntry>> Function()`. Loads the entries.
- `cache`: `bool`, by default `true`. Whether the first answer is kept for later openings (`elementWithProvider`), or `load` runs at every opening (`elementWithUncachedProvider`).
- `id`: `Object?`. The identity the cached answer is kept under; `load` itself when null, so a closure created in every build needs an `id` to be cached across builds.
- `loadingTitle`: `String?`. The title of the loading row; null reads `GlassLocalizations.loadingLabel`.

### GlassMenuWidget

- `builder`: `WidgetBuilder`. Builds the row's content.
- `height`: `double?`. The height of the row; measured when null.
- `id`: `Object?`. The identity the measured height is kept under across builds; the row's place in the menu when null.

- GlassContextMenu: Shows a menu beside a lifted preview of `child` when it is held, as an iOS 27 context menu does.
- GlassMenuAnchor: Wraps a control, such as a `GlassButton`, whose glass grows into a menu of `menuChildren`, as a `UIButton` with a menu does on iOS 27.
- GlassMenuAnchorChildBuilder: Builds the control a `GlassMenuAnchor` wraps, given the anchor's `controller` and its `child`.
- GlassMenuCheckmark: A glass menu row's selection mark, the default one and a part a `GlassMenuStyle.rowBuilder` may keep: a checkmark for `GlassMenuItemState.on`, a dash for `GlassMenuItemState.mixed`, nothing for `GlassMenuItemState.off`.
- GlassMenuController: Opens and closes the menu of a `GlassMenuAnchor` or a `GlassContextMenu` from code.
- GlassMenuDeferred: Entries that load when the menu opens: `UIDeferredMenuElement`.
- GlassMenuDivider: A break between two groups of rows: a SwiftUI `Divider`.
- GlassMenuElementSize: How a section lays out its rows: UIKit's `preferredElementSize`.
- GlassMenuEntry: One element of a menu: a row, an option, a section, a submenu, a divider, a deferred group or a free-form row.
- GlassMenuHeaderBuilder: Builds a section's header of a glass menu from `details`; it runs when the menu builds its rows.
- GlassMenuHeaderDetails: What a `GlassMenuHeaderBuilder` builds a menu section's header from.
- GlassMenuHighlight: A glass menu card's highlight, the default one and a part a `GlassMenuStyle.highlightBuilder` may keep: a pill of the highlight color where `GlassMenuHighlightDetails.rrect` says, painted as it slides.
- GlassMenuHighlightBuilder: Builds the highlight of a glass menu's card from `details`; it runs when the menu builds the card, not as the highlight slides.
- GlassMenuHighlightDetails: What a `GlassMenuHighlightBuilder` builds a card's highlight from.
- GlassMenuIconVisibility: Whether a row shows its glyph: UIKit's `preferredImageVisibility`.
- GlassMenuItem: A row that runs an action: `UIAction` or a SwiftUI `Button`.
- GlassMenuItemState: The selection mark of a `GlassMenuItem`: UIKit's `UIMenuElementState`.
- GlassMenuMetrics: The measured layout of the inside of an iOS 27 menu.
- GlassMenuMotionStyle: The springs and the hold a glass menu moves on in place of the measured iOS 27 ones; a null field leaves it to the theme's style, then the measured motion.
- GlassMenuOrder: The order of a menu's entries relative to its button or preview: `preferredMenuElementOrder`.
- GlassMenuRow: A glass menu's row or cell, the default look and a part a `GlassMenuStyle.rowBuilder` may keep: the selection mark, the glyph, the title and the subtitle of a row, and a submenu's chevron; or a palette, small or medium cell's glyph and title.
- GlassMenuRowBuilder: Builds a row or a cell of a glass menu from `details`; it runs when the menu builds its rows, not as the menu moves or its highlight slides.
- GlassMenuRowDetails: What a `GlassMenuRowBuilder` builds a menu's row or cell from.
- GlassMenuSection: A group of entries shown inline: `UIMenu` with `displayInline`, or a SwiftUI `Section`.
- GlassMenuSectionHeader: A glass menu section's header, the default one and a part a `GlassMenuStyle.headerBuilder` may keep: the title in the footnote style and the secondary color, at the title's column.
- GlassMenuSelection: The value a menu's rows stand for, and what a choice of one reports, as a pop-up button gives the menu of its anchor.
- GlassMenuStyle: The look of a glass menu's rows; a null field leaves it to the theme's style, then the default, which follows the brightness.
- GlassMenuWidget: A free-form row built by the app, for content no native element covers (a slider, a stepper, a custom control).
- GlassPopUpItem: A row that stands for a value: an option of a pop-up button's menu, the `UIAction` of a `.singleSelection` menu.
- GlassSubmenu: A row that opens a nested menu as a card stacked over this one: a nested `UIMenu` or SwiftUI `Menu`.
