import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CodeField({super.key}) extends StatefulWidget {
  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState() extends State<CodeField> {
  static const _code = '4817';

  // #docregion look
  final _caret = CaretBlinkMotion(visible: true);
  var _typed = '';

  void _type() {
    _caret.reset(_caret.clock.now);
    setState(
      () =>
          _typed = _typed == _code ? '' : _code.substring(0, _typed.length + 1),
    );
  }

  Widget _box(int i) => _DigitBox(
    child: i == _typed.length
        ? MotionScope(
            motion: _caret,
            child: MotionTransition(
              opacity: _caret.opacityListenable,
              child: const _Caret(),
            ),
          )
        : Text(i < _typed.length ? _typed[i] : ''),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _type,
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [for (var i = 0; i < _code.length; i++) _box(i)],
      ),
    ),
  );
}
// #enddocregion

class const _DigitBox({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 56,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: GlassDynamicColor.resolve(
        GlassColors.secondarySystemGroupedBackground,
        context,
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: GlassDynamicColor.resolve(GlassColors.label, context),
      ),
      child: child,
    ),
  );
}

class const _Caret() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 2.5,
    height: 28,
    child: ColoredBox(
      color: GlassDynamicColor.resolve(GlassColors.systemBlue, context),
    ),
  );
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: CodeField()),
  height: 260,
  zoom: 2.2,
);
