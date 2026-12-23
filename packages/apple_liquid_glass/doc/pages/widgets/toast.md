---
title: Toast
words: SnackBar, ScaffoldMessenger, notification, undo
names: GlassToast, GlassToastAction, GlassToastBuilder, GlassToastEntry, GlassToastMetrics, GlassToastStyle, GlassToaster, showGlassToast
---

# Toast

A short notice that drops in at the top, says one thing, offers one action and leaves on its own.

*Recording: A photo fills the screen. A tap on the trash button moves on to the next one and a glass toast drops in at the top: Photo deleted, with Undo. Undo brings the photo back and the toast leaves.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const PhotoViewer({super.key}) extends StatefulWidget {
  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState() extends State<PhotoViewer> {
  final _photos = [Photo.coast, Photo.bloom, Photo.dunes, Photo.alpine];

  void _delete() {
    final photo = _photos.first;
    setState(() => _photos.remove(photo));
    showGlassToast(
      context: context,
      builder: (context, toast) => GlassToast(
        icon: const Icon(CupertinoIcons.trash),
        title: const Text('Photo deleted'),
        action: GlassButton.plain(
          onPressed: () {
            toast.dismiss();
            setState(() => _photos.insert(0, photo));
          },
          child: const Text('Undo'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: SizedBox.expand(
          key: ValueKey(_photos.first),
          child: Image(image: _photos.first.image, fit: BoxFit.cover),
        ),
      ),
      Align(
        alignment: const Alignment(0, 0.9),
        child: GlassButton(
          onPressed: _photos.length > 1 ? _delete : null,
          semanticLabel: 'Delete photo',
          child: const Icon(CupertinoIcons.trash),
        ),
      ),
    ],
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

Toasts show on a `GlassToaster`. Put one in your app once, above the navigator and under the
`GlassScope`, so that a toast lands over sheets and alerts as well:

```dart {6}
WidgetsApp(
  color: brand,
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(settings: settings, builder: builder),
  builder: (context, child) =>
      GlassScope(child: GlassToaster(child: child!)),
  home: const HomePage(),
)
```

From then on `showGlassToast` works from any context under it, and throws where no toaster is above.
The builder returns what the toast shows, usually a `GlassToast`, and gets the `GlassToastEntry` that
dismisses it.

- `title` is the one line everybody reads. `subtitle` adds a second, smaller one.
- `icon` stands before the text in the label's color. An icon with a color of its own keeps it. Pass
  a color of `GlassColors` through `resolveFrom(context)`: an `Icon` can't draw it unresolved, and
  asserts in debug.
- `action` stands at the end. Give it a `GlassButton.plain`: a glass button on glass looks like a
  second toast.

The toast belongs to the toaster and not to the page that showed it. A page can show one and pop in
the same tap, and the toast stays.

## Choose how long it stays

A toast leaves after five seconds. Pass a `duration` for another time, or null for a toast that
stays until somebody dismisses it. An upload that failed should wait for the person, and the news
that it worked shouldn't:

*Recording: Upload album is tapped. A toast with an orange mark says Upload stopped, 3 of 12 photos are still on this phone, and offers Try again. After a tap on it a toast with a green mark says 12 photos uploaded and leaves on its own.*

```dart
void _fail(BuildContext context) => showGlassToast(
  context: context,
  duration: null,
  builder: (context, toast) => GlassToast(
    icon: Icon(
      CupertinoIcons.exclamationmark_triangle_fill,
      color: GlassColors.systemOrange.resolveFrom(context),
    ),
    title: const Text('Upload stopped'),
    subtitle: const Text('3 of 12 photos are still on this phone'),
    action: GlassButton.plain(
      onPressed: () {
        toast.dismiss();
        _finish(context);
      },
      child: const Text('Try again'),
    ),
  ),
);
```

The time stops while a mouse rests on the toast or a finger holds it, and starts from the beginning
once they leave. A swipe up sends a toast away early: 16 points are enough, or a flick faster than
300 points a second. A shorter drag springs back, and a drag down resists.

`showGlassToast` returns the entry too, so other code can take the toast back. `dismiss` is safe to
call twice, or after the toast left by itself, and `isShown` turns false the moment it is dismissed:

```dart
final offline = showGlassToast(
  context: context,
  duration: null,
  builder: (context, toast) => const GlassToast(title: Text('No connection')),
);
connection.then((_) => offline.dismiss());
```

You can show a toast from a `build`, and dismiss one from a `build` or a `dispose`. It counts at once
and draws in the next frame.

## Show several

*Recording: Four taps on Next step drop four toasts onto a stack, the newest on top. The fourth pushes the oldest out. Swipes up send the rest away one by one.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const Delivery({super.key}) extends StatefulWidget {
  @override
  State<Delivery> createState() => _DeliveryState();
}

class _DeliveryState() extends State<Delivery> {
  static const _news = [
    (CupertinoIcons.flame, 'In the oven'),
    (CupertinoIcons.bag, 'Packed'),
    (CupertinoIcons.car, 'On its way'),
    (CupertinoIcons.bell, 'At your door'),
  ];
  var _next = 0;

  void _tell() {
    final (icon, title) = _news[_next++ % _news.length];
    showGlassToast(
      context: context,
      builder: (context, toast) =>
          GlassToast(icon: Icon(icon), title: Text(title)),
    );
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: GlassButton(onPressed: _tell, child: const Text('Next step')),
  );
}
```

New toasts land on top and move the others down. The toaster shows three at most, and a fourth sends
one away: the oldest that would have left on its own. If none of the three would, the oldest goes,
though its `duration` is null.

`GlassToaster.maxShown` changes the number and `alignment` the place. At the bottom of the screen a
toast stands above the keyboard but still leaves upward, so keep it near the top.

## Change its colors and shape

`GlassToastStyle` takes colors, text styles and sizes:

*Recording: A wine red glass toast with cream text: Table for two, 19:30, Trattoria Ida, by the window, and a yellow Change action.*

```dart
static const _style = GlassToastStyle(
  backgroundColor: Color(0xCC7A1F3D),
  foregroundColor: Color(0xFFFFF1E3),
  subtitleColor: Color(0xFFF3B9A6),
  titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
  metrics: GlassToastMetrics(
    radius: 16,
    iconSize: 26,
    iconGap: 14,
    verticalInset: 14,
  ),
);

@override
Widget build(BuildContext context) => GlassToast(
  style: _style,
  icon: const Icon(CupertinoIcons.calendar_badge_plus),
  title: const Text('Table for two, 19:30'),
  subtitle: const Text('Trattoria Ida, by the window'),
  action: GlassButton.plain(
    onPressed: () {},
    style: GlassButton.styleFrom(foregroundColor: const Color(0xFFFFD27D)),
    child: const Text('Change'),
  ),
);
```

`backgroundColor` tints the glass, so a color with some transparency keeps the photo behind it
visible. A null field falls through to the theme, then to the default.

- `backgroundColor`: `Color?`. The tint of the toast's glass, or null for untinted glass, the default.
- `foregroundColor`: `Color?`. The icon and the title; the label of `GlassTheme.colorsOf` by default. A color in `titleTextStyle` wins over it for the title.
- `subtitleColor`: `Color?`. The subtitle; the secondary label of `GlassTheme.colorsOf` by default. A color in `subtitleTextStyle` wins over it.
- `titleTextStyle`: `TextStyle?`. The title, over the theme's subheadline style, 15 points; semibold by default.
- `subtitleTextStyle`: `TextStyle?`. The subtitle, over the theme's footnote style, 13 points regular.
- `metrics`: `GlassToastMetrics?`. The geometry of the toast's body and, in the theme's style, of the toaster's stack; null leaves it to the theme, then the defaults of `GlassToastMetrics`.

`radius` is half the least height of a toast. That makes one line of text a capsule, and a toast
that wraps a rounded card.

- `radius`: `double`. The radius of the body's corners, 22 by default: half the least height of a toast, so a toast of one line is a capsule.
- `iconSize`: `double`. The size of the icon at the default text size, 20 by default; it grows with the text size setting as the title does.
- `iconGap`: `double`. The space between the icon and the text, 10 by default.
- `actionGap`: `double`. The space between the text and the action, 8 by default.
- `leadingInset`: `double`. The space before the text of a toast without an icon, 20 by default.
- `leadingInsetWithIcon`: `double`. The space before the icon, 14 by default.
- `verticalInset`: `double`. The space above and below the text of a toast without an action, 12 by default.
- `actionInset`: `double`. The space above, after and below the content of a toast with an action, 4 by default.
- `trailingInset`: `double`. The space after the text of a toast without an action, 20 by default.
- `margin`: `double`. The space between the safe area's edges and the stack, 8 by default.
- `gap`: `double`. The space between two toasts of the stack, 8 by default.
- `maxWidth`: `double`. The widest a toast of the stack grows, 400 by default.

Three of these belong to the whole stack: `margin`, `gap` and `maxWidth`. The toaster reads them
from the theme above it, and a single toast's style can't change them. Set them where the toaster is:

```dart
GlassScope(
  theme: const GlassThemeData(
    styles: [
      GlassToastStyle(
        metrics: GlassToastMetrics(margin: 16, gap: 4, maxWidth: 340),
      ),
    ],
  ),
  child: GlassToaster(child: child),
)
```

## Draw your own

The builder may return any widget. The toaster drops it in, stacks it, times it and lets a finger
swipe it away. Here the ring around the undo arrow runs out with the time left to press it:

*Recording: Send is tapped. A glass toast says Sent to Ida beside a yellow ring with an undo arrow. The ring empties in three seconds and the toast leaves with it.*

```dart
/// A toast of an app's own: the ring around Unsend runs out with the time
/// left to press it.
class const UnsendToast({
  required final Duration within,
  required final VoidCallback onUnsend,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const GlassDefaultTextStyle(
            role: GlassTextRole.headline,
            child: Text('Sent to Ida'),
          ),
          GlassToastAction(
            child: GlassButton.plain(
              onPressed: onUnsend,
              semanticLabel: 'Unsend',
              child: TweenAnimationBuilder(
                tween: Tween<double>(begin: 1, end: 0),
                duration: within,
                builder: (context, left, _) =>
                    CustomPaint(painter: _Ring(left), size: const Size(34, 34)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
```

Two things are yours to do:

- **Mark the action** with `GlassToastAction`. It keeps the toast on screen while a screen reader is
  in use, and `GlassToast` does it for its own `action`. `GlassToastEntry.hasAction` tells whether a
  toast has one.
- **Keep the time.** The toaster doesn't tell the content how long it has left, so give both the same
  duration. They part when a finger or a mouse holds the toast: the toaster's time stops and starts
  over, and the ring above runs on. The same happens with a screen reader in use, where the toast
  stays. Where the ring has to be exact, pass `duration: null` and call `dismiss` yourself when it is
  empty, unless `MediaQuery.accessibleNavigationOf` says that a screen reader is on.

As iOS draws it:

```dart
void _fail(BuildContext context) => showGlassToast(
  context: context,
  duration: null,
  builder: (context, toast) => GlassToast(
    icon: Icon(
      CupertinoIcons.exclamationmark_triangle_fill,
      color: GlassColors.systemOrange.resolveFrom(context),
    ),
    title: const Text('Upload stopped'),
    subtitle: const Text('3 of 12 photos are still on this phone'),
    action: GlassButton.plain(
      onPressed: () {
        toast.dismiss();
        _finish(context);
      },
      child: const Text('Try again'),
    ),
  ),
);
```

Style:

```dart
static const _style = GlassToastStyle(
  backgroundColor: Color(0xCC7A1F3D),
  foregroundColor: Color(0xFFFFF1E3),
  subtitleColor: Color(0xFFF3B9A6),
  titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
  metrics: GlassToastMetrics(
    radius: 16,
    iconSize: 26,
    iconGap: 14,
    verticalInset: 14,
  ),
);

@override
Widget build(BuildContext context) => GlassToast(
  style: _style,
  icon: const Icon(CupertinoIcons.calendar_badge_plus),
  title: const Text('Table for two, 19:30'),
  subtitle: const Text('Trattoria Ida, by the window'),
  action: GlassButton.plain(
    onPressed: () {},
    style: GlassButton.styleFrom(foregroundColor: const Color(0xFFFFD27D)),
    child: const Text('Change'),
  ),
);
```

Your parts:

```dart
/// A toast of an app's own: the ring around Unsend runs out with the time
/// left to press it.
class const UnsendToast({
  required final Duration within,
  required final VoidCallback onUnsend,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const GlassDefaultTextStyle(
            role: GlassTextRole.headline,
            child: Text('Sent to Ida'),
          ),
          GlassToastAction(
            child: GlassButton.plain(
              onPressed: onUnsend,
              semanticLabel: 'Unsend',
              child: TweenAnimationBuilder(
                tween: Tween<double>(begin: 1, end: 0),
                duration: within,
                builder: (context, left, _) =>
                    CustomPaint(painter: _Ring(left), size: const Size(34, 34)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
```

## Accessibility

- **Screen reader.** A toast is a live region: it is read as it shows, and it takes a dismiss action.
  A toast with an action stays until it is used or dismissed, as a `SnackBar` with an action does.
  One without leaves on time.
- **Keys.** A toast never takes the focus. Tab moves from the page to the toast's action and back.
- **Touches.** Nothing is dimmed or blocked. A tap beside a toast reaches the app.
- **Text size.** The icon grows with the text.

Don't put the only way to do something in a toast. It leaves, and whoever looked away has lost it.

## Test it

A test finds a toast by its text and presses its action like any other button. `dismissGlassToast`
swipes it up and waits until it is gone:

```dart
testWidgets('a deleted letter can be let go', (tester) async {
  await tester.pumpWidget(
    GlassTestApp(
      builder: (context, page) => GlassToaster(child: page!),
      home: const Inbox(),
    ),
  );
  await tester.tap(find.text('Delete'));
  await tester.settleMotion();
  await tester.dismissGlassToast(find.byType(GlassToast));
  expect(find.text('Letter deleted'), findsNothing);
});
```

Pump `GlassToaster.duration` to see one leave by itself.

## Reference

iOS has no toast for apps to use. This one follows the glass capsules the system shows its own
notices in, and its sizes, springs and times are the package's. In Flutter the same job is done by
`ScaffoldMessenger` and its `SnackBar`.

- `title`: `Widget`. What the toast says, usually a [`Text`](https://api.flutter.dev/flutter/widgets/Text-class.html).
- `icon`: `Widget?`. What stands before the text, such as a symbol, or null for nothing.
- `subtitle`: `Widget?`. What the toast adds under its title, or null for nothing.
- `action`: `Widget?`. The toast's action, such as an undo, or null for none.
- `style`: `GlassToastStyle?`. The look, over the theme's and the toast's defaults.

- `child`: `Widget`. The app under the toasts.
- `alignment`: `AlignmentGeometry`, by default `Alignment.topCenter`. Where the toast stack aligns inside the padded area.
- `maxShown`: `int`, by default `3`. The most toasts shown at once; 3 by default.

- GlassToast: The look of a toast: an `icon`, a `title` with a `subtitle` under it, and an `action` at its end, on a body of glass.
- GlassToastAction: Marks `child` as an action of the toast it stands in, such as an undo: a toast with an action stays while a screen reader navigates (`MediaQuery.accessibleNavigationOf`), so the reader's user can reach it, as a `SnackBar` with an action does.
- GlassToastBuilder: Builds the content of a toast, usually a `GlassToast`; `toast` dismisses it, as its action does.
- GlassToastEntry: A toast `showGlassToast` showed.
- GlassToastMetrics: The geometry of a `GlassToast` and of the stack a `GlassToaster` shows toasts in.
- GlassToastStyle: The look of a `GlassToast`; a null field leaves it to the theme's style, then the default.
- GlassToaster: Where the toasts of `showGlassToast` show: over `child`, at the top center of its safe area.
- showGlassToast: Shows `builder`'s toast on the nearest `GlassToaster` above `context`, for `duration` or, when `duration` is null, until it is dismissed.
