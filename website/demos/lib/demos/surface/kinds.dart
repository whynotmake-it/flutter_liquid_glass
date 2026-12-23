import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Kinds({super.key}) extends StatelessWidget {
  static const _tint = Color(0xB3123C8C);
  static const _white = Color(0xFFFFFFFF);

  Widget _sample(String name, Glass glass, {Color? ink}) => GlassSurface(
    glass: glass,
    child: SizedBox(
      width: 168,
      height: 56,
      child: Center(
        child: Text(
          name,
          style: TextStyle(color: ink, fontWeight: FontWeight.w600),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 14,
    runSpacing: 14,
    children: [
      // #docregion look
      _sample('Regular', const Glass.regular()),
      _sample('Regular, tinted', const Glass.regular(tint: _tint), ink: _white),
      _sample('Clear', const Glass.clear(), ink: _white),
      _sample('Clear, tinted', const Glass.clear(tint: _tint), ink: _white),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Kinds(),
  backdrop: Backdrop.bloom,
  height: 320,
  zoom: 1.8,
);
