import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Welcome({super.key}) extends StatefulWidget {
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState() extends State<Welcome> {
  static const _steps = [
    (CupertinoIcons.camera_fill, 'Take a picture of a leaf'),
    (CupertinoIcons.drop_fill, 'Hear when it wants water'),
    (CupertinoIcons.chart_bar_fill, 'Watch it grow'),
  ];

  // #docregion look
  final _pages = PageController();
  var _page = 0;

  bool get _last => _page == _steps.length - 1;

  void _turnTo(int page) => unawaited(
    _pages.animateToPage(
      page,
      duration: GlassPageScrollPhysics.turnFromCodeDuration,
      curve: GlassPageScrollPhysics.turnFromCodeCurve,
    ),
  );

  Widget _tour() => GlassPageView(
    controller: _pages,
    onPageChanged: (page) => setState(() => _page = page),
    children: [for (final (icon, text) in _steps) StepPage(icon, text)],
  );

  Widget _next() => GlassButton.prominent(
    onPressed: () => _turnTo(_last ? 0 : _page + 1),
    child: Text(_last ? 'Start again' : 'Next'),
  );
  // #enddocregion look

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Column(
        spacing: 16,
        children: [
          Expanded(child: _tour()),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _next(),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

class const StepPage(final IconData icon, final String text, {super.key})
    extends StatelessWidget {
  static const _white = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 28,
    children: [
      GlassSurface(
        shape: const LiquidOval(),
        child: SizedBox.square(
          dimension: 150,
          child: Icon(icon, size: 64, color: _white),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _white,
            fontSize: 30,
            height: 1.15,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Color(0x66000000), blurRadius: 16)],
          ),
        ),
      ),
    ],
  );
}

const demo = Demo(
  child: Welcome(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.bloom,
);
