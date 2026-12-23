import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Lantern({super.key}) extends StatefulWidget {
  @override
  State<Lantern> createState() => _LanternState();
}

class _LanternState() extends State<Lantern> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _selected,
    onDestinationSelected: (index) => setState(() => _selected = index),
    // #docregion look
    style: GlassTabBarStyle(
      builder: (context, details) => Stack(
        children: [
          Positioned.fill(
            child: GlassSelectorBody(details: details, role: GlassRole.bar),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _LanternLight(details.lens)),
          ),
          details.items(
            lens: GlassSelectorLens(
              details: details,
              color: const Color(0x12000000),
            ),
          ),
        ],
      ),
    ),
    // #enddocregion look
    destinations: const [
      GlassTabDestination(
        icon: Icon(CupertinoIcons.sun_max),
        selectedIcon: Icon(CupertinoIcons.sun_max_fill),
        label: Text('Today'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.tree),
        label: Text('Garden'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.book),
        selectedIcon: Icon(CupertinoIcons.book_fill),
        label: Text('Journal'),
      ),
    ],
  );
}

class const _LanternLight(final ValueListenable<GlassFrame> lens)
    extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = lens.value;
    final rect = frame.rect;
    if (rect == null) return;
    final light = Rect.fromCircle(
      center: rect.center,
      radius: size.height * (0.9 + 0.5 * frame.lift),
    );
    canvas
      ..clipRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height / 2),
        ),
      )
      ..drawOval(
        light,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xF2FFFFFF), Color(0x00FFFFFF)],
          ).createShader(light),
      );
  }

  @override
  bool shouldRepaint(_LanternLight oldDelegate) => lens != oldDelegate.lens;
}
// #enddocregion

const demo = Demo(
  child: Lantern(),
  backdrop: Backdrop.bloom,
  height: 360,
  zoom: 2.1,
);
