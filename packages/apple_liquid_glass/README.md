# apple_liquid_glass

iOS 27 Liquid Glass for Flutter: controls, bars, menus and sheets of glass
that bends what is behind it and moves the way it does on an iPhone.

![Greenhouse on two phones. By day a held button fills a leaf of glass with water, a pill grows into a card and its switch turns the page to night. At night a lens is dragged between modes, a menu opens into a submenu and a sheet grows out of its button](doc/readme/greenhouse.webp)

This is one screen of the [example app](example), built from the package's
public widgets. [See how it is made](example/lib/greenhouse/greenhouse_page.dart).

## Controls

![A board of controls in use: a date picker turns to the next month, buttons swell under a finger, a switch and a slider lift into lenses, a segmented control is dragged, a search field is typed in, a stepper counts and a progress bar fills](doc/readme/controls.webp)

Touch a switch and its thumb lifts into a lens. Pull a button and it stretches
after your finger. There are also wheels, lists, text fields, page controls,
pull to refresh and more, [each on a page of its own](example/lib/components)
in the example app.

## Bars, menus and sheets

![Three phones. A large title collapses as photos scroll under a glass tab bar, and the tab bar's lens is dragged to another tab. A menu unfolds from a bar button into a submenu, then an alert asks about deleting a photo. A sheet grows out of its button, is pulled to full height and thrown back down](doc/readme/screens.webp)

Menus unfold from the button you press, and sheets grow out of theirs and
return into it. See the [tab bar](example/lib/components/tab_bar_page.dart),
[navigation bar](example/lib/components/navigation_bar_page.dart),
[menu](example/lib/components/menu_page.dart),
[sheet](example/lib/components/sheet_page.dart),
[popover](example/lib/components/popover_page.dart),
[alert](example/lib/components/alert_page.dart) and
[toast](example/lib/components/toast_page.dart).

## One app, every window

![A window is stretched from the width of a phone to that of an iPad and back: its tab bar turns into a sidebar and the page lays itself out anew](doc/readme/window.webp)

The same tabs are a bar on a phone and a sidebar in a wide window. A
[split view](example/lib/components/split_view_page.dart) folds its two
columns into one the same way.

## Make it your own

![A slider, a switch, a segmented control and a button, each as iOS draws it, restyled, redrawn in part and built from scratch, and all of them work the same way](doc/readme/levels.webp)

Change the colors and shapes, redraw one part, or keep only the behavior and
draw everything yourself. The gestures, the motion and the accessibility stay.

![A board of custom controls: a wheel of hours colored like the sky, a watering timer whose pills flow into one, a lamp for a switch, a delete button that fills while held, a tube of water for a progress bar, a tab bar with a color for each season and a drop of glass pulled off another](doc/readme/looks.webp)

Everything on this board is made from the package's own parts, in 80 to 140
lines each: [pick one](example/lib/looks) and start from it.

## Moves like iOS

Sizes and springs are measured on an iPhone 16 Pro with iOS 27 and held by
tests. Motion never blocks a finger: catch a sheet while it closes and it
follows you from where it is. The springs, gestures and layouts under the
widgets are public too, so [your own controls](example/lib/motion) can move
the same way.

## Three ways to draw

![The same card and button three times: in liquid glass, in fake glass and flat](doc/readme/renderers.webp)

Liquid glass bends and blurs what is behind it, and costs the GPU some time in
every frame. Fake glass only blurs and costs less. Flat draws no glass at all.
An app can switch between them while it runs, or let the package step down by
itself when iOS asks apps to save resources.

## Accessible

The controls work with screen readers and the keyboard, follow the text size
and move less under Reduce Motion. Reduce Transparency and Increase Contrast
change the glass as they do on iOS.

## Get started

1. Run `flutter pub add apple_liquid_glass`. It needs Flutter 3.47 or newer.
2. Turn on Flutter GPU, which Flutter leaves off: one line for each platform,
   [listed here](../liquid_glass_renderer/README.md#requirements). Without it
   you get fake glass.
3. Copy from [`example/lib/main.dart`](example/lib/main.dart), a whole app in
   one short file: tabs, a list, a switch, a sheet and a toast.

The documentation is in the package too. `dart run apple_liquid_glass:docs`
searches and prints it in a terminal, for the version you have.

Working with an AI agent? The package brings [skills](skills) that teach it
these widgets and to look them up there: run
`dart run skills@ get --agent claude --all` in your app, or name your own agent.

## Status

This is a beta: everything here is built and tested, but the API may still
change before 1.0. What to know today:

- The package reads the Liquid Glass slider of iOS 27 through symbols UIKit
  does not declare. App Review has not rejected them so far, but it may; an
  app can [leave them out](lib/src/foundation/traits.dart).
- Below iOS 16 a text field has no edit menu of its own.
- On Flutter 3.47, a glass container in a row aligned by baseline can assert
  in debug builds. [Flutter 3.48 fixed it](https://github.com/flutter/flutter/issues/189723).
- To build on Windows on Arm, point `JAVA_HOME` at an ARM64 JDK.
- In a Linux virtual machine under Parallels, start the app with
  `LIBGL_ALWAYS_SOFTWARE=1`, or some glass is missing.

Where a widget departs from iOS, its API docs say so.

## License

Apache 2.0, see [LICENSE](LICENSE).
