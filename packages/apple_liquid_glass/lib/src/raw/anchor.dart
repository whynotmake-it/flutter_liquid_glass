import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/widgets.dart' show MotionSource;

/// Where an anchored presentation, such as a popover, points: a widget, a
/// rect on the screen, or a source a control shows.
///
/// UIKit: a popover presentation controller's `sourceView` with its
/// `sourceRect`, or its `sourceItem`. SwiftUI: the view a `popover` is
/// attached to.
///
/// The presentation reads where the anchor is in every frame after layout
/// ([locate]), so it follows a widget that scrolls, reflows or slides with
/// a page, in the frame it moves. An anchor whose widget leaves keeps the
/// presentation where it last pointed.
///
/// See also:
///
///  * `showGlassPopover` and `RawGlassPopover`, which point at one.
///  * [MotionSource], the source of [GlassAnchor.source], and the identity a
///    presentation that grows out of a control, such as a menu, follows.
///  * `GlassSource`, through which a control shows its source to such a
///    presentation.
///  * `GlassZoomSource`, the source of a zoom transition.
@immutable
sealed class const GlassAnchor._() {
  /// The widget whose context is [context], laid out: its box, or [rect] in
  /// the box's coordinates.
  const factory GlassAnchor.context(BuildContext context, {Rect? rect}) =
      _ContextAnchor;

  /// [rect], in global coordinates, which does not move: the form a
  /// restored presentation takes, as the widget it pointed at is gone.
  const factory GlassAnchor.rect(Rect rect) = _RectAnchor;

  /// Where [source] is, as the latest view laid out that shows it reports
  /// it ([MotionSource.geometry]).
  const factory GlassAnchor.source(MotionSource source) = _SourceAnchor;

  /// Where the anchor is now, in global coordinates, or null when nothing
  /// laid out shows it: its widget left or is not laid out.
  ///
  /// Read it after layout, as a render object's resolve phase does
  /// (`MotionResolveHost`), or later in the frame.
  Rect? locate();
}

/// What a presentation keeps of its anchor from the call that opens it.
@internal
extension GlassAnchorInternal on GlassAnchor {
  /// The anchor with where it is now, for a presentation that opens at it in
  /// the frame its widget leaves; null when nothing laid out shows it.
  GlassAnchor? get opening {
    final at = locate();
    return at == null ? null : _OpeningAnchor(this, at: at);
  }

  /// Where the anchor was as the presentation was asked for, if it is
  /// [opening].
  Rect? get openedAt => switch (this) {
    _OpeningAnchor(:final at) => at,
    _ => null,
  };
}

final class const _OpeningAnchor(
  final GlassAnchor anchor, {
  required final Rect at,
}) extends GlassAnchor {
  this : super._();

  @override
  Rect? locate() => anchor.locate();

  @override
  bool operator ==(Object other) =>
      other is _OpeningAnchor && other.anchor == anchor && other.at == at;

  @override
  int get hashCode => Object.hash(anchor, at);

  @override
  String toString() => '$anchor';
}

final class const _ContextAnchor(
  final BuildContext context, {
  final Rect? rect,
}) extends GlassAnchor {
  this : super._();

  @override
  Rect? locate() {
    if (!context.mounted) return null;
    // In the frame its widget leaves, the element is no longer active and
    // `findRenderObject` asserts; its render object is detached by then.
    final box = (context as Element).renderObject;
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      rect ?? Offset.zero & box.size,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _ContextAnchor &&
      identical(other.context, context) &&
      other.rect == rect;

  @override
  int get hashCode => Object.hash(identityHashCode(context), rect);

  @override
  String toString() =>
      'GlassAnchor.context('
      '${context.mounted ? context.widget.toStringShort() : 'a widget gone'}, '
      '$rect)';
}

final class const _RectAnchor(final Rect rect) extends GlassAnchor {
  this : super._();

  @override
  Rect? locate() => rect;

  @override
  bool operator ==(Object other) => other is _RectAnchor && other.rect == rect;

  @override
  int get hashCode => rect.hashCode;

  @override
  String toString() => 'GlassAnchor.rect($rect)';
}

final class const _SourceAnchor(final MotionSource source) extends GlassAnchor {
  this : super._();

  @override
  Rect? locate() => source.geometry?.rect;

  @override
  bool operator ==(Object other) =>
      other is _SourceAnchor && identical(other.source, source);

  @override
  int get hashCode => identityHashCode(source);

  @override
  String toString() => 'GlassAnchor.source($source)';
}
