// Run with `flutter test --enable-impeller --enable-flutter-gpu`.
//
// Glass on an opaque ground (rendering/ground_layer.dart) keeps what it drew
// while the ground, what lies on it and the glass move along together by whole
// pixels, and draws again in the very frame anything on the ground changes.
@Tags(['composer'])
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _view = Size(780, 1040);
const _dpr = 2.0;

class const _Ground({required final Color color, super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGround(color);

  @override
  void updateRenderObject(BuildContext context, _RenderGround renderObject) =>
      renderObject.color = color;
}

class _RenderGround(Color color) extends RenderProxyBox {
  Color get color => _color;
  Color _color = color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.addLayer(LiquidGlassGroundLayer(offset & size, color: _color));
    super.paint(context, offset);
  }
}

class const _Rows(final int seed) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var y = 0.0, i = seed; y < size.height; y += 13, i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, 7),
        Paint()..color = Color(0xFF000000 | (i + 3) * 1299709 & 0xFFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_Rows oldDelegate) => oldDelegate.seed != seed;
}

// Nothing to see, and new in every [frame], so no glass keeps what it drew.
class const _Clear(final int frame) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..color = _none);

  @override
  bool shouldRepaint(_Clear oldDelegate) => oldDelegate.frame != frame;
}

// What a frame shows: a page, moved over another, with glass on it.
class const _Look({
  final double x = 0,
  final double y = 0,
  final Color color = const Color(0xFFF2F2F7),
  final int mark = 0,
  final int below = 0,
  final double knob = 0,
  final Color? tint,
  final bool ground = true,
  final int? fresh,
});

const _glass = Rect.fromLTWH(140, 180, 130, 60);
const _over = Rect.fromLTWH(170, 196, 60, 30);

Widget _button(Rect rect, Color? tint) => Positioned.fromRect(
  rect: rect,
  child: LiquidGlassLayer(
    child: LiquidGlass(
      shape: const LiquidRoundedSuperellipse(radius: 24),
      tint: tint,
      child: const SizedBox.expand(),
    ),
  ),
);

Widget _plainPage(_Look look) => _page(look, nests: false);

Widget _nestedPage(_Look look) => _page(look, nests: true);

Widget _page(_Look look, {required bool nests}) {
  final content = Stack(
    children: [
      const Positioned(
        left: 0,
        right: 0,
        top: 120,
        height: 200,
        child: RepaintBoundary(child: CustomPaint(painter: _Rows(0))),
      ),
      Positioned(
        left: 150,
        top: 200 + look.knob,
        width: 40,
        height: 20,
        child: RepaintBoundary(
          child: CustomPaint(painter: _Rows(11 + look.mark)),
        ),
      ),
      _button(_glass, look.tint),
      if (nests) _button(_over, null),
    ],
  );
  return look.ground
      ? _Ground(color: look.color, child: content)
      : ColoredBox(color: look.color, child: content);
}

const _kinds = 5;

// A frost, fake glass, clear glass, two shapes fused and one alone.
Widget _glassOf(int kind, Color? tint) => switch (kind) {
  0 => const LiquidGlassBackdropFilter(
    effect: LiquidGlassFilterEffect.frost(sigma: 8),
    child: SizedBox.expand(),
  ),
  1 => const LiquidGlassTheme(
    data: LiquidGlassThemeData(fallback: LiquidGlassFallback.always),
    child: LiquidGlassLayer(
      child: LiquidGlass(
        shape: LiquidRoundedSuperellipse(radius: 20),
        child: SizedBox.expand(),
      ),
    ),
  ),
  2 => const LiquidGlassLayer(
    settings: LiquidGlassSettings.ios27Clear(),
    child: LiquidGlass(shape: LiquidOval(), child: SizedBox.expand()),
  ),
  3 => LiquidGlassLayer(
    child: LiquidGlassBlendGroup(
      child: Row(
        spacing: 6,
        children: [
          for (final own in [tint, null])
            Expanded(
              child: LiquidGlass(
                shape: const LiquidRoundedSuperellipse(radius: 14),
                tint: own,
                child: const SizedBox.expand(),
              ),
            ),
        ],
      ),
    ),
  ),
  _ => LiquidGlassLayer(
    child: LiquidGlass(
      shape: const LiquidRoundedSuperellipse(radius: 24),
      tint: tint,
      child: const SizedBox.expand(),
    ),
  ),
};

// Glass of every kind side by side.
Widget _kindsPage(_Look look) => _Ground(
  color: look.color,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: CustomPaint(painter: _Rows(0))),
      ),
      for (var kind = 0; kind < _kinds; kind++)
        Positioned.fromRect(
          rect: Rect.fromLTWH(100, 36 + kind * 86, 200, 56),
          child: _glassOf(kind, look.tint),
        ),
    ],
  ),
);

// A page of glass of every kind, laid out by [seed]: on the page, on cards
// with grounds of their own, over other glass and across the page's edge.
Widget _randomPage(_Look look, int seed) {
  final random = Random(seed);
  Rect rect(Size most) => Rect.fromLTWH(
    random.nextInt(260) - 20,
    random.nextInt(380) - 20,
    50 + random.nextDouble() * most.width,
    34 + random.nextDouble() * most.height,
  );
  Widget grounded(Color color, Widget child) => look.ground
      ? _Ground(color: color, child: child)
      : ColoredBox(color: color, child: child);
  final card = rect(const Size(260, 240));
  return grounded(
    look.color,
    Stack(
      children: [
        if (look.fresh case final frame?)
          Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _Clear(frame))),
          ),
        Positioned.fromRect(
          rect: rect(const Size(300, 300)),
          child: const RepaintBoundary(child: CustomPaint(painter: _Rows(0))),
        ),
        Positioned.fromRect(
          rect: rect(const Size(120, 80)).shift(Offset(0, look.knob)),
          child: RepaintBoundary(
            child: CustomPaint(painter: _Rows(11 + look.mark)),
          ),
        ),
        Positioned.fromRect(
          rect: card,
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(20),
            child: grounded(
              const Color(0xFFFFFFFF),
              Stack(
                children: [
                  if (look.fresh case final frame?)
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: _Clear(frame)),
                      ),
                    ),
                  const Positioned.fill(
                    top: 30,
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _Rows(70)),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: const Rect.fromLTWH(24, 16, 90, 40),
                    child: _glassOf(random.nextInt(_kinds), look.tint),
                  ),
                ],
              ),
            ),
          ),
        ),
        for (var i = 0; i < 3; i++)
          Positioned.fromRect(
            rect: rect(const Size(200, 120)),
            child: _glassOf(random.nextInt(_kinds), look.tint),
          ),
      ],
    ),
  );
}

// Cards with glass on them, each in a clip of its own, that leave past the top
// of the screen as the page moves up, as a list's children do. A card's own
// glass shows its photo, and nothing of any other card.
Widget _cardsPage(_Look look) => _Ground(
  color: look.color,
  child: Stack(
    clipBehavior: Clip.none,
    children: [
      for (var card = 0; card < 3; card++)
        if (look.y + 20 + card * 170 + 150 > 0)
          Positioned.fromRect(
            key: ValueKey(card),
            rect: Rect.fromLTWH(20, 20 + card * 170, 300, 150),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (look.fresh case final frame?)
                    RepaintBoundary(child: CustomPaint(painter: _Clear(frame))),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _Rows(card * 9 + (card == 2 ? look.mark : 0)),
                    ),
                  ),
                  _button(const Rect.fromLTWH(20, 80, 130, 50), look.tint),
                ],
              ),
            ),
          ),
    ],
  ),
);

// Frames of [seed]'s page: rests, moves along by whole and by broken pixels,
// and changes on the page, below it and to its glass, alone and at once. With
// [onGrid] it only moves by whole pixels of every copy and of its levels.
List<_Look> _randomLooks(int seed, {required bool onGrid}) {
  final random = Random(seed + 1000);
  final looks = <_Look>[];
  var look = const _Look(x: 40);
  for (var part = 0; part < 8; part++) {
    final frames = 3 + random.nextInt(14);
    final step = switch (random.nextInt(5)) {
      0 => Offset.zero,
      _ when onGrid =>
        Offset(random.nextInt(3) - 1, random.nextInt(3) - 1) * 16,
      1 => const Offset(1.3, 0.7),
      _ => Offset(random.nextInt(24) - 12, random.nextInt(9) - 4) / 2,
    };
    for (var i = 0; i < frames; i++) {
      look = _Look(
        x: look.x + step.dx,
        y: look.y + step.dy,
        color: look.color,
        mark: look.mark,
        below: look.below + 1,
        knob: look.knob,
        tint: look.tint,
      );
      looks.add(look);
    }
    look = _Look(
      x: look.x,
      y: look.y,
      below: look.below,
      color: random.nextInt(4) == 0 ? _dark : look.color,
      mark: random.nextBool() ? look.mark + 1 : look.mark,
      knob: random.nextInt(3) == 0 ? look.knob + 5 : look.knob,
      tint: random.nextInt(4) == 0 ? _tint : look.tint,
    );
  }
  return looks;
}

Widget _scene(_Look look, Widget page) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(child: CustomPaint(painter: _Rows(50 + look.below))),
      Transform.translate(
        offset: Offset(look.x, look.y),
        child: RepaintBoundary(child: page),
      ),
    ],
  ),
);

void main() => runGroundRideTests(SubmittedSceneBinding());

/// Shared host/device workload.
void runGroundRideTests(SubmittedSceneCapture binding) {
  final reports = <LiquidGlassFrameReport>[];
  setUp(() {
    debugLiquidGlassReadsCopies = true;
    reports.clear();
    LiquidGlassFrameReports.addListener(reports.add);
  });
  tearDown(() {
    LiquidGlassFrameReports.removeListener(reports.add);
    debugGlassPolicy = const PlanPolicy();
  });

  int pixelsOf(LiquidGlassPassKind kind) =>
      reports.last.work[kind]?.pixels ?? 0;

  Future<List<Uint8List>> drawn(
    WidgetTester tester,
    List<_Look> looks, {
    double finishedShare = 1,
    ReadForce? force,
    Widget Function(_Look look) page = _plainPage,
    void Function(int frame)? after,
  }) async {
    debugGlassPolicy = PlanPolicy(
      finishedShare: finishedShare,
      forceSource: force == null ? null : (_, _) => force,
    );
    binding.captureView(tester, _view, devicePixelRatio: _dpr);
    await tester.pumpWidget(const SizedBox());
    final frames = <Uint8List>[];
    for (final (index, look) in looks.indexed) {
      frames.add(
        await binding.bytesOf(tester, () async {
          tester.binding.scheduleFrame();
          await tester.pumpWidget(
            _scene(look, page(look)),
            duration: const Duration(milliseconds: 16),
          );
        }),
      );
      after?.call(index);
    }
    return frames;
  }

  // The largest difference of a channel between [now] where the page lies at
  // [x] and [then], where it lay at zero, over what of it both show.
  int apartWhenMoved(Uint8List now, Uint8List then, {int x = 0, int y = 0}) {
    final width = _view.width.toInt();
    final height = _view.height.toInt();
    var most = 0;
    for (var row = 0; row < height - y; row++) {
      for (var column = 0; column < width - x; column++) {
        final from = (row * width + column) * 4;
        final to = ((row + y) * width + column + x) * 4;
        for (var channel = 0; channel < 4; channel++) {
          final apart = (then[from + channel] - now[to + channel]).abs();
          if (apart > most) most = apart;
        }
      }
    }
    return most;
  }

  // Long enough that the smaller glass is finished too.
  final still = List.filled(80, const _Look());

  for (final (on, page) in [
    ('glass', _plainPage),
    ('glass over glass', _nestedPage),
    ('glass of every kind', _kindsPage),
  ]) {
    testWidgets('$on rides along with its page as it was drawn', (
      tester,
    ) async {
      final ride = [
        for (var i = 1; i <= 12; i++) _Look(x: i * 8.5, y: i * 3),
      ];
      final shaded = <int>[];
      final passes = <int>[];
      final frames = await drawn(
        tester,
        [...still, ...ride],
        page: page,
        after: (_) {
          shaded.add(pixelsOf(LiquidGlassPassKind.glass));
          passes.add(reports.last.passes);
        },
      );
      final atRest = shaded[still.length - 1];
      expect(
        atRest,
        page == _kindsPage ? lessThan(shaded.first) : 0,
        reason: 'glass is finished at rest, a frost and fake glass never are',
      );
      expect(
        shaded.skip(still.length),
        everyElement(atRest),
        reason: '$shaded',
      );
      expect(passes.skip(still.length), everyElement(0), reason: '$passes');
      final apart = [
        for (final (index, look) in ride.indexed)
          apartWhenMoved(
            frames[still.length + index],
            frames[still.length - 1],
            x: (look.x * _dpr).round(),
            y: (look.y * _dpr).round(),
          ),
      ];
      // NEAR: Metal blends an image moved along a level apart.
      expect(
        apart,
        everyElement(lessThanOrEqualTo(binding.isFlutterTester ? 0 : 1)),
        reason: '$apart',
      );
    }, skip: skipProperGlassTests);
  }

  for (final (name, change) in <(String, _Look Function(double x))>[
    ('what lies under the glass', (x) => _Look(x: x, mark: 1)),
    ('where it lies under the glass', (x) => _Look(x: x, knob: 6)),
    ('the color of the ground', (x) => _Look(x: x, color: _dark)),
    ('the glass', (x) => _Look(x: x, tint: _tint)),
  ]) {
    for (final page in [_plainPage, _nestedPage]) {
      testWidgets('a change to $name shows in its frame'
          '${page == _nestedPage ? ' in glass over glass' : ''}', (
        tester,
      ) async {
        final looks = [
          ...still,
          for (var i = 1; i <= 4; i++) _Look(x: i * 8),
          for (var i = 5; i <= 8; i++) change(i * 8),
        ];
        final reference = await drawn(
          tester,
          [
            for (final look in looks)
              _Look(
                x: look.x,
                color: look.color,
                mark: look.mark,
                knob: look.knob,
                tint: look.tint,
                ground: false,
              ),
          ],
          finishedShare: 0,
          page: page,
        );
        final frames = await drawn(tester, looks, page: page);
        final apart = [
          for (final (index, frame) in frames.indexed)
            largestDifference(frame, reference[index]),
        ];
        // NEAR: Metal's finished glass, as in finished_glass_test.dart.
        expect(
          apart,
          everyElement(lessThanOrEqualTo(binding.isFlutterTester ? 4 : 8)),
          reason: '$apart',
        );
      }, skip: skipProperGlassTests);
    }
  }

  testWidgets('cards of a list ride on as the ones before them leave', (
    tester,
  ) async {
    final passes = <int>[];
    final looks = [
      ...still,
      for (var i = 1; i <= 60; i++) _Look(y: -i * 6),
      for (var i = 1; i <= 4; i++) _Look(y: -360, mark: i),
    ];
    final frames = await drawn(
      tester,
      looks,
      page: _cardsPage,
      after: (_) => passes.add(reports.last.passes),
    );
    expect(
      passes.skip(still.length).take(60),
      everyElement(0),
      reason: '$passes',
    );
    expect(passes.last, isPositive);
    final reference = await drawn(
      tester,
      [
        for (final (index, look) in looks.indexed)
          _Look(y: look.y, mark: look.mark, fresh: index),
      ],
      finishedShare: 0,
      force: ReadForce.image,
      page: _cardsPage,
    );
    final apart = [
      for (final (index, frame) in frames.indexed)
        largestDifference(frame, reference[index]),
    ];
    // NEAR: as glass whose page changes under it, above.
    expect(
      apart,
      everyElement(lessThanOrEqualTo(binding.isFlutterTester ? 4 : 8)),
      reason: '$apart',
    );
  }, skip: skipProperGlassTests);

  testWidgets('what changes below the ground leaves its glass as it was', (
    tester,
  ) async {
    final shaded = <int>[];
    final frames = await drawn(
      tester,
      [
        ...still,
        for (var i = 1; i <= 6; i++) _Look(below: i),
        for (var i = 1; i <= 6; i++) _Look(below: 6 + i, x: i * 4),
      ],
      after: (_) => shaded.add(pixelsOf(LiquidGlassPassKind.glass)),
    );
    expect(shaded.skip(still.length), everyElement(0), reason: '$shaded');
    expect(
      apartWhenMoved(frames.last, frames[still.length - 1], x: 48),
      0,
    );
  }, skip: skipProperGlassTests);

  testWidgets('glass that slides in with its page is held, then finished, '
      'before it stands', (tester) async {
    final shaded = <int>[];
    final passes = <int>[];
    const slide = 30;
    final frames = await drawn(
      tester,
      [
        for (var i = slide; i >= 0; i--) _Look(x: i * 12),
        ...still,
      ],
      after: (_) {
        shaded.add(pixelsOf(LiquidGlassPassKind.glass));
        passes.add(reports.last.passes);
      },
    );
    expect(passes.skip(slide ~/ 2), everyElement(0), reason: '$passes');
    expect(shaded[slide], 0, reason: '$shaded');
    final reference = await drawn(
      tester,
      List.filled(3, const _Look(ground: false)),
      finishedShare: 0,
    );
    expect(
      largestDifference(frames.last, reference.last),
      lessThanOrEqualTo(4),
    );
  }, skip: skipProperGlassTests);

  for (var seed = 10; seed < 20; seed++) {
    final onGrid = seed.isEven;
    Widget page(_Look look) => _randomPage(look, seed);
    testWidgets('page $seed moved along shows what it does drawn anew', (
      tester,
    ) async {
      final looks = _randomLooks(seed, onGrid: onGrid);
      final anew = await drawn(
        tester,
        [
          for (final (index, look) in looks.indexed)
            _Look(
              x: look.x,
              y: look.y,
              color: look.color,
              mark: look.mark,
              below: look.below,
              knob: look.knob,
              tint: look.tint,
              fresh: index,
            ),
        ],
        finishedShare: 0,
        force: ReadForce.image,
        page: page,
      );
      final frames = await drawn(
        tester,
        looks,
        force: ReadForce.image,
        page: page,
      );
      final apart = [
        for (final (index, frame) in frames.indexed)
          largestDifference(frame, anew[index]),
      ];
      // NEAR: a copy drawn anew lies on the screen's grid, and one that moved
      // along between its pixels: a copy of four pixels to one shows it.
      expect(
        apart,
        everyElement(lessThanOrEqualTo(onGrid ? 4 : 16)),
        reason: '$apart',
      );
    }, skip: skipProperGlassTests);
  }
}

const _none = Color(0x00000000);
const _dark = Color(0xFF1C1C1E);
const _tint = Color(0x8000A0FF);
