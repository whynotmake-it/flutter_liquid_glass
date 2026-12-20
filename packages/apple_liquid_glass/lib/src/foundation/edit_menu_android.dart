import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/src/foundation/android.g.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:flutter/widgets.dart' hide View;
import 'package:jni/jni.dart';
import 'package:jni_flutter/jni_flutter.dart';

/// Android's floating text toolbar, as a TextView shows it.
///
/// The toolbar starts from a view of its own laid over the selection inside
/// the FlutterView, a transparent one that takes no touch and that
/// accessibility skips: the window gives a plain `ActionMode.Callback` the
/// bounds of the view that started it as the content the toolbar stands by,
/// so it stands by the selection, as a TextView's `Callback2` places it.
final class AndroidEditMenu() implements SystemEditMenu {
  /// The toolbar of the activity the app's view lies in.
  this;

  // Flutter runs Dart on Android's main thread unless the app turned that
  // off; the toolbar's views and its callbacks live on that thread.
  late final bool _onMainThread = Looper.mainLooper?.isCurrentThread ?? false;

  // Android shows one floating toolbar a window: starting one finishes the
  // one before, which must not read as the system closing it.
  _ToolbarSession? _shown;

  @override
  bool get canShow => _onMainThread;

  @override
  SystemEditMenuSession? show({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
    required VoidCallback onClosed,
  }) {
    final engine = PlatformDispatcher.instance.engineId;
    if (!canShow || engine == null) return null;
    _shown?.close();
    _shown = null;
    final activity = androidActivity(engine)?.as(
      Activity.type,
      releaseOriginal: true,
    );
    if (activity == null) return null;
    try {
      final window = activity.window;
      final flutterView = _flutterViewUnder(window?.decorView);
      window?.release();
      if (flutterView == null) return null;
      return _shown = _ToolbarSession.start(
        context: activity.as(Context.type),
        flutterView: flutterView,
        rect: rect,
        devicePixelRatio: devicePixelRatio,
        items: items,
        onClosed: onClosed,
      );
    } finally {
      activity.release();
    }
  }

  static final _flutterViewClass = JClass.forName(
    'io/flutter/embedding/android/FlutterView',
  );

  // The first FlutterView in [root]'s tree, depth first; the views passed
  // over are released.
  static ViewGroup? _flutterViewUnder(View? root) {
    if (root == null) return null;
    if (root.isInstanceOf(_flutterViewClass)) {
      return root.as(ViewGroup.type, releaseOriginal: true);
    }
    if (root.isA(ViewGroup.type)) {
      final group = root.as(ViewGroup.type, releaseOriginal: true);
      try {
        for (var i = 0; i < group.childCount; i++) {
          if (_flutterViewUnder(group.getChildAt(i)) case final found?) {
            return found;
          }
        }
      } finally {
        group.release();
      }
      return null;
    }
    root.release();
    return null;
  }
}

final class _ToolbarSession._(
  final ViewGroup _flutterView,
  final View _helper,
  var List<SystemEditMenuItem> _items,
) implements SystemEditMenuSession {
  static _ToolbarSession? start({
    required Context context,
    required ViewGroup flutterView,
    required Rect rect,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
    required VoidCallback onClosed,
  }) {
    final helper = View(context);
    context.release();
    helper.importantForAccessibility =
        View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS;
    final session = _ToolbarSession._(flutterView, helper, items);
    final layout = ViewGroup$LayoutParams.new$2(1, 1);
    flutterView.addView$1(helper, layout);
    layout.release();
    session._place(rect, devicePixelRatio);
    session._callback = ActionMode$Callback.implement(
      $ActionMode$Callback(
        onCreateActionMode: (mode, menu) {
          mode?.release();
          menu?.release();
          return true;
        },
        onPrepareActionMode: (mode, menu) {
          mode?.release();
          if (menu == null) return false;
          session._fill(menu);
          menu.release();
          return true;
        },
        onActionItemClicked: (mode, item) {
          mode?.release();
          if (item == null) return false;
          final index = item.getItemId();
          item.release();
          if (index < 0 || index >= session._items.length) return false;
          session._items[index].onPressed();
          return true;
        },
        onDestroyActionMode: (mode) {
          mode?.release();
          session._mode?.release();
          session._mode = null;
          if (!session._closed) onClosed();
        },
      ),
    );
    session._mode = helper.startActionMode$1(
      session._callback,
      ActionMode.TYPE_FLOATING,
    );
    if (session._mode != null) return session;
    session.close();
    return null;
  }

  ActionMode$Callback? _callback;
  ActionMode? _mode;
  bool _closed = false;

  // Lays the helper view over [rect], in the FlutterView's pixels, at once
  // and for the FlutterView's next layout.
  void _place(Rect rect, double devicePixelRatio) {
    final left = (rect.left * devicePixelRatio).floor();
    final top = (rect.top * devicePixelRatio).floor();
    final width = math.max(1, (rect.right * devicePixelRatio).ceil() - left);
    final height = math.max(1, (rect.bottom * devicePixelRatio).ceil() - top);
    if (_helper.layoutParams case final layout?) {
      layout.width = width;
      layout.height = height;
      _helper.layoutParams = layout;
      layout.release();
    }
    _helper.layout(0, 0, width, height);
    _helper.x = left.toDouble();
    _helper.y = top.toDouble();
  }

  void _fill(Menu menu) {
    menu.clear();
    for (final (index, item) in _items.indexed) {
      final added = switch (_titleOf(item.type)) {
        final title? => menu.add$1(Menu.NONE, index, index, title),
        null => menu.add$2(
          Menu.NONE,
          index,
          index,
          item.label.toJString().as(CharSequence.type, releaseOriginal: true),
        ),
      };
      added?.release();
    }
  }

  static int? _titleOf(ContextMenuButtonType type) => switch (type) {
    ContextMenuButtonType.cut => R$string.cut,
    ContextMenuButtonType.copy => R$string.copy,
    ContextMenuButtonType.paste => R$string.paste,
    ContextMenuButtonType.selectAll => R$string.selectAll,
    _ => null,
  };

  @override
  void update({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
  }) {
    if (_closed) return;
    final changed =
        items.length != _items.length ||
        [
          for (final (i, item) in items.indexed)
            item.type != _items[i].type || item.label != _items[i].label,
        ].any((differs) => differs);
    _items = items;
    _place(rect, devicePixelRatio);
    final mode = _mode;
    if (mode == null) return;
    if (changed) mode.invalidate();
    mode.invalidateContentRect();
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    _mode?.finish();
    _mode?.release();
    _mode = null;
    _flutterView.removeView(_helper);
    _helper.release();
    _flutterView.release();
    _callback?.release();
  }
}
