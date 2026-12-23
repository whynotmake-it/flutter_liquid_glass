import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Copies({super.key}) extends StatefulWidget {
  @override
  State<Copies> createState() => _CopiesState();
}

class _CopiesState() extends State<Copies> {
  static const _mint = Color(0xFF2FB47C);
  var _copies = 3.0;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassStepper(
    value: _copies,
    semanticLabel: 'Copies',
    onChanged: (copies) => setState(() => _copies = copies),
    style: GlassStepper.styleFrom(
      backgroundColor: _mint.withValues(alpha: 0.2),
      foregroundColor: _mint,
      dividerColor: _mint.withValues(alpha: 0.5),
      metrics: GlassStepperMetrics.ios.copyWith(
        size: const Size(124, 44),
        dividerHeight: 28,
        signLength: 17,
        signThickness: 2.5,
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: Copies(), height: 260, zoom: 2.6);
