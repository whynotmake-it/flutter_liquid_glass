import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SunriseRefresh({
  required final GlassRefreshCallback onRefresh,
  super.key,
}) extends StatelessWidget {
  // #docregion look
  @override
  Widget build(BuildContext context) => RawGlassSliverRefreshControl(
    extent: 76,
    onRefresh: onRefresh,
    builder: (context, details) => CustomPaint(
      size: Size.infinite,
      painter: _Sunrise(details),
    ),
  );
  // #enddocregion look
}

class _Sunrise(final GlassRefreshDetails details) extends CustomPainter {
  this : super(repaint: Listenable.merge([details.reveal, details.spin]));

  @override
  void paint(Canvas canvas, Size size) {
    final risen = details.reveal.value;
    final horizon = Offset(size.width / 2, size.height - 22);
    final sun = horizon - Offset(0, 34 * risen - 14);
    final light = Paint()
      ..color = const Color(0xFFFF9F1C).withValues(alpha: risen)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        horizon - const Offset(44, 0),
        horizon + const Offset(44, 0),
        light,
      )
      ..clipRect(Rect.fromLTRB(0, 0, size.width, horizon.dy - 1.5))
      ..drawCircle(sun, 12, light);
    for (var ray = 0; ray < 12; ray++) {
      final angle = 2 * math.pi * (ray / 12 + details.spin.value.turns / 4);
      final toward = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(sun + toward * 18, sun + toward * 25 * risen, light);
    }
  }

  @override
  bool shouldRepaint(_Sunrise old) => old.details != details;
}

class const TidesPage({super.key}) extends StatelessWidget {
  static const _tides = [
    ('High', '04:12', '3.9 m'),
    ('Low', '10:31', '0.7 m'),
    ('High', '16:48', '4.1 m'),
    ('Low', '22:57', '0.6 m'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Tides')),
    child: GlassContentScroll(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SunriseRefresh(
            onRefresh: () =>
                Future<void>.delayed(const Duration(milliseconds: 1600)),
          ),
          SliverToBoxAdapter(
            child: Image(
              image: Photo.coast.image,
              height: 220,
              fit: BoxFit.cover,
            ),
          ),
          SliverSafeArea(
            top: false,
            sliver: GlassSliverListSection(
              layout: GlassListLayout.plain,
              itemCount: _tides.length,
              itemBuilder: (context, i) => GlassListRow(
                title: Text(_tides[i].$1),
                subtitle: Text(_tides[i].$2),
                detail: Text(_tides[i].$3),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: TidesPage(), frame: DemoFrame.phone, height: 520);
