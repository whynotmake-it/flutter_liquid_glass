import 'dart:collection';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/src/tester.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// A software keyboard a test moves, which the `GlassScope` given it
/// ([GlassScope.keyboardReader]) reads as it reads iOS's.
///
/// Its notifications report what [announce] and [move] say. Where [tracks],
/// the scope follows it frame by frame once a `GlassKeyboardDismissRegion`
/// is laid below it, as UIKit lets it: each display frame reads the next of
/// the frames [move] gave, and the last one stays. The
/// view insets are the test's to set, as Flutter's engine sets them on a
/// device; the [GlassKeyboardTester] actions set both.
///
/// ```dart
/// final keyboard = GlassTestKeyboard();
/// await tester.pumpWidget(
///   GlassTestScope(keyboardReader: keyboard, child: app),
/// );
/// await tester.raiseGlassKeyboard(keyboard, height: 336);
/// await tester.dragGlassKeyboard(keyboard, [300, 240, 180]);
/// await tester.lowerGlassKeyboard(keyboard);
/// ```
final class GlassTestKeyboard({
  /// What the keyboard's notifications report before any [announce] or
  /// [move], or null for none.
  var GlassKeyboard? _keyboard,

  /// Whether the scope follows the keyboard frame by frame, as on iOS;
  /// where not, the view insets alone tell its height.
  final bool tracks = true,
}) extends ChangeNotifier implements GlassKeyboardReader {
  /// A keyboard the scope follows frame by frame where [tracks].
  this;

  /// The keyboard its notifications last reported, or the one it was
  /// given before any.
  GlassKeyboard? get keyboard => _keyboard;

  final _frames = <GlassKeyboardReading>[
    const GlassKeyboardReading(height: 0),
  ];
  final _reads = <GlassKeyboardReading>[];
  final _armed = <List<Offset>>[];
  VoidCallback? _moved;

  /// The frames the scope read, in order.
  List<GlassKeyboardReading> get reads => UnmodifiableListView(_reads);

  /// Where the touches that may drag the keyboard down landed, as the scope
  /// told the platform, call by call.
  List<List<Offset>> get armed => UnmodifiableListView(_armed);

  /// The keyboard's notifications report [keyboard], and it starts to move.
  void announce(GlassKeyboard keyboard) {
    _keyboard = keyboard;
    notifyListeners();
    _moved?.call();
  }

  /// The keyboard moves through [frames], one a display frame, and the last
  /// one stays; [keyboard], where given, is what its notifications now
  /// report.
  ///
  /// Before a scope follows it, this sets the frames its first reads give.
  void move(List<GlassKeyboardReading> frames, {GlassKeyboard? keyboard}) {
    assert(frames.isNotEmpty, 'the keyboard stands somewhere');
    _frames
      ..clear()
      ..addAll(frames);
    if (keyboard != null) {
      _keyboard = keyboard;
      notifyListeners();
    }
    _moved?.call();
  }

  @override
  GlassKeyboard? read() => _keyboard;

  @override
  bool track(VoidCallback moved) {
    if (!tracks) return false;
    _moved = moved;
    return true;
  }

  @override
  GlassKeyboardReading readFrame() {
    final frame = _frames.length > 1 ? _frames.removeAt(0) : _frames.first;
    _reads.add(frame);
    return frame;
  }

  @override
  void setDismissPoints(List<Offset> points) => _armed.add(points);
}

/// Moves a [GlassTestKeyboard] as iOS moves the software keyboard.
///
/// Heights are in points over the bottom of the view. The actions set the
/// view's bottom inset, and its padding less the inset, for the rest of the
/// test, as Flutter's engine sets them on a device, except that they stand
/// at once: a host engine eases nothing.
extension GlassKeyboardTester on WidgetTester {
  /// Raises [keyboard] to [height] as UIKit shows it: its notifications
  /// announce it showing over [duration], the view's inset stands at
  /// [height], and once the motion that starts has rested they announce it
  /// shown.
  Future<void> raiseGlassKeyboard(
    GlassTestKeyboard keyboard, {
    required double height,
    Duration duration = glassKeyboardDuration,
  }) async {
    keyboard
      ..move([GlassKeyboardReading(height: height)])
      ..announce(
        GlassKeyboard(
          phase: GlassKeyboardPhase.showing,
          restHeight: height,
          duration: duration,
        ),
      );
    setGlassKeyboardInset(height);
    await settleMotion();
    keyboard.announce(
      GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: height),
    );
    await settleMotion();
  }

  /// Lowers [keyboard] off the screen as UIKit hides it, a finger on it or
  /// not: its notifications announce it hiding over [duration], the view's
  /// inset goes to 0, and once the motion that starts has rested they
  /// announce it hidden.
  Future<void> lowerGlassKeyboard(
    GlassTestKeyboard keyboard, {
    Duration duration = glassKeyboardDuration,
  }) async {
    keyboard.move(
      [const GlassKeyboardReading(height: 0)],
      keyboard: GlassKeyboard(
        phase: GlassKeyboardPhase.hiding,
        duration: duration,
      ),
    );
    setGlassKeyboardInset(0);
    await settleMotion();
    keyboard.announce(GlassKeyboard.hidden);
    await settleMotion();
  }

  /// Drags [keyboard] through [heights], one display frame each, as a finger
  /// that came down on a `GlassKeyboardDismissRegion` drags it, and holds it
  /// at the last.
  ///
  /// No notification announces a drag, and the view's inset stays where it
  /// stood, as Flutter's engine leaves it until the finger lets go: the
  /// scope puts the height it follows into the insets below it. Lower the
  /// keyboard, or raise it again, to let go.
  Future<void> dragGlassKeyboard(
    GlassTestKeyboard keyboard,
    List<double> heights,
  ) async {
    assert(heights.isNotEmpty, 'a drag moves the keyboard somewhere');
    assert(keyboard.tracks, 'only a keyboard the scope follows is dragged');
    assert(
      keyboard._moved != null,
      'the scope follows the keyboard once a GlassKeyboardDismissRegion is '
      'laid below it, as a drag starts only on one: lay one, or a '
      'GlassContentScroll with GlassKeyboardDismissBehavior.interactive',
    );
    keyboard.move([
      for (final height in heights)
        GlassKeyboardReading(height: height, moving: true, interactive: true),
      GlassKeyboardReading(height: heights.last, interactive: true),
    ]);
    for (var i = 0; i <= heights.length; i++) {
      await pump(glassPumpStep);
    }
  }

  /// Sets the view's bottom inset to [height] points, as Flutter's engine
  /// sets it frame by frame while the system keyboard moves, and takes the
  /// inset out of the view's bottom padding, as the engine does: one frame
  /// of the engine's keyboard curve.
  ///
  /// It is the only sign of the keyboard where nothing reads iOS's
  /// notifications, as on Android, or where a scope's [GlassTestKeyboard]
  /// does not track: while a tracking keyboard moves, once a
  /// `GlassKeyboardDismissRegion` is laid, the scope follows its frames and
  /// the inset alone moves nothing. It announces nothing and
  /// pumps nothing: pump to see it. It works under any window, as it reads
  /// the view's view padding. The view's insets and padding reset at the
  /// test's end.
  void setGlassKeyboardInset(double height) {
    final inset = height * view.devicePixelRatio;
    final padding = view.padding;
    view
      ..viewInsets = FakeViewPadding(bottom: inset)
      ..padding = FakeViewPadding(
        left: padding.left,
        top: padding.top,
        right: padding.right,
        bottom: math.max(0, view.viewPadding.bottom - inset),
      );
    if (_insetResets[this] == null) {
      _insetResets[this] = true;
      addTearDown(() {
        view
          ..resetViewInsets()
          ..resetPadding();
        _insetResets[this] = null;
      });
    }
  }
}

// Whether the running test has registered the resets of the keyboard inset,
// which the frames of a keyboard's curve would otherwise add once each. The
// reset clears it: every run of a test variant reuses one tester.
final _insetResets = Expando<bool>();
