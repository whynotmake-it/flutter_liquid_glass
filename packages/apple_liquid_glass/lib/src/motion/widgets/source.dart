import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/widgets/transformed.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// The identity of what a presentation grows out of, held like a
/// `LayerLink`: a [MotionSourceBox] or a zone of an `InputZones` host
/// (`InputZonesController.sourceOf`) shows it, a presentation leases it.
///
/// Of the views that show it, in the order they joined, the latest laid
/// out answers where the source is, and one that leaves hands that over to
/// the others still laid out. While a lease is held each box paints
/// nothing, from the frame the presentation commits, and stays
/// hit-testable, as UIKit hides a zoom transition's source view; a control
/// that paints its zones itself paints a zone whose source [isHidden] the
/// same way.
///
/// See also:
///
///  * [MotionSourceBox], which shows it around a box.
///  * `InputZonesController.sourceOf`, the source of a zone.
///  * [LayerLink], which is held the same way.
final class MotionSource({
  /// A name for debugging.
  final String? debugLabel,
}) {
  /// Creates a source.
  this;

  final List<MotionSourceView> _views = [];
  int _leases = 0;

  /// Whether a presentation leases the source.
  bool get isHidden => _leases > 0;

  /// Where the source is now, or null when nothing laid out shows it.
  SourceGeometry? get geometry {
    for (final view in _views.reversed) {
      if (view.geometry case final geometry?) return geometry;
    }
    return null;
  }

  void _leaseChanged() {
    for (final view in [..._views]) {
      view.leaseChanged();
    }
  }

  @override
  String toString() => 'MotionSource(${debugLabel ?? ''})';
}

/// What a presentation does with a [MotionSource].
@internal
extension MotionSourceInternal on MotionSource {
  /// Hides the source until the returned callback releases it; later
  /// calls of the callback do nothing.
  VoidCallback lease() {
    _leases++;
    _leaseChanged();
    var leased = true;
    return () {
      if (!leased) return;
      leased = false;
      _leases--;
      _leaseChanged();
    };
  }

  /// How many views show the source: a test's leak check.
  @visibleForTesting
  int get debugViewCount => _views.length;
}

/// A view of a [MotionSource]: it shows where the source is and hides
/// while a presentation leases it.
///
/// A [MotionSourceBox] is one around a box, and a zone of an `InputZones`
/// host one at the zone. A control that paints its parts itself makes its
/// own for a part: it answers [geometry] from where it paints the part,
/// paints the part hidden while [MotionSource.isHidden] is true and repaints
/// on [leaseChanged], and joins while the part is shown.
abstract class MotionSourceView({required var MotionSource _source}) {
  /// A view of [source].
  this;

  bool _joined = false;

  /// The source shown.
  MotionSource get source => _source;
  set source(MotionSource value) {
    if (identical(value, _source)) return;
    final joined = _joined;
    leave();
    _source = value;
    if (joined) join();
  }

  /// Where it is laid out, in global coordinates, or null while it is not
  /// laid out where it paints.
  SourceGeometry? get geometry;

  /// A presentation leased the source or released a lease.
  void leaseChanged();

  /// Shows the source, after the views that already show it.
  void join() {
    if (_joined) return;
    _joined = true;
    _source._views.add(this);
  }

  /// Stops showing the source.
  void leave() {
    if (!_joined) return;
    _joined = false;
    _source._views.remove(this);
  }
}

/// Shows [source] around [child]: it reports where the source is and paints
/// nothing while a presentation leases it.
///
/// See also:
///
///  * [MotionSource], the identity it shows.
///  * [CompositedTransformTarget], the Flutter widget that marks a place to
///    follow.
class const MotionSourceBox({
  /// The source shown.
  required final MotionSource source,

  /// The source's corners.
  final BorderRadius borderRadius = BorderRadius.zero,

  /// Measures the source's corners where only layout tells them, as those of
  /// a capsule in [child]: given the render box of this widget, laid out,
  /// each time a presentation asks where the source is. Where it answers
  /// null, or is null, the corners are [borderRadius].
  final BorderRadius? Function(RenderBox box)? measureBorderRadius,
  super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Shows [source] with [borderRadius] corners around [child].
  this;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMotionSourceBox(
        source: source,
        borderRadius: borderRadius,
        measureBorderRadius: measureBorderRadius,
      );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as RenderMotionSourceBox)
      ..source = source
      ..borderRadius = borderRadius
      ..measureBorderRadius = measureBorderRadius;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<MotionSource>('source', source))
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'borderRadius',
          borderRadius,
          defaultValue: BorderRadius.zero,
        ),
      );
  }
}

/// The render object of a [MotionSourceBox].
@internal
class RenderMotionSourceBox({
  required MotionSource source,

  /// The source's corners.
  required var BorderRadius borderRadius,

  /// Measures the corners ([MotionSourceBox.measureBorderRadius]).
  var BorderRadius? Function(RenderBox box)? measureBorderRadius,
}) extends RenderProxyBox {
  /// Creates the box of [source].
  this {
    _view = _BoxView(this, source: source);
  }

  late final _BoxView _view;

  /// The source shown.
  MotionSource get source => _view.source;
  set source(MotionSource value) {
    if (identical(value, _view.source)) return;
    _view.source = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _view.join();
  }

  @override
  void detach() {
    _view.leave();
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_view.source.isHidden) return;
    super.paint(context, offset);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<MotionSource>('source', source))
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'borderRadius',
          borderRadius,
          defaultValue: BorderRadius.zero,
        ),
      )
      ..add(FlagProperty('hidden', value: source.isHidden, ifTrue: 'leased'));
  }
}

final class _BoxView(final RenderMotionSourceBox box, {required super.source})
    extends MotionSourceView {
  @override
  SourceGeometry? get geometry => box.attached && box.hasSize
      ? sourceGeometryOf(
          box,
          Offset.zero & box.size,
          box.measureBorderRadius?.call(box) ?? box.borderRadius,
        )
      : null;

  @override
  void leaseChanged() => box.markNeedsPaint();
}

/// The source drawn at [rect] in [box]'s coordinates with [borderRadius], in
/// global coordinates.
@internal
SourceGeometry sourceGeometryOf(
  RenderBox box,
  Rect rect,
  BorderRadius borderRadius,
) => SourceGeometry(
  rect: rect,
  borderRadius: borderRadius,
).transformed(box.getTransformTo(null));
