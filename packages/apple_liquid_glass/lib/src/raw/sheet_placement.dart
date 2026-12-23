part of 'sheet.dart';

/// How a sheet sizes in a window regular in width and height on a tablet,
/// as an iPad's is; on a phone, the iPhone Duo included, both sizings are
/// the page sheet.
///
/// UIKit: `UIModalPresentationStyle.pageSheet` and `.formSheet`. SwiftUI:
/// `presentationSizing(.page)` and `.form`.
enum GlassSheetSizing() {
  /// The sheet with its detents (UIKit's page sheet): across the window on
  /// a phone and in a narrow window, clear of the window's edges and 936
  /// points wide in a tablet's wider window.
  page,

  /// A card centered in the window, sized by the screen, that slides up from
  /// below it (UIKit's form sheet, the style of a view controller UIKit
  /// presents without one set).
  ///
  /// With a detent other than the large one, in a tablet's window regular
  /// across and down, it is a column the card's width that floats on the
  /// window's bottom safe area at its detents, where [GlassSheetPlacement] puts
  /// it.
  form,
}

/// Where a form sheet with detents stands in a tablet's regular window.
///
/// UIKit: `UISheetPresentationController.preferredPlacement`. SwiftUI:
/// `presentationPlacement(_:)`.
///
/// On a phone and in a narrow window every sheet hangs across the bottom and
/// the placement does nothing; in a wide one a form sheet with detents stands
/// 25 points in from the window's leading or trailing side, or in its middle.
///
/// Measured on the iOS 27.2 simulator, on an iPad Pro 11 inch (sheets passport,
/// "Laws").
enum GlassSheetPlacement() {
  /// The system's choice: the middle.
  automatic,

  /// 25 points in from the window's leading side.
  leading,

  /// In the middle of the window.
  center,

  /// 25 points in from the window's trailing side.
  trailing,
}

/// Where a sheet shown at [context] stands, asking for [sizing], over a
/// keyboard [keyboard] tall; a sheet [detented] below the large detent
/// asking for the form sizing stands at [placement] in a tablet's regular
/// window, as wide as [formSize] or UIKit's form sheet.
SheetStance _stanceAt(
  BuildContext context, {
  GlassSheetSizing sizing = GlassSheetSizing.page,
  GlassSheetPlacement placement = GlassSheetPlacement.automatic,
  bool detented = false,
  double keyboard = 0,
  Size? formSize,
}) {
  final window = MediaQuery.sizeOf(context);
  final padding = MediaQuery.paddingOf(context);
  final environment = GlassEnvironment.of(context);
  if (detented &&
      sizing == GlassSheetSizing.form &&
      environment.formFactor != GlassFormFactor.phone &&
      environment.isRegularWidth &&
      environment.isRegularHeight) {
    final width = math.min(
      (formSize ?? SheetStance.formSize(_screenOf(context))).width,
      window.width - padding.horizontal,
    );
    const margin = SheetLayout.detachedWindowMargin;
    final leading = padding.left + margin;
    final trailing = window.width - padding.right - margin - width;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final left = switch (placement) {
      GlassSheetPlacement.leading => rtl ? trailing : leading,
      GlassSheetPlacement.trailing => rtl ? leading : trailing,
      GlassSheetPlacement.automatic ||
      GlassSheetPlacement.center => (window.width - width) / 2,
    };
    return FloatingSheetStance(
      Rect.fromLTRB(
        left,
        padding.top,
        left + width,
        window.height - padding.bottom,
      ),
    );
  }
  return SheetStance.of(
    window: window,
    padding: padding,
    viewPadding: MediaQuery.viewPaddingOf(context),
    regularWidth: environment.isRegularWidth,
    regularHeight: environment.isRegularHeight,
    phone: environment.formFactor == GlassFormFactor.phone,
    form: sizing == GlassSheetSizing.form,
    screen: _screenOf(context),
    keyboard: keyboard,
    cardSize: formSize,
  );
}

// The screen's longer side in points: the display's, else the window's.
double _screenOf(BuildContext context) {
  final display = View.maybeOf(context)?.display;
  final ratio = display?.devicePixelRatio ?? 0;
  return ratio > 0
      ? (display!.size / ratio).longestSide
      : MediaQuery.sizeOf(context).longestSide;
}

/// The media a sheet's content lays out in: the sheet's [size] where it
/// stands apart from the window's width (null keeps the window's), the safe
/// area [padding] and [viewPadding] the sheet leaves its content, and a
/// compact width where [compactWidth] says so, as a form sheet's content
/// has. Of the window's insets the content sees the part [keyboard] of the
/// keyboard that covers the sheet's bottom, in the sheet's own points, as
/// its bottom view inset ([GlassKeyboard.heightOf]), so content that
/// resizes by the view insets ends above it, and the keyboard the platform
/// reports coming to rest [restKeyboard] over it ([GlassKeyboard.of]).
Widget _sheetMedia(
  MediaQueryData media, {
  required EdgeInsets padding,
  required double keyboard,
  required double restKeyboard,
  required Widget child,
  Size? size,
  EdgeInsets viewPadding = EdgeInsets.zero,
  bool compactWidth = false,
}) => GlassKeyboardInsets(
  data: media.copyWith(
    size: size ?? media.size,
    padding: padding,
    viewPadding: viewPadding,
    viewInsets: EdgeInsets.zero,
  ),
  height: keyboard,
  restHeight: restKeyboard,
  child: GlassEnvironmentOverride(
    horizontalSizeClass: compactWidth ? GlassSizeClass.compact : null,
    child: child,
  ),
);
