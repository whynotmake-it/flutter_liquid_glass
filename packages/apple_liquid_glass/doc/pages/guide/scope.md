---
title: GlassScope
names: GlassBarColumnBehavior, GlassKeyboardReader, GlassPlatformScope, GlassScope
---

# GlassScope

The one widget an app puts above its navigator. It holds the theme, the renderer and the settings your app overrides, and reads from the system what Flutter doesn't report.

*Recording: The settings page of a radio app over two photos. Its switches turn the whole app dark and its bars from glass to flat, and a segmented control changes the accent from blue to pink.*

```dart
Widget build(BuildContext context) => GlassScope(
  traits: GlassTraitsOverrideData(brightness: _dark ? Brightness.dark : null),
  theme: GlassThemeData(primaryColor: _accent.color),
  renderer: _glass ? const LiquidGlassRenderer() : const FlatGlassRenderer(),
  child: SettingsPage(
    dark: _dark,
    onDark: (dark) => setState(() => _dark = dark),
    accent: _accent,
    onAccent: (accent) => setState(() => _accent = accent),
    glass: _glass,
    onGlass: (glass) => setState(() => _glass = glass),
  ),
);
```

Every component looks up the tree for three things: what the reader's settings are, what the app's
theme is, and who draws the glass. A `GlassScope` answers all three. The app above changes itself by
building its scope with other values.

## Put it above the navigator

```dart
void main() {
  runApp(
    WidgetsApp(
      color: const Color(0xFF0088FF),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(settings: settings, builder: builder),
      builder: (context, child) =>
          GlassScope(child: GlassToaster(child: child!)),
      home: const HomePage(),
    ),
  );
}
```

`builder` wraps the navigator, so every page, sheet and alert is below the scope. Around `home` it
would cover the first page only: the next page you push is a neighbor of that one, not a child, and
would draw flat in the default blue. `MaterialApp` and `CupertinoApp` have the same `builder`.

`GlassToaster` is where toasts appear. The scope doesn't bring one, and `showGlassToast` throws without
it, so an app that shows toasts places it here. [In an existing app](guide/existing-app) covers a scope in an app that has a
design already.

## What you set

| Argument | Sets | Default |
| --- | --- | --- |
| `GlassScope.theme` | The accent, text and the look of components. See [Theme](guide/theme) | iOS |
| `GlassScope.renderer` | Who draws the glass. See [Renderers](guide/renderers) | Liquid glass where the device draws it well, fake glass elsewhere |
| `GlassScope.traits` | System settings your app overrides, such as dark mode. See [Traits](guide/traits) | What the system says |
| `GlassScope.themeSpring` | How a new theme arrives | `Spring.smooth` |
| `GlassScope.barColumnBehavior` | Whether an iPhone Duo shows its side column | It doesn't |
| `GlassScope.keyboardReader` | Where the keyboard's frames come from | The system |

All but the keyboard reader can change while the app runs. The components keep their state: a slider
under a finger stays under it when the glass turns flat. A new theme moves in on its spring, and
lands at once under Reduce Motion.

The scope also sets the default text of what's below it: a plain `Text` draws in the body style, 17
points in the label color.

For one part of an app there is a smaller widget for each of the three:

| Widget | Changes below it |
| --- | --- |
| `GlassTheme` | The theme, laid over the one above |
| `GlassTraitsOverride` | Any of the traits |
| `GlassRendererScope` | The renderer |

You can nest a whole `GlassScope` too, as the recording does. Its theme is laid over the outer one
and animates by itself. Its renderer isn't: a nested scope that names none starts again from the
default. An app that draws flat has to say `FlatGlassRenderer` in the inner scope as well, or use the
smaller widgets, which leave the renderer alone.

## What it reads from the system

Flutter tells an app its size, its brightness and some of the accessibility settings. iOS decides
more than that, so the scope asks the system:

| Platform | Read |
| --- | --- |
| iOS, the window | Size classes, the fold and side column of an iPhone Duo, areas the hardware covers |
| iOS, settings | Reduce Transparency, Prefer Cross-Fade Transitions, Show Borders, Reduce Highlighting Effects, the Liquid Glass slider, and whether the system wants apps to use fewer resources |
| macOS, settings | Reduce Motion, Increase Contrast, Reduce Transparency, Show Borders, Reduce Highlighting Effects |
| Windows, settings | Animation effects and transparency effects, as Reduce Motion and Reduce Transparency |
| Android, Linux, the web | Nothing. Flutter's own values apply |

A setting the running system doesn't know yet counts as not set. A change on iOS and macOS arrives at
once. Windows doesn't announce one, so the scope looks again when the app comes back to the front,
as it does after a visit to Settings.

The components follow all of it, and your widgets can read it from `GlassTraits`. A setting found
this way only adds to what Flutter says: it never turns Reduce Motion off when Flutter has it on.
Your own `GlassScope.traits` win over both.

In `flutter test` nothing is read, so a test never depends on the settings of the Mac it runs on.

The part that reads is `GlassPlatformScope`. Put one above your `WidgetsApp` if something up there
needs those values. The outermost one does the reading and the others use it.

## The keyboard

On iOS a finger can drag the keyboard down. Flutter keeps the bottom inset at the open height until
that finger lifts. The scope reads where the keyboard is in each frame and puts that in the inset,
so a bar rides on top of it all the way down. The value is in the `viewInsets` of the `MediaQuery`
as usual, so plain Flutter widgets move with it too.

The drag is off until a page asks for it:

```dart
GlassContentScroll(
  keyboardDismissBehavior: GlassKeyboardDismissBehavior.interactive,
  child: messages,
)
```

The scope follows the keyboard through Flutter's text input view. If that view is missing, or already
has an accessory view of its own, the scope uses Flutter's inset and prints the reason once, in a
line that starts with `GlassScope: the keyboard follows the view insets`.

`GlassKeyboardReader` is the seam behind it. A test gives the scope a keyboard it moves by hand,
`GlassTestKeyboard` from `apple_liquid_glass_test`:

```dart
testWidgets('the bar rides the keyboard', (tester) async {
  final keyboard = GlassTestKeyboard();
  await tester.pumpWidget(
    GlassScope(keyboardReader: keyboard, child: const SearchPage()),
  );
});
```

Only the outermost scope reads a keyboard, and only one: pass the same reader in every build.
[Windows and size classes](guide/environment) has the widgets that move with the keyboard.

## The side column of an iPhone Duo

An iPhone Duo can move its status bar into a column at the side. Left to itself, iOS shows that
column. A scope turns it off, so the Duo lays out like any iPhone, with the status bar on top. To
have the column, say so:

```dart
GlassScope(
  barColumnBehavior: GlassBarColumnBehavior.automatic,
  child: child,
)
```

- `automatic`: The system decides; on the Duo the column shows.
- `disabled`: No column: the status bar goes back to the top, and the safe area with it.

The deepest scope that says something decides, so one page can turn the column off while it is
shown. A Swift runner with its own view controller that already answers `preferredVerticalBarBehavior`
keeps its answer. [Windows and size classes](guide/environment#the-iphone-duos-bar-column) shows how
to find the column and draw in it.

## Your own glass

An app that also draws glass with `liquid_glass_renderer` directly gets the reader's settings for it.
The scope puts a `LiquidGlassTheme` in the tree with the Liquid Glass slider, Reduce Transparency,
Reduce Motion and the wish for fewer resources, so your `LiquidGlassLayer` changes together with the
bars. `GlassScope.renderer` doesn't reach it: with a `FlatGlassRenderer` the bars draw flat and
your layer stays glass.

## Without one

Components work without a scope. They draw flat, in iOS's colors, and take the brightness and text
size of the `MediaQuery`. That's what you see in a test that forgot it, or in a preview. If a bar in
your app is a plain strip with nothing bending under it, look for the missing scope first.

## Reference

- `child`: `Widget`. The subtree the traits, theme and renderer apply to.
- `theme`: `GlassThemeData`, by default `const GlassThemeData()`. The theme of the controls below.
- `traits`: `GlassTraitsOverrideData`, by default `const GlassTraitsOverrideData()`. The traits the app sets over the platform's, such as a dark appearance: a `GlassTraitsOverride` over the whole app.
- `renderer`: `GlassRenderer`, by default `const AdaptiveGlassRenderer()`. The renderer that draws the glass below.
- `themeSpring`: `Spring`, by default `Spring.smooth`. The spring the theme moves on when `theme` changes.
- `barColumnBehavior`: `GlassBarColumnBehavior?`. Whether the iPhone Duo shows its side column; null leaves it to the other scopes.
- `keyboardReader`: `GlassKeyboardReader?`. Reads the software keyboard in place of the platform's; null reads UIKit's notifications, and its frames where it lets the keyboard be followed, on iOS.

- GlassBarColumnBehavior: Whether the iPhone Duo shows its side column: the vertical bar UIKit puts along one edge of the screen, with the status bar in it.
- GlassKeyboardReader: Reads the software keyboard, and notifies on each of the platform's keyboard notifications.
- GlassPlatformScope: Reads what the operating system decides about the window and gives it to `GlassEnvironment.of` below it, and the accessibility settings Flutter does not report, which it gives to `GlassTraits.of`.
- GlassScope: The root of an app's glass: the traits, theme and renderer of every control below, and the rate the app draws frames at.
