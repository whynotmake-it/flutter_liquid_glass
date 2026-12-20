import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the frames of a stretch of a test did on the UI thread, from
/// [GlassFrameWorkTester.watchFrameWork].
///
/// It counts widgets and layers, not time: a test runs in a debug build on
/// the machine it runs on, and the counts are the same on every one.
final class const GlassFrameWork({
  /// The frames drawn.
  required final int frames,

  /// The most widgets one frame built again: a widget built for the first
  /// time, such as a row that scrolls in, does not count.
  required final int mostRebuilt,

  /// The widgets a frame began to build again at, most often first, with how
  /// many times each did: where a `setState` ran, or what an inherited widget
  /// or a listenable reached. Everything else that was built again was built
  /// under one of them.
  required final Map<String, int> rebuiltFrom,

  /// The layers painted again, most often first, with how many times each
  /// was: a repaint boundary, then the widgets around it. Glass over a layer
  /// reads its backdrop again when the layer paints.
  required final Map<String, int> repainted,
}) {
  /// Describes a stretch of frames.
  this;

  @override
  String toString() {
    final lines = StringBuffer('$frames frames');
    void list(String title, Map<String, int> counts) {
      if (counts.isEmpty) return;
      lines.write('\n$title:');
      for (final MapEntry(:key, :value) in counts.entries.take(_listed)) {
        lines.write('\n  $value x $key');
      }
      if (counts.length > _listed) {
        lines.write('\n  and ${counts.length - _listed} more');
      }
    }

    list(
      'Built again, at most $mostRebuilt widgets a frame, from',
      rebuiltFrom,
    );
    list('Painted again', repainted);
    return '$lines';
  }

  static const _listed = 6;
}

/// Checks on what a screen costs while nothing changes on it and while a
/// finger moves.
///
/// A screen that keeps drawing looks right and passes every other test, and
/// it warms a phone and empties its battery. Two mistakes cause most of it:
/// an animation that runs on where no one sees it, and a `setState` far above
/// what changed. Both show here as counts.
///
/// ```dart
/// testWidgets('the alarms page rests', (tester) async {
///   await tester.pumpWidget(const GlassTestApp(home: AlarmPage()));
///   await tester.expectFramesRest();
/// });
///
/// testWidgets('a drag on the volume builds the slider alone', (tester) async {
///   await tester.pumpWidget(const GlassTestApp(home: AlarmPage()));
///   final work = await tester.watchFrameWork(
///     () => tester.setGlassSlider(find.byType(GlassSlider), 0.8),
///   );
///   expect(work.mostRebuilt, lessThan(100), reason: '$work');
/// });
/// ```
extension GlassFrameWorkTester on WidgetTester {
  /// Waits until the screen asks for at most [framesPerSecond] frames a
  /// second, over a stretch of [watch], and fails when it has not come to that
  /// [within] a time, naming what its last frames built and painted.
  ///
  /// The motion of a screen that just opened may run out first. Frames are
  /// drawn only when something asks for one, as a device draws them, so a
  /// motion that waits between its changes is counted by the frames it draws.
  ///
  /// Give [framesPerSecond] for a screen that moves on purpose: a
  /// `GlassActivityIndicator` changes 20 times a second, and the caret of a
  /// focused text field blinks about twice.
  Future<void> expectFramesRest({
    int framesPerSecond = 0,
    Duration watch = const Duration(seconds: 2),
    Duration within = const Duration(seconds: 10),
  }) async {
    assert(framesPerSecond >= 0, 'a screen draws a count of frames');
    assert(watch <= within, 'the stretch watched fits in the time given');
    final allowed =
        framesPerSecond * watch.inMicroseconds / Duration.microsecondsPerSecond;
    final step = Duration(
      microseconds: (Duration.microsecondsPerSecond / view.display.refreshRate)
          .ceil(),
    );
    final recorder = _FrameRecorder(this)..start();
    try {
      final drawn = Queue<Duration>();
      for (var at = Duration.zero; at < within; at += step) {
        while (drawn.isNotEmpty && drawn.first <= at - watch) {
          drawn.removeFirst();
        }
        if (at >= watch && drawn.length <= allowed) return;
        await binding.delayed(step);
        if (!binding.hasScheduledFrame) continue;
        await pump();
        drawn.add(at);
      }
      final work = recorder.last(drawn.length);
      final seconds = watch.inMilliseconds / Duration.millisecondsPerSecond;
      final shown = work.rebuiltFrom.isNotEmpty || work.repainted.isNotEmpty;
      throw TestFailure(
        'The screen did not come to rest within $within: it still drew '
        '${drawn.length} frames in the last $seconds s, where '
        '$framesPerSecond a second are expected.\n'
        '${shown ? work : _nothing}',
      );
    } finally {
      recorder.stop();
    }
  }

  /// Runs [action] and returns what the frames it pumped did.
  ///
  /// A test holds [GlassFrameWork.mostRebuilt] under a number of its own: a
  /// control that moves under a finger builds some tens of widgets a frame,
  /// and a page that builds itself again with every move builds hundreds.
  Future<GlassFrameWork> watchFrameWork(
    Future<void> Function() action,
  ) async {
    final recorder = _FrameRecorder(this)..start();
    try {
      await action();
    } finally {
      recorder.stop();
    }
    return recorder.last(recorder.frames);
  }
}

const _nothing =
    'Those frames built and painted nothing: an animation runs whose value '
    'nothing on screen shows, such as an AnimationController without a '
    'listener, or a widget that is scrolled away. VisibleTickerMode stops one '
    'while it is off the screen.';

/// Hears what each frame builds and paints, through the debug hooks of the
/// framework.
final class _FrameRecorder(final WidgetTester _tester) {
  final _known = Set<Element>.identity();
  final _frames = <_Frame>[_Frame()];
  RebuildDirtyWidgetCallback? _onRebuild;
  ProfilePaintCallback? _onPaint;
  var _running = false;

  int get frames => _frames.length - 1;

  void start() {
    void know(Element element) {
      _known.add(element);
      element.visitChildren(know);
    }

    if (_tester.binding.rootElement case final root?) know(root);
    _onRebuild = debugOnRebuildDirtyWidget;
    _onPaint = debugOnProfilePaint;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      _onRebuild?.call(element, builtOnce);
      if (!_known.add(element)) _frames.last.built.add(element);
    };
    debugOnProfilePaint = (painted) {
      _onPaint?.call(painted);
      if (_layerOf(painted) case final layer?) _frames.last.painted.add(layer);
    };
    _running = true;
    _tester.binding.addPostFrameCallback(_endFrame);
  }

  // A repaint is heard as the children it paints, and a boundary among them may
  // only have been put in place: what painted is the boundary over each.
  static RenderObject? _layerOf(RenderObject painted) {
    var over = painted.parent;
    while (over != null && !over.isRepaintBoundary) {
      over = over.parent;
    }
    return over;
  }

  void _endFrame(Duration timeStamp) {
    if (!_running) return;
    _frames.last.close();
    _frames.add(_Frame());
    _tester.binding.addPostFrameCallback(_endFrame);
  }

  void stop() {
    _running = false;
    debugOnRebuildDirtyWidget = _onRebuild;
    debugOnProfilePaint = _onPaint;
  }

  GlassFrameWork last(int count) {
    final watched = _frames.sublist(
      math.max(0, _frames.length - 1 - count),
      _frames.length - 1,
    );
    return GlassFrameWork(
      frames: watched.length,
      mostRebuilt: watched.fold(0, (most, of) => math.max(most, of.rebuilt)),
      rebuiltFrom: _counted([for (final of in watched) ...of.from]),
      repainted: _counted([for (final of in watched) ...of.layers]),
    );
  }

  static Map<String, int> _counted(List<String> names) {
    final counts = <String, int>{};
    for (final name in names) {
      counts.update(name, (count) => count + 1, ifAbsent: () => 1);
    }
    return Map.fromEntries(
      counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );
  }
}

/// What one frame built and painted. [close] turns it into names while its
/// elements are still in the tree.
final class _Frame() {
  final built = Set<Element>.identity();
  final painted = Set<RenderObject>.identity();
  int rebuilt = 0;
  List<String> from = const [];
  List<String> layers = const [];

  void close() {
    rebuilt = built.length;
    from = [
      for (final element in built)
        if (element.mounted && !_underBuilt(element)) _nameOf(element),
    ];
    layers = [
      for (final object in painted)
        if (object.debugCreator case DebugCreator(:final element)
            when element.mounted)
          _nameOf(element),
    ];
    built.clear();
    painted.clear();
  }

  bool _underBuilt(Element element) {
    var under = false;
    element.visitAncestorElements((ancestor) {
      under = built.contains(ancestor);
      return !under;
    });
    return under;
  }

  static String _nameOf(Element element) => element.debugGetCreatorChain(5);
}
