import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A capsule of tinted glass that works for as long as a finger holds it:
/// [onHeld] hears the hold start and end.
///
/// The press is `RawGlassButton`'s, so the glass lifts, leans and glows as a
/// button's does. A key or a screen reader cannot hold, so it calls [onTap].
class const PourButton({
  required final ValueChanged<bool> onHeld,
  required final VoidCallback onTap,
  required final Color color,
  required final String semanticLabel,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<PourButton> createState() => _PourButtonState();
}

class _PourButtonState() extends State<PourButton> {
  final _states = WidgetStatesController();
  var _held = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  void _onStates() {
    final held = _states.value.contains(WidgetState.pressed);
    if (held == _held) return;
    _held = held;
    widget.onHeld(held);
  }

  @override
  Widget build(BuildContext context) => RawGlassButton(
    onPressed: widget.onTap,
    statesController: _states,
    semanticLabel: widget.semanticLabel,
    builder: (context, details) => GlassSurface.live(
      frame: details.body,
      states: details.statesListenable,
      glass: Glass.regular(tint: widget.color),
      child: SizedBox(
        height: 56,
        child: GlassButtonLabel(
          controlSize: GlassControlSize.large,
          foregroundColor: const Color(0xFFFFFFFF),
          child: details.label,
        ),
      ),
    ),
    child: widget.child,
  );
}
