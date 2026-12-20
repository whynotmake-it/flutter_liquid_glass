import 'dart:ffi';

import 'package:apple_liquid_glass/src/foundation/edit_menu_modal.dart';
import 'package:apple_liquid_glass/src/foundation/kernel32.g.dart';
import 'package:apple_liquid_glass/src/foundation/user32.g.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/painting.dart';

/// Windows' context menu, as an edit control shows it on a right click:
/// `TrackPopupMenuEx` on the app's window, which runs its own loop until the
/// menu closes.
final class WindowsEditMenu() extends ModalEditMenu {
  /// The menu of the window that runs on the calling thread.
  this;

  // A menu belongs to the thread of the window it opens over; Flutter runs
  // Dart on that thread unless the app turned that off. The runner shows
  // its window only once the first frame is drawn, so a hidden one counts.
  late final bool _onWindowThread = _windowsOfThread().any != null;

  @override
  bool get canShow => _onWindowThread;

  @override
  int open(Offset anchor, double devicePixelRatio, List<String> titles) {
    final active = GetActiveWindow();
    final window = active == nullptr ? _windowsOfThread().visible : active;
    if (window == null) return -1;
    return using((arena) {
      final viewClass = 'FLUTTERVIEW'.toNativeUtf16(allocator: arena);
      final view = FindWindowExW(window, nullptr, viewClass.cast(), nullptr);
      final at = arena<tagPOINT>()
        ..ref.x = (anchor.dx * devicePixelRatio).round()
        ..ref.y = (anchor.dy * devicePixelRatio).round();
      ClientToScreen(view == nullptr ? window : view, at);
      final menu = CreatePopupMenu();
      if (menu == nullptr) return -1;
      for (final (i, title) in titles.indexed) {
        // A menu reads & as the mark of the letter its key chooses.
        final shown = title.replaceAll('&', '&&');
        AppendMenuW(
          menu,
          MF_STRING,
          i + 1,
          shown.toNativeUtf16(allocator: arena).cast(),
        );
      }
      SetForegroundWindow(window);
      final chosen = TrackPopupMenuEx(
        menu,
        TPM_RETURNCMD | TPM_RIGHTBUTTON | TPM_NONOTIFY,
        at.ref.x,
        at.ref.y,
        window,
        nullptr,
      );
      PostMessageW(window, WM_NULL, 0, 0);
      DestroyMenu(menu);
      return chosen - 1;
    });
  }

  @override
  void cancel() => EndMenu();

  static Pointer<HWND__>? _any;
  static Pointer<HWND__>? _visible;

  // The first top-level window of the calling thread, and its first visible
  // one; null where it has none.
  static ({Pointer<HWND__>? any, Pointer<HWND__>? visible}) _windowsOfThread() {
    _any = null;
    _visible = null;
    final visit =
        NativeCallable<Int Function(Pointer<HWND__>, LongLong)>.isolateLocal(
          _visit,
          exceptionalReturn: 0,
        );
    try {
      EnumThreadWindows(GetCurrentThreadId(), visit.nativeFunction, 0);
    } finally {
      visit.close();
    }
    return (any: _any, visible: _visible);
  }

  static int _visit(Pointer<HWND__> window, int _) {
    _any ??= window;
    if (IsWindowVisible(window) == 0) return 1;
    _visible = window;
    return 0;
  }
}
