import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const InkBar({super.key}) extends StatefulWidget {
  @override
  State<InkBar> createState() => _InkBarState();
}

class _InkBarState() extends State<InkBar> {
  static const _paper = Color(0xFFFFF8EA);
  static const _ink = Color(0xFF20201C);
  static const _tabs = [
    ('Today', CupertinoIcons.sun_max_fill),
    ('Garden', CupertinoIcons.tree),
    ('Journal', CupertinoIcons.book_fill),
  ];

  var _selected = 0;

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassSelector(
    layout: const TabBarSelectorLayout(),
    itemCount: _tabs.length,
    itemLabels: [for (final (name, _) in _tabs) name],
    selectedIndex: _selected,
    onChanged: (index) => setState(() => _selected = index),
    itemBuilder: (context, item) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 34),
      child: Icon(
        _tabs[item.index].$2,
        size: 26,
        color: item.states.contains(WidgetState.selected) ? _paper : _ink,
      ),
    ),
    builder: (context, details) => DecoratedBox(
      decoration: const ShapeDecoration(color: _paper, shape: StadiumBorder()),
      child: details.items(
        lens: CustomPaint(
          painter: _InkDrop(details.lens, _ink),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  // #enddocregion look
}

class const _InkDrop(final ValueListenable<GlassFrame> lens, final Color color)
    extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = lens.value.rect;
    if (rect == null) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_InkDrop oldDelegate) =>
      lens != oldDelegate.lens || color != oldDelegate.color;
}
// #enddocregion

const demo = Demo(
  child: InkBar(),
  backdrop: Backdrop.bloom,
  height: 360,
  zoom: 2.1,
);
