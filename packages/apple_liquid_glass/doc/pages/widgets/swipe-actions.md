---
title: Swipe actions
words: Dismissible, Slidable, swipe to delete
names: GlassSwipeAction, GlassSwipeActionBuilder, GlassSwipeActionButton, GlassSwipeActionDetails, GlassSwipeActions, GlassSwipeActionsController, GlassSwipeActionsStyle, RawGlassSwipeActions, SwipeGroup
---

# Swipe actions

Buttons behind a row that a sideways swipe uncovers. A longer swipe runs the first one.

*Recording: A letter in an inbox is swiped left and shows Flag and Delete, a tap closes it, and a long swipe to the right marks it read, then unread.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const InboxPage({super.key}) extends StatefulWidget {
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState() extends State<InboxPage> {
  final _letters = [
    ('Ines Vale', 'The rehearsal moves to Thursday, same room.'),
    ('Harbor Library', 'Two of your books are due back on Friday.'),
    ('Tomas', 'Found the photo from the ferry, look at the sky.'),
    ('Bike workshop', 'Your wheel is true again. Open until six.'),
    ('Ana and Leo', 'Dinner at ours? Bring the small speaker.'),
  ];

  final _unread = {'Ines Vale', 'Tomas'};

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Inbox')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            ids: [for (final (sender, _) in _letters) sender],
            children: [
              for (final (sender, text) in _letters) _letter(sender, text),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _letter(String sender, String text) {
    final unread = _unread.contains(sender);
    return GlassSwipeActions(
      leading: [
        GlassSwipeAction(
          title: unread ? 'Read' : 'Unread',
          icon: Icon(
            unread ? CupertinoIcons.envelope_open : CupertinoIcons.envelope,
          ),
          backgroundColor: GlassColors.systemBlue,
          onPressed: () => setState(
            () => unread ? _unread.remove(sender) : _unread.add(sender),
          ),
        ),
      ],
      trailing: [
        GlassSwipeAction(
          title: 'Delete',
          icon: const Icon(CupertinoIcons.trash),
          destructive: true,
          onPressed: () => withSpring(
            Spring.smooth,
            () => setState(
              () => _letters.removeWhere((letter) => letter.$1 == sender),
            ),
          ),
        ),
        GlassSwipeAction(
          title: 'Flag',
          icon: const Icon(CupertinoIcons.flag),
          backgroundColor: GlassColors.systemOrange,
          onPressed: () {},
        ),
      ],
      child: RepaintBoundary(
        child: GlassListRow(
          title: Text(sender),
          subtitle: Text(text, maxLines: 2),
          accessories: [
            if (unread) const GlassListAccessory.custom(UnreadDot()),
          ],
          onPressed: () {},
        ),
      ),
    );
  }
}

class const UnreadDot({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GlassDynamicColor.resolve(GlassColors.systemBlue, context),
      shape: BoxShape.circle,
    ),
    child: const SizedBox.square(dimension: 10),
  );
}
```

## Use it

Wrap a row in `GlassSwipeActions` and list the actions of each side. The first of a list stands at the
edge of the row, and a full swipe runs it.

- `trailing` shows on a swipe to the left. Delete, archive and flag live here.
- `leading` shows on a swipe to the right. It suits a toggle, such as read and unread.

`trailing` is required: a row with leading actions alone passes `trailing: const []`. In a
right-to-left language the sides swap.

A `GlassSwipeAction` has a `title`, which a screen reader reads even when `showsTitle` hides it, and
an `onPressed`. `destructive` makes it red and asks for a longer full swipe. A row with no actions on
a side does not move that way.

The row follows the finger after 25 points. Let go while it moves faster than 50 points a second and
it settles the way it was going. Let go slower and it opens when more than half of the buttons show. A
tap on the open row, a touch elsewhere or a scroll closes it.

Every [list section](widgets/list) keeps one of its rows open at a time. Rows that stand elsewhere
get the same from a `SwipeGroup` around them.

**On a card, add a RepaintBoundary** While the row moves by itself, as it opens after a release or springs back, it is drawn past the
  edges of its card today. A `RepaintBoundary` around the row, inside `GlassSwipeActions`, keeps it on
  the card, as in the inbox above. In a list as wide as the screen there is nothing to see.

## Decide what a full swipe does

A finger that keeps going past the buttons stretches the first action over the others. The phone
ticks, and letting go now runs it. Pulled back, it ticks again, and letting go opens or closes the row
as usual.

A full swipe is a pull over about half of the row, and over most of it for a destructive action.

*Recording: A finger pulls a grocery row all the way to the left. The red Delete stretches across it, the finger lets go, and the row leaves the list.*

```dart
Widget build(BuildContext context) => GlassListSection(
  ids: [..._items],
  children: [
    for (final item in _items)
      GlassSwipeActions(
        trailing: [
          GlassSwipeAction(
            title: 'Delete',
            destructive: true,
            onPressed: () => withSpring(
              Spring.smooth,
              () => setState(() => _items.remove(item)),
            ),
          ),
        ],
        child: RepaintBoundary(child: GlassListRow(title: Text(item))),
      ),
  ],
);
```

A `destructive` action on the trailing side sweeps the row away, because your app is about to remove
it. Take its id out of the section's `ids` inside `withSpring`, and the rows below close the gap. After
any other action, a flag for one, the row springs home by itself, and so it does after every action on
the leading side.

A quick flick only opens the row, however fast it is: the full swipe is reached by a finger that
stays down. Set `trailingFullSwipe` or `leadingFullSwipe` to false for a side whose first action
should always take a tap.

## Ask before it happens

`confirm` runs before `onPressed` and answers with a `Future<bool>`. The row waits as the finger left
it, and takes no touch meanwhile.

*Recording: A long swipe on a diary entry opens an alert that asks whether to delete it. Keep closes the alert and the row slides back.*

```dart
Future<bool> _ask(String day) async {
  final chosen = await showGlassAlert(
    context: context,
    title: Text('Delete "$day"?'),
    message: const Text('The photos of that day go with it.'),
    actions: const [
      GlassAlertAction.cancel(child: Text('Keep')),
      GlassAlertAction.destructive(child: Text('Delete')),
    ],
  );
  return chosen?.isDestructive ?? false;
}

Widget _day(String day) => GlassSwipeActions(
  trailing: [
    GlassSwipeAction(
      title: 'Delete',
      icon: const Icon(CupertinoIcons.trash),
      destructive: true,
      confirm: () => _ask(day),
      onPressed: () => withSpring(
        Spring.smooth,
        () => setState(() => _days.remove(day)),
      ),
    ),
  ],
  child: RepaintBoundary(child: GlassListRow(title: Text(day))),
);
```

True runs the action. False closes the row, and so does an error, which goes to
`FlutterError.reportError`.

## Give an action an icon

*Recording: Four open rows: an action with a title, one with an icon and a title, one with an icon alone, and a tall row whose icon stands above its title.*

```dart
Widget build(BuildContext context) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    _row(_rows[0], 'A title'),
    _row(_rows[1], 'An icon and a title', icon: _icon),
    _row(_rows[2], 'An icon alone', icon: _icon, showsTitle: false),
    _row(_rows[3], 'A tall row,\nthe title below', icon: _icon),
  ],
);
```

The buttons of a side share one shape:

- When every action has an icon, they are capsules, up to 50 points tall. With `showsTitle: false`
  only the icon shows.
- When one of them is a title alone, they are all rounded rectangles that grow with the row, up to 80
  points tall.
- When every action shows an icon and a title and the row is tall enough, as one with a subtitle is,
  the titles go under the icons.

They share one width too, while the row has room for that. In a narrow row each takes its own, and
then an action with an icon drops its title.

`backgroundColor` gives an action its own fill. Its label turns black or white, whichever reads on
that color, unless you set `foregroundColor`.

## Open a row from code

A `GlassSwipeActionsController` opens and closes the row it is given to, and tells its listeners which
side is open:

```dart
GlassSwipeActions(
  controller: controller,
  trailing: [GlassSwipeAction(title: 'Archive', onPressed: () {})],
  child: GlassListRow(
    title: const Text('Harbor Library'),
    accessories: [
      GlassListAccessory.custom(
        GlassButton(
          semanticLabel: 'More',
          onPressed: controller.open,
          child: const Icon(CupertinoIcons.ellipsis),
        ),
      ),
    ],
  ),
)
```

`GlassSwipeActionsController.open` takes a `GlassSwipeSide` and opens the trailing side without one.
It does nothing on a side without actions, and it fails an assert while no row has the controller.
`openSide` is null while the row is closed or closing. The app owns the controller and disposes it.

**In editing, use the minus** A list with an Edit button shows its deletes behind a red minus, which opens the same Delete. Give
  the row a `GlassListAccessory.delete` for that, see [Editing, moving and selecting
  rows](widgets/list-editing).

## Make it yours

As iOS draws it:

```dart
return GlassSwipeActions(
  leading: [
    GlassSwipeAction(
      title: unread ? 'Read' : 'Unread',
      icon: Icon(
        unread ? CupertinoIcons.envelope_open : CupertinoIcons.envelope,
      ),
      backgroundColor: GlassColors.systemBlue,
      onPressed: () => setState(
        () => unread ? _unread.remove(sender) : _unread.add(sender),
      ),
    ),
  ],
  trailing: [
    GlassSwipeAction(
      title: 'Delete',
      icon: const Icon(CupertinoIcons.trash),
      destructive: true,
      onPressed: () => withSpring(
        Spring.smooth,
        () => setState(
          () => _letters.removeWhere((letter) => letter.$1 == sender),
        ),
      ),
    ),
    GlassSwipeAction(
      title: 'Flag',
      icon: const Icon(CupertinoIcons.flag),
      backgroundColor: GlassColors.systemOrange,
      onPressed: () {},
    ),
  ],
  child: RepaintBoundary(
    child: GlassListRow(
      title: Text(sender),
      subtitle: Text(text, maxLines: 2),
      accessories: [
        if (unread) const GlassListAccessory.custom(UnreadDot()),
      ],
      onPressed: () {},
    ),
  ),
);
```

Style:

```dart
Widget build(BuildContext context) => GlassTheme(
  data: const GlassThemeData(
    styles: [
      GlassSwipeActionsStyle(
        swipedColor: Color(0xFFE9D3B4),
        backgroundColor: Color(0xFF7A4E2D),
        destructiveBackgroundColor: Color(0xFFB3361E),
        foregroundColor: Color(0xFFFFF3E0),
        textStyle: TextStyle(fontWeight: FontWeight.w700),
      ),
    ],
  ),
  child: GlassListSection(
    children: [
      for (final book in ['The Overstory', 'Piranesi', 'Stoner'])
        GlassSwipeActions(
          trailing: [
            GlassSwipeAction(
              title: 'Remove',
              destructive: true,
              onPressed: () {},
            ),
            GlassSwipeAction(
              title: 'Lend',
              icon: const Icon(CupertinoIcons.person),
              onPressed: () {},
            ),
          ],
          child: RepaintBoundary(child: GlassListRow(title: Text(book))),
        ),
    ],
  ),
);
```

Your parts:

```dart
class const SquareAction(
  final GlassSwipeActionDetails details, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final action = details.action;
    final color = action.destructive
        ? const Color(0xFFE5484D)
        : const Color(0xFF3E63DD);
    return ValueListenableBuilder(
      valueListenable: details.fullSwiped,
      builder: (context, stretched, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: stretched ? 1 : 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: SizedBox(
          width: 64,
          child: IconTheme(
            data: IconThemeData(
              color: stretched ? const Color(0xFFFFFFFF) : color,
              size: 24,
            ),
            child: Center(child: action.icon),
          ),
        ),
      ),
    );
  }
}
```

Raw:

```dart
class const AlbumCard(
  final String title,
  final Photo photo, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSwipeActions(
    trailingFullSwipe: false,
    trailing: [
      GlassSwipeAction(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
      GlassSwipeAction(
        title: 'Favorite',
        icon: const Icon(CupertinoIcons.heart),
        onPressed: () {},
      ),
    ],
    actionBuilder: (context, details) => Center(
      child: GlassSurface.interactive(
        states: details.states,
        child: SizedBox.square(
          dimension: 60,
          child: Center(child: details.action.icon),
        ),
      ),
    ),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: 128,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(image: photo.image, fit: BoxFit.cover),
            Positioned(left: 20, bottom: 14, child: Text(title, style: _title)),
          ],
        ),
      ),
    ),
  );
```

`GlassSwipeActionsStyle` has the colors of the row and its buttons:

- `swipedColor`: `Color?`. What the moved row is drawn on: systemGray5 by default.
- `revealColor`: `Color?`. What shows behind the open strip: the page's background, as UIKit cuts the card there. A list section sets its page's (systemGroupedBackground, systemBackground in a plain list) where the theme sets none; outside a section it is systemGroupedBackground.
- `backgroundColor`: `Color?`. The fill of an action that does not destroy: systemGray3 by default.
- `destructiveBackgroundColor`: `Color?`. The fill of a destructive action: systemRed by default.
- `foregroundColor`: `Color?`. The color of an action's label on the style's fills: white by default. On an action's own `GlassSwipeAction.backgroundColor` the label takes white or black, whichever reads on it.
- `textStyle`: `TextStyle?`. The title's style, before the text size setting scales it: the footnote role by default.
- `focusColor`: `Color?`. The ring around an action focused from the keyboard; null derives it from systemBlue as Flutter's Cupertino controls do, and a transparent color draws none.
- `hoverColor`: `Color?`. What a mouse over an action adds to it; null for a pressed glass's wash, and a transparent color shows none.
- `builder`: `GlassSwipeActionBuilder?`. Builds each action in place of `GlassSwipeActionButton`; the row then draws its actions with no other field but `swipedColor` and `revealColor`.

`revealColor` is the page behind the open row. A list section sets it to the color of its own page,
so set it yourself only where the page has another one.

A `builder` is a `GlassSwipeActionBuilder` and draws each action. It gets a
`GlassSwipeActionDetails`:

- `action`: `GlassSwipeAction`. The action to build.
- `actions`: `List<GlassSwipeAction>`. The actions of `action`'s side, the first outermost, which a look sizes its buttons by.
- `index`: `int`. Which of `actions` this is: 0 is the first, outermost at the row's edge.
- `side`: `GlassSwipeSide`. The side the action stands on.
- `states`: `ValueListenable<Set<WidgetState>>`. The action's states as they change: pressed, hovered and focused.
- `fullSwiped`: `ValueListenable<bool>`. Whether a full swipe stretches the action past the others: the first of its side, once the swipe passes the commit and while the release performs it, as long as the row stands past the side's strip.
- `compact`: `ValueListenable<bool>`. Whether the row is too narrow for the actions of this side at their own widths, so each stands as narrow as it goes: its least intrinsic width.

Your widget fills the room of the action, and its natural width decides how wide the side opens. The
row handles the tap, so don't put a button inside. `fullSwiped`, `compact` and `states` change without
a rebuild: listen to them. To keep the stock button for some actions, return a
`GlassSwipeActionButton` with the same details.

`RawGlassSwipeActions` is the swipe without a look. Its `swipedColor` and `revealColor` paint nothing
until you set them, so it can stand over a photo, as the albums do.

## Accessibility

- **Screen reader.** The actions are custom actions of the row, by their titles, without a swipe.
  That is also how Full Keyboard Access on iOS reaches them.
- **Keys.** The buttons of an open row are Tab stops before the row itself, and Space or Enter presses
  them. Those of a closed row are not.
- **Text size.** Titles grow with the text, up to 17 points. At the accessibility sizes a row is tall
  enough for an icon with its title below it.
- **Haptics.** The full swipe plays a light impact as it takes hold and a selection tick as it lets
  go. A `MotionHapticScope` turns both off.

An action that is only behind a swipe is easy to miss. Offer it on the page the row opens too, or in
[a context menu](widgets/context-menu).

## Test it

```dart
testWidgets('a letter is deleted', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: InboxPage()));
  await tester.pickGlassSwipeAction(find.glassListRow('Tomas'), 'Delete');
  expect(find.text('Tomas'), findsNothing);
});
```

`pickGlassSwipeAction` swipes the row open and taps the action. `swipeGlassRow` only opens it, and
`closeGlassSwipeActions` closes it. The first two take a `side`, trailing by default.

## Reference

### GlassSwipeActions

- `trailing`: `List<GlassSwipeAction>`. The trailing actions, the first at the trailing edge.
- `child`: `Widget`. The row.
- `leading`: `List<GlassSwipeAction>`, by default `const []`. The leading actions, the first at the leading edge.
- `trailingFullSwipe`: `bool`, by default `true`. Whether a full swipe performs the first trailing action: a `GlassSwipeAction.destructive` one sweeps the row off, for the app to remove, and any other sends it home.
- `leadingFullSwipe`: `bool`, by default `true`. Whether a full swipe performs the first leading action.
- `controller`: `GlassSwipeActionsController?`. Opens and closes the row from code and hears which side is open, or null.
- `statesController`: `WidgetStatesController?`. Where the row publishes its states (dragged), or null.
- `style`: `GlassSwipeActionsStyle?`. The row's look over the theme's; null leaves it to the theme, then the defaults.

### GlassSwipeAction

- `title`: `String`. What the action is called: its label, after its `icon` when it has one unless `showsTitle` is false, and what accessibility reads.
- `onPressed`: `VoidCallback`. Called when the action is pressed, performed by a full swipe or by accessibility, once `confirm` answers true where there is one.
- `confirm`: `Future<bool> Function()?`. Asked before the action runs, or null to run it at once.
- `icon`: `Widget?`. Shown before `title`, usually an [`Icon`](https://api.flutter.dev/flutter/widgets/Icon-class.html): the button is then a capsule 12 + 20 + 4 + the title's width + 12 points wide, the icon centered in a 20 point room, as UIKit draws an action with an image and a title.
- `showsTitle`: `bool`, by default `true`. Whether an action with an `icon` shows its `title` beside it; false draws the icon alone in a capsule 60 points wide, as UIKit draws an action with an image and no title.
- `destructive`: `bool`, by default `false`. Whether the action destroys, as a delete does (UIKit `.destructive`): a full swipe of a side whose first action destroys commits nearer the row's far edge (`SwipeActionsMotion.commitDistance`), and the iOS look fills it with systemRed.
- `backgroundColor`: `Color?`. The action's fill, over the look's: systemRed for a destructive action, systemGray3 otherwise, by default.
- `foregroundColor`: `Color?`. The color of the action's label, over the look's: by default white on the system fills, as UIKit draws it, and on a `backgroundColor` of the app's white or black, whichever reads on it (the prominent glass button's rule, not measured on an action).

### RawGlassSwipeActions

- `trailing`: `List<GlassSwipeAction>`. The trailing actions, the first at the trailing edge.
- `actionBuilder`: `GlassSwipeActionBuilder`. Builds each action, of either side, at the size the row gives it: the action's room, as wide as the action stands at the moment.
- `child`: `Widget`. The row.
- `leading`: `List<GlassSwipeAction>`, by default `const []`. The leading actions, the first at the leading edge.
- `trailingFullSwipe`: `bool`, by default `true`. Whether a full swipe performs the first trailing action: a `GlassSwipeAction.destructive` one sweeps the row off, for the app to remove, and any other sends it home.
- `leadingFullSwipe`: `bool`, by default `true`. Whether a full swipe performs the first leading action.
- `swipedColor`: `Color?`. What the moved row is drawn on, or null for nothing.
- `revealColor`: `Color?`. What shows behind the open strip, or null for what lies under the row.
- `controller`: `GlassSwipeActionsController?`. Opens and closes the row from code and hears which side is open, or null.
- `statesController`: `WidgetStatesController?`. Where the row publishes its states, or null.

- GlassSwipeAction: One swipe action of a row.
- GlassSwipeActionBuilder: Builds one action of a swiped row from `details`; it runs when the row builds, not when the action's states change.
- GlassSwipeActionButton: An action of a `GlassSwipeActions` row in UIKit 27.2's look, the part a `GlassSwipeActionsStyle.builder` may keep: its fill on a rounded rectangle (beside a title alone) or a capsule, its label centered and cut by the edge while it grows, or, a destructive action stretched by a full swipe, at its edge toward the row; an action with an icon and a title also stands its title beneath its icon where the room calls for it.
- GlassSwipeActionDetails: What a `GlassSwipeActionBuilder` builds an action from.
- GlassSwipeActions: A row that a finger swipes sideways to show its actions: `trailing` toward its trailing edge, `leading` toward its leading edge.
- GlassSwipeActionsController: Opens and closes a swiped row from code, and tells which of its sides is open.
- GlassSwipeActionsStyle: The look of a `GlassSwipeActions` row, like Flutter's `ButtonStyle`.
- RawGlassSwipeActions: A row that a finger swipes sideways to show its actions, with the behavior of iOS 27's swipe actions and no look of its own beyond the colors it is given: `actionBuilder` draws each action.
- SwipeGroup: The swiped rows of one list section, of which one is open at a time: a `RawGlassSwipeActions` in `child` that starts to open closes the one open before it.
