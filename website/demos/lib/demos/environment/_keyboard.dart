import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A keyboard for a stage that has none: it rises while a text field of
/// [child] has the focus, and the view insets of [child] say how high it is.
class const StageKeyboard({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<StageKeyboard> createState() => _StageKeyboardState();
}

class _StageKeyboardState() extends State<StageKeyboard> {
  static const double _height = 262;

  final _risen = MotionValue<double>(0);

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_follow);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_follow);
    super.dispose();
  }

  void _follow() {
    final focused = FocusManager.instance.primaryFocus?.context;
    final typing =
        focused?.findAncestorStateOfType<EditableTextState>() != null;
    final target = typing ? 1.0 : 0.0;
    if (_risen.target == target) return;
    withSpring(const Spring.response(0.4), () => _risen.target = target);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _risen,
    builder: (context, risen, child) {
      final height = _height * risen.clamp(0.0, 1.0);
      return Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery(
            data: MediaQuery.of(context).copyWith(
              viewInsets: EdgeInsets.only(bottom: height),
            ),
            child: child!,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: height - _height,
            height: _height,
            child: const _Keys(),
          ),
        ],
      );
    },
    child: widget.child,
  );
}

class const _Keys() extends StatelessWidget {
  static const _rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];

  @override
  Widget build(BuildContext context) {
    final dark = GlassTraits.of(context).brightness == Brightness.dark;
    final cap = dark ? const Color(0xFF6B6B70) : const Color(0xFFFFFFFF);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2B2B2D) : const Color(0xFFD9DBE1),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
        child: LayoutBuilder(
          builder: (context, room) {
            final pitch = room.maxWidth / 10;
            return Column(
              spacing: 10,
              children: [
                for (final row in _rows)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final letter in row.split(''))
                        _Key(letter, width: pitch, cap: cap),
                    ],
                  ),
                _Key('space', width: pitch * 5, cap: cap, size: 15),
              ],
            );
          },
        ),
      ),
    );
  }
}

class const _Key(
  final String text, {
  required final double width,
  required final Color cap,
  final double size = 21,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: width - 6,
    height: 43,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: cap,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(text, style: TextStyle(fontSize: size)),
  );
}
