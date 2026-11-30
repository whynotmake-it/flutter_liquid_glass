import 'dart:ui' as ui;

import 'package:meta/meta.dart';

/// The image filters made for the last few keys, oldest first out: a key
/// asked for again takes its filter back, where a new filter would be a new
/// layer for the engine to build.
///
/// One owner draws the same thing in several places a frame (its own read
/// and those that draw it again): it holds as many filters as places, so a
/// frame that holds still makes none.
@internal
final class HeldFilters<K extends Object> {
  /// Holds the filters of the last [count] keys.
  HeldFilters(this.count) : assert(count > 0, 'A cache holds a filter.');

  /// How many filters it holds.
  final int count;

  final List<(K, ui.ImageFilter)> _held = [];

  /// The filter of [key], made by [make] where none is held.
  ui.ImageFilter of(K key, ui.ImageFilter Function() make) {
    for (final (held, filter) in _held) {
      if (held == key) return filter;
    }
    final filter = make();
    if (_held.length == count) _held.removeAt(0);
    _held.add((key, filter));
    return filter;
  }

  /// Lets go of every filter.
  void clear() => _held.clear();
}
