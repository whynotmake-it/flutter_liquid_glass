import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A window of an iPhone, an iPhone Duo or an iPad as iOS 27.2 reports it to
/// an app, in points: its size, its safe area, the display it lies on and
/// the display's pixel ratio. [apply] lays a test's view out as the window.
///
/// The widgets lay out on these values: size classes from the window and
/// the display, the Duo's bar column from a safe area on one side, a fold
/// from the view's display features. They lay out as on iOS only in a test
/// that runs as iOS, with a `TargetPlatformVariant.only(TargetPlatform.iOS)`
/// variant: on flutter_test's default platform the Duo's one-sided safe
/// area is padding, not a column.
///
/// ```dart
/// testWidgets(
///   'the composer on the inner display',
///   variant: TargetPlatformVariant.only(TargetPlatform.iOS),
///   (tester) async {
///     GlassTestWindows.duoInnerClassic.apply(tester);
///     await tester.pumpWidget(const GlassTestApp(home: ComposerPage()));
///     expect(find.text('Send'), findsOneWidget);
///   },
/// );
/// ```
///
/// A test that means a size without a safe area names it:
/// `GlassTestWindow('402 x 874', size: Size(402, 874))`.
///
/// See also:
///
///  * [GlassTestWindows], the windows iOS gives an app, one row each.
@immutable
final class const GlassTestWindow(
  /// What a test calls the window, such as `iPhone portrait`.
  final String name, {

  /// The window's size, in points.
  required final Size size,

  /// The window's safe area, in points, which [apply] sets as both the
  /// view's padding and its view padding.
  final EdgeInsets padding = EdgeInsets.zero,

  Size? display,

  /// The device pixels of a point.
  final double devicePixelRatio = 3,

  /// The view's display features, in points, such as a fold.
  final List<DisplayFeature> displayFeatures = const [],
}) {
  /// Creates a window called [name]; without a [display], the window fills
  /// its display.
  this : display = display ?? size;

  /// The size of the display the window lies on, in points.
  final Size display;

  /// Lays the view of [tester] and its display out as this window: the
  /// view's size, pixel ratio, padding, view padding and display features,
  /// and the display's size and pixel ratio. They reset at the test's end.
  void apply(WidgetTester tester) {
    final ratio = devicePixelRatio;
    final insets = FakeViewPadding(
      left: padding.left * ratio,
      top: padding.top * ratio,
      right: padding.right * ratio,
      bottom: padding.bottom * ratio,
    );
    tester.view
      ..devicePixelRatio = ratio
      ..physicalSize = size * ratio
      ..padding = insets
      ..viewPadding = insets
      ..displayFeatures = displayFeatures;
    tester.view.display
      ..devicePixelRatio = ratio
      ..size = display * ratio;
    addTearDown(tester.view.reset);
    addTearDown(tester.view.display.reset);
  }

  @override
  bool operator ==(Object other) =>
      other is GlassTestWindow &&
      other.name == name &&
      other.size == size &&
      other.padding == padding &&
      other.display == display &&
      other.devicePixelRatio == devicePixelRatio &&
      listEquals(other.displayFeatures, displayFeatures);

  @override
  int get hashCode => Object.hash(
    name,
    size,
    padding,
    display,
    devicePixelRatio,
    Object.hashAll(displayFeatures),
  );

  @override
  String toString() => name;
}

/// The windows iOS 27.2 gives an app on an iPhone, an iPhone Duo and an
/// iPad, as [GlassTestWindow]s, one row each: the device in each
/// orientation, and an iPad's narrowest and widest app windows.
///
/// A Duo's display comes twice. UIKit gives an app whose
/// `GlassScope.barColumnBehavior` shows the bar column a window with the
/// column's safe area at its side ([duoCover], [duoInner]), and an app on
/// the default, no column, a classic window with the camera's inset on top
/// ([duoCoverClassic], [duoInnerClassic]). A test's scope must agree with
/// the window it applies, or it lays out a window the app never gets.
///
/// The windows are the measured ones; the list does not follow new
/// devices.
abstract final class GlassTestWindows() {
  /// An iPhone in portrait: an iPhone 16 Pro.
  static const iPhone = GlassTestWindow(
    'iPhone portrait',
    size: Size(402, 874),
    padding: EdgeInsets.only(top: 62, bottom: 34),
  );

  /// [iPhone] in landscape.
  static const iPhoneLandscape = GlassTestWindow(
    'iPhone landscape',
    size: Size(874, 402),
    padding: EdgeInsets.only(left: 62, right: 62, bottom: 21),
  );

  /// The widest iPhone in landscape: an iPhone 16 Pro Max.
  static const iPhoneProMaxLandscape = GlassTestWindow(
    'iPhone Pro Max landscape',
    size: Size(956, 440),
    padding: EdgeInsets.only(left: 62, right: 62, bottom: 21),
  );

  /// The Duo's cover display for an app that shows the bar column, at the
  /// trailing side.
  static const duoCover = GlassTestWindow(
    'Duo cover',
    size: Size(466, 678),
    padding: EdgeInsets.only(right: 84, bottom: 34),
  );

  /// The Duo's cover display for an app without the bar column.
  static const duoCoverClassic = GlassTestWindow(
    'Duo cover, classic',
    size: Size(466, 678),
    padding: EdgeInsets.only(top: 82, bottom: 34),
  );

  /// The Duo's cover display in landscape with its camera on the left, for
  /// an app that shows the bar column, which moves to the left.
  static const duoCoverLandscapeCameraLeft = GlassTestWindow(
    'Duo cover landscape, camera on the left',
    size: Size(678, 466),
    padding: EdgeInsets.only(left: 84, bottom: 34),
  );

  /// The Duo's inner display, unfolded flat, for an app that shows the bar
  /// column.
  static const duoInner = GlassTestWindow(
    'Duo inner',
    size: Size(951, 669),
    padding: EdgeInsets.only(right: 84, bottom: 34),
  );

  /// The Duo's inner display, unfolded flat, for an app without the bar
  /// column.
  static const duoInnerClassic = GlassTestWindow(
    'Duo inner, classic',
    size: Size(951, 669),
    padding: EdgeInsets.only(top: 82, bottom: 34),
  );

  /// The Duo's inner display in portrait.
  static const duoInnerPortrait = GlassTestWindow(
    'Duo inner portrait',
    size: Size(669, 951),
    padding: EdgeInsets.only(top: 82, bottom: 34),
  );

  /// [duoInner] half open as a book: the crease is a band 40 points wide
  /// across the display, centered at 475.5.
  ///
  /// The band is where the app's scope puts the crease on a device, from
  /// UIKit; Flutter's engine itself does not report it.
  static const duoInnerHalfOpen = GlassTestWindow(
    'Duo inner, half open',
    size: Size(951, 669),
    padding: EdgeInsets.only(right: 84, bottom: 34),
    displayFeatures: [
      DisplayFeature(
        bounds: Rect.fromLTWH(455.5, 0, 40, 669),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ],
  );

  static const _iPadPro13 = Size(1032, 1376);

  /// A 13 inch iPad Pro in landscape, the app full screen.
  static const iPadFull = GlassTestWindow(
    'iPad Pro 13 landscape',
    size: Size(1376, 1032),
    padding: EdgeInsets.only(top: 24, bottom: 20),
    devicePixelRatio: 2,
    display: _iPadPro13,
  );

  /// An 11 inch iPad Pro in portrait, the app full screen.
  static const iPadPro11 = GlassTestWindow(
    'iPad Pro 11 portrait',
    size: Size(834, 1210),
    padding: EdgeInsets.only(top: 32, bottom: 20),
    devicePixelRatio: 2,
  );

  /// The smallest window an app gets on [iPadFull]'s display.
  static const iPadWindowSmallest = GlassTestWindow(
    'iPad window 375 x 486',
    size: Size(375, 486),
    padding: EdgeInsets.only(top: 24, bottom: 20),
    devicePixelRatio: 2,
    display: _iPadPro13,
  );

  /// The widest window on [iPadFull]'s display that is still compact in
  /// width.
  static const iPadWindowCompactWidest = GlassTestWindow(
    'iPad window 667 wide',
    size: Size(667, 700),
    padding: EdgeInsets.only(top: 24, bottom: 20),
    devicePixelRatio: 2,
    display: _iPadPro13,
  );

  /// A window on [iPadFull]'s display that is regular in width and short.
  static const iPadWindowShortRegular = GlassTestWindow(
    'iPad window 915 x 486',
    size: Size(915, 486),
    padding: EdgeInsets.only(top: 24, bottom: 20),
    devicePixelRatio: 2,
    display: _iPadPro13,
  );

  /// Every window above, in the order they are listed.
  static const all = [
    iPhone,
    iPhoneLandscape,
    iPhoneProMaxLandscape,
    duoCover,
    duoCoverClassic,
    duoCoverLandscapeCameraLeft,
    duoInner,
    duoInnerClassic,
    duoInnerPortrait,
    duoInnerHalfOpen,
    iPadFull,
    iPadPro11,
    iPadWindowSmallest,
    iPadWindowCompactWidest,
    iPadWindowShortRegular,
  ];
}
