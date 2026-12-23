import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/presentation/dismiss.dart';
import 'package:apple_liquid_glass/src/motion/presentation/level.dart';
import 'package:apple_liquid_glass/src/motion/presentation/presentation.dart';
import 'package:apple_liquid_glass/src/motion/presentation/session.dart';
import 'package:apple_liquid_glass/src/motion/presentation/shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Presents and dismisses the presentation of a [PresentationPortal].
///
/// See also:
///
///  * [PresentationPortal], the widget it drives.
///  * [PresentationHandle], the content's hold on the shell.
final class PresentationPortalController() {
  /// Creates a controller for one portal.
  this;

  _PresentationPortalState? _portal;

  /// Whether the presentation shows, leaving included.
  bool get isPresented => _portal?._session.motion != null;

  /// Presents at the clock's time: inside an input, the input's stamp.
  ///
  /// A presentation on its way out comes back: its motion opens again from
  /// where it is.
  void present() => _portal?._present();

  /// Dismisses for [trigger] with [result], through the policy unless it is
  /// programmatic, as [PresentationHandle.dismiss] does.
  void dismiss(DismissTrigger trigger, [Object? result]) =>
      _portal?.dismiss(trigger, result);

  /// Lets Back through to the page below while the presentation still shows,
  /// as it is once it leaves: for a choice that is about to end it, whose
  /// action may ask the page to pop.
  void releaseBack() => _portal?._canPop.value = true;

  /// Whether a dismissal by [trigger] would go through now; false while
  /// nothing is presented.
  bool canDismiss(DismissTrigger trigger) =>
      _portal?.canDismiss(trigger) ?? false;

  /// Whether the presentation was dismissed and still leaves.
  bool get isDismissing => isPresented && _portal!.isDismissing;

  /// The overlay the presentation shows on, as [PresentationContext] says for
  /// a portal: what measures a source and maps a touch for it, as
  /// `NavigatorState.overlay` does for a route.
  ///
  /// It answers while the portal is mounted, presented or not, and throws
  /// otherwise.
  OverlayState get overlay {
    final portal = _portal;
    if (portal == null) {
      throw FlutterError(
        'PresentationPortalController.overlay was read with no portal '
        'mounted: give the controller to a PresentationPortal in the tree '
        'first.',
      );
    }
    return Overlay.of(
      portal.context,
      rootOverlay:
          presentationOverlayLocationOf(portal.context) ==
          OverlayChildLocation.rootOverlay,
    );
  }
}

/// The overlay shell: the [presentation] shows over [child] on the overlay
/// [PresentationContext] names for a portal, with the dismissal policy, dim,
/// barrier, focus, Escape, Back and the screen reader's dismiss of a route,
/// but nothing is pushed, so the touch that presented it is never
/// cancelled: a hold that opens a context menu keeps its finger on the rows.
///
/// The content's `PopScope`s are not asked. As on a route, new touches reach
/// what is below as soon as the presentation leaves, while its close plays on.
///
/// Unlike a route's, its barrier does not hide what is below from screen
/// readers: Flutter puts the semantics of an overlay portal's child under
/// its anchor, so screen readers find the presentation right after [child],
/// as they find the menu of a `RawMenuAnchor`. The labelled barrier is
/// there as on a route.
///
/// The focus moves in at the open (see [Presentation.initialFocus]), Tab
/// stays inside while the presentation is modal, and the focus goes back
/// to what had it as soon as the presentation starts to leave, or to what
/// had it before that when it is gone.
///
/// See also:
///
///  * `PresentationRoute`, the shell that pushes a route.
///  * [Presentation], what it shows.
///  * [OverlayPortal], the Flutter widget that shows an overlay child.
class const PresentationPortal({
  /// Presents and dismisses.
  required final PresentationPortalController controller,

  /// What is presented.
  required final Presentation<Object?, Presented> presentation,

  /// What the portal sits on: the source of the presentation.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Shows [presentation] over [child] when [controller] presents it.
  this;

  @override
  State<PresentationPortal> createState() => _PresentationPortalState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('controller', controller))
      ..add(DiagnosticsProperty('presentation', presentation));
  }
}

class _PresentationPortalState()
    extends State<PresentationPortal>
    implements PresentationHandle, PopEntry<Object?> {
  final OverlayPortalController _overlay = OverlayPortalController();
  final ValueNotifier<bool> _canPop = ValueNotifier<bool>(true);
  final FocusScopeNode _scope = FocusScopeNode(
    debugLabel: 'PresentationPortal',
  );
  late final PresentationSession _session;
  ModalRoute<Object?>? _route;
  FocusNode? _restore;

  @override
  void initState() {
    super.initState();
    _session = PresentationSession(
      presentation: () => widget.presentation,
      dismiss: dismiss,
    );
    widget.controller._portal = this;
  }

  @override
  void didUpdateWidget(PresentationPortal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      if (identical(oldWidget.controller._portal, this)) {
        oldWidget.controller._portal = null;
      }
      widget.controller._portal = this;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session.followScrollable(Scrollable.maybeOf(context)?.position);
    final route = ModalRoute.of(context);
    if (identical(route, _route)) return;
    _route?.unregisterPopEntry(this);
    _route = route;
    route?.registerPopEntry(this);
  }

  @override
  void dispose() {
    if (identical(widget.controller._portal, this)) {
      widget.controller._portal = null;
    }
    _route?.unregisterPopEntry(this);
    if (_session.end()) {
      final presentation = widget.presentation;
      final result = _session.result;
      // After the frame: the tree is locked while it drops the portal, and
      // what hears of the end may rebuild it.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => presentation.dismissed(result),
      );
    }
    _session.dispose();
    _canPop.dispose();
    _scope.dispose();
    super.dispose();
  }

  void _present() {
    if (_session.motion != null) {
      if (!_session.isDismissing) return;
      _canPop.value = false;
      _session.reopen();
    } else {
      _session.commit(PresentationEnvironment.of(context));
      _restore = FocusManager.instance.primaryFocus;
      _canPop.value = false;
      _overlay.show();
    }
    final motion = _session.motion;
    // After the frame: the scope's node joins the focus tree only in the
    // build that shows the overlay, and a content brought back stays out of
    // focus until the build that ends its leave; a scope node asked before
    // that drops the request, and the clock's publish phase may come first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (identical(_session.motion, motion) && !_session.isDismissing) {
        _scope.requestFocus();
      }
    });
  }

  bool _end() {
    if (!_session.end()) return false;
    widget.presentation.dismissed(_session.result);
    return true;
  }

  @override
  void dismiss(DismissTrigger trigger, [Object? result]) {
    if (_session.motion == null || _session.isDismissing) return;
    if (!_session.admits(trigger)) return;
    final resolved = _session.resultOf(result);
    _canPop.value = true;
    _restoreFocus();
    if (!_session.leave(resolved)) _didLeave();
  }

  // An opener that is gone hands the focus to the scope around the portal,
  // which gives it to what had it before.
  void _restoreFocus() {
    if (!_scope.hasFocus) return;
    final restore = _restore;
    if (restore != null &&
        (restore.context?.mounted ?? false) &&
        restore.canRequestFocus) {
      restore.requestFocus();
    } else {
      _scope.unfocus(disposition: UnfocusDisposition.previouslyFocusedChild);
    }
  }

  @override
  bool canDismiss(DismissTrigger trigger) =>
      _session.motion != null &&
      !_session.isDismissing &&
      widget.presentation.dismiss.allows(trigger);

  void _didLeave() {
    if (!_end()) return;
    _restoreFocus();
    _restore = null;
    if (mounted) _overlay.hide();
  }

  @override
  void beginInteraction() {}

  @override
  void endInteraction() {}

  @override
  bool get isDismissing => _session.isDismissing;

  @override
  ValueListenable<bool> get dismissing => _session.dismissing;

  @override
  ValueListenable<bool> get canPopNotifier => _canPop;

  @override
  void onPopInvoked(bool didPop) {}

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop) dismiss(DismissTrigger.back, result);
  }

  // Screen readers find an overlay portal's child under the node of the
  // portal's own child, among that node's children in an order they read by
  // geometry, where a full-screen presentation comes first. A node of its own
  // after the source, with nothing else under it, carries the presentation.
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(0),
          child: widget.presentation.dismissesOnOutsideTap
              ? TapRegion(groupId: this, child: widget.child)
              : widget.child,
        ),
        Positioned.fill(
          child: OverlayPortal(
            controller: _overlay,
            overlayLocation: presentationOverlayLocationOf(context),
            overlayChildBuilder: _content,
            child: Semantics(sortKey: const OrdinalSortKey(1)),
          ),
        ),
      ],
    ),
  );

  Widget _content(BuildContext context) {
    if (_session.motion == null) return const SizedBox.shrink();
    final presentation = widget.presentation;
    final content = Stack(
      fit: StackFit.expand,
      children: [
        PresentationBarrier(
          session: _session,
          label: presentation.barrierLabel,
          onTap: () => dismiss(DismissTrigger.outsideTap),
        ),
        Semantics(
          sortKey: const OrdinalSortKey(0),
          child: FocusScope(
            node: _scope,
            child: PresentationRoot(
              session: _session,
              allows: presentation.dismiss.allows,
              dismiss: dismiss,
              edges: () => _session.edgesOr(TraversalEdgeBehavior.parentScope),
              tapRegion: this,
              child: PresentedContent(
                session: _session,
                handle: this,
                onLeave: _didLeave,
              ),
            ),
          ),
        ),
      ],
    );
    // An overlay portal's child joins the semantics tree under its anchor,
    // so a barrier blocking what was painted before it would drop the whole
    // screen, the presentation and its anchor included; in a container of
    // its own it blocks nothing, and what is below stays readable. It paints
    // in the overlay's own layer, so without one of its own each frame of its
    // motion would paint all that lies there again, the app's ground included,
    // and all glass would read it anew.
    return RepaintBoundary(
      child: PresentationInert(
        session: _session,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: content,
        ),
      ),
    );
  }
}
