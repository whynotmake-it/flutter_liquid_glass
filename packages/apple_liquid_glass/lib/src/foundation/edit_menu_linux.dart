import 'dart:async';
import 'dart:ffi';

import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:apple_liquid_glass/src/foundation/gtk.g.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/widgets.dart';

/// The context menu a GTK entry shows on a right click: a `GtkMenu` popped up
/// at the point clicked in the app's window.
///
/// GTK's menu does not hold the caller: [show] returns at once, and the menu
/// tells its items' activations and its close by signals.
final class LinuxEditMenu() implements SystemEditMenu {
  /// The menu of the app's active window.
  this;

  // GTK's widgets live on the thread that owns its main context, where
  // Flutter runs Dart unless the app turned that off.
  late final bool _ownsMainContext =
      g_main_context_is_owner(g_main_context_default()) != 0;

  _GtkMenuSession? _shown;

  @override
  bool get canShow => _ownsMainContext;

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
    final session = _GtkMenuSession.open(this, anchor, items, onClosed);
    _shown = session;
    return session;
  }
}

final class _GtkMenuSession._(
  final LinuxEditMenu _owner,
  final int _serial,
  final Pointer<GtkWidget> _menu,
  final List<SystemEditMenuItem> _items,
  final VoidCallback _onClosed,
) implements SystemEditMenuSession {
  bool _done = false;

  static _GtkMenuSession? open(
    LinuxEditMenu owner,
    Offset anchor,
    List<SystemEditMenuItem> items,
    VoidCallback onClosed,
  ) => using((arena) {
    final window = _activeWindow();
    if (window == null) return null;
    final view = gtk_bin_get_child(window.cast());
    final placed = view == nullptr ? window : view;
    final surface = gtk_widget_get_window(placed);
    if (surface == nullptr) return null;
    final allocation = arena<cairo_rectangle_int>();
    gtk_widget_get_allocation(placed, allocation);
    final ownSurface = gtk_widget_get_has_window(placed) != 0;
    final at = arena<cairo_rectangle_int>()
      ..ref.x = (ownSurface ? 0 : allocation.ref.x) + anchor.dx.round()
      ..ref.y = (ownSurface ? 0 : allocation.ref.y) + anchor.dy.round()
      ..ref.width = 1
      ..ref.height = 1;
    final serial = ++_serials;
    final menu = gtk_menu_new();
    for (final (i, item) in items.indexed) {
      final widget = switch (_gtkWords[item.type]) {
        final words? => gtk_menu_item_new_with_mnemonic(
          g_dgettext(
            _gtkDomain.cast(),
            words.toNativeUtf8(allocator: arena).cast(),
          ),
        ),
        null => gtk_menu_item_new_with_label(
          item.label.toNativeUtf8(allocator: arena).cast(),
        ),
      };
      _connect(widget, 'activate', serial, i + 1, arena);
      gtk_menu_shell_append(menu.cast(), widget);
      gtk_widget_show(widget);
    }
    _connect(menu, 'deactivate', serial, 0, arena);
    gtk_menu_attach_to_widget(menu.cast(), window, nullptr);
    final session = _GtkMenuSession._(owner, serial, menu, items, onClosed);
    _shown[serial] = session;
    gtk_menu_popup_at_rect(
      menu.cast(),
      surface,
      at,
      GdkGravity.GDK_GRAVITY_SOUTH_EAST,
      GdkGravity.GDK_GRAVITY_NORTH_WEST,
      nullptr,
    );
    return session;
  });

  /// The words a GTK entry's own menu titles these actions with, in GTK's
  /// translations.
  static const _gtkWords = {
    ContextMenuButtonType.cut: 'Cu_t',
    ContextMenuButtonType.copy: '_Copy',
    ContextMenuButtonType.paste: '_Paste',
    ContextMenuButtonType.delete: '_Delete',
    ContextMenuButtonType.selectAll: 'Select _All',
  };

  static final _gtkDomain = 'gtk30'.toNativeUtf8();

  static int _serials = 0;

  static final _shown = <int, _GtkMenuSession>{};

  // One listener for every menu's signals, never closed: a closed listener
  // drops the signals still on their way. Its data holds the menu's serial
  // over the item's place, counted from 1, or 0 for the menu's close.
  static final _signal =
      NativeCallable<Void Function(Pointer<Void>, Pointer<Void>)>.listener(
        _received,
      );

  static void _connect(
    Pointer<GtkWidget> widget,
    String signal,
    int serial,
    int place,
    Allocator arena,
  ) {
    g_signal_connect_data(
      widget.cast(),
      signal.toNativeUtf8(allocator: arena).cast(),
      _signal.nativeFunction.cast(),
      Pointer.fromAddress(serial << 8 | place),
      nullptr,
      GConnectFlags.G_CONNECT_DEFAULT,
    );
  }

  static void _received(Pointer<Void> _, Pointer<Void> data) {
    final session = _shown[data.address >> 8];
    if (session == null || session._done) return;
    final place = data.address & 0xff;
    if (place == 0) {
      // GTK closes the menu before it activates the item chosen, and the
      // activation is on its way already: the close waits for it.
      Timer.run(session._closedBySystem);
    } else if (place <= session._items.length) {
      session._items[place - 1].onPressed();
    }
  }

  // The active toplevel window, or the first visible one.
  static Pointer<GtkWidget>? _activeWindow() {
    final list = gtk_window_list_toplevels();
    Pointer<GtkWidget>? visible;
    Pointer<GtkWidget>? active;
    for (var node = list; node != nullptr; node = node.ref.next) {
      final window = node.ref.data.cast<GtkWidget>();
      if (gtk_widget_get_visible(window) == 0) continue;
      visible ??= window;
      if (gtk_window_is_active(window.cast()) != 0) active ??= window;
    }
    g_list_free(list);
    return active ?? visible;
  }

  void _closedBySystem() {
    if (_done) return;
    _finish();
    _onClosed();
  }

  void _finish() {
    _done = true;
    _shown.remove(_serial);
    if (identical(_owner._shown, this)) _owner._shown = null;
    gtk_widget_destroy(_menu);
  }

  @override
  void update({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
  }) {}

  @override
  void close() {
    if (_done) return;
    _finish();
  }
}
