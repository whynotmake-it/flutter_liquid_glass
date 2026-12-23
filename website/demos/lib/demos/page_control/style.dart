import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Welcome({super.key}) extends StatefulWidget {
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState() extends State<Welcome> {
  var _page = 0;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageControl(
    count: 4,
    page: _page,
    onChanged: (page) => setState(() => _page = page),
    semanticLabel: 'Welcome',
    style: GlassPageControl.styleFrom(
      pageIndicatorColor: const Color(0x5923A36B),
      currentPageIndicatorColor: const Color(0xFF23A36B),
      platterColor: const Color(0x2923A36B),
      platterIndicatorColor: const Color(0x7323A36B),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: Welcome(), height: 260, zoom: 3.4);
