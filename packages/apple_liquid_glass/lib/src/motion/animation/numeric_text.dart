import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/src/motion/animation/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/changes.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/value.dart';
import 'package:flutter/foundation.dart';

/// One glyph of a [NumericTextMotion] at one moment: what it shows, where
/// it is, and how far it has come in or gone out.
@immutable
final class const NumericGlyph({
  /// The character the glyph shows.
  required final String character,

  /// Where the glyph is, in the text's own coordinates: its box in the
  /// layout it belongs to, moved by the slide still running.
  required final Rect box,

  /// How far the glyph has come in and the way it rolls, or null when no
  /// change that brought it is still running.
  final NumericGlyphRoll? arrival,

  /// How far the glyph has gone out and the way it rolls, or null while it
  /// stays.
  final NumericGlyphRoll? departure,
}) {
  /// Creates a glyph snapshot.
  this;

  @override
  bool operator ==(Object other) =>
      other is NumericGlyph &&
      other.character == character &&
      other.box == box &&
      other.arrival == arrival &&
      other.departure == departure;

  @override
  int get hashCode => Object.hash(character, box, arrival, departure);

  @override
  String toString() =>
      'NumericGlyph("$character", $box, arrival: $arrival, '
      'departure: $departure)';
}

/// The way the glyphs of a number roll as it changes.
enum NumericRollDirection() {
  /// Counting up: a glyph comes in from below and goes out upward.
  up,

  /// Counting down: a glyph comes in from above and goes out downward.
  down,
}

/// How far a glyph has come in or gone out, and the way it rolls.
@immutable
final class const NumericGlyphRoll({
  /// From 0 to 1; a bouncy spring swings past 1.
  required final double progress,

  /// The way the glyph rolls.
  required final NumericRollDirection direction,
}) {
  /// Creates a roll [progress] of the way along, rolling [direction].
  this;

  @override
  bool operator ==(Object other) =>
      other is NumericGlyphRoll &&
      other.progress == progress &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(progress, direction);

  @override
  String toString() => 'NumericGlyphRoll($progress, ${direction.name})';
}

/// What a [NumericTextMotion] shows at one moment.
@immutable
final class const NumericTextFrame({
  /// Every glyph on screen: the ones leaving first, then the text's own in
  /// order.
  required final List<NumericGlyph> glyphs,

  /// The width the text takes now, sliding from one layout's to the next.
  required final double width,

  /// Whether no change runs: the text shows exactly as laid out.
  required final bool settled,
}) {
  /// Creates a frame snapshot.
  this;

  @override
  bool operator ==(Object other) =>
      other is NumericTextFrame &&
      other.width == width &&
      other.settled == settled &&
      listEquals(other.glyphs, glyphs);

  @override
  int get hashCode => Object.hash(width, settled, Object.hashAll(glyphs));
}

/// The law of SwiftUI's rolling numeric text
/// (`.contentTransition(.numericText(countsDown:))`), glyph by glyph.
///
/// The law knows no fonts: whoever lays the text out hands each text its
/// glyph boxes, one per character, and its width. A change keeps the
/// unchanged prefix and suffix and right-aligns the changing middle, so
/// place values (`9 -> 10`, `$1,239 -> $1,240`) roll column by column:
/// a character that stays slides from its old box to its new one, a
/// changed or removed one leaves and a new one arrives, and the width
/// slides with them.
///
/// A change never snaps what is on screen: each change has a progress of
/// its own, a glyph still arriving when the next change replaces it keeps
/// arriving while it leaves, and slides add up. A few changes run at
/// once; past that the oldest finishes at once.
final class NumericTextMotion(
  var String _text, {
  required List<Rect> boxes,
  required var double _width,

  /// The [MotionAnimation] a change runs on unless it is given its own.
  required var MotionAnimation animation,
  super.clock,
}) extends Motion {
  /// Creates the motion showing [text], laid out in [boxes] (one per
  /// character) and `width`.
  this {
    own(_changes);
    _glyphs.addAll(_laidOut(_text, boxes));
  }

  final List<_Glyph> _glyphs = [];
  final List<_Move> _widthMoves = [];
  late final MotionChanges _changes = MotionChanges(onRetire: _retire);

  /// The text shown once the running changes finish.
  String get text => _text;

  /// What shows at [now].
  NumericTextFrame get frame => frameAt(now);

  /// What shows at [t].
  NumericTextFrame frameAt(double t) => NumericTextFrame(
    glyphs: [for (final glyph in _glyphs) glyph.at(t)],
    width: _width - _owed(_widthMoves, t),
    settled: _changes.isEmpty,
  );

  /// Shows [next], laid out in [boxes] and [width], from time [t].
  ///
  /// [roll] picks the way the glyphs roll. When null, every digit of the
  /// old and the new text is read in order as one number, with the first
  /// decimal point after a digit and a minus before the first digit, and a
  /// smaller new number rolls down: `$1,239 -> $1,240` and
  /// `09:59 -> 10:00` roll up, `2 of 10 -> 3 of 9` (210 to 39) rolls down.
  /// A text without digits rolls down when it sorts before the old one.
  /// The change runs on [animation], or on [this.animation] when null,
  /// [delay] seconds after [t]; one that resolves to an immediate change
  /// shows [next] at once and ends the running changes.
  void setText(
    double t,
    String next, {
    required List<Rect> boxes,
    required double width,
    NumericRollDirection? roll,
    MotionAnimation? animation,
    double delay = 0,
  }) {
    advance(t);
    if (next == _text) {
      relayout(boxes: boxes, width: width);
      return;
    }
    final previous = _text;
    _text = next;
    final change = _changes.start(
      t,
      animation ?? this.animation,
      delay: delay,
    );
    if (change == null) {
      _glyphs
        ..clear()
        ..addAll(_laidOut(next, boxes));
      _width = width;
      changed();
      return;
    }
    final direction = roll ?? _inferRoll(previous, next);

    final staying = [
      for (final glyph in _glyphs)
        if (glyph.departure == null) glyph,
    ];
    final characters = _characters(next);
    assert(
      boxes.length == characters.length,
      'A text is laid out in one box per character.',
    );
    final matches = _match(
      [for (final glyph in staying) glyph.character],
      characters,
    );
    final kept = <_Glyph>{};
    final shown = <_Glyph>[];
    for (var i = 0; i < characters.length; i++) {
      final match = matches[i];
      if (match != null) {
        final glyph = staying[match];
        final shift = boxes[i].left - glyph.box.left;
        if (shift != 0) glyph.moves.add(_Move(change, shift));
        glyph.box = boxes[i];
        kept.add(glyph);
        shown.add(glyph);
      } else {
        shown.add(
          _Glyph(characters[i], boxes[i])
            ..arrival = (change: change, direction: direction),
        );
      }
    }
    final leaving = [
      for (final glyph in _glyphs)
        if (glyph.departure != null) glyph,
      for (final glyph in staying)
        if (!kept.contains(glyph))
          glyph..departure = (change: change, direction: direction),
    ];
    _glyphs
      ..clear()
      ..addAll(leaving)
      ..addAll(shown);

    if (width != _width) _widthMoves.add(_Move(change, width - _width));
    _width = width;
  }

  /// Moves the text's own glyphs to [boxes] and its width to [width] at
  /// once, slides and arrivals still running: a new font size or text
  /// scale, not a change.
  void relayout({required List<Rect> boxes, required double width}) {
    var i = 0;
    for (final glyph in _glyphs) {
      if (glyph.departure != null) continue;
      glyph.box = boxes[i++];
    }
    assert(i == boxes.length, 'A text is laid out in one box per character.');
    _width = width;
    changed();
  }

  void _retire(MotionValue<double> change) {
    _widthMoves.removeWhere((move) => move.change == change);
    _glyphs.removeWhere((glyph) => glyph.departure?.change == change);
    for (final glyph in _glyphs) {
      glyph.moves.removeWhere((move) => move.change == change);
      if (glyph.arrival?.change == change) glyph.arrival = null;
    }
  }

  static List<_Glyph> _laidOut(String text, List<Rect> boxes) {
    final characters = _characters(text);
    assert(
      boxes.length == characters.length,
      'A text is laid out in one box per character.',
    );
    return [
      for (var i = 0; i < characters.length; i++)
        _Glyph(characters[i], boxes[i]),
    ];
  }

  static List<String> _characters(String text) => [
    for (final rune in text.runes) String.fromCharCode(rune),
  ];

  // For each character of [next], the index of the character of [old] it
  // keeps, or null where a new one arrives. Unchanged non-digit prefix and
  // suffix stay; the middle is right-aligned so place values line up.
  static List<int?> _match(List<String> old, List<String> next) {
    final shortest = math.min(old.length, next.length);
    var prefix = 0;
    while (prefix < shortest &&
        old[prefix] == next[prefix] &&
        !_isDigit(old[prefix].codeUnitAt(0))) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < shortest - prefix &&
        old[old.length - 1 - suffix] == next[next.length - 1 - suffix] &&
        !_isDigit(old[old.length - 1 - suffix].codeUnitAt(0))) {
      suffix++;
    }
    final matches = List<int?>.filled(next.length, null);
    for (var i = 0; i < prefix; i++) {
      matches[i] = i;
    }
    for (var i = 0; i < suffix; i++) {
      matches[next.length - 1 - i] = old.length - 1 - i;
    }
    final oldMiddle = old.length - prefix - suffix;
    final nextMiddle = next.length - prefix - suffix;
    final shared = math.min(oldMiddle, nextMiddle);
    for (var i = 1; i <= shared; i++) {
      final o = prefix + oldMiddle - i;
      final n = prefix + nextMiddle - i;
      if (old[o] == next[n]) matches[n] = o;
    }
    return matches;
  }

  static NumericRollDirection _inferRoll(String previous, String next) {
    final a = _parseNumber(previous);
    final b = _parseNumber(next);
    final down = a != null && b != null ? b < a : next.compareTo(previous) < 0;
    return down ? NumericRollDirection.down : NumericRollDirection.up;
  }

  static double? _parseNumber(String text) {
    final buffer = StringBuffer();
    var hasDigit = false;
    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (_isDigit(code)) {
        buffer.writeCharCode(code);
        hasDigit = true;
      } else if (code == 46 && hasDigit && !buffer.toString().contains('.')) {
        buffer.write('.');
      } else if (code == 45 && !hasDigit && buffer.isEmpty) {
        buffer.write('-');
      }
    }
    if (!hasDigit) return null;
    return double.tryParse(buffer.toString());
  }

  static bool _isDigit(int codeUnit) => codeUnit >= 48 && codeUnit <= 57;
}

double _owed(List<_Move> moves, double t) {
  var owed = 0.0;
  for (final move in moves) {
    owed += move.delta * (1 - move.change.valueAt(t));
  }
  return owed;
}

// A slide of [delta] still owed by a glyph or the width: it shrinks to
// nothing as its change completes, so slides of changes that overlap add
// up without a jump.
final class _Move(final MotionValue<double> change, final double delta) {}

typedef _Roll = ({MotionValue<double> change, NumericRollDirection direction});

final class _Glyph(final String character, var Rect box) {
  final List<_Move> moves = [];
  _Roll? arrival;
  _Roll? departure;

  NumericGlyph at(double t) => NumericGlyph(
    character: character,
    box: box.translate(-_owed(moves, t), 0),
    arrival: _rollAt(arrival, t),
    departure: _rollAt(departure, t),
  );

  static NumericGlyphRoll? _rollAt(_Roll? roll, double t) => switch (roll) {
    (:final change, :final direction)? => NumericGlyphRoll(
      progress: change.valueAt(t),
      direction: direction,
    ),
    null => null,
  };
}
