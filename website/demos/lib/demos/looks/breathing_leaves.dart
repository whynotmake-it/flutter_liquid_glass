import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/breathing_leaves.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NameThisFlower({super.key}) extends StatefulWidget {
  @override
  State<NameThisFlower> createState() => _NameThisFlowerState();
}

enum _Step { ask, look, answer }

class _NameThisFlowerState() extends State<NameThisFlower> {
  static const _leaves = [
    Color(0xFF63E08A),
    Color(0xFFB9F56E),
    Color(0xFFFFE27A),
  ];

  var _step = _Step.ask;
  Timer? _search;

  @override
  void dispose() {
    _search?.cancel();
    super.dispose();
  }

  void _next() {
    _search?.cancel();
    setState(() => _step = _step == _Step.ask ? _Step.look : _Step.ask);
    if (_step != _Step.look) return;
    _search = Timer(
      const Duration(milliseconds: 2600),
      () => setState(() => _step = _Step.answer),
    );
  }

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: GlassButton(
      onPressed: _next,
      style: GlassButton.styleFrom(
        controlSize: GlassControlSize.large,
        minimumSize: const Size(252, 64),
        backgroundColor: const Color(0xFF14522F),
        foregroundColor: const Color(0xFFFFFFFF),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          SizedBox(
            width: 60,
            child: _step == _Step.look
                // #docregion look
                ? GlassActivityIndicator(
                    size: GlassActivityIndicatorSize.large,
                    semanticLabel: 'Looking for its name',
                    style: GlassActivityIndicatorStyle(
                      builder: (context, details) => FittedBox(
                        child: BreathingLeaves(
                          details: details,
                          colors: _leaves,
                        ),
                      ),
                    ),
                  )
                // #enddocregion look
                : Icon(
                    _step == _Step.ask
                        ? CupertinoIcons.camera_viewfinder
                        : CupertinoIcons.checkmark_seal_fill,
                    size: 30,
                  ),
          ),
          SizedBox(
            width: 136,
            child: Text(switch (_step) {
              _Step.ask => 'Name this flower',
              _Step.look => 'Looking closely',
              _Step.answer => 'Ranunculus',
            }),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: NameThisFlower(),
  backdrop: Backdrop.bloom,
  height: 300,
  zoom: 2.2,
  padding: EdgeInsets.all(8),
);
