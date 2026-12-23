---
title: Section index
names: GlassSectionIndex, GlassSectionIndexBuilder, GlassSectionIndexDetails, GlassSectionIndexMetrics, GlassSectionIndexStyle, GlassSectionIndexTarget, GlassSectionIndexTitleBuilder, GlassSectionIndexTitleDetails, RawGlassSectionIndex
---

# Section index

The strip of letters at the edge of a long list. A touch jumps to a section and a slide runs through them, with a tick for each.

*Recording: A finger slides down the blue letters at the right edge of a contacts list and back up. The list jumps from section to section with it.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/section_index/_contacts.dart';

class const ContactsPage(final Map<String, List<String>> contacts, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Contacts')),
    child: GlassSectionIndex(
      titles: [...contacts.keys],
      child: GlassContentScroll(
        edgeEffects: const GlassScrollEdgeEffects(top: .soft),
        child: CustomScrollView(
          slivers: [
            SliverSafeArea(
              sliver: SliverMainAxisGroup(
                slivers: [
                  for (final MapEntry(key: letter, value: names)
                      in contacts.entries)
                    GlassSliverListSection(
                      layout: GlassListLayout.plain,
                      header: Text(letter),
                      itemCount: names.length,
                      itemBuilder: (context, i) =>
                          GlassListRow(title: Text(names[i])),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
```

## Use it

Put `GlassSectionIndex` around the scroll view and give it one title for each section, in order:

- `titles` are the letters of the strip.
- `child` holds the list, a `CustomScrollView` where each section is a `GlassSliverListSection`. The
  sections need no keys or positions: the index finds them by itself. It doesn't count a
  `GlassListSection`, the one for lists that are built whole.

The strip stands at the trailing edge, 15 points wide, and the rows beside it get that much more
padding, so their text and buttons stay clear of it. A pick also lands right on a section far down
whose rows were never built.

**Slivers and the navigation bar** A `CustomScrollView` leaves the page's padding to you. Wrap the sections in one `SliverSafeArea`, as
the demo does, or the first of them starts behind the bar.

## What a finger can do

A touch on the strip picks the title under it at once. A slide picks each title it passes with a
selection haptic, and lifting the finger picks nothing more. In the space above the titles a finger
keeps the first, and below them the last. Past the strip's ends it picks nothing until it comes back.

A jump has no animation. The section's header lands right under the bars, and a section too close to
the end of the list stops where the list ends. Give the navigation bar a `title` and not a
`largeTitle`: under a large one the header lands as far down as the unfolded title reached, with a gap
above it.

The titles stand together in the middle of the edge, 13.79 points apart. They don't grow with the
text size, as on iOS, so a phone in portrait has room for an alphabet. Where more titles come than
fit, the ones at the ends are cut off: in landscape, give the index fewer.

## Match the list

`layout` follows the look of the sections. Beside an inset grouped list the strip is 18.33 points
wide, which puts the letters in the middle of the margin:

*Recording: An inset grouped list of a crew on white cards, with the letters of the index in the gray margin at the right.*

```dart
child: GlassSectionIndex(
  titles: [...crew.keys],
  layout: GlassListLayout.insetGrouped,
  child: GlassContentScroll(
    child: CustomScrollView(
      slivers: [
        SliverSafeArea(
          sliver: SliverMainAxisGroup(
            slivers: [
              for (final MapEntry(key: letter, value: names)
                  in crew.entries)
                GlassSliverListSection(
                  header: Text(letter),
                  itemCount: names.length,
                  itemBuilder: (context, i) =>
                      GlassListRow(title: Text(names[i])),
                ),
            ],
          ),
        ),
      ],
    ),
  ),
),
```

## Keep the headers readable

In the `plain` layout a section's header pins under the navigation bar while its rows scroll by. The
bar's [edge effect](widgets/scroll-edge) lies over the header too, and the hard one that comes with
a navigation bar all but hides the letter. A soft edge leaves it readable, so the first demo asks for
one:

```dart
GlassContentScroll(
  edgeEffects: const GlassScrollEdgeEffects(top: .soft),
  child: contactList,
)
```

The header has no background, so a row shows behind the letter as it passes. To cover it, draw the
header yourself, as [Jump to slivers of your own](#jump-to-slivers-of-your-own) shows. The headers of
the other layouts don't pin and need nothing.

## Titles that are not sections

By default title 3 is section 3. When some letters have no section, or one section answers to several
titles, say so in `sectionForTitle`. Here the strip shows the whole alphabet, and a letter nobody has
goes to the next one that somebody does:

```dart
GlassSectionIndex(
  titles: alphabet,
  sectionForTitle: (title) {
    final next = letters.indexWhere(
      (letter) => letter.compareTo(alphabet[title]) >= 0,
    );
    return next < 0 ? letters.length - 1 : next;
  },
  child: contactList,
)
```

A number with no section behind it leaves the list where it is. `onSelected` runs for it all the
same, with the title's number, as it does for every pick:

```dart
GlassSectionIndex(
  titles: letters,
  onSelected: (title) => debugPrint('now at ${letters[title]}'),
  child: contactList,
)
```

## Jump to slivers of your own

A grid or a group of slivers becomes a section inside a `GlassSectionIndexTarget`. It counts together
with the list sections, in the order they stand:

```dart
CustomScrollView(
  slivers: [
    for (final month in months)
      GlassSectionIndexTarget(
        offset: 8,
        sliver: PhotoGrid(month),
      ),
  ],
)
```

`offset` is how far below the sliver's start the jump stops. Use it to skip a gap above the header.

A [`GlassPinnedSection`](widgets/page-scaffold#pin-section-headers) in a target gives a section a
pinned header of your own, such as a letter on the page's color that the rows go under:

```dart
GlassSectionIndexTarget(
  sliver: GlassPinnedSection(
    header: LetterHeader(letter),
    slivers: [SliverList.list(children: rows)],
  ),
)
```

Leave `GlassSliverListSection` out of a target. It is one already, and the index would count the
section twice.

## Change its colors

The titles take the theme's tint, and nothing is drawn behind them. `GlassSectionIndexStyle` changes
both:

*Recording: A raspberry strip with bold letters beside a guest list. It darkens while a finger slides along it.*

```dart
style: GlassSectionIndexStyle(
  foregroundColor: _raspberry,
  backgroundColor: WidgetStateProperty.resolveWith(
    (states) => _raspberry.withValues(
      alpha: states.contains(WidgetState.pressed) ? 0.25 : 0.06,
    ),
  ),
  textStyle: const TextStyle(fontWeight: FontWeight.w800),
),
```

- `foregroundColor` and `textStyle` are the titles'. The text style is merged over the stock 11
  point semibold.
- `backgroundColor` is a `WidgetStateProperty` for the strip. It gets `pressed` while a finger is on
  it.
- `focusColor` is the ring around a focused strip, `hoverColor` the wash under a mouse.

Put the style in `GlassThemeData.styles` to change every index of the app.

## Make it yours

As iOS draws it:

```dart
child: GlassSectionIndex(
  titles: [...contacts.keys],
  child: GlassContentScroll(
    edgeEffects: const GlassScrollEdgeEffects(top: .soft),
    child: CustomScrollView(
      slivers: [
        SliverSafeArea(
          sliver: SliverMainAxisGroup(
            slivers: [
              for (final MapEntry(key: letter, value: names)
                  in contacts.entries)
                GlassSliverListSection(
                  layout: GlassListLayout.plain,
                  header: Text(letter),
                  itemCount: names.length,
                  itemBuilder: (context, i) =>
                      GlassListRow(title: Text(names[i])),
                ),
            ],
          ),
        ),
      ],
    ),
  ),
),
```

Style:

```dart
style: GlassSectionIndexStyle(
  foregroundColor: _raspberry,
  backgroundColor: WidgetStateProperty.resolveWith(
    (states) => _raspberry.withValues(
      alpha: states.contains(WidgetState.pressed) ? 0.25 : 0.06,
    ),
  ),
  textStyle: const TextStyle(fontWeight: FontWeight.w800),
),
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassSectionIndex(
  titles: [...years.keys],
  metrics: _strip,
  inset: 0,
  titleBuilder: (context, details) => Text(
    details.title,
    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
  ),
  backgroundBuilder: (context, details) => Center(
    child: SizedBox(
      width: 52,
      height: _strip.titlePitch * years.length + 16,
      child: GlassSurface(
        glass: details.states.contains(WidgetState.pressed)
            ? const Glass.regular(tint: Color(0x80FFB020))
            : const Glass.regular(),
        child: const SizedBox.expand(),
      ),
    ),
  ),
  child: _Photos(years),
);
```

`RawGlassSectionIndex` has the touch, the jumps, the haptics and the semantics, and asks you what to
draw:

- `titleBuilder` builds one title from a `GlassSectionIndexTitleDetails`: its `title` and its
  `index`.
- `backgroundBuilder` builds what lies behind them from a `GlassSectionIndexDetails`, whose `states`
  tell a press, a hover and a focus. It runs when one of those changes, and once for each title a
  slide picks. The titles themselves are not built again.
- `inset` is the padding the child gets at the strip's edge, the strip's width unless you set it.
  With 0 the content runs under the strip, which suits photos.
- `metrics` sizes the strip:

- `width`: `double`. The strip's width.
- `titlePitch`: `double`. The distance between two titles' centers.
- `touchPitch`: `double`. The distance between two titles' touch bands.

`GlassSectionIndexMetrics.plain` and `GlassSectionIndexMetrics.insetGrouped` are the two iOS has. A
strip for thumbs, such as the one with the years, wants a pitch of 44.

## Accessibility

- **Screen reader.** The strip is one adjustable control named "Section index", in the language of
  `GlassLocalizations`. A swipe up or down goes to the next or the previous section and reads its
  title. Name it after its content with `semanticLabel`.
- **Keys.** Once the strip has the focus, Down goes to the next title, Up to the one before, Home and
  End to the first and the last. Page Down and Page Up skip a quarter of the titles.
- **Target size.** The strip is as narrow as the one of iOS, far below 44 points. It is a shortcut:
  keep search or plain scrolling as the main way.
- **Right to left.** The strip moves to the left edge.

## Test it

`pickGlassIndexTitle` touches a title by its text:

```dart
testWidgets('M jumps to Maja', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: ContactsPage()));
  await tester.pickGlassIndexTitle(find.byType(GlassSectionIndex), 'M');
  expect(find.text('Maja Novak'), findsOneWidget);
});
```

## Reference

### GlassSectionIndex

- `titles`: `List<String>`. The titles, one per section, in the list's order.
- `child`: `Widget`. The list.
- `onSelected`: `ValueChanged<int>?`. Called with the index of the title a touch picks, or null.
- `sectionForTitle`: `int Function(int index)?`. The section a title jumps to, by the title's index; null jumps to the section of the same index.
- `layout`: `GlassListLayout`, by default `GlassListLayout.plain`. The layout of the list's sections, which sets the strip's width and how far the sections end from the list's trailing edge.
- `style`: `GlassSectionIndexStyle?`. The look, over the theme's and the index's defaults.
- `statesController`: `WidgetStatesController?`. Where the index publishes its states, or null for its own.
- `focusNode`: `FocusNode?`. The index's focus node, or null for its own.
- `semanticLabel`: `String?`. What a screen reader calls the index, or null for `GlassLocalizations.sectionIndexLabel`.

### GlassSectionIndexTarget

- `sliver`: `Widget`. The section.
- `offset`: `double`, by default `0`. How far below the start of `sliver` a jump lands at the strip's top, such as the space a plain section keeps above its header.

### RawGlassSectionIndex

- `titles`: `List<String>`. The titles, one per section, in the list's order.
- `child`: `Widget`. The list.
- `onSelected`: `ValueChanged<int>?`. Called with the index of the title a touch picks, or null.
- `sectionForTitle`: `int Function(int index)?`. The section a title jumps to, by the title's index; null jumps to the section of the same index, as UIKit's default does.
- `titleBuilder`: `GlassSectionIndexTitleBuilder?`. Builds a title, or null for its text in the ambient text style at its own size whatever the text size setting.
- `backgroundBuilder`: `GlassSectionIndexBuilder?`. Builds what the strip shows under its titles, or null for nothing.
- `metrics`: `GlassSectionIndexMetrics`, by default `GlassSectionIndexMetrics.plain`. The strip's geometry.
- `inset`: `double?`. How far the strip pushes in the trailing padding `child` sees, or null for its width.
- `statesController`: `WidgetStatesController?`. Where the index publishes its states, or null for its own.
- `focusNode`: `FocusNode?`. The index's focus node, or null for its own.
- `semanticLabel`: `String?`. What a screen reader calls the index, or null for `GlassLocalizations.sectionIndexLabel`.

- GlassSectionIndex: A strip of section titles along a list's trailing edge that a finger taps or slides along to jump between sections.
- GlassSectionIndexBuilder: Builds what a section index shows under its titles from `details`; it runs again when a touch or a key picks another title.
- GlassSectionIndexDetails: What a `GlassSectionIndexBuilder` builds the ground of an index from.
- GlassSectionIndexMetrics: The geometry of a section index.
- GlassSectionIndexStyle: The look of a `GlassSectionIndex`; a null field leaves it to the theme's style, then the default.
- GlassSectionIndexTarget: A sliver a section index above it jumps to: one of its sections.
- GlassSectionIndexTitleBuilder: Builds one title of a section index from `details`; it runs when the titles or the builder change, or when what it reads changes, never while a finger slides along the index.
- GlassSectionIndexTitleDetails: What a `GlassSectionIndexTitleBuilder` builds a title from.
- RawGlassSectionIndex: A strip of section titles along the trailing edge of `child` that a finger taps or slides along to jump between sections, with no look of its own: `titleBuilder` and `backgroundBuilder` decide how it looks.
