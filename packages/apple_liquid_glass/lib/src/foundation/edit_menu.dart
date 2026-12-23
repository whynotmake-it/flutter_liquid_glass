import 'package:apple_liquid_glass/src/foundation/platform_silent.dart'
    if (dart.library.ffi) 'package:apple_liquid_glass/src/foundation/platform_native.dart';
import 'package:apple_liquid_glass/src/foundation/traits.dart';
import 'package:flutter/widgets.dart';

/// An action of the platform's own edit menu.
final class const SystemEditMenuItem({
  /// What the action does: the platform names Cut, Copy, Paste and Select
  /// All in its own words.
  required final ContextMenuButtonType type,

  /// The title the menu shows where the platform has no words of its own
  /// for [type].
  required final String label,

  /// Runs the action.
  required final VoidCallback onPressed,
}) {
  /// An action of [type], titled [label] where the platform has no title
  /// of its own for it, that [onPressed] runs.
  this;
}

/// The platform's own edit menu where Flutter shows none: UIKit's over a
/// read-only field, Android's floating text toolbar, and the context menu of
/// macOS, Windows and Linux.
abstract interface class SystemEditMenu() {
  /// The menu of the platform the app runs on, or [debugInstance] when a
  /// test set one.
  static SystemEditMenu get instance => debugInstance ?? _platform;

  static final SystemEditMenu _platform = createSystemEditMenu();

  /// The menu [instance] gives in this package's tests.
  @visibleForTesting
  static SystemEditMenu? debugInstance;

  /// A platform without a menu of its own the package shows.
  static const SystemEditMenu none = _NoSystemEditMenu();

  /// Whether the menu can show: only on the thread the platform's windows
  /// live on, where Flutter runs Dart unless the app turned that off.
  bool get canShow;

  /// Shows [items], in order: UIKit's menu and Android's toolbar over
  /// [rect], a desktop's menu at [anchor], both in the logical pixels of a view
  /// [devicePixelRatio] device pixels to the logical one; [onClosed] runs
  /// when the platform closes the menu on its own, after the item chosen
  /// ran. A menu shown before is closed as [SystemEditMenuSession.close]
  /// closes it. Null where it cannot show.
  SystemEditMenuSession? show({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
    required VoidCallback onClosed,
  });
}

/// A menu [SystemEditMenu.show] put up.
abstract interface class SystemEditMenuSession() {
  /// Moves the menu over [rect] or to [anchor] and gives it [items]; a
  /// desktop's menu stays where it opened with the items it opened with, as
  /// the platform's own do.
  void update({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
  });

  /// Takes the menu down; [SystemEditMenu.show]'s `onClosed` does not run.
  /// Not from inside `onClosed`: Android cleans the toolbar up after it.
  void close();
}

final class const _NoSystemEditMenu() implements SystemEditMenu {
  @override
  bool get canShow => false;

  @override
  SystemEditMenuSession? show({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
    required VoidCallback onClosed,
  }) => null;
}

/// The edit menu of a text input drawn by the platform itself: UIKit's,
/// which Flutter shows on iOS for an input that takes text
/// (`SystemContextMenu`), and [SystemEditMenu]'s for the rest: UIKit's over
/// a read-only one, Android's floating text toolbar and the desktops' context
/// menus. Where none can show it shows nothing.
class const PlatformEditMenu.editableText({
  /// The input whose selection the menu points at.
  required final EditableTextState editableTextState,

  /// The actions, in order; null shows the input's own items. One without an
  /// action is left out, as the system menus show no disabled item.
  final List<ContextMenuButtonItem>? buttonItems,
  super.key,
}) extends StatefulWidget {
  /// The platform's edit menu of [editableTextState], with [buttonItems] or,
  /// when null, the input's own items.
  this;

  /// Whether the platform's edit menu can show in [context].
  static bool isSupported(BuildContext context) =>
      SystemContextMenu.isSupported(context) || SystemEditMenu.instance.canShow;

  /// Whether the platform's edit menu can show for [editableTextState].
  static bool isShownFor(EditableTextState editableTextState) =>
      SystemContextMenu.isSupportedByField(editableTextState) ||
      SystemEditMenu.instance.canShow;

  @override
  State<PlatformEditMenu> createState() => _PlatformEditMenuState();
}

class _PlatformEditMenuState() extends State<PlatformEditMenu> {
  SystemEditMenuSession? _session;

  @override
  void dispose() {
    _session?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editable = widget.editableTextState;
    final buttons = widget.buttonItems;
    if (SystemContextMenu.isSupportedByField(editable)) {
      return SystemContextMenu.editableText(
        editableTextState: editable,
        items: buttons == null
            ? null
            : [
                for (final item in buttons)
                  if (_uikitItemOf(item) case final system?) system,
              ],
      );
    }
    final menu = SystemEditMenu.instance;
    if (!menu.canShow) return const SizedBox.shrink();
    final labels = WidgetsLocalizations.of(context);
    final items = [
      for (final item in buttons ?? editable.contextMenuButtonItems)
        if ((item.onPressed, item.label ?? _labelOf(item.type, labels)) case (
          final pressed?,
          final label?,
        ))
          SystemEditMenuItem(type: item.type, label: label, onPressed: pressed),
    ];
    final rect = _selectionRectOf(editable);
    final anchor = editable.contextMenuAnchors.primaryAnchor;
    final devicePixelRatio = GlassTraits.of(context).viewPixelRatio;
    final session = _session;
    if (session != null) {
      session.update(
        rect: rect,
        anchor: anchor,
        devicePixelRatio: devicePixelRatio,
        items: items,
      );
    } else {
      _session = menu.show(
        rect: rect,
        anchor: anchor,
        devicePixelRatio: devicePixelRatio,
        items: items,
        onClosed: () => editable.hideToolbar(false),
      );
    }
    return const SizedBox.shrink();
  }

  static Rect _selectionRectOf(EditableTextState editable) {
    final (:startGlyphHeight, :endGlyphHeight) = editable.getGlyphHeights();
    return TextSelectionToolbarAnchors.getSelectionRect(
      editable.renderEditable,
      startGlyphHeight,
      endGlyphHeight,
      editable.renderEditable.getEndpointsForSelection(
        editable.textEditingValue.selection,
      ),
    );
  }

  static String? _labelOf(
    ContextMenuButtonType type,
    WidgetsLocalizations labels,
  ) => switch (type) {
    ContextMenuButtonType.cut => labels.cutButtonLabel,
    ContextMenuButtonType.copy => labels.copyButtonLabel,
    ContextMenuButtonType.paste => labels.pasteButtonLabel,
    ContextMenuButtonType.selectAll => labels.selectAllButtonLabel,
    ContextMenuButtonType.lookUp => labels.lookUpButtonLabel,
    ContextMenuButtonType.searchWeb => labels.searchWebButtonLabel,
    ContextMenuButtonType.share => labels.shareButtonLabel,
    _ => null,
  };

  static IOSSystemContextMenuItem? _uikitItemOf(ContextMenuButtonItem item) {
    final pressed = item.onPressed;
    if (pressed == null) return null;
    return switch (item.type) {
      ContextMenuButtonType.cut => const IOSSystemContextMenuItemCut(),
      ContextMenuButtonType.copy => const IOSSystemContextMenuItemCopy(),
      ContextMenuButtonType.paste => const IOSSystemContextMenuItemPaste(),
      ContextMenuButtonType.selectAll =>
        const IOSSystemContextMenuItemSelectAll(),
      ContextMenuButtonType.lookUp => const IOSSystemContextMenuItemLookUp(),
      ContextMenuButtonType.searchWeb =>
        const IOSSystemContextMenuItemSearchWeb(),
      ContextMenuButtonType.share => const IOSSystemContextMenuItemShare(),
      ContextMenuButtonType.liveTextInput =>
        const IOSSystemContextMenuItemLiveText(),
      _ => switch (item.label) {
        final label? => IOSSystemContextMenuItemCustom(
          title: label,
          onPressed: pressed,
        ),
        null => null,
      },
    };
  }
}
