import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Whether the tab around [child] is the one its tab scaffold shows: the
/// bars of a tab left behind withdraw from the page's shared bar, and a
/// tab without bars of its own shows none.
@internal
class const GlassTabShown({
  /// Whether the tab shows.
  required final bool shown,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Tells the bars below whether their tab shows.
  this;

  /// Whether the tab around [context] shows; true outside a tab.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassTabShown>()?.shown ??
      true;

  @override
  bool updateShouldNotify(GlassTabShown oldWidget) => shown != oldWidget.shown;
}

/// Hands the system back to [navigator] while [active] and its tab shows.
///
/// A route asks every pop scope on it once one of them blocks, so the
/// handler of a navigator in a tab left behind, or in the column beside the
/// one that blocked, would pop too; this one pops only while it is the one
/// asked.
@internal
class const GlassNestedPop({
  /// The navigator that pops.
  required final GlobalKey<NavigatorState> navigator,

  /// The content holding [navigator].
  required final Widget child,

  /// Whether the back goes to [navigator] while its tab shows.
  final bool active = true,
  super.key,
}) extends StatelessWidget {
  /// Hands the system back to [navigator], the navigator in [child].
  this;

  @override
  Widget build(BuildContext context) {
    final asked = active && GlassTabShown.of(context);
    return NavigatorPopHandler<Object?>(
      enabled: asked,
      onPopWithResult: (result) {
        if (asked) navigator.currentState?.maybePop(result);
      },
      child: child,
    );
  }
}

/// A subtree that its [GlobalKey] moves from one navigator to another,
/// keeping its state, from where it shows to under a page: the primary
/// column of a split view collapsing under the secondary, the root of a
/// list tab under the page open beside it.
///
/// It starts its semantics afresh in each new place. A semantics node that
/// moves keeps its old parent until its new one reads it again, and a page
/// covered by the page above is not read: the next layout under it then
/// sends the framework's geometry pass into the tree it left, which
/// asserts. Cleared, the subtree waits as any blocked branch does, and it
/// asks to be read again: where an ancestor moved it, as a change of
/// appearance rebuilding the presentation around it does, the parents in
/// between keep their semantics and the read of the new place stops above
/// them.
@internal
class const GlassMovableSubtree({
  required GlobalKey super.key,
  required Widget super.child,
}) extends SingleChildRenderObjectWidget {
  /// Creates a subtree that [key] moves.
  this;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMovableSubtree();
}

class _RenderMovableSubtree() extends RenderProxyBox {
  bool _placed = false;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (_placed && owner.semanticsOwner != null) {
      clearSemantics();
      markNeedsSemanticsUpdate();
    }
    _placed = true;
  }
}
