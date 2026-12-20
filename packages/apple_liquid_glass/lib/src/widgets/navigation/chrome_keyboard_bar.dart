import 'package:apple_liquid_glass/src/foundation/keyboard.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_content_scroll.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_page_scaffold.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_safe_area_bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/keyboard_seat.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A bar of the app's own that rides on the software keyboard at the bottom
/// of its content, such as a message composer or a toolbar of its own: the
/// content keeps clear of the bar and of the keyboard under it.
///
/// UIKit: a view constrained to the `keyboardLayoutGuide`. SwiftUI:
/// `safeAreaInset(edge: .bottom)`, which keyboard avoidance lifts.
/// Flutter: a `Scaffold`'s `bottomNavigationBar` above a keyboard, which
/// follows the view insets.
///
/// ```dart
/// GlassPageScaffold(
///   navigationBar: const GlassNavigationBar(title: Text('Messages')),
///   resizeToAvoidBottomInset: false,
///   child: GlassKeyboardBar(
///     bar: const MessageComposer(),
///     child: GlassContentScroll(
///       keyboardDismissBehavior: GlassKeyboardDismissBehavior.interactive,
///       child: ListView(children: const [Text('Hello')]),
///     ),
///   ),
/// )
/// ```
///
/// The bar takes the content's width, lays out as tall as it is, and stands
/// [gap] above the keyboard in its box, or on the bottom safe area where
/// that stands higher, as it does with no keyboard: the media query's
/// bottom padding as it is without a keyboard, which Flutter takes out of
/// it ([MediaQueryData.viewPadding]). While the keyboard moves as UIKit
/// announces it, the bar heads where the keyboard comes to rest, on the
/// keyboard's own spring as a sheet was measured on it; where nothing
/// announces the keyboard (Android, a test without a
/// platform) and while a finger drags it down ([GlassKeyboardDismissRegion]),
/// the bar follows the keyboard's height in each frame
/// ([GlassKeyboard.heightOf]).
///
/// In each frame the content's bottom media query padding and the page's
/// scroll edge reach the bar's top, so a list scrolls clear of the bar; the
/// keyboard leaves the content's view insets, and what rides on the
/// keyboard inside the content sees none ([GlassKeyboard.heightOf] is
/// zero). The bar reads after the content.
///
/// In a [GlassPageScaffold], set `resizeToAvoidBottomInset` to false: a page
/// that ends its content at the keyboard follows the keyboard's height in
/// each frame, and the bar then stands [gap] above the page's end.
///
/// See also:
///
///  * [GlassSafeAreaBar], a bar of an app at an edge of the page.
///  * [GlassPageScaffold], the page it stands in.
///  * [GlassKeyboardDismissRegion], where a finger drags the keyboard away.
class const GlassKeyboardBar({
  /// The bar.
  required final Widget bar,

  /// The content, usually a [GlassContentScroll].
  required final Widget child,

  /// The space between the keyboard and the bar; 8 points by default.
  ///
  /// Measured: the space iOS 27 leaves between a tab bar's search field and the
  /// keyboard (search tab bar passport, "Spec").
  final double gap = 8,
  super.key,
}) extends StatelessWidget {
  /// Puts [bar] on the keyboard over [child].
  this;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final clear = media.viewInsets.copyWith(bottom: 0);
    final padding = media.padding.bottom;
    return KeyboardSeat(
      gap: gap,
      rest: media.bottomPaddingWithoutKeyboard,
      bar: Semantics(
        container: true,
        sortKey: const OrdinalSortKey(2),
        child: GlassKeyboardInsets(
          data: media.removePadding(removeTop: true, removeBottom: true),
          height: 0,
          restHeight: 0,
          child: bar,
        ),
      ),
      content: (context, room) => clearOfBar(
        context,
        edge: AxisDirection.down,
        height: room - padding,
        media: media.copyWith(viewInsets: clear),
        child: GlassKeyboardInsets(
          height: 0,
          restHeight: 0,
          child: Semantics(
            container: true,
            sortKey: const OrdinalSortKey(1),
            child: child,
          ),
        ),
      ),
    );
  }
}
