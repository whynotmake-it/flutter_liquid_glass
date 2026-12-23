import 'package:flutter/widgets.dart';

/// Scroll physics that move the content by whole device pixels, on the
/// physics they stand over.
///
/// UIKit: what a `UIScrollView` does with its `contentOffset` under a finger
/// and in the glide after it. SwiftUI: the same under a `ScrollView`.
/// Flutter's own physics move the content by fractions of a pixel.
///
/// Glass on a card or a photo that scrolls shows what it lies on, which moves
/// along with it. Moved by whole pixels, that is the picture it drew a frame
/// ago, and glass over a page of one color draws nothing anew; moved by a
/// fraction of a pixel, every glass on the page reads what lies under it again
/// in every frame. Text on the content stays as sharp as at rest too.
///
/// `GlassContentScroll` and `GlassPageView` scroll on these physics. Give them
/// to a scroll view outside of both, and to one whose own physics answer a
/// drag:
///
/// ```dart
/// ListView.builder(
///   physics: const WholePixelScrollPhysics(parent: BouncingScrollPhysics()),
///   itemBuilder: (context, index) => Text('Card $index'),
/// )
/// ```
///
/// What a finger moves short of a pixel counts toward its next move, so the
/// content is never more than half a pixel off it. An offset set or animated
/// from code, and a mouse wheel, move the content as they say.
class const WholePixelScrollPhysics({super.parent}) extends ScrollPhysics {
  /// Creates physics that move the content as [parent] does, by whole pixels.
  this;

  static final _owed = Expando<double>();

  @override
  WholePixelScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      WholePixelScrollPhysics(parent: buildParent(ancestor));

  @override
  bool get allowUserScrolling => parent?.allowUserScrolling ?? true;

  @override
  bool get allowImplicitScrolling => parent?.allowImplicitScrolling ?? true;

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final moved = super.applyPhysicsToUserOffset(position, offset);
    if (position is! ScrollPosition) return moved;
    final wanted = position.pixels - moved + (_owed[position] ?? 0);
    final to = _wholePixels(wanted, position);
    _owed[position] = wanted - to;
    return position.pixels - to;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) => switch (super.createBallisticSimulation(position, velocity)) {
    final glide? => _WholePixels(glide, position.copyWith()),
    null => null,
  };

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is WholePixelScrollPhysics &&
      other.parent == parent;

  @override
  int get hashCode => Object.hash(runtimeType, parent);

  @override
  String toString() => switch (parent) {
    null => 'WholePixelScrollPhysics',
    final parent => 'WholePixelScrollPhysics -> $parent',
  };
}

// The whole device pixel nearest to [offset], or the end of the content it
// comes within half a pixel of, which may lie between two.
double _wholePixels(double offset, ScrollMetrics metrics) {
  final ratio = metrics.devicePixelRatio;
  for (final end in [metrics.minScrollExtent, metrics.maxScrollExtent]) {
    if ((offset - end).abs() * ratio <= 0.5) return end;
  }
  return (offset * ratio).round() / ratio;
}

class _WholePixels(final Simulation glide, final ScrollMetrics metrics)
    extends Simulation {
  this : super(tolerance: glide.tolerance);

  @override
  double x(double time) => _wholePixels(glide.x(time), metrics);

  @override
  double dx(double time) => glide.dx(time);

  @override
  bool isDone(double time) => glide.isDone(time);
}
