import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

GlassArrangementFrames _split({
  GlassSplitProperties primary = const GlassSplitProperties(),
  GlassSplitProperties secondary = const GlassSplitProperties(),
  Set<Axis> axes = const {Axis.horizontal},
  Size size = const Size(1000, 300),
  bool regularWidth = true,
  TextDirection textDirection = TextDirection.ltr,
}) => resolveGlassArrangement(
  GlassArrangementLayout.split(
    axes: axes,
    primary: primary,
    secondary: secondary,
  ),
  size: size,
  regularWidth: regularWidth,
  textDirection: textDirection,
  intrinsic: (_, _) => 1,
);

GlassSplitProperties _width({
  GlassDimension preferred = GlassDimension.automatic,
  GlassDimension minimum = GlassDimension.automatic,
  GlassDimension maximum = GlassDimension.automatic,
}) => GlassSplitProperties(
  width: GlassDimensionRange(
    preferred: preferred,
    minimum: minimum,
    maximum: maximum,
  ),
);

double _primaryWidth(GlassSplitProperties primary) =>
    _split(primary: primary).primary!.width;

void main() {
  test('a regular width stands the children side by side, the primary '
      'leading, in equal halves by default (arrangement passport)', () {
    final frames = _split();
    expect(frames.primary, const Rect.fromLTWH(0, 0, 500, 300));
    expect(frames.secondary, const Rect.fromLTWH(500, 0, 500, 300));
    final duo = _split(size: const Size(867, 669));
    expect(duo.primary!.width, 433.5);
  });

  test("the primary's width: a fraction, an absolute length, its own, the "
      'minimum winning and the maximum clamping', () {
    expect(
      _primaryWidth(_width(preferred: const GlassDimension.fractional(0.25))),
      250,
    );
    expect(
      _primaryWidth(_width(preferred: const GlassDimension.absolute(300))),
      300,
    );
    expect(_primaryWidth(_width(preferred: GlassDimension.intrinsic)), 1);
    expect(
      _primaryWidth(
        _width(
          preferred: const GlassDimension.fractional(0.1),
          minimum: const GlassDimension.absolute(200),
        ),
      ),
      200,
    );
    expect(
      _primaryWidth(
        _width(
          preferred: const GlassDimension.fractional(0.8),
          maximum: const GlassDimension.absolute(300),
        ),
      ),
      300,
    );
    expect(
      _primaryWidth(
        _width(
          preferred: const GlassDimension.fractional(0.8),
          maximum: const GlassDimension.fractional(0.5),
        ),
      ),
      500,
    );
    expect(
      _split(
        size: const Size(867, 669),
        primary: _width(
          preferred: const GlassDimension.fractional(0.3),
          minimum: const GlassDimension.absolute(150),
        ),
      ).primary!.width,
      moreOrLessEquals(260.1),
    );
  });

  test('a compact width shows the child of the higher layout priority '
      'alone, the primary on a tie; a split keeps both', () {
    final compact = _split(regularWidth: false, size: const Size(402, 874));
    expect(compact.primary, const Rect.fromLTWH(0, 0, 402, 874));
    expect(compact.secondary, isNull);
    final priority = _split(
      regularWidth: false,
      size: const Size(402, 874),
      secondary: const GlassSplitProperties(layoutPriority: 1000),
    );
    expect(priority.primary, isNull);
    expect(priority.secondary, const Rect.fromLTWH(0, 0, 402, 874));
    expect(
      _split(
        secondary: const GlassSplitProperties(layoutPriority: 1000),
      ).primary!.width,
      500,
    );
  });

  test('the vertical axis stacks on a compact width, the primary on top, and '
      'shows the primary alone on a regular one; both axes split across', () {
    final stacked = _split(
      axes: const {Axis.vertical},
      regularWidth: false,
      size: const Size(400, 600),
      primary: const GlassSplitProperties(
        height: GlassDimensionRange(
          preferred: GlassDimension.fractional(0.25),
        ),
      ),
    );
    expect(stacked.primary, const Rect.fromLTWH(0, 0, 400, 150));
    expect(stacked.secondary, const Rect.fromLTWH(0, 150, 400, 450));
    final halves = _split(
      axes: const {Axis.vertical},
      regularWidth: false,
      size: const Size(400, 600),
    );
    expect(halves.primary!.height, 300);
    final regular = _split(axes: const {Axis.vertical});
    expect(regular.primary, const Rect.fromLTWH(0, 0, 1000, 300));
    expect(regular.secondary, isNull);
    final both = _split(axes: const {Axis.horizontal, Axis.vertical});
    expect(both.primary, const Rect.fromLTWH(0, 0, 500, 300));
  });

  test('an overlay lays both over the whole, the primary on top; right to '
      'left puts the primary on the right', () {
    final overlay = resolveGlassArrangement(
      const GlassArrangementLayout.overlay(),
      size: const Size(402, 874),
      regularWidth: false,
    );
    expect(overlay.primary, const Rect.fromLTWH(0, 0, 402, 874));
    expect(overlay.secondary, const Rect.fromLTWH(0, 0, 402, 874));
    expect(overlay.primaryOnTop, isTrue);
    final rtl = _split(
      textDirection: TextDirection.rtl,
      primary: _width(preferred: const GlassDimension.absolute(300)),
    );
    expect(rtl.primary, const Rect.fromLTWH(700, 0, 300, 300));
    expect(rtl.secondary, const Rect.fromLTWH(0, 0, 700, 300));
  });
}
