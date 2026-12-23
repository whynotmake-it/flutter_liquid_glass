---
title: Platforms
words: android, ios version, web, windows, linux, macos, vulkan, skia
---

# Platforms

What each platform draws, what it needs, which system settings reach the glass there, and what happens where something is missing.

*Recording: A desktop window. The tabs of a phone app stand in a sidebar on the left, a list of trails beside it, and a photo of a rocky coast with a glass button fills the rest*

The tabs of a phone app in a desktop window. Nothing in the code asks how wide it is.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const TrailsApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      GlassTab(
        id: 'trails',
        icon: const Icon(CupertinoIcons.map),
        label: const Text('Trails'),
        builder: (context) => const TrailsPage(),
        detailPlaceholderBuilder: (context) => const TrailPage('Cala Morell'),
      ),
      GlassTab(
        id: 'saved',
        icon: const Icon(CupertinoIcons.heart),
        label: const Text('Saved'),
        builder: (context) => const TrailPage('Cala Morell'),
      ),
      GlassTab(
        id: 'you',
        icon: const Icon(CupertinoIcons.person),
        label: const Text('You'),
        builder: (context) => const TrailPage('Cala Morell'),
      ),
    ],
  );
}

class const TrailsPage({super.key}) extends StatelessWidget {
  static const _trails = [
    ('Cala Morell', '9 km'),
    ('Tide pools', '4 km'),
    ('Lighthouse', '12 km'),
    ('Pine ridge', '7 km'),
    ('Salt flats', '5 km'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Trails')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final (name, length) in _trails)
                GlassListRow(
                  title: Text(name),
                  detail: Text(length),
                  onPressed: () => GlassTabStack.of(context).push(
                    GlassPage(title: name, child: TrailPage(name)),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const TrailPage(final String name, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Save',
          onPressed: () {},
        ),
      ],
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Photo.coast.image, fit: BoxFit.cover),
        Align(
          alignment: const Alignment(0, 0.9),
          child: GlassButton(
            onPressed: () {},
            child: Text('Walk to $name'),
          ),
        ),
      ],
    ),
  );
}

class const _TitleBarRoom({required final Widget child})
    extends StatelessWidget {
  static const _insets = EdgeInsets.only(top: 14);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: _insets, viewPadding: _insets),
    child: child,
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

The widgets are the same everywhere: an iOS switch on Windows is still an iOS switch, with the same
springs. What differs is which glass the GPU can draw, what the system tells the app about its
settings, and how the window is shaped.

## What each one draws

| Platform | Liquid glass | Drawn by | Oldest version |
| --- | --- | --- | --- |
| iOS, iPadOS | From the A13: iPhone 11, iPad 9. Not in the Simulator | Impeller on Metal | 15 |
| Android | On a GPU with Vulkan | Impeller on Vulkan | API 24 |
| macOS | Yes | Impeller on Metal | 12 |
| Windows | Yes | Impeller | Whatever Flutter supports |
| Linux | Yes, but tried only in a virtual machine so far | Impeller | Whatever Flutter supports |
| Web | No, fake glass | CanvasKit or Skwasm | |

Impeller is the engine Flutter draws with, and Flutter GPU is the way into it that liquid glass
needs. All but the web need Flutter GPU turned on, each in its own folder:
[Install](guide/install#turn-on-flutter-gpu) has the line for each.

## When liquid glass is not there

Nothing throws and no layout moves. The [adaptive renderer](guide/renderers) that `GlassScope`
brings picks a simpler glass, and the switch, the sheet and the menu work as before.

| What is missing | You get |
| --- | --- |
| Flutter GPU, or Impeller | Fake glass: the blur, the tint, the light on the edge and the shadow, and no bending. |
| Vulkan on Android, or an Apple GPU from the A13 on, which the iOS Simulator does not have either | Fake glass. An app may [ask for liquid glass there anyway](guide/renderers#how-the-adaptive-renderer-decides) |
| Shaders that are still loading | Fake glass until they are in. `precacheGlass` before `runApp` avoids it |
| Resources to spare: iOS 27 can ask apps to scale back | Fake glass until iOS stops asking |
| A `GlassScope` | Flat fills in the default theme |

Fake glass reads what is behind it as often as liquid glass does, so a weak GPU gets a cheaper
shader and not a free one. For a page that is still too slow, wrap it in a
`GlassRendererScope(renderer: FlatGlassRenderer(), ...)`, which reads nothing.

## Which settings reach the glass

The widgets follow these by themselves. Where a cell says no, the app is not told. You can still
offer a switch in your own settings and [pass it to the scope](guide/traits).

| Setting | iOS | macOS | Windows | Android, Linux, web |
| --- | --- | --- | --- | --- |
| Dark mode, text size, bold text | Yes | What Flutter reports | What Flutter reports | What Flutter reports |
| Reduce Motion | Yes | Yes | Animation effects | What Flutter reports |
| Increase Contrast | Yes | Yes | What Flutter reports | What Flutter reports |
| Reduce Transparency | Yes | Yes | Transparency effects | No |
| Show Borders | Yes | From 26.1 | No | No |
| Reduce Highlighting Effects | From 26.4 | From 26.4 | No | No |
| Prefer Cross-Fade Transitions | Yes | No | No | No |
| On/Off Labels | Yes | No | No | No |
| The Liquid Glass slider | From 27 | No | No | No |

Windows does not tell an app that its animation or transparency effects were switched, so that change
shows once the user comes back to your window.

## What else differs

**The edit menu is the system's own**: the one of UIKit on iOS 16 and newer, the floating toolbar on
Android, and the context menu of a secondary click on macOS, Windows and Linux. The browser keeps its
own on the web. Before iOS 16 a text field has none.

**Haptics** play on iOS, on Android, and on the trackpad of a Mac.

**The font** is San Francisco on Apple's systems. Apple does not license it for others, so elsewhere
you get the platform's own until you name a [font of yours](guide/typography) in
`GlassThemeData.fontFamily`.

**The window** decides the layout and not the platform. From 1024 points wide, and wider than tall,
it [shows its tabs in a sidebar](widgets/tab-scaffold), on an iPad and on Linux alike; any other
window has them in a bar at the bottom. [Windows and size classes](guide/environment) has the rest
of the widths.

**The keyboard** works everywhere: Tab, arrows, Escape and Return do on Windows what they do on an
iPad. The shortcut for the sidebar, Control-Command-S, is bound on Apple's systems only.

**Back** is a swipe on every platform, and on Android also the predictive back gesture, which drags
the page or the sheet along with the finger.

## Check it in your app

[Install](guide/install#see-that-it-works) prints once what the device can draw. A page can follow it
through `liquidGlassSupport`, which is part of the renderer package: put `liquid_glass_renderer`
under `dependencies` too, and import it.

```dart
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

Widget verdict(BuildContext context) => ValueListenableBuilder(
  valueListenable: liquidGlassSupport,
  builder: (context, support, _) => Text(switch (support) {
    LiquidGlassAvailableSupport(deviceClass: LiquidGlassDeviceClass.capable) =>
      'Liquid glass',
    LiquidGlassAvailableSupport() => 'Fake glass, for a weak GPU',
    LiquidGlassUnavailableSupport(:final reason) => 'Fake glass: $reason',
    LiquidGlassPendingSupport() => 'Loading',
  }),
);
```
