import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DoorCode({super.key}) extends StatelessWidget {
  static const _length = 5;
  static const _none = Color(0x00000000);

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassTextField(
    semanticLabel: 'Code from the message',
    keyboardType: TextInputType.number,
    autofillHints: const [AutofillHints.oneTimeCode],
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    maxLength: _length,
    builder: (context, details) => Stack(
      alignment: Alignment.center,
      children: [
        ValueListenableBuilder(
          valueListenable: details.controller,
          builder: (context, value, _) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              for (var i = 0; i < _length; i++)
                _Digit(
                  value.text.characters.elementAtOrNull(i) ?? '',
                  isDone: value.text.length == _length,
                ),
            ],
          ),
        ),
        Positioned.fill(
          child: details.text(
            style: const TextStyle(color: _none),
            cursorColor: _none,
            selectionColor: _none,
            handleColor: _none,
            scale: GlassTextScale.fixed(context),
          ),
        ),
      ],
    ),
  );
  // #enddocregion look
}

class const _Digit(final String digit, {required final bool isDone})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GlassSurface(
      shape: const LiquidRoundedSuperellipse(radius: 14),
      glass: Glass.regular(tint: isDone ? GlassColors.systemGreen : null),
      child: SizedBox(
        width: 46,
        height: 58,
        child: Center(
          child: GlassDefaultTextStyle(
            role: GlassTextRole.title1,
            child: Text(digit),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: DoorCode(),
  backdrop: Backdrop.city,
  height: 300,
  zoom: 2.3,
);
