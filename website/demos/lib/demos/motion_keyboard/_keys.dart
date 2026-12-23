import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Shows [keys] below [child] and lights the ones held down.
class const KeyCaps({
  required final List<(LogicalKeyboardKey, String)> keys,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<KeyCaps> createState() => _KeyCapsState();
}

class _KeyCapsState() extends State<KeyCaps> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_changed);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_changed);
    super.dispose();
  }

  bool _changed(KeyEvent event) {
    if (widget.keys.any((key) => key.$1 == event.logicalKey)) setState(() {});
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final held = HardwareKeyboard.instance.logicalKeysPressed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 18,
      children: [
        widget.child,
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            for (final (key, name) in widget.keys)
              _Cap(name, isDown: held.contains(key)),
          ],
        ),
      ],
    );
  }
}

class const _Cap(final String name, {required final bool isDown})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GlassDynamicColor.resolve(
        isDown ? GlassColors.label : GlassColors.systemBackground,
        context,
      ),
      borderRadius: BorderRadius.circular(7),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 30),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Text(
          name,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: GlassDynamicColor.resolve(
              isDown ? GlassColors.systemBackground : GlassColors.label,
              context,
            ),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}
