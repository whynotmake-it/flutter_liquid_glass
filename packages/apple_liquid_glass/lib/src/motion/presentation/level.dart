import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Where a presentation goes.
///
/// UIKit: the presenting view controller. Flutter: the navigator of
/// `Navigator.of(context, rootNavigator: ...)`.
enum PresentationLevel() {
  /// The outermost navigator in the same view, inside the nearest
  /// [PresentationContext]: over every bar and tab of the app, as UIKit
  /// presents menus, alerts, popovers and sheets.
  window,

  /// The nearest navigator: a page among the pages of its stack.
  page,
}

/// Marks a subtree that presentations from inside it stay within, such as
/// an embedded device frame or a split view's column: a window
/// presentation goes to the outermost navigator inside the context, so the
/// context holds a [Navigator] of its own.
///
/// A `PresentationPortal` inside the context shows on the nearest overlay,
/// the context's navigator's unless another navigator inside the context
/// stands between: Flutter's [OverlayPortal] reaches only the nearest and
/// the root overlay.
///
/// UIKit: `definesPresentationContext`.
///
/// See also:
///
///  * [PresentationLevel], where a presentation goes.
///  * `showPresentation`, which pushes on the navigator found.
class const PresentationContext({required super.child, super.key})
    extends InheritedWidget {
  /// Bounds the presentations from inside [child].
  this;

  @override
  bool updateShouldNotify(PresentationContext oldWidget) => false;
}

/// The navigator a presentation from [context] at [level] is pushed on, or
/// null when there is none.
@internal
NavigatorState? presentationNavigatorOf(
  BuildContext context, {
  PresentationLevel level = PresentationLevel.window,
}) {
  final nearest = Navigator.maybeOf(context);
  if (nearest == null || level == PresentationLevel.page) return nearest;
  final view = View.maybeOf(context);
  final bound = context
      .getElementForInheritedWidgetOfExactType<PresentationContext>();
  var found = nearest;
  while (true) {
    final outer = found.context.findAncestorStateOfType<NavigatorState>();
    if (outer == null) return found;
    if (View.maybeOf(outer.context) != view) return found;
    final outerBound = outer.context
        .getElementForInheritedWidgetOfExactType<PresentationContext>();
    if (bound != null && outerBound != bound) return found;
    found = outer;
  }
}

/// Where the overlay child of a window presentation from [context] shows:
/// on the root overlay, or on the nearest one when a [PresentationContext]
/// bounds [context] below the root overlay.
@internal
OverlayChildLocation presentationOverlayLocationOf(BuildContext context) {
  final bound = context
      .getElementForInheritedWidgetOfExactType<PresentationContext>();
  if (bound == null) return OverlayChildLocation.rootOverlay;
  final root = Overlay.maybeOf(context, rootOverlay: true);
  final rootBound = root?.context
      .getElementForInheritedWidgetOfExactType<PresentationContext>();
  return rootBound == bound
      ? OverlayChildLocation.rootOverlay
      : OverlayChildLocation.nearestOverlay;
}
