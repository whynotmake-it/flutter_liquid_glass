---
title: Overview
words: license, beta, version, requirements
---

# Overview

What the packages are, how they stack, which part to use for what, and what your app needs to draw liquid glass.

`apple_liquid_glass` is iOS 27 for Flutter: the controls, bars, menus and sheets, drawn in glass that
bends what lies behind it. Its sizes and springs are measured on an iPhone and held by tests.

It runs on iOS, Android, macOS, Windows and Linux. The same widgets draw a [simpler glass](guide/renderers)
on the web, on Android phones without Vulkan and on iPhones older than the 11. It is a beta that installs from
Git, for Flutter 3.47.1 or newer, under the Apache License 2.0.

*Recording: A page about Lake Louise. A finger drags the lens of a segmented control from Shore to Pass, and the lake bends in the card of glass around it. A menu unfolds from a button in the bar and folds back*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const LakePage({super.key}) extends StatefulWidget {
  @override
  State<LakePage> createState() => _LakePageState();
}

enum Walk(final String title, final String note) {
  shore('Shore', '4 km along the water, flat all the way.'),
  ridge('Ridge', '11 km, with 640 m of climbing.'),
  pass('Pass', '19 km. Start before seven.'),
}

class _LakePageState() extends State<LakePage> {
  var _walk = Walk.shore;
  var _saved = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      trailing: [
        GlassBarButton(
          icon: Icon(
            _saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
          ),
          semanticLabel: 'Save',
          onPressed: () => setState(() => _saved = !_saved),
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          menuChildren: [
            GlassMenuItem(
              title: 'Share',
              icon: const Icon(CupertinoIcons.share),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Open in Maps',
              icon: const Icon(CupertinoIcons.map),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Report a problem',
              icon: const Icon(CupertinoIcons.exclamationmark_bubble),
              onPressed: () {},
            ),
          ],
        ),
      ],
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Photo.alpine.image, fit: BoxFit.cover),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            minimum: const EdgeInsets.all(16),
            child: GlassSurface(
              role: GlassRole.panel,
              shape: const LiquidRoundedSuperellipse(radius: 34),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    const Text(
                      'Lake Louise',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    GlassSegmentedControl<Walk>(
                      groupValue: _walk,
                      onChanged: (walk) => setState(() => _walk = walk),
                      segments: [
                        for (final walk in Walk.values)
                          GlassSegment(value: walk, label: Text(walk.title)),
                      ],
                    ),
                    Text(_walk.note),
                    GlassButton.prominent(
                      onPressed: () {},
                      child: const Text('Start walking'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

The page in the recording is a hundred lines of ordinary widgets, and none of them is about shaders or animation.

## The packages

| Package | What it is | You need it |
| --- | --- | --- |
| `apple_liquid_glass` | The widgets, and the motion, gestures and theme they are made of | For an app |
| `liquid_glass_renderer` | Glass as a drawing: shapes, blur, refraction, light. No controls, no animation, no iOS conventions beyond the look | On its own, for glass in an app with a design of its own. `apple_liquid_glass` brings it along |
| `apple_liquid_glass_test` | Actions and matchers for tests: flip a switch, swipe a row, wait for a spring | In `dev_dependencies` |

## How they stack

Each layer is built from the public parts of the ones under it. When a widget stops short of what you
want, you go one layer down and keep everything else.

| Layer | What it gives you | Go here when |
| --- | --- | --- |
| **Widgets** | `GlassButton`, `GlassTabScaffold`, `showGlassSheet` and the rest, themed by one `GlassThemeData` | You want what iOS has. [Start with Button](widgets/button) |
| **Raw cores** | A control's gestures, motion, keyboard and accessibility with no look: `RawGlassSwitch` and its kin call your builder with where the thumb is | It should work like iOS and look like nothing on it. [Raw controls](widgets/raw) |
| **Surfaces** | `GlassSurface`, a body of glass that lifts, stretches and glows under a finger, and containers where bodies flow into each other | You build a control iOS does not have. [GlassSurface](glass/surface) |
| **Motion** | Springs that keep their speed, one clock, input regions, layouts that animate. Flutter only, no glass | Something of yours should move the way the rest does. [Motion](motion/overview) |
| **Renderer** | `LiquidGlassLayer`, `LiquidGlass` and their settings | You want the material and no part of iOS. [Renderer](renderer/overview) |

One import, `package:apple_liquid_glass/apple_liquid_glass.dart`, has what an app needs from all of
them. None of its names clash with Material, Cupertino or go_router, so it can stand beside any of
them in one file.

Before you go down a layer, look at [Four levels of customization](guide/customization): most
changes of look are a style.

## What it needs

- **Flutter 3.47.1 or newer**, which brings Dart 3.13.
- **Impeller**, the engine Flutter draws with. It is the default on every platform but the web. Skia,
  the older one, is not supported.
- **Flutter GPU**, the way into Impeller that the glass needs and that Flutter leaves off. One line for
  each platform turns it on, and without it you get the simpler glass. It is the easiest step to miss.
- **A real device to look at.** An iPhone, an Android phone or a desktop will do. The iOS Simulator
  shows the simpler glass.

[Install](guide/install) has the lines, and [Platforms](guide/platforms) has what each system
draws and what it cannot do.

Glass costs time on the GPU in every frame, since it reads what is behind it. The package shares
those reads between all the glass on a screen, but a page made of nothing but glass is still slow on
a cheap phone. [Keeping it fast](guide/performance) has the numbers and the habits.

## Where it stands

It is a beta. Everything on this site is built and tested, and what you see in a recording is the code
beside it. The API may still change before 1.0, so stay on one version until you choose to move.

The version on this site is not on pub.dev yet. An older `apple_liquid_glass` is, without these widgets, so
`flutter pub add` brings the wrong one: [Install](guide/install) has the lines for Git. All packages are
under the [Apache License 2.0](https://github.com/Tembeon/flutter_liquid_glass/blob/main/LICENSE). The
[changelog](https://github.com/Tembeon/flutter_liquid_glass/blob/main/packages/apple_liquid_glass/CHANGELOG.md)
lists what changed.

## Where to go next

- **Start a new app.** [Install](guide/install) the package, then
  [build a greenhouse app](guide/first-app) in six steps.
- **Add glass to an app you have.** [One scope in the builder](guide/existing-app), then a page at
  a time.
- **Move from Cupertino.** [Each widget](guide/from-cupertino), its counterpart and what changes.
- **Let an agent do it.** [Skills and plain text](guide/agents) for Claude Code, Codex and Cursor.
- **Look around first.** [Greenhouse](gallery/greenhouse) is one screen with most of the package in
  it, and the [glass lab](renderer/lab) lets you turn every knob of the material.
