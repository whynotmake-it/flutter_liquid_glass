import 'package:apple_liquid_glass/src/surfaces/renderer.dart';
import 'package:apple_liquid_glass/src/surfaces/renderer_scope.dart';
import 'package:flutter/widgets.dart';

/// How the surfaces of a [GlassGroup] fuse.
///
/// See also:
///
///  * [GlassGroup], the group whose members it fuses.
///  * `GlassContainer`, whose islands fuse within its spacing.
@immutable
final class GlassMerge {
  /// The members never fuse.
  const GlassMerge.none() : spacing = null;

  /// The members fuse into one body where they come within about [spacing]
  /// of each other, on real liquid glass; fake and flat glass keep them
  /// apart.
  const GlassMerge.spacing(double this.spacing);

  /// How close members come before they fuse, or null when they never do.
  final double? spacing;

  @override
  bool operator ==(Object other) =>
      other is GlassMerge && other.spacing == spacing;

  @override
  int get hashCode => spacing.hashCode;

  @override
  String toString() =>
      spacing == null ? 'GlassMerge.none()' : 'GlassMerge.spacing($spacing)';
}

/// Surfaces that belong together, for renderers and the parts of controls,
/// such as a tab bar and its action button: apps group their glass with
/// `GlassContainer`, which builds on it and also morphs its islands into
/// each other by id.
///
/// UIKit: `UIGlassContainerEffect`. SwiftUI: `GlassEffectContainer`.
///
/// It declares belonging only; how the members are drawn together is the
/// renderer's: the liquid renderer draws them on one glass layer per kind
/// of glass, clear and regular, so they read what lies behind them once,
/// and fuses each kind as [merge] says. The subtree keeps its state when
/// the renderer changes.
///
/// See also:
///
///  * `GlassSurface`, the bodies it groups.
///  * `GlassContainer`, which also morphs its islands into each other by id.
///  * [GlassRenderer.buildGroup], where a renderer draws a group.
class const GlassGroup({
  /// The subtree holding the members.
  required final Widget child,

  /// How the members fuse.
  final GlassMerge merge = const GlassMerge.none(),
  super.key,
}) extends StatefulWidget {
  /// Groups the surfaces in [child].
  this;

  @override
  State<GlassGroup> createState() => _GlassGroupState();
}

class _GlassGroupState() extends State<GlassGroup> {
  final _child = GlobalKey(debugLabel: 'GlassGroup.child');

  @override
  Widget build(BuildContext context) =>
      GlassRendererScope.of(context).buildGroup(
        context,
        GlassGroupDetails(
          merge: widget.merge,
          child: KeyedSubtree(key: _child, child: widget.child),
        ),
      );
}
