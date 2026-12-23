import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/environment/_keyboard.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CaptionPage({super.key}) extends StatefulWidget {
  @override
  State<CaptionPage> createState() => _CaptionPageState();
}

class _CaptionPageState() extends State<CaptionPage> {
  // #docregion guide
  late final _keyboard = GlassKeyboardGuide(
    clock: MotionClockScope.of(context),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboard.read(context);
  }
  // #enddocregion guide

  @override
  void dispose() {
    _keyboard.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rest = MediaQuery.viewPaddingOf(context).bottom + 12;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Photo.coast.image, fit: BoxFit.cover),
        ValueListenableBuilder(
          valueListenable: _keyboard,
          builder: (context, height, card) => Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              math.max(rest, height + 12),
            ),
            child: card,
          ),
          child: const Align(
            alignment: Alignment.bottomCenter,
            child: CaptionCard(),
          ),
        ),
      ],
    );
  }
}

class const CaptionCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    shape: const LiquidRoundedSuperellipse(radius: 26),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
      child: Row(
        children: [
          const Expanded(
            child: GlassTextField(
              placeholder: 'Add a caption',
              style: GlassTextFieldStyle(
                borderStyle: GlassTextFieldBorderStyle.none,
              ),
            ),
          ),
          GlassButton.prominent(
            onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: StageKeyboard(child: CaptionPage()),
  frame: DemoFrame.phone,
);
