part of 'backdrop_rig.dart';

/// A [BackdropRig] that also remembers the filter, frost and clip a fake
/// glass layer last painted through it ([painted]), for a planner that draws
/// that filter over a copy of what lies under it.
@internal
class FakeBackdropRig extends BackdropRig {
  /// Creates a rig whose backdrop reads share the backdrop of [key], if any.
  FakeBackdropRig({super.key});

  PaintedFilter? _painted;

  /// The filter, frost and clip the rig last painted.
  PaintedFilter? get painted => _painted;

  /// The clip path the filter is painted in, if the rig painted one.
  ClipPathLayer? get clipPathLayer => _clipPath.layer;

  /// Paints [effect] over the backdrop inside [outline], whose bounds are
  /// [bounds], reading past them as far as its blur reaches, in a slot for
  /// the glass [slotFor] tracks where it is given ([paintBackdropRead]).
  void paint(
    PaintingContext context,
    Offset offset, {
    required LiquidGlassFilterEffect effect,
    required Rect bounds,
    required Path outline,
    TransformTrackingLayer? slotFor,
  }) {
    final filter = resolveFilterEffect(effect)!;
    bindFilter(filter.filter);
    _painted = (filter: filter, clip: bounds.shift(offset));
    paintBackdropRead(
      context,
      offset,
      slotFor: slotFor,
      backdrop: (backdropContext, backdropOffset) => paintBackdrop(
        backdropContext,
        backdropOffset,
        bounds: bounds,
        outline: outline,
      ),
    );
  }

  @override
  void clear() {
    _painted = null;
    super.clear();
  }
}

/// The filter and clip a [FakeBackdropRig] painted.
@internal
typedef PaintedFilter = ({ResolvedBackdropFilter filter, Rect clip});
