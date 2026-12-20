import 'dart:ffi';

import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:apple_liquid_glass/src/foundation/platform.g.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/widgets.dart';
import 'package:objective_c/objective_c.dart' as objc;

/// UIKit's edit menu over text no input holds, a read-only field's, where
/// Flutter's `SystemContextMenu` shows none: a `UIEditMenuInteraction` on a
/// view of its own laid over the Flutter view (src/ios/glass_edit_menu.m).
/// That view is the first responder while the menu shows, so Cut, Copy,
/// Paste, Delete and Select All are the system's own items; the others are
/// the app's, titled by their labels. iOS 16 brought the interaction.
final class IOSEditMenu(final Pointer<Void> Function() _flutterView)
    implements SystemEditMenu {
  /// The menu over the Flutter view the given lookup finds; none shows
  /// where it finds none.
  this;

  // UIKit's views live on the main thread, where Flutter runs Dart unless
  // the app turned that off.
  late final bool _available =
      glass_is_main_thread() != 0 && glass_edit_menu_available() != 0;

  _InteractionSession? _shown;

  @override
  bool get canShow => _available;

  @override
  SystemEditMenuSession? show({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
    required VoidCallback onClosed,
  }) {
    if (!canShow) return null;
    _shown?.close();
    _shown = null;
    final session = _InteractionSession(this, items, onClosed);
    final number = objc.autoReleasePool(() {
      final view = _flutterView();
      if (view == nullptr) return 0;
      return _withItems(
        items,
        (titles, commands) => glass_edit_menu_present(
          view,
          rect.left,
          rect.top,
          rect.width,
          rect.height,
          titles,
          commands,
          items.length,
          ObjCBlock_ffiVoid_Int64.listener(session._told),
        ),
      );
    });
    if (number == 0) return null;
    session._number = number;
    return _shown = session;
  }
}

final class _InteractionSession(
  final IOSEditMenu _menu,
  var List<SystemEditMenuItem> _items,
  final VoidCallback _onClosed,
) implements SystemEditMenuSession {
  int _number = 0;
  bool _done = false;

  void _told(int index) {
    if (_done) return;
    if (index >= 0) {
      if (index < _items.length) _items[index].onPressed();
      return;
    }
    _finish();
    _onClosed();
  }

  void _finish() {
    _done = true;
    if (identical(_menu._shown, this)) _menu._shown = null;
  }

  @override
  void update({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
  }) {
    if (_done) return;
    _items = items;
    _withItems(
      items,
      (titles, commands) => glass_edit_menu_move(
        _number,
        rect.left,
        rect.top,
        rect.width,
        rect.height,
        titles,
        commands,
        items.length,
      ),
    );
  }

  @override
  void close() {
    if (_done) return;
    _finish();
    glass_edit_menu_dismiss(_number);
  }
}

T _withItems<T>(
  List<SystemEditMenuItem> items,
  T Function(Pointer<Pointer<Char>> titles, Pointer<Int64> commands) call,
) => using((arena) {
  final titles = arena<Pointer<Char>>(items.length);
  final commands = arena<Int64>(items.length);
  for (final (i, item) in items.indexed) {
    titles[i] = item.label.toNativeUtf8(allocator: arena).cast();
    commands[i] = _commandOf(item.type).value;
  }
  return call(titles, commands);
});

GlassNativeEditCommand _commandOf(ContextMenuButtonType type) => switch (type) {
  ContextMenuButtonType.cut => GlassNativeEditCommand.GlassNativeEditCommandCut,
  ContextMenuButtonType.copy =>
    GlassNativeEditCommand.GlassNativeEditCommandCopy,
  ContextMenuButtonType.paste =>
    GlassNativeEditCommand.GlassNativeEditCommandPaste,
  ContextMenuButtonType.delete =>
    GlassNativeEditCommand.GlassNativeEditCommandDelete,
  ContextMenuButtonType.selectAll =>
    GlassNativeEditCommand.GlassNativeEditCommandSelectAll,
  _ => GlassNativeEditCommand.GlassNativeEditCommandNone,
};
