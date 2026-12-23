import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Where iOS 27 puts the caret while a finger drags it, and how far the
/// drag has gone toward dropping the loupe: the line a dragged caret holds
/// and leaves, as UIKit aligns a touch.
///
/// The caret takes the finger's x less the [offset] it grabbed the caret
/// at. Going down, it holds its line until the finger is [lineHold] below
/// where the drag started, and from then on, both ways, follows the line
/// [lineHold] above the finger. Going up, once the finger is [rebase] above
/// where it started, and past how far below the caret's top it grabbed it,
/// the start moves to the finger, and does again at every step of more
/// than [rebase] up, so the caret follows the line under the finger a step
/// behind. The loupe drops once the finger is [dropShare] of [lineHold]
/// below the start ([dropped]), before the caret ever leaves its line
/// downward, and stays down for the drag.
///
/// Measured on the iOS 27.2 simulator: the 39 points held, the 2 points up
/// and the drop at 0.85 (text-field passport). Not ported: UIKit's tip
/// projection, which may lift a touch that starts near the caret's top by
/// 8 points.
@internal
final class CaretDrag({
  required Offset start,

  /// How far the finger stood from the center of the caret it grabbed.
  final Offset offset = Offset.zero,
  var double _startFromTop = 0,
}) {
  /// A drag that starts at [start], [offset] from the caret it grabbed and
  /// `startFromTop` below that caret's top, or of neither for a finger that
  /// grabbed no caret.
  this : _y0 = start.dy;

  /// How far below its start a finger drags before the caret leaves its
  /// line: 39 points.
  static const double lineHold = 39;

  /// How far above its start, past its depth under the caret's top, a
  /// finger goes before the caret follows it up a line: 2 points.
  static const double rebase = 2;

  /// The share of [lineHold] a finger drags down to drop the loupe: 0.85,
  /// 33.15 points.
  static const double dropShare = 0.85;

  double _y0;
  bool _broken = false;
  bool _dropped = false;
  double _progress = 0;

  /// How far the finger's last point stood below the start, as a share of
  /// [lineHold]; 0 above it.
  double get lineBreakProgress => _progress;

  /// Whether the finger has reached [dropShare] of [lineHold] below the
  /// start, which drops the loupe for the rest of the drag.
  bool get dropped => _dropped;

  /// Where the caret goes for the finger at [finger]: its x less [offset],
  /// on the line the rule keeps, held 1 point inside the text's box from
  /// [top] (or 0, if lower) to [bottom].
  Offset align(
    Offset finger, {
    double top = 0,
    double bottom = double.infinity,
  }) {
    final y = finger.dy;
    final dy = y - _y0;
    if (dy + _startFromTop < -rebase) {
      _y0 = y;
      _startFromTop = 0;
    }
    if (dy > lineHold) _broken = true;
    _progress = math.max(dy / lineHold, 0);
    if (_progress >= dropShare) _dropped = true;
    final aligned = (_broken ? y - lineHold : y - dy) - offset.dy;
    final low = math.max<double>(top, 0) + 1;
    return Offset(
      finger.dx - offset.dx,
      aligned.clamp(low, math.max(low, bottom - 1)),
    );
  }
}
