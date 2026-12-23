---
title: Install
words: pubspec, pub add, dependency, setup, flutter gpu, impeller, git
---

# Install

Add the packages, turn on Flutter GPU for each platform you ship, and load the shaders before the first frame.

*Recording: The same disc and pill three times over tulips. The first bends the flowers at its edge, the second only blurs them, the third is a plain translucent fill*

The same two widgets with every step done, without Flutter GPU, and without a GlassScope.

Three things have to be in place: the packages, a switch in each platform's folder, and two lines in
`lib/main.dart`. A step you miss does not crash the app. It draws a simpler glass, and the difference
is easy to take for a bug.

## What you need

| | |
| --- | --- |
| Flutter | 3.47.1 or newer. 3.47.0 works too, but its Windows and Linux runners cannot turn on Flutter GPU |
| Dart | 3.13 or newer, which every Flutter above has |
| iOS | 15 or newer, built with an Xcode that has the iOS 27.1 SDK or a later one |
| Android | API 24 or newer |
| macOS | 12 or newer |
| Impeller | On by default everywhere but the web. Skia is not supported |
| To see liquid glass | An iPhone, an Android phone or a desktop. The iOS Simulator draws [fake glass](guide/renderers) with every step done: it blurs what is behind it and does not bend it |

## Add the packages

`apple_liquid_glass` has the widgets and brings `liquid_glass_renderer`, the shaders under them.
`cupertino_ui` and `cupertino_icons` are for `CupertinoIcons`: the widgets draw their own glyphs, and
the samples on this site use these for everything else.

**Take them from Git until the beta is on pub.dev** `flutter pub add apple_liquid_glass` still resolves to `1.0.0-dev.3`, which has the name and none of
the widgets, and `apple_liquid_glass_test` is not on pub.dev at all. Until `1.0.0-beta.1` is
published, take all three from Git, as below.

Add these lines to the `pubspec.yaml` of your app, or of a new one from `flutter create`. Keep what
else is in it, and run `flutter pub get`:

```yaml title="pubspec.yaml"
environment:
  sdk: ^3.13.0

dependencies:
  flutter:
    sdk: flutter
  apple_liquid_glass: ^1.0.0-dev.3
  cupertino_icons: ^1.0.8
  cupertino_ui: ^1.1.6

dev_dependencies:
  flutter_test:
    sdk: flutter
  apple_liquid_glass_test: any

dependency_overrides:
  apple_liquid_glass:
    git:
      url: https://github.com/Tembeon/flutter_liquid_glass.git
      ref: main
      path: packages/apple_liquid_glass
  apple_liquid_glass_test:
    git:
      url: https://github.com/Tembeon/flutter_liquid_glass.git
      ref: main
      path: packages/apple_liquid_glass_test
  liquid_glass_renderer:
    git:
      url: https://github.com/Tembeon/flutter_liquid_glass.git
      ref: main
      path: packages/liquid_glass_renderer
```

They are overrides because the packages ask for each other by version, and pub does not take a
package from Git where another one asks pub.dev for it. Override all of them: with the renderer left
out, pub takes the old one and the widgets do not compile. Put a commit in place of `main`, the same
one three times, to stay on one version: the API may still change before 1.0.

Set `sdk` to `^3.13.0` or higher even if your Flutter is newer. The samples here declare classes with
[primary constructors](guide/first-app#a-word-on-the-syntax), and Dart reads your files in the
language version that line names.

## Turn on Flutter GPU

Liquid glass draws part of its picture through Flutter GPU, which Flutter leaves off. Each platform
folder has a switch of its own. Without it the app runs and draws fake glass.

### iOS and macOS

In `ios/Runner/Info.plist` and `macos/Runner/Info.plist`:

```xml title="Info.plist"
<key>FLTEnableFlutterGPU</key>
<true/>
```

The case matters: `FLTEnableFlutterGpu` is a different key, and nobody reads it.

The package also compiles a few Objective-C files when your app builds, which read the window and
the accessibility settings. They use classes of the iOS 27.1 SDK, so an older Xcode stops at an
unknown type such as `UIVerticalBarBehavior`. The app you build still runs on iOS 15.

### Android

In `android/app/src/main/AndroidManifest.xml`, inside `<application>`:

```xml title="AndroidManifest.xml"
<meta-data
    android:name="io.flutter.embedding.android.EnableFlutterGPU"
    android:value="true" />
```

Full glass also needs Vulkan. On a phone where Impeller falls back to OpenGL ES the app draws fake
glass.

### Windows

In `windows/runner/main.cpp`, right after the project is made:

```cpp title="main.cpp" ins={2}
flutter::DartProject project(L"data");
project.set_enable_flutter_gpu(true);
```

On Windows on Arm, point `JAVA_HOME` at an ARM64 JDK before you build.

### Linux

In `linux/runner/my_application.cc`, right after the project is made:

```cpp title="my_application.cc" ins={2}
g_autoptr(FlDartProject) project = fl_dart_project_new();
fl_dart_project_set_enable_flutter_gpu(project, TRUE);
```

In a virtual machine under Parallels, start the app with `LIBGL_ALWAYS_SOFTWARE=1`, or some of the
glass is missing.

### Web

Nothing to turn on. The web has no Impeller, so the app draws fake glass there.

**For one run** `flutter run --enable-flutter-gpu` turns it on for that run on every platform, without a change to
the project.

## Load the shaders before the first frame

Two lines of `lib/main.dart` are left: `precacheGlass` before `runApp`, and one `GlassScope` above
your app's navigator. This is a whole file for a new app, with your first page in place of
`HomePage`. [Your first app](guide/first-app) starts from it and explains every line, and
[an app you already have](guide/existing-app) keeps its `MaterialApp`.

```dart title="lib/main.dart" {6,14}
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheGlass();
  runApp(const MyApp());
}

class const MyApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF34C759),
    builder: (context, child) => GlassScope(child: child!),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    home: const HomePage(),
  );
}
```

Without the wait the app starts a little sooner, and its first glass is fake for a frame or two until
the shaders are in. The [scope](guide/scope) gives every widget below it the theme, the
accessibility settings and the renderer.

`precacheGlass(warmUp: true)` also draws each kind of glass once out of sight. That costs an
offscreen frame on every launch, and saves a hitch the first time a mid-range Android phone meets a
kind of glass after the app was installed.

## See that it works

`precacheGlass` gives back what the device can draw, and the reason when that is not liquid glass.
Print it in `main`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint(switch (await precacheGlass()) {
    LiquidGlassAvailableSupport(deviceClass: LiquidGlassDeviceClass.capable) =>
      'Liquid glass',
    LiquidGlassAvailableSupport(:final deviceClass) =>
      'Fake glass, for a weak GPU: ${deviceClass.name}',
    LiquidGlassUnavailableSupport(:final reason) => 'Fake glass: $reason',
    LiquidGlassPendingSupport() => 'The shaders are still loading',
  });
  runApp(const MyApp());
}
```

The second line is what the iOS Simulator prints, with `appleBeforeA13`: its GPU passes for an old
one.

## When something looks wrong

| What you see | What is missing |
| --- | --- |
| Glass blurs what is behind it and never bends it, and the log has an error "while loading liquid glass shaders" | Flutter GPU is off in this platform's folder, or the app was not rebuilt after you turned it on |
| The same, with nothing in the log | The device: the iOS Simulator, an iPhone or iPad before the A13, OpenGL ES on Android, or the web. `GlassScope` picks fake glass there by itself |
| Buttons and bars are plain fills with no blur | No `GlassScope` above them. A page pushed on a navigator that stands above the scope has none either |
| "showGlassToast found no GlassToaster." | A `GlassToaster` under the scope and above the navigator |
| Icons are boxes with a cross | `cupertino_icons` is not in your `pubspec.yaml` |
| `GlassScope` is undefined after `pub add` | The package came from pub.dev. Take it [from Git](#add-the-packages) |
| Errors at `class const` | `environment: sdk:` is below `^3.13.0` |
| Errors inside `package:apple_liquid_glass` as it compiles | Only that package is from Git. Override `liquid_glass_renderer` as well |
| "version solving failed", with "from hosted is required" or "from git is forbidden" | A package from Git stands under `dependencies` and not under `dependency_overrides` |

## Leave the Liquid Glass slider out

iOS 27 has a slider in its settings for how clear glass is, and the package follows it. UIKit does
not declare a way to read it, so the package looks up symbols that Apple has not made public. App
Review has let them through so far, and may stop doing so. This leaves them out of your build:

```yaml title="pubspec.yaml"
hooks:
  user_defines:
    apple_liquid_glass:
      liquid_glass_slider: false
```

Your glass then looks as it does with the slider at Clear, wherever the user puts it.

## Next

[Build a small app](guide/first-app) step by step, or
[add glass to one you have](guide/existing-app). What each platform draws is in
[Platforms](guide/platforms). Your tests run with a plain `flutter test`, as
[Testing an app](testing/overview) shows. Only a test that draws liquid glass needs two flags, and
[Goldens](testing/goldens#pick-the-glass) has them.
