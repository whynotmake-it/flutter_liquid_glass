import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A phone's keyboard for a stage that has none: it rises while a text field
/// of [child] has the focus, and the view insets below say so.
class const DemoKeyboard({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<DemoKeyboard> createState() => _DemoKeyboardState();
}

class _DemoKeyboardState() extends State<DemoKeyboard> {
  static const double _height = 258;

  final _shown = MotionValue<double>(0);

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusMoved);
    _shown.addListener(_reveal);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusMoved);
    super.dispose();
  }

  EditableTextState? get _typing => FocusManager.instance.primaryFocus?.context
      ?.findAncestorStateOfType<EditableTextState>();

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final field = _typing?.renderEditable;
    if (field == null || _shown.target == 0) return;
    field.showOnScreen(rect: (Offset.zero & field.size).inflate(28));
  });

  void _focusMoved() {
    final target = _typing == null ? 0.0 : 1.0;
    if (_shown.target == target) return;
    withSpring(
      const Spring.response(0.4),
      () => _shown.target = target,
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _shown,
    builder: (context, shown, child) {
      final height = _height * shown.clamp(0.0, 1.0);
      final media = MediaQuery.of(context);
      return Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery(
            data: media.copyWith(
              viewInsets: EdgeInsets.only(bottom: height),
              padding: height > media.viewPadding.bottom
                  ? media.padding.copyWith(bottom: 0)
                  : null,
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
    child: Navigator(
      onGenerateRoute: (settings) =>
          GlassPageRoute<void>(builder: (context) => widget.child),
    ),
  );
}

class const _Keys() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _KeysPainter(
      dark: GlassTraits.of(context).brightness == Brightness.dark,
    ),
  );
}

class const _KeysPainter({required final bool dark}) extends CustomPainter {
  static const _rows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'];

  @override
  void paint(Canvas canvas, Size size) {
    final board = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        board,
        topLeft: const Radius.circular(26),
        topRight: const Radius.circular(26),
      ),
      Paint()..color = dark ? const Color(0xFF2B2B2D) : const Color(0xFFD9DBE1),
    );
    final cap = Paint()
      ..color = dark ? const Color(0xFF6B6B70) : const Color(0xFFFFFFFF);
    final ink = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final pitch = (size.width - 8) / 10;
    void key(Rect box, String text, {double fontSize = 21}) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(8)),
        cap,
      );
      final label = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(color: ink, fontSize: fontSize, fontFamily: 'Inter'),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label
        ..paint(canvas, box.center - label.size.center(Offset.zero))
        ..dispose();
    }

    for (final (row, letters) in _rows.indexed) {
      final start = (size.width - pitch * letters.length) / 2;
      for (var i = 0; i < letters.length; i++) {
        key(
          Rect.fromLTWH(start + i * pitch + 3, 14 + row * 53, pitch - 6, 43),
          letters[i],
        );
      }
    }
    key(
      Rect.fromLTWH(size.width * 0.25, 14 + 3 * 53, size.width * 0.5, 43),
      'space',
      fontSize: 15,
    );
  }

  @override
  bool shouldRepaint(_KeysPainter old) => dark != old.dark;
}
