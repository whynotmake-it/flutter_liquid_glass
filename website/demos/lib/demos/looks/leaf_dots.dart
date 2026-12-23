import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/leaf_dots.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Walks({super.key}) extends StatefulWidget {
  @override
  State<Walks> createState() => _WalksState();
}

class _WalksState() extends State<Walks> {
  static const _walks = [
    (Photo.alpine, 'Lake loop'),
    (Photo.coast, 'Cliff path'),
    (Photo.bloom, 'Flower market'),
    (Photo.dunes, 'First ridge'),
    (Photo.aurora, 'Night shore'),
  ];

  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _turnTo(int page) {
    setState(() => _page = page);
    unawaited(
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      PageView(
        controller: _pages,
        onPageChanged: (page) => setState(() => _page = page),
        children: [
          for (final (photo, name) in _walks)
            Stack(
              fit: StackFit.expand,
              children: [
                Image(image: photo.image, fit: BoxFit.cover),
                Align(
                  alignment: const Alignment(0, 0.3),
                  child: PhotoText(name, size: 16, weight: FontWeight.w700),
                ),
              ],
            ),
        ],
      ),
      Align(
        alignment: const Alignment(0, 0.8),
        // #docregion look
        child: RawGlassPageControl(
          count: _walks.length,
          page: _page,
          semanticLabel: 'Walk',
          onChanged: _turnTo,
          builder: (context, details) =>
              LeafDots(details: details, color: const Color(0xFF8CF29A)),
        ),
        // #enddocregion look
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Walks(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 3,
);
