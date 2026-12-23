import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:flutter/widgets.dart';

/// The edit menu of a text input, drawn by the platform: UIKit's own, which
/// Flutter shows on iOS (`SystemContextMenu`), so Paste asks nothing and the
/// system's actions come with it, and which the package shows over a
/// read-only input from a responder of its own; on Android the floating text
/// toolbar a `TextView` shows, which names Cut, Copy, Paste and Select All in
/// the system's words; on macOS, Windows and Linux the context menu a
/// secondary click opens where it clicked, GTK's naming its entry's actions in
/// its own words.
///
/// UIKit: `UIEditMenuInteraction`, the menu a text input shows. Android:
/// `ActionMode.TYPE_FLOATING`. AppKit: `NSMenu`. Win32: `TrackPopupMenuEx`.
/// GTK: `GtkMenu`. Flutter: `SystemContextMenu`, given to a
/// `contextMenuBuilder`.
///
/// ```dart
/// GlassTextField(
///   contextMenuBuilder: (context, editableTextState) =>
///       GlassEditMenu.editableText(
///         editableTextState: editableTextState,
///         buttonItems: [
///           ...editableTextState.contextMenuButtonItems,
///           ContextMenuButtonItem(label: 'Define', onPressed: define),
///         ],
///       ),
/// )
/// ```
///
/// The package draws no edit menu of its own: where the system's cannot
/// show (on iOS before 16, and on the web, which keeps the browser's own)
/// nothing does. AppKit's and Win32's menus run a
/// loop of their own inside the call that opens them, and Dart's frames go
/// on in it; on macOS its timers and platform messages wait for the menu to
/// close.
///
/// See also:
///
///  * `GlassTextField`, which takes it as its context menu.
///  * [SystemContextMenu], Flutter's menu it shows.
class const GlassEditMenu.editableText({
  /// The input whose selection the menu points at.
  required final EditableTextState editableTextState,

  /// The actions, in order: on iOS Cut, Copy, Paste, Select All, Look Up,
  /// Search Web, Share and Live Text as the system's own (over a read-only
  /// input Cut, Copy, Paste and Select All, the others by their labels), on
  /// Android the first four in the system's words and the others by their
  /// labels, and any other with a label as an item of the app's; one without
  /// an action is left out, as the system menus show no disabled item.
  ///
  /// Null shows the input's own items.
  final List<ContextMenuButtonItem>? buttonItems,
  super.key,
}) extends StatelessWidget {
  /// The edit menu of [editableTextState], with [buttonItems] or, when
  /// null, the input's own items.
  this;

  /// Whether the system's edit menu can show for [editableTextState].
  static bool isShownFor(EditableTextState editableTextState) =>
      PlatformEditMenu.isShownFor(editableTextState);

  @override
  Widget build(BuildContext context) => PlatformEditMenu.editableText(
    editableTextState: editableTextState,
    buttonItems: buttonItems,
  );
}
