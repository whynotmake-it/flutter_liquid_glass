import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/src/stage/backdrop.dart';

/// What a demo stands in.
enum DemoFrame(
  final Size size, {
  final EdgeInsets insets = EdgeInsets.zero,

  /// The corners the frame tells its pages the display has, or null where
  /// they are not known.
  final BorderRadius? corners,
}) {
  /// The child centered over the backdrop, at any width from 340 to 1000.
  stage(Size(760, 280)),

  /// A phone's page: compact width, safe areas at the top and bottom, and
  /// the child as the first page of a navigator.
  phone(
    Size(390, 780),
    insets: EdgeInsets.only(top: 18, bottom: 14),
    corners: BorderRadius.all(Radius.circular(48)),
  ),

  /// A wide window of an iPad or a desktop, which the reader resizes with
  /// the browser: the size classes follow its width.
  window(Size(1000, 680)),

  /// The child fills the box and brings its own ground.
  bare(Size(760, 280)),
}

/// One demo of the site: the widget, and how it is staged.
///
/// Every frame has a `GlassScope`, a toaster and a navigator, so the child
/// may show sheets, menus, alerts and toasts and push pages.
@immutable
class const Demo({
  required final Widget child,
  final DemoFrame frame = DemoFrame.stage,

  /// What lies under the child; a [DemoFrame.bare] demo draws none.
  final Backdrop backdrop = Backdrop.page,

  /// The height of the box, on the site and in recordings; the frame's when
  /// null.
  final double? height,

  /// The width of recordings, and the widest the box gets on the site; the
  /// frame's when null.
  final double? width,

  /// Pins the demo to one appearance whatever the reader's theme is.
  final Brightness? brightness,

  /// How many times larger than life the demo is drawn: its box is laid out
  /// at a [zoom]th of its size and magnified, so that a small control fills
  /// the stage.
  final double zoom = 1,

  /// The least width the child is laid out at, in its own points; a box that
  /// leaves less draws it smaller, as it does a phone's page.
  final double narrowest = 340,

  /// The room around the child of a [DemoFrame.stage].
  final EdgeInsets padding = const EdgeInsets.all(24),
}) {
  Size get size => Size(width ?? frame.size.width, height ?? frame.size.height);
}
