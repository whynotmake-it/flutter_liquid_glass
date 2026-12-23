import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Shows a control whose parts each take focus and keep states of their
/// own, such as a compound picker's wheels or a calendar's title, arrows and
/// days, to its app as one control.
///
/// [focusNode] has focus while any part does, and hands focus given to it on
/// to [entry]. [statesController] shows disabled without [enabled], and
/// each of [shown] while the parts' [states] hold it, written
/// as soon as [parts] notifies; a state the app keeps there, such as selected
/// or error, stays. Tab order and each part's own focus are the parts'.
@internal
class const ControlGroup({
  /// The node of the whole control, or null for the group's own.
  required final FocusNode? focusNode,

  /// The part focus given to [focusNode] itself goes on to, such as the one
  /// Tab enters the control through.
  required final FocusNode entry,

  /// Whether the control is enabled; without it, [statesController] shows
  /// disabled.
  required final bool enabled,

  /// Where the group shows the control's states, or null.
  required final WidgetStatesController? statesController,

  /// Notifies when the parts' states change.
  required final Listenable parts,

  /// The parts' states now, of which the group shows [shown].
  required final Set<WidgetState> Function() states,

  /// The parts.
  required final Widget child,

  /// Whether [focusNode] takes focus, and so hands it to [entry], when the
  /// group is first built.
  final bool autofocus = false,

  /// The states of the parts the group shows: focused, hovered and dragged
  /// by default, and pressed too for parts that are buttons.
  final Set<WidgetState> shown = const {
    WidgetState.focused,
    WidgetState.hovered,
    WidgetState.dragged,
  },
  super.key,
}) extends StatefulWidget {
  /// Creates a group that shows the parts in [child] as one control.
  this;

  @override
  State<ControlGroup> createState() => _ControlGroupState();
}

class _ControlGroupState() extends State<ControlGroup> {
  Set<WidgetState> _written = const {};
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    widget.parts.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(ControlGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_focusChanged);
      if (widget.focusNode != null) {
        _ownFocus?.dispose();
        _ownFocus = null;
      }
      _focus.addListener(_focusChanged);
    }
    if (oldWidget.parts != widget.parts) {
      oldWidget.parts.removeListener(_sync);
      widget.parts.addListener(_sync);
    }
    if (oldWidget.statesController != widget.statesController) {
      _written = const {};
    }
    _sync();
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    widget.parts.removeListener(_sync);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_focus.hasPrimaryFocus) widget.entry.requestFocus();
  }

  void _sync() {
    final controller = widget.statesController;
    if (controller == null) return;
    final shown = {
      if (!widget.enabled) WidgetState.disabled,
      ...widget.states().intersection(widget.shown),
    };
    final next = {
      for (final state in controller.value)
        if (state != WidgetState.disabled &&
            !widget.shown.contains(state) &&
            !_written.contains(state))
          state,
      ...shown,
    };
    _written = shown;
    if (!setEquals(next, controller.value)) controller.value = next;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    autofocus: widget.autofocus,
    skipTraversal: true,
    includeSemantics: false,
    child: widget.child,
  );
}
