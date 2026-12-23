---
title: Coming from Cupertino
words: CupertinoApp, cupertino_ui, Checkbox, Radio
---

# Coming from Cupertino

The widgets of Flutter's Cupertino library, the glass widget that takes the place of each, and what changes when you swap them.

*Recording: A switch, a slider, a segmented control and a filled button from Cupertino on the left, and their glass counterparts on the right. A finger works the glass ones and both sides follow the same state*

Cupertino on the left, glass on the right, on the same state.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

class const BeforeAndAfter({super.key}) extends StatefulWidget {
  @override
  State<BeforeAndAfter> createState() => _BeforeAndAfterState();
}

class _BeforeAndAfterState() extends State<BeforeAndAfter> {
  var _on = false;
  var _volume = 0.3;
  var _view = 'List';

  void _toggle(bool on) => setState(() => _on = on);
  void _turn(double volume) => setState(() => _volume = volume);
  void _show(String? view) => setState(() => _view = view ?? _view);

  @override
  Widget build(BuildContext context) => Row(
    spacing: 28,
    children: [
      Expanded(
        child: _Controls([
          CupertinoSwitch(value: _on, onChanged: _toggle),
          CupertinoSlider(value: _volume, onChanged: _turn),
          CupertinoSlidingSegmentedControl(
            groupValue: _view,
            onValueChanged: _show,
            children: const {'List': Text('List'), 'Map': Text('Map')},
          ),
          CupertinoButton.filled(
            onPressed: () => _toggle(!_on),
            child: const Text('Save'),
          ),
        ]),
      ),
      Expanded(
        child: _Controls([
          GlassSwitch(value: _on, onChanged: _toggle),
          GlassSlider(value: _volume, onChanged: _turn),
          GlassSegmentedControl(
            groupValue: _view,
            onChanged: _show,
            segments: const [
              GlassSegment(value: 'List', label: Text('List')),
              GlassSegment(value: 'Map', label: Text('Map')),
            ],
          ),
          GlassButton.prominent(
            onPressed: () => _toggle(!_on),
            child: const Text('Save'),
          ),
        ]),
      ),
    ],
  );
}

class const _Controls(final List<Widget> children) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 10,
    children: [
      for (final child in children)
        SizedBox(height: 54, child: Center(child: child)),
    ],
  );
}

const _text = TextStyle(fontFamily: 'Inter', fontSize: 17);
```

Most names carry over: put "Glass" where "Cupertino" was. Controls still show a `value` and ask for a
new one through `onChanged`, a dialog is still a future, and pages are still routes on Flutter's
navigator. Both libraries can stand on one page while you move.

The left side is iOS as it looked before Liquid Glass. Beside the other apps of an iPhone on iOS 27
it looks a few years old, which is the reason to swap.

## The app

| Cupertino | Glass | What changes |
| --- | --- | --- |
| `CupertinoApp` | `WidgetsApp` with a `GlassScope` in its `builder` | You can [keep `CupertinoApp`](guide/existing-app) as long as you like. `WidgetsApp` scrolls as each platform does, while `CupertinoApp` bounces everywhere; wrap the app in a `ScrollConfiguration` with `CupertinoScrollBehavior` to keep that |
| `CupertinoTheme`, `CupertinoThemeData` | `GlassScope.theme`, `GlassThemeData` | It has no `brightness`. Force dark mode with `GlassScope(traits: GlassTraitsOverrideData(brightness: ...))` |
| `CupertinoTextThemeData` | `GlassTextTheme` | Named after the text styles of iOS: `body`, `headline`, `largeTitle` and the rest |
| `CupertinoColors` | `GlassColors` | The same names, but `systemGray` is spelled with an a. The old aliases (`activeBlue`, `destructiveRed`) and plain `white` and `black` are gone |
| `CupertinoDynamicColor` | `GlassDynamicColor` | Glass widgets do not resolve a `CupertinoDynamicColor`: it keeps its light value in dark mode. Convert the ones you pass to them. Flutter's `Text` and `Icon` need theirs from `GlassDynamicColor.resolve(color, context)`, and assert in a debug build when you forget |
| `CupertinoIcons` | `CupertinoIcons` | Nothing. The package has no icon font |
| `CupertinoLocalizations` | `GlassLocalizations` | English until you give it a [delegate](guide/localization) |

## Controls

| Cupertino | Glass | What changes |
| --- | --- | --- |
| `CupertinoButton` | `GlassButton.plain` | `color` and `padding` move into `GlassButton.styleFrom`, and `sizeStyle` becomes its `controlSize`. There is no `onLongPress` |
| `CupertinoButton.tinted`, `CupertinoButton.filled` | `GlassButton.tinted`, `GlassButton.filled` | These two are flat, as on iOS. The glass ones are `GlassButton` and `GlassButton.prominent` |
| `CupertinoSwitch` | `GlassSwitch` | Colors move into `GlassSwitch.styleFrom` |
| `CupertinoSlider` | `GlassSlider` | `divisions: 4` is `ticks: 5`: you count the stops, and they are drawn |
| `CupertinoSlidingSegmentedControl` | `GlassSegmentedControl` | A list of `GlassSegment` in place of a map, and each can be disabled or named for a screen reader. `isMomentary` is `GlassSegmentedControl.momentary` |
| `CupertinoSegmentedControl` | `GlassSegmentedControl` | The same. iOS dropped the bordered look long ago |
| `CupertinoPicker` | `GlassPicker` | One widget holds all the wheels, one `GlassPickerColumn` each. `onChanged` comes when a wheel stops, not for every row it passes |
| `CupertinoDatePicker` | `GlassTimePicker`, `GlassDatePicker`, `GlassMonthYearPicker`, `GlassCompactDatePicker` | One widget for each mode: wheels for a time, a calendar for a day, wheels for a month, and a label that opens them from a row. No wheels have a day on them |
| `CupertinoTimerPicker` | `GlassCountDownPicker` | Hours and minutes. It has no seconds |
| `CupertinoActivityIndicator` | `GlassActivityIndicator` | `radius` becomes a `size`: small, medium or large |
| `CupertinoLinearActivityIndicator` | `GlassProgressView` | `progress` is called `value`, and changes of it are animated |
| `CupertinoCheckbox`, `CupertinoRadio` | None | iOS has neither. See [below](#what-has-no-counterpart) |

## Text input

| Cupertino | Glass | What changes |
| --- | --- | --- |
| `CupertinoTextField` | `GlassTextField` | It has no border until its style asks for one, and `textCapitalization` starts at sentences and not at none: set it for emails and names of accounts. Adds `labelText`, `helperText` and `errorText` |
| `CupertinoTextField` with many lines | `GlassTextView` | Scrolls inside itself. `GlassTextField` with `maxLines` grows instead |
| `CupertinoSearchTextField` | `GlassSearchField` | No `onSuffixTap`: its button clears the text. In a navigation bar it goes into `GlassNavigationBar.searchField` |
| `CupertinoTextFormFieldRow` | `GlassTextFieldRow` | It is not a `FormField`. Wrap it in one, or pass your error to `errorText` |
| `CupertinoTextSelectionToolbar`, `CupertinoTextMagnifier` | None needed | The menu is the system's own. To add items to it, build a `GlassEditMenu` |

## Lists

| Cupertino | Glass | What changes |
| --- | --- | --- |
| `CupertinoListSection`, `CupertinoFormSection` | `GlassListSection` | Inset and grouped from the start; the others are in `GlassListLayout`. Give it `ids` and rows slide in and out |
| `CupertinoListTile` | `GlassListRow` | `additionalInfo` is `detail`, `onTap` is `onPressed`, and `trailing` is `accessories`, a list |
| `CupertinoListTileChevron` | `GlassListAccessory` | Its `GlassListAccessory.disclosureIndicator` |
| `CupertinoFormRow` | `GlassListRow`, `GlassTextFieldRow` | `prefix` is `title` or `leading` |
| `CupertinoExpansionTile` | `GlassListRow` | With a `GlassListAccessory.outlineDisclosure`, whose arrow turns when the row is `expanded`. You add and remove the rows under it |
| `CupertinoSliverRefreshControl` | `GlassSliverRefreshControl` | Same place, first in a `CustomScrollView` |
| `CupertinoScrollbar` | None needed | `GlassContentScroll` puts an indicator on every vertical scroll view in it |

## Pages, bars and tabs

| Cupertino | Glass | What changes |
| --- | --- | --- |
| `CupertinoPageScaffold` | `GlassPageScaffold` | Put a `GlassContentScroll` around the scroll view, so the bars can follow it |
| `CupertinoNavigationBar` | `GlassNavigationBar` | `middle` is `title`. `leading` and `trailing` are lists of `GlassBarButton`, and neighbors share a capsule of glass. `backgroundColor` is in its style, as a fill behind the bar. No `border` or `heroTag` |
| `CupertinoNavigationBarBackButton` | None needed | A `GlassNavigationBar` draws one when the page below is glass. Over an old page, [put your own](guide/existing-app#move-a-page-at-a-time) in `leading` |
| `CupertinoSliverNavigationBar` | `GlassNavigationBar` with a `largeTitle` | It is no longer a sliver: it goes into the scaffold, and your `CustomScrollView` loses its first child |
| `CupertinoTabScaffold`, `CupertinoTabBar` | `GlassTabScaffold`, `GlassTab` | Tabs are known by an `id` and not by an index, and a wide window shows them as a sidebar |
| `CupertinoTabView` | None needed | Every `GlassTab` has a navigator of its own. Push with `GlassTabStack.of(context).push` |
| `CupertinoTabController` | `GlassTabController` | `index` is `selectedTab` |
| `CupertinoPageRoute` | `GlassPageRoute` | The swipe back starts anywhere on the page. `source` makes the page [grow out of a widget](widgets/page-route). For `fullscreenDialog`, call `showGlassFullScreen` |
| `CupertinoPage` | `GlassPage` | Nothing |

A page changes the most, so here is one of each:

**Cupertino**

```dart
Widget page(BuildContext context) => CupertinoPageScaffold(
  backgroundColor: CupertinoColors.systemGroupedBackground,
  child: CustomScrollView(
    slivers: [
      const CupertinoSliverNavigationBar(largeTitle: Text('Settings')),
      SliverToBoxAdapter(
        child: CupertinoListSection.insetGrouped(
          children: [
            CupertinoListTile(
              title: const Text('Playback'),
              additionalInfo: const Text('Gapless'),
              trailing: const CupertinoListTileChevron(),
              onTap: () => Navigator.push(
                context,
                CupertinoPageRoute<void>(builder: (_) => const Player()),
              ),
            ),
          ],
        ),
      ),
    ],
  ),
);
```

**Glass**

```dart
Widget page(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: const GlassNavigationBar(largeTitle: Text('Settings')),
  child: GlassContentScroll(
    child: ListView(
      children: [
        GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Playback'),
              detail: const Text('Gapless'),
              accessories: const [GlassListAccessory.disclosureIndicator()],
              onPressed: () => Navigator.push(
                context,
                GlassPageRoute<void>(builder: (_) => const Player()),
              ),
            ),
          ],
        ),
      ],
    ),
  ),
);
```

## Menus, dialogs and sheets

| Cupertino | Glass | What changes |
| --- | --- | --- |
| `showCupertinoDialog` with a `CupertinoAlertDialog` | `showGlassAlert` | One call takes the title, the message and the actions. An action closes the alert itself, and the future gives you the one that was chosen |
| `CupertinoDialogAction` | `GlassAlertAction` | `isDestructiveAction` is `GlassAlertAction.destructive`, and there is a `GlassAlertAction.cancel` |
| `showCupertinoModalPopup` with a `CupertinoActionSheet` | `showGlassActionSheet` | `cancelButton` is one more action. Pass an `anchor`, and it opens as a popover out of that control, on a phone too |
| `showCupertinoModalPopup` with your own widget | `showGlassSheet` | The sheet draws its own ground, so yours can go |
| `showCupertinoSheet`, `CupertinoSheetRoute` | `showGlassSheet`, `glassSheetRoute` | Rests at the heights in `detents`. `enableDrag: false` is `isDismissible: false` |
| `CupertinoPopupSurface` | `GlassSurface` | [Glass for content of your own](glass/surface) |
| `CupertinoContextMenu` | `GlassContextMenu` | `actions` are `menuChildren`, and choosing one closes the menu without a `Navigator.pop` |
| `CupertinoMenuAnchor` | `GlassMenuAnchor` | Its button turns into the menu. The title of a `GlassMenuItem` is a string and not a widget |
| `CupertinoMenuItem` | `GlassMenuItem` | `isDestructiveAction` is `destructive`, `requestCloseOnActivate: false` is `keepsMenuOpen: true` |
| `CupertinoMenuDivider` | `GlassMenuDivider` | Or put each group in a `GlassMenuSection`, which divides itself from the next |

The alert shows the difference best. In Cupertino every button pops the dialog, and pops the answer
with it. Here the button closes the alert, and you look at which one it was:

```dart
Future<bool> askToDelete(BuildContext context) async {
  final chosen = await showGlassAlert(
    context: context,
    title: const Text('Delete the album?'),
    message: const Text('The songs stay in your library.'),
    actions: const [
      GlassAlertAction.cancel(child: Text('Cancel')),
      GlassAlertAction.destructive(child: Text('Delete')),
    ],
  );
  return chosen?.isDestructive ?? false;
}
```

An `onPressed` with a `Navigator.pop` in it, copied from a `CupertinoDialogAction`, is a bug here: it
runs after the alert has gone, and pops the page under it.

## What has no counterpart

- **Checkbox and radio.** iOS picks one of a few with a check mark in a list
  (`GlassListAccessory.checkmark`), in a menu (`GlassMenuItem.state`) or in a `GlassPopUpButton`, and
  many of many with [editing rows](widgets/list-editing).
- **Day wheels.** `CupertinoDatePicker` in its date mode becomes the calendar of `GlassDatePicker`.
  If wheels are what you want, build them from the columns of a `GlassPicker`.
- **Seconds in a timer.** Add a `GlassPicker` with three columns.

`CupertinoCheckbox` and the others work under a `GlassScope` as before, so nothing stops you from
leaving them in.

## What you did not have before

A [toast](widgets/toast), a [popover](widgets/popover), a [stepper](widgets/stepper),
a [toolbar](widgets/toolbar), a [page control](widgets/page-control),
[swipe actions](widgets/swipe-actions), a [split view](widgets/split-view), a
[tooltip](widgets/tooltip), a [badge](widgets/badge), and [the glass itself](glass/surface) for
controls of your own.
