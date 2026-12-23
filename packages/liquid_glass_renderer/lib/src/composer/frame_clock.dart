import 'dart:math' as math;

import 'package:meta/meta.dart';

/// When a view's last frames began, so a wait can count the time a screen at
/// rest draws no frame in.
@internal
final class FrameClock {
  static const int _kept = 32;

  final _began = List<Duration>.filled(_kept, Duration.zero);

  /// The frame that began last.
  int get frame => _frame;
  int _frame = 0;

  /// Notes that [frame] begins at [at].
  void begin(int frame, Duration at) {
    _frame = frame;
    _began[frame % _kept] = at;
  }

  /// How long before this frame [past] began, or the oldest frame it knows
  /// where [past] is older.
  Duration since(int past) =>
      _began[_frame % _kept] -
      _began[math.max(past, _frame - _kept + 1) % _kept];
}
