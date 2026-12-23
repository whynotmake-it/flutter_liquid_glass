import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/motion/presentation/dismiss.dart';
import 'package:apple_liquid_glass/src/motion/presentation/presentation.dart';
import 'package:apple_liquid_glass/src/motion/presentation/session.dart';
import 'package:apple_liquid_glass/src/motion/presentation/source_follower.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The barrier of a presentation while its session is modal: it absorbs every
/// tap and hands it to [onTap], which goes through the dismissal gate, and
/// blocks the semantics painted before it in its semantics container, which is
/// the shell's to choose.
///
/// With a [label] and a policy that lets an outside tap through, screen readers
/// find it after the content as a dismiss target where the platform offers one.
@internal
class const PresentationBarrier({
  /// The presentation's session.
  required final PresentationSession session,

  /// What screen readers call the barrier.
  required final String? label,

  /// Called for every tap on the barrier.
  required final VoidCallback onTap,
  super.key,
}) extends StatelessWidget {
  /// The barrier of [session].
  this;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: session.modal,
    builder: (context, modal, _) {
      if (!modal) return const SizedBox.shrink();
      final dismissible = session.presentation.dismiss.allows(
        DismissTrigger.outsideTap,
      );
      final Widget barrier = ModalBarrier(
        barrierSemanticsDismissible: dismissible,
        semanticsLabel: label,
        // Every tap goes through the gate, so a refused one is reported as
        // a veto, as UIKit reports a tap on the dimming of a sheet that may
        // not leave.
        onDismiss: onTap,
      );
      if (!dismissible || label == null) return barrier;
      return Semantics(sortKey: const OrdinalSortKey(1), child: barrier);
    },
  );
}

/// The root every shell puts around a presentation's content: it names it
/// to screen readers as a route of its own, offers their dismiss and maps
/// Escape (`DismissIntent`) to [dismiss] where [allows] lets the trigger
/// through, dismisses for a tap outside the content while the
/// presentation is not modal, if it asks, and moves the focus in when the
/// shell's scope gets it.
@internal
class const PresentationRoot({
  /// The presentation's session.
  required final PresentationSession session,

  /// Whether the shell lets a trigger through.
  required final bool Function(DismissTrigger trigger) allows,

  /// Dismisses through the shell's gate.
  required final void Function(DismissTrigger trigger) dismiss,

  /// How focus traversal behaves at the edges of the shell's scope now,
  /// applied again whenever the session's modality changes; null leaves
  /// the scope as it is.
  required final TraversalEdgeBehavior? Function() edges,

  /// The content.
  required final Widget child,

  /// The tap region group of the content and what counts as inside it.
  final Object? tapRegion,
  super.key,
}) extends StatelessWidget {
  /// The root around [child].
  this;

  @override
  Widget build(BuildContext context) {
    final presentation = session.presentation;
    final label = presentation.semanticsLabel;
    final root = Semantics(
      scopesRoute: true,
      namesRoute: label != null,
      explicitChildNodes: true,
      label: label,
      role: presentation.semanticsRole,
      onDismiss: allows(DismissTrigger.accessibility)
          ? () => dismiss(DismissTrigger.accessibility)
          : null,
      child: Actions(
        actions: <Type, Action<Intent>>{DismissIntent: _DismissAction(this)},
        child: _Edges(
          modal: session.modal,
          edges: edges,
          child: _FocusIn(
            focusNode: presentation.focusNode,
            initialFocus: presentation.initialFocus,
            child: child,
          ),
        ),
      ),
    );
    if (!presentation.dismissesOnOutsideTap) return root;
    return TapRegion(
      groupId: tapRegion,
      onTapOutside: (_) {
        if (!session.modal.value) dismiss(DismissTrigger.outsideTap);
      },
      child: root,
    );
  }
}

class _DismissAction(final PresentationRoot root) extends DismissAction {
  // A disabled action still ends the search, so Escape on a presentation
  // that may not leave by it never reaches one below.
  @override
  bool isEnabled(DismissIntent intent) =>
      !root.session.isDismissing && root.allows(DismissTrigger.escape);

  @override
  void invoke(DismissIntent intent) => root.dismiss(DismissTrigger.escape);
}

/// Applies [edges] to the shell's scope at once whenever [modal] changes:
/// the scope reads its edge behaviour only when it builds.
class const _Edges({
  required final ValueListenable<bool> modal,
  required final TraversalEdgeBehavior? Function() edges,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_Edges> createState() => _EdgesState();
}

class _EdgesState() extends State<_Edges> {
  FocusScopeNode? _scope;

  @override
  void initState() {
    super.initState();
    widget.modal.addListener(_apply);
  }

  @override
  void didUpdateWidget(_Edges oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.modal, widget.modal)) return;
    oldWidget.modal.removeListener(_apply);
    widget.modal.addListener(_apply);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = Focus.maybeOf(
      context,
      scopeOk: true,
      createDependency: false,
    )?.nearestScope;
    _apply();
  }

  void _apply() {
    final scope = _scope;
    final edges = widget.edges();
    if (scope != null && edges != null) scope.traversalEdgeBehavior = edges;
  }

  @override
  void dispose() {
    widget.modal.removeListener(_apply);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Moves the focus into the content whenever the shell's scope holds it
/// itself, or the focus comes in onto the presentation's node (a
/// presentation brought back while it left, whose nodes inside dropped out
/// of the scope's history): to the presentation's node first, so the focus
/// falls back to it when a focused node inside goes, then to the named
/// node, or to the first focusable one while the keyboard is in use. What
/// the content focuses itself wins.
class const _FocusIn({
  required final FocusNode? focusNode,
  required final FocusNode? initialFocus,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_FocusIn> createState() => _FocusInState();
}

class _FocusInState() extends State<_FocusIn> {
  FocusNode? _made;
  FocusScopeNode? _scope;
  bool _held = false;

  FocusNode get _node =>
      widget.focusNode ??
      (_made ??= FocusNode(debugLabel: 'Presentation', skipTraversal: true));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = Focus.maybeOf(
      context,
      scopeOk: true,
      createDependency: false,
    )?.nearestScope;
    if (identical(scope, _scope)) return;
    _scope?.removeListener(_caught);
    _scope = scope;
    _held = scope?.hasFocus ?? false;
    scope?.addListener(_caught);
  }

  // The scope gets the focus after the frame that built the content, so
  // the content's nodes are in the focus tree by then. A node inside that
  // lets go of the focus leaves it on the presentation: only the way in
  // moves it to the named or the first node.
  void _caught() {
    final scope = _scope;
    if (scope == null) return;
    final entered = scope.hasFocus && !_held;
    _held = scope.hasFocus;
    final node = _node;
    if (!scope.hasPrimaryFocus && !(entered && node.hasPrimaryFocus)) return;
    assert(
      node.context != null,
      "A presentation's focusNode is attached inside its content.",
    );
    node.requestFocus();
    if (!entered) return;
    final named = widget.initialFocus;
    if (named != null && named.context != null && named.canRequestFocus) {
      named.requestFocus();
      return;
    }
    if (!KeyboardUse.inUse) return;
    final policy =
        FocusTraversalGroup.maybeOf(context) ?? ReadingOrderTraversalPolicy();
    final first = policy.findFirstFocus(scope, ignoreCurrentFocus: true);
    if (first != null && !identical(first, scope)) first.requestFocus();
  }

  @override
  void dispose() {
    _scope?.removeListener(_caught);
    _made?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.focusNode != null
      ? widget.child
      : Focus(focusNode: _node, includeSemantics: false, child: widget.child);
}

/// Makes [child] inert from the moment its presentation is dismissed:
/// it takes no new touch (the session is asked at each touch, as a close
/// can start in any phase of a frame, and a finger already down stays with
/// what it touched), holds no focus and leaves the semantics tree once the
/// session's `dismissing` turns true.
@internal
class const PresentationInert({
  /// The presentation's session.
  required final PresentationSession session,

  /// The content.
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  /// Makes [child] inert while [session] is dismissed.
  this;

  @override
  Widget build(BuildContext context) => _DismissingGate(
    session: session,
    child: ValueListenableBuilder<bool>(
      valueListenable: session.dismissing,
      builder: (context, dismissing, child) => ExcludeFocus(
        excluding: dismissing,
        child: ExcludeSemantics(excluding: dismissing, child: child),
      ),
      child: child,
    ),
  );
}

class const _DismissingGate({
  required final PresentationSession session,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDismissingGate(session);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderDismissingGate renderObject,
  ) {
    renderObject.session = session;
  }
}

class _RenderDismissingGate(var PresentationSession session)
    extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !session.isDismissing && super.hitTest(result, position: position);
}

/// Runs the motion a session committed inside its shell: holds it on the
/// clock, tells the shell when it opened and left, tells the session when
/// the presentation's modality moved, draws the dim and follows the source.
@internal
class const PresentedContent({
  /// The presentation's session; its motion is committed.
  required final PresentationSession session,

  /// The content's hold on its shell.
  required final PresentationHandle handle,

  /// Called when the motion's leave reaches its end.
  required final VoidCallback onLeave,

  /// Called when the motion's open comes to rest.
  final VoidCallback? onOpen,
  super.key,
}) extends StatefulWidget {
  /// Shows the motion of [session], with [handle] for the content.
  this;

  @override
  State<PresentedContent> createState() => _PresentedContentState();
}

class _PresentedContentState() extends State<PresentedContent> {
  late Presented _motion;
  late MotionSelection<PresenceStatus> _presence;
  late MotionSelection<double>? _dim;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  // A portal that ends and presents again before the content builds keeps
  // this state for the new motion; after the end the content keeps showing
  // the motion it had.
  @override
  void didUpdateWidget(PresentedContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final motion = widget.session.motion;
    if (motion == null || identical(motion, _motion)) return;
    _unbind();
    _bind();
  }

  @override
  void dispose() {
    _unbind();
    super.dispose();
  }

  void _bind() {
    final session = widget.session;
    final motion = _motion = session.motion!;
    _presence = motion.select((m) => m.presence);
    _presence.addListener(_heard);
    _dim = session.presentation.dimOf(motion);
    _heard();
  }

  void _unbind() => _presence.removeListener(_heard);

  void _heard() {
    final dismissing = widget.session.isDismissing;
    switch (_presence.value) {
      case PresenceStatus.shown when !dismissing:
        widget.onOpen?.call();
      case PresenceStatus.hidden when dismissing:
        widget.onLeave();
      // A motion that leaves on its own, as a menu does once a row is
      // chosen, takes the shell with it.
      case PresenceStatus.leaving when !dismissing:
        widget.handle.dismiss(DismissTrigger.programmatic);
      case PresenceStatus.shown ||
          PresenceStatus.hidden ||
          PresenceStatus.opening ||
          PresenceStatus.leaving:
    }
  }

  @override
  Widget build(BuildContext context) {
    final presentation = widget.session.presentation;
    final motion = _motion;
    Widget content = Builder(
      builder: (context) => presentation.build(context, motion),
    );
    final source = presentation.source;
    if (source != null && motion is Sourced) {
      content = SourceFollower(
        source: source,
        motion: motion as Sourced,
        child: content,
      );
    }
    final dim = _dim;
    if (dim != null) {
      content = Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: MotionTransition(
              opacity: dim,
              child: ColoredBox(color: presentation.dimColor),
            ),
          ),
          content,
        ],
      );
    }
    return PresentationHandleScope(
      handle: widget.handle,
      child: MotionScope(motion: motion, child: content),
    );
  }
}
