import 'dart:async';

import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:flutter/widgets.dart';

/// A context menu the platform runs in a loop of its own until it closes:
/// AppKit's and Win32's.
///
/// Dart waits on the call that opens the menu while its loop runs. Flutter's
/// frames go on inside that loop, nested on the waiting call; timers,
/// microtasks queued outside a frame and platform messages wait for it to
/// return. So the menu opens from a timer of its own, never inside the build
/// that asked for it, and a frame inside the loop can only close it.
abstract base class ModalEditMenu() implements SystemEditMenu {
  /// A menu that shows nothing yet.
  this;

  _ModalSession? _shown;

  /// Opens the menu of [titles] at [anchor], in the logical pixels of the
  /// app's view [devicePixelRatio] device pixels to the logical one, and
  /// returns the index of the title chosen, or -1 once the menu closed with
  /// none.
  @protected
  int open(Offset anchor, double devicePixelRatio, List<String> titles);

  /// Ends the loop [open] runs, from a frame inside it.
  @protected
  void cancel();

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
    final session = _ModalSession(
      this,
      anchor,
      devicePixelRatio,
      items,
      onClosed,
    );
    _shown = session;
    Timer.run(session._run);
    return session;
  }
}

final class _ModalSession(
  final ModalEditMenu _menu,
  var Offset _anchor,
  var double _devicePixelRatio,
  var List<SystemEditMenuItem> _items,
  final VoidCallback _onClosed,
) implements SystemEditMenuSession {
  bool _done = false;
  bool _open = false;

  void _run() {
    if (_done) return;
    final items = _items;
    _open = true;
    final chosen = _menu.open(_anchor, _devicePixelRatio, [
      for (final item in items) item.label,
    ]);
    _open = false;
    if (_done) return;
    if (chosen >= 0 && chosen < items.length) items[chosen].onPressed();
    if (_done) return;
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
    if (_done || _open) return;
    _anchor = anchor;
    _devicePixelRatio = devicePixelRatio;
    _items = items;
  }

  @override
  void close() {
    if (_done) return;
    _finish();
    if (_open) _menu.cancel();
  }
}
