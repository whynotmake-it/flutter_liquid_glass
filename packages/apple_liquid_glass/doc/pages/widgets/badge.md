---
title: Badge
names: GlassBadge, GlassBadgeStyle
---

# Badge

A small red mark that says something is waiting, as a count, a short text or a dot.

*Recording: A glass tab bar over sand dunes. Chats has a red 3 at its icon and Tickets has a red New. A tap opens Chats and its 3 goes away.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const TripTabs({super.key}) extends StatefulWidget {
  @override
  State<TripTabs> createState() => _TripTabsState();
}

class _TripTabsState() extends State<TripTabs> {
  var _tab = 0;
  var _unread = 3;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _tab,
    onDestinationSelected: (tab) => setState(() {
      _tab = tab;
      if (tab == 1) _unread = 0;
    }),
    destinations: [
      const GlassTabDestination(
        icon: Icon(CupertinoIcons.map_fill),
        label: Text('Trips'),
      ),
      GlassTabDestination(
        icon: const Icon(CupertinoIcons.chat_bubble_fill),
        label: const Text('Chats'),
        badge: GlassBadge.count(_unread),
      ),
      const GlassTabDestination(
        icon: Icon(CupertinoIcons.ticket_fill),
        label: Text('Tickets'),
        badge: GlassBadge.text('New'),
      ),
      const GlassTabDestination(
        icon: Icon(CupertinoIcons.person_fill),
        label: Text('You'),
      ),
    ],
  );
}
```

## Use it

A badge has no state. Build it from what your app counts, and it leaves when the count is zero:

- `GlassBadge.count` shows a number in the digits and grouping of the app's language.
- `GlassBadge.text` shows a word. Keep it short: past 64 points it ends in an ellipsis.
- `GlassBadge.indicator` is a dot, for news without a number.

*Recording: Five badges in a row: 3, 1,234, New, a long text cut with an ellipsis, and a dot.*

```dart
children: [
  GlassBadge.count(3),
  GlassBadge.count(1234),
  GlassBadge.text('New'),
  GlassBadge.text('Waiting for you'),
  GlassBadge.indicator(),
],
```

A count of zero or less and an empty text draw nothing and take no room, so you never need an `if`
around a badge.

A badge appears, changes and leaves at once. To animate one that you place yourself, put it in one of
the [transitions](motion/transitions).

## Put it on a tab or a bar button

Tabs and bar buttons take a badge as a parameter and place it at the corner of their icon:

```dart
GlassNavigationBar(
  title: const Text('Trips'),
  trailing: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.bell),
      semanticLabel: 'Alerts',
      badge: GlassBadge.count(alerts),
      onPressed: () {},
    ),
  ],
)
```

The parameters are `GlassTabDestination.badge`, which a `GlassTab` has as well, and
`GlassBarButton.badge`. In a [tab sidebar](widgets/tab-scaffold) the badge stands at the end of
the row. While the sidebar is folded to its rail, every badge there is a 10 point dot, so that it
does not cover the icon.

A screen reader hears the badge of a bar button and of a sidebar row after the label. It has to be
the `GlassBadge` itself: any widget fits the parameter, but one wrapped around the badge hides it. A
tab bar doesn't read its badges, so say the count in the tab's `semanticLabel`:

```dart
GlassTabDestination(
  icon: const Icon(CupertinoIcons.chat_bubble_fill),
  label: const Text('Chats'),
  semanticLabel: unread == 0 ? null : 'Chats, $unread unread',
  badge: GlassBadge.count(unread),
)
```

## Put it on a control of your own

Anywhere else a badge is a widget you place yourself, in a `Stack` that doesn't clip:

*Recording: Taps on Add seeds raise the red count at the corner of a basket button. A tap on the basket empties it and the badge goes away.*

```dart
Stack(
  clipBehavior: Clip.none,
  children: [
    GlassButton(
      onPressed: () => setState(() => _items = 0),
      semanticLabel: 'Basket, $_items items',
      child: const Icon(CupertinoIcons.bag_fill),
    ),
    PositionedDirectional(
      top: -6,
      end: -4,
      child: ExcludeSemantics(
        child: IgnorePointer(child: GlassBadge.count(_items)),
      ),
    ),
  ],
),
```

Two wrappers belong around it. `IgnorePointer` lets a tap on the badge reach the button.
`ExcludeSemantics` keeps the count from being a separate stop for a screen reader, once the button's
`semanticLabel` says it. In a widget with a semantics node of its own, `GlassBadge.semanticsValue`
gives you the text to read.

In a list, the badge goes among the accessories of the row:

*Recording: Three mailboxes in a list. Inbox has a red 12 and Garden club a red 3 before the chevron, Receipts has none.*

```dart
for (final MapEntry(key: name, value: unread) in _boxes.entries)
  GlassListRow(
    title: Text(name),
    accessories: [
      GlassListAccessory.custom(GlassBadge.count(unread)),
      const GlassListAccessory.disclosureIndicator(),
    ],
    onPressed: () => debugPrint(name),
  ),
```

## Change its look

A `GlassBadgeStyle` sets the colors, the text and the dot. Pass one as `style`, or put it in a theme
to reach every badge below, those that a bar builds too:

*Recording: A tab bar with yellow badges, 12 and 128. A tap on Hide counts turns both into yellow dots and a second tap brings the numbers back.*

```dart
GlassTheme(
  data: GlassThemeData(
    styles: [
      GlassBadgeStyle(
        backgroundColor: const Color(0xFFFFD60A),
        indicatorSize: 12,
        indicatorOnly: _quiet,
      ),
    ],
  ),
  child: const MailTabs(),
),
```

The text picks its color by the fill: black on this yellow, white on red. `indicatorOnly` turns every
count into a dot, and a screen reader still reads the number.

- `backgroundColor`: `Color?`. The fill of the badge; `GlassColors.systemRed` by default.
- `foregroundColor`: `Color?`. The color of the text; by default white, or black on a `backgroundColor` too light for white, and the theme's `GlassThemeData.primaryContrastingColor` on its accent.
- `textStyle`: `TextStyle?`. The text: 12 points, medium, by default.
- `indicatorSize`: `double?`. The dot's diameter: 18 points by default, as UIKit's `Badge.indicator()`.
- `indicatorOnly`: `bool?`. Whether a count or a text badge draws as the dot, as a tab sidebar's rail draws its badges; false by default. Screen readers still read the count or the text.

## Accessibility

- **Screen reader.** A badge you place yourself reads its count or its text. A dot reads nothing, so
  say what it means in the label of the control that carries it.
- **Text size.** The text of a badge stays 12 points at every text size, as on iOS. Don't put
  anything into it that people can't find elsewhere.
- **Right to left.** The bars put the badge on the other side of the icon. In your own `Stack`,
  `PositionedDirectional` does.

## Reference

- `count`: `int`. The number shown, or null.
- `style`: `GlassBadgeStyle?`. The look, over the theme's and the badge's defaults.

- GlassBadge: A badge on a tab: a count, a short text or a dot.
- GlassBadgeStyle: The look of a `GlassBadge`; a null field leaves it to the theme's style, then the default.
