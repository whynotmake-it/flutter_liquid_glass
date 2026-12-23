import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BarsWithRulers({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: const GlassDynamicColor.withBrightness(
      color: Color(0xFFDCE7E3),
      darkColor: Color(0xFF14231F),
    ),
    navigationBar: GlassNavigationBar(
      title: const Text('Title'),
      leading: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: () {},
        ),
      ],
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.search),
          semanticLabel: 'Search',
          onPressed: () {},
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        const GlassBarSpacer(),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'Add',
          onPressed: () {},
        ),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.tray),
          semanticLabel: 'Archive',
          onPressed: () {},
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.folder),
          semanticLabel: 'Move',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton(label: const Text('Reply'), onPressed: () {}),
      ],
    ),
    child: Builder(
      builder: (context) => CustomPaint(
        painter: _Rulers(
          bar: GlassNavigationBar.metricsOf(context),
          row: GlassNavigationBar.heightOf(context),
          side: GlassNavigationBar.sideInsetOf(context),
          toolbar: GlassToolbar.metricsOf(context),
          toolbarSide: GlassToolbar.sideInsetOf(context),
          toolbarBottom: GlassToolbar.bottomInsetOf(context),
          top: MediaQuery.viewPaddingOf(context).top,
          ink: GlassDynamicColor.resolve(GlassColors.systemRed, context),
        ),
      ),
    ),
  );
}

class const _Rulers({
  required final GlassBarMetrics bar,
  required final double row,
  required final double side,
  required final GlassBarMetrics toolbar,
  required final double toolbarSide,
  required final double toolbarBottom,
  required final double top,
  required final Color ink,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final under = top + row + 8;
    final icon = bar.minButtonWidth + 2 * bar.capsulePadding;
    final pair = icon + bar.buttonGap + bar.minButtonWidth;
    final right = size.width - side;
    _across(canvas, 0, side, under);
    _across(canvas, side, side + icon, under);
    _across(canvas, right - icon, right, under);
    _across(canvas, right - icon - bar.groupGap, right - icon, under + 16);
    _across(
      canvas,
      right - icon - bar.groupGap - pair,
      right - icon - bar.groupGap,
      under,
    );
    _down(canvas, side + icon + 10, top, top + bar.capsuleHeight);
    _down(canvas, side + icon + 38, top, top + row);

    final floor = size.height - toolbarBottom;
    final high = floor - toolbar.capsuleHeight;
    final two =
        2 * toolbar.minButtonWidth +
        toolbar.buttonGap +
        2 * toolbar.capsulePadding;
    _across(canvas, 0, toolbarSide, high - 20);
    _across(canvas, toolbarSide, toolbarSide + two, high - 20);
    _down(canvas, toolbarSide + two + 10, high, floor);
    _down(canvas, toolbarSide + two + 38, floor, size.height);
  }

  void _across(Canvas canvas, double from, double to, double y) {
    _line(canvas, Offset(from, y), Offset(to, y), const Offset(0, 3));
    final text = _text(to - from);
    text.paint(canvas, Offset((from + to - text.width) / 2, y + 3));
  }

  void _down(Canvas canvas, double x, double from, double to) {
    _line(canvas, Offset(x, from), Offset(x, to), const Offset(3, 0));
    final text = _text(to - from);
    text.paint(canvas, Offset(x + 4, (from + to - text.height) / 2));
  }

  void _line(Canvas canvas, Offset from, Offset to, Offset tick) {
    final pen = Paint()
      ..color = ink
      ..strokeWidth = 0.75;
    canvas
      ..drawLine(from, to, pen)
      ..drawLine(from - tick, from + tick, pen)
      ..drawLine(to - tick, to + tick, pen);
  }

  TextPainter _text(double points) => TextPainter(
    text: TextSpan(
      text: '${points.round()}',
      style: TextStyle(
        color: ink,
        fontSize: 9,
        fontFamily: 'Inter',
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(_Rulers old) => ink != old.ink || bar != old.bar;
}
// #enddocregion

const demo = Demo(
  child: BarsWithRulers(),
  frame: DemoFrame.phone,
  width: 760,
  height: 440,
  zoom: 1.9,
);
