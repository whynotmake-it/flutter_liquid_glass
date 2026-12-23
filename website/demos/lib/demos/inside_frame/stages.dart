import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/inside_measured/_ink.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const StagesOfAFrame({super.key}) extends StatelessWidget {
  static const _tile = Size(134, 190);
  static const _pane = Size(108, 150);
  static final _page = Photo.coast.image;
  static final _copy = ResizeImage(_page, height: 95);

  @override
  Widget build(BuildContext context) {
    final ink = FigureInk.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        for (final (name, picture) in [
          ('the page', _photo(_page)),
          ('a small copy', _photo(_copy, quality: FilterQuality.none)),
          (
            'its blur',
            ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: 5,
                sigmaY: 5,
                tileMode: TileMode.clamp,
              ),
              child: _photo(_page),
            ),
          ),
          ('the distance', CustomPaint(painter: _Distance(ink))),
          (
            'the glass',
            const Center(
              child: LiquidGlassLayer(
                child: LiquidGlass(
                  shape: LiquidRoundedSuperellipse(radius: 34),
                  child: SizedBox(width: 108, height: 150),
                ),
              ),
            ),
          ),
        ])
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              SizedBox.fromSize(
                size: _tile,
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [_photo(_page), picture],
                  ),
                ),
              ),
              Text(
                name,
                style: TextStyle(
                  color: ink.ink,
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
      ],
    );
  }

  static Widget _photo(
    ImageProvider image, {
    FilterQuality quality = FilterQuality.medium,
  }) => Image(
    image: image,
    fit: BoxFit.cover,
    alignment: const Alignment(0.35, 0),
    filterQuality: quality,
  );
}

class _Distance(final FigureInk ink) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ink.pane);
    final edge = RSuperellipse.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: StagesOfAFrame._pane.width,
        height: StagesOfAFrame._pane.height,
      ),
      const Radius.circular(34),
    );
    for (var depth = 0; depth < 48; depth += 6) {
      canvas.drawRSuperellipse(
        edge.deflate(depth.toDouble()),
        Paint()..color = Color.lerp(ink.edge, ink.pane, depth / 48)!,
      );
    }
  }

  @override
  bool shouldRepaint(_Distance old) => old.ink != ink;
}
// #enddocregion

const demo = Demo(
  child: StagesOfAFrame(),
  height: 260,
  padding: EdgeInsets.zero,
  narrowest: 760,
);
