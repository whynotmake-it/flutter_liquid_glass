## 1.0.0-beta.1

> Note: This release has breaking changes.

The first release of the widgets: iOS 27 Liquid Glass controls, bars and
presentations, moving by motion measured on iOS, on iOS, Android, macOS,
Windows and Linux, with fake glass on the web.

### Breaking changes

- `package:apple_liquid_glass/apple_liquid_glass.dart` no longer exports
  all of `liquid_glass_renderer`, only the renderer's names its own API
  takes, such as the shapes. Import
  `package:liquid_glass_renderer/liquid_glass_renderer.dart` for the
  renderer's widgets, or build glass with `GlassSurface`, which follows the
  app's renderer.
- Built on the `liquid_glass_renderer` beta; requires Flutter 3.47 and
  Dart 3.13.

### New

- **Scope and renderers:** `GlassScope` gives the app its theme, traits and
  renderer; `AdaptiveGlassRenderer` draws liquid glass where the device
  draws it well and fake glass elsewhere, `FlatGlassRenderer` no glass.
  `GlassScope` reads the accessibility settings Flutter does not report
  (Reduce Transparency, Show Borders, Prefer Cross-Fade Transitions, the
  Liquid Glass slider) and plays the system's haptics, through FFI.
- **Controls:** buttons, switches, sliders, steppers, segmented controls,
  page controls, text fields and views with the system's edit menu and a
  loupe, search fields, inset grouped lists with swipe actions, date and
  time pickers, wheels, progress and activity indicators, refresh control.
- **Bars and navigation:** `GlassTabScaffold` (a tab bar, a sidebar on an
  iPad, a tab's list beside its pages), `GlassPageScaffold`,
  `GlassNavigationBar`, `GlassToolbar`, `GlassPageRoute` with zoom from a
  source, `GlassSplitView`, search in a bar or a tab. A page that hides the
  tab bar can turn its glass into a line of the page's own, such as a chat's
  message field and send button (`GlassTabBar.maybeSlotOf`): the tabs become
  the field and the circle beside them the button.
- **Presentations:** menus and context menus, alerts, action sheets,
  sheets with detents, popovers, full-screen covers and toasts. Menus,
  sheets and pages grow out of their source and follow it as it moves.
- **Glass of your own:** `GlassSurface`, in any shape Flutter or a path draws
  (`outline`), `GlassContainer` and `GlassIsland` (glass that merges, splits
  and flies between places), also between containers that take turns in one
  place (`GlassContainer.slot`) and on the body of a control
  (`GlassIsland.live`), and uncovers content that stays in its place
  (`carriesChild: false`), the `Raw*` cores in `raw.dart` and the motion laws
  in `motion_laws.dart`.
- **Motion** (`motion.dart`), what every widget moves by: springs that
  keep their velocity when interrupted, `MotionValue`, `withSpring`,
  gestures as pure logic in `InputRegion`, `Matched` geometry, and the
  presentations. `VisibleTickerMode` stops an endless animation while it is
  off the screen, and a value that creeps along a line, such as a timer's
  progress, asks for a frame only once it has moved far enough to show.
- **Hints in a debug build** (`debugWarnWastedFrames`): a drag that builds
  the whole page in every frame, and a motion that runs where no one sees
  it, are printed once, with what to change.
- **Theming:** `GlassThemeData` with a `GlassTextTheme`, a
  `GlassColorScheme` and a `*Style` per widget, `GlassColors` and
  `GlassDynamicColor`. `GlassTraitsOverride` makes a page and its bars light
  or dark, and a bar's style takes a `brightness` of its own.
- Agent skills (`dart run skills@ get`): building an app, and motion.

## 1.0.0-dev.3

 - **FIX**(deps): restore the Dart SDK upper bound (#272).

    pub.dev rejects published packages without an upper SDK bound, which
    broke the release dry run after #264. Cap at the next major version.

 - **FIX**(deps): loosen sdk constraint to support modern dart versions (#264).

## 1.0.0-dev.2

 - Update a dependency to the latest release.

## 1.0.0-dev.1

- Require `liquid_glass_renderer` 1.0.0-dev.1 for the refined iOS 27 color
  transfer, glint, merged-shape seams, and additive FakeGlass highlights.
  No widget API changes.

## 1.0.0-dev.0

- Adopt the redesigned `liquid_glass_renderer` 1.0 prerelease API and Flutter
  3.47 rendering pipeline.

## 0.2.0-dev.4

 - Update a dependency to the latest release.

## 0.2.0-dev.3

 - Update a dependency to the latest release.

## 0.2.0-dev.2

 - Update a dependency to the latest release.

## 0.2.0-dev.1

 - Upgraded liquid_glass_renderer to 0.2.0-dev.1

## 0.1.0-dev.27

 - Update a dependency to the latest release.

## 0.1.0-dev.26

 - Update a dependency to the latest release.

## 0.1.0-dev.25

 - Update a dependency to the latest release.

## 0.1.0-dev.24

 - Update a dependency to the latest release.

## 0.1.0-dev.23

 - Update a dependency to the latest release.

## 0.1.0-dev.22

 - Update a dependency to the latest release.

## 0.1.0-dev.21

 - Update a dependency to the latest release.

## 0.1.0-dev.20

 - Update a dependency to the latest release.

## 0.1.0-dev.19

 - Update a dependency to the latest release.

## 0.1.0-dev.18

 - Update a dependency to the latest release.

## 0.1.0-dev.17

 - Update a dependency to the latest release.

## 0.1.0-dev.16

 - Update a dependency to the latest release.

## 0.1.0-dev.15

 - Update a dependency to the latest release.

## 0.1.0-dev.14

 - Update a dependency to the latest release.

## 0.1.0-dev.13

 - Update a dependency to the latest release.

## 0.1.0-dev.12

 - Update a dependency to the latest release.

## 0.1.0-dev.11

 - Update a dependency to the latest release.

## 0.1.0-dev.10

 - Update a dependency to the latest release.

## 0.1.0-dev.9

 - Update a dependency to the latest release.

## 0.1.0-dev.8

 - Update a dependency to the latest release.

## 0.1.0-dev.7

 - Update a dependency to the latest release.

## 0.1.0-dev.6

 - Update a dependency to the latest release.

## 0.1.0-dev.5

 - Update a dependency to the latest release.

## 0.1.0-dev.4

 - Update a dependency to the latest release.

## 0.1.0-dev.3

 - Update a dependency to the latest release.

## 0.1.0-dev.2

 - Update a dependency to the latest release.

## 0.1.0-dev.1

 - **FEAT**: add initial version for apple_liquid_glass.

## 0.1.0

- feat: initial commit 🎉
