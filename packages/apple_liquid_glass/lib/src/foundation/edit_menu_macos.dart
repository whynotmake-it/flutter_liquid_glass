import 'dart:ffi';

import 'package:apple_liquid_glass/src/foundation/edit_menu_modal.dart';
import 'package:apple_liquid_glass/src/foundation/platform.g.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/painting.dart';

/// The context menu macOS shows on a secondary click: an `NSMenu` popped up
/// over the key window's Flutter view (src/macos/glass_edit_menu.m), which
/// tracks the pointer in a loop of its own until it closes.
final class MacEditMenu() extends ModalEditMenu {
  /// The menu of the app's key window.
  this;

  // AppKit's menus live on the main thread, where Flutter runs Dart unless
  // the app turned that off.
  late final bool _onMainThread = glass_is_main_thread() != 0;

  @override
  bool get canShow => _onMainThread;

  @override
  int open(Offset anchor, double devicePixelRatio, List<String> titles) =>
      using((arena) {
        final list = arena<Pointer<Char>>(titles.length);
        for (final (i, title) in titles.indexed) {
          list[i] = title.toNativeUtf8(allocator: arena).cast();
        }
        return glass_edit_menu_open(anchor.dx, anchor.dy, list, titles.length);
      });

  @override
  void cancel() => glass_edit_menu_cancel();
}
