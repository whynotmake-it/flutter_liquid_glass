import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TimerPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.8),
    child: GlassButton(
      onPressed: () => showGlassFullScreen<void>(
        context: context,
        opaque: false,
        semanticLabel: 'Lights out',
        builder: (context) => const LightsOut(),
      ),
      child: const Text('Lights out'),
    ),
  );
  // #enddocregion look
}

class const LightsOut({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xB3000000),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          CupertinoIcons.moon_stars,
          size: 64,
          color: Color(0xFFFFFFFF),
        ),
        const SizedBox(height: 20),
        const Text(
          'Good night',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: Color(0xFFFFFFFF),
          ),
        ),
        const SizedBox(height: 32),
        GlassButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Not yet'),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TimerPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.aurora,
  height: 560,
);
