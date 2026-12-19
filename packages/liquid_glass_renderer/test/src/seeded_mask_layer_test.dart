// Run with `flutter test --enable-impeller --enable-flutter-gpu`: a backdrop
// filter inside a shader mask reads the mask's own pass only under
// Impeller's compositor.

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _view = Size(400, 240);
const _fade = Rect.fromLTWH(0, 0, 400, 24);
const _stripe = 13.0;
const _rowHeight = 40.0;
const _shift = -60.0;

const _darker = <double>[
  1, 0, 0, 0, _shift, //
  0, 1, 0, 0, _shift, //
  0, 0, 1, 0, _shift, //
  0, 0, 0, 1, 0, //
];

// Channels from 100 to 250, so the filter's shift never clamps.
Color _stripeColor(int index) => Color.fromARGB(
  255,
  100 + (index * 47) % 151,
  100 + (index * 89) % 151,
  100 + (index * 23) % 151,
);

Color _backdropAt(double y) => _stripeColor(y ~/ _stripe);

final class _Masked extends SingleChildRenderObjectWidget {
  const _Masked({required this.fades, super.child});

  final List<LiquidGlassMaskFade> fades;

  @override
  _RenderMasked createRenderObject(BuildContext context) =>
      _RenderMasked(fades);

  @override
  void updateRenderObject(BuildContext context, _RenderMasked renderObject) {
    renderObject.fades = fades;
  }
}

final class _RenderMasked extends RenderProxyBox {
  _RenderMasked(this._fades);

  List<LiquidGlassMaskFade> _fades;
  List<LiquidGlassMaskFade> get fades => _fades;
  set fades(List<LiquidGlassMaskFade> value) {
    _fades = value;
    markNeedsPaint();
  }

  final _layer = LayerHandle<LiquidGlassSeededMaskLayer>();

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final layer = (_layer.layer ??= LiquidGlassSeededMaskLayer())
      ..fades = [
        for (final fade in _fades)
          (rect: fade.rect.shift(offset), shader: fade.shader),
      ]
      ..seedClip = offset & size;
    context.pushLayer(layer, super.paint, offset);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}

// Erases all of what the mask holds in [_fade].
final _erase = <LiquidGlassMaskFade>[
  (
    rect: _fade,
    shader: ui.Gradient.linear(
      Offset.zero,
      Offset(0, _fade.height),
      const [Color(0xFF000000), Color(0xFF000000)],
    ),
  ),
];

Widget _filter() => const LiquidGlassBackdropFilter(
  effect: LiquidGlassFilterEffect.image(
    ui.ColorFilter.matrix(_darker),
    reach: 0,
  ),
  child: SizedBox.expand(),
);

// What reads the backdrop in a row's halves.
enum _Rows {
  // The renderer's filter on both.
  renderer("the renderer's filter"),
  // The renderer's filter on the left, Flutter's `BackdropFilter` on the
  // right.
  mixed("the renderer's filter and Flutter's BackdropFilter"),
  // Flutter's `BackdropFilter` on both.
  flutter("Flutter's BackdropFilter");

  const _Rows(this.description);

  final String description;
}

Widget _flutterFilter() => const ClipRect(
  child: BackdropFilter(
    filter: ui.ColorFilter.matrix(_darker),
    child: SizedBox.expand(),
  ),
);

Widget _row(_Rows rows) => SizedBox(
  height: _rowHeight,
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: rows == _Rows.flutter ? _flutterFilter() : _filter(),
      ),
      Expanded(
        child: rows == _Rows.renderer ? _filter() : _flutterFilter(),
      ),
    ],
  ),
);

Widget _fakeGlassRow() => const SizedBox(
  height: _rowHeight,
  child: RawGlassLayer(
    fake: true,
    settings: GlassOptics.ios27Regular(),
    child: RawGlass(
      shape: LiquidRoundedSuperellipse(radius: 12),
      child: SizedBox.expand(),
    ),
  ),
);

Widget _stripes() => const CustomPaint(painter: _Stripes());

final class _Stripes extends CustomPainter {
  const _Stripes();

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i * _stripe < size.height; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * _stripe, size.width, _stripe),
        Paint()..color = _stripeColor(i),
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}

Widget _scene(
  ScrollController controller,
  Widget row, {
  List<LiquidGlassMaskFade>? fades,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    fit: StackFit.expand,
    children: [
      _stripes(),
      ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: _Masked(
          fades: fades ?? _erase,
          child: ListView(
            controller: controller,
            children: [
              for (var i = 0; i < 20; i++) row,
            ],
          ),
        ),
      ),
    ],
  ),
);

LiquidGlassSeededMaskLayer _mask(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassSeededMaskLayer>().single;

void main() {
  runSeededMaskTests(SubmittedSceneBinding());
}

/// Shared host/device workload; the device binding must capture submitted
/// scenes (see [SubmittedSceneCapture]).
void runSeededMaskTests(TestWidgetsFlutterBinding testBinding) {
  final binding = (testBinding as SubmittedSceneCapture)
    ..captureWidth = _view.width.toInt()
    ..captureHeight = _view.height.toInt();

  Future<void> expectFills(WidgetTester tester, {required String at}) async {
    final pixels = await binding.nextFramePixels(tester);
    for (final (x, y) in const [(100.0, 100.0), (300.0, 100.0)]) {
      final backdrop = _backdropAt(y);
      final shift = _shift.toInt();
      final pixel = pixels.rgbaAt(x.toInt(), y.toInt());
      expect(
        [pixel.r, pixel.g, pixel.b, pixel.a],
        [
          (backdrop.r * 255).round() + shift,
          (backdrop.g * 255).round() + shift,
          (backdrop.b * 255).round() + shift,
          255,
        ],
        reason: 'the fill at ($x, $y) $at',
      );
    }
    final erased = _backdropAt(10);
    final pixel = pixels.rgbaAt(200, 10);
    expect(
      [pixel.r, pixel.g, pixel.b, pixel.a],
      [
        (erased.r * 255).round(),
        (erased.g * 255).round(),
        (erased.b * 255).round(),
        255,
      ],
      reason: 'the fade erases the rows under it $at',
    );
  }

  // flutter_tester keeps what its last capture drew in the targets of the
  // next, which a seeded pass reads: a capture of nothing first draws each
  // frame as a fresh process draws it, whatever ran before it.
  Future<void> captureNothing(WidgetTester tester) async {
    useView(tester, _view);
    await tester.pumpWidget(const SizedBox());
    await binding.nextFramePixels(tester);
  }

  for (final copies in [false, true]) {
    for (final rows in _Rows.values) {
      testWidgets(
        '${copies ? 'reading copies' : 'reading the backdrop'}, '
        '${rows.description} inside a seeded mask keeps its fill in every '
        'frame of a scroll',
        (tester) async {
          useView(tester, _view);
          debugLiquidGlassReadsCopies = copies;
          final controller = ScrollController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(_scene(controller, _row(rows)));
          await expectFills(tester, at: 'at rest');
          for (var frame = 1; frame <= 6; frame++) {
            controller.jumpTo(frame * 7.0);
            await expectFills(tester, at: 'scrolled ${frame * 7} points');
          }
        },
        // flutter_tester draws a fill inside a seeded pass with three or one
        // of its four samples now and then, alone in a process too (about
        // one run in twelve on Linux); a GPU draws all four every time.
        skip: skipProperGlassTests || binding.isFlutterTester,
      );
    }
  }

  testWidgets(
    'reading the backdrop, fake glass inside a seeded mask draws what it '
    'draws unmasked, wherever the rows are scrolled',
    (tester) async {
      debugLiquidGlassReadsCopies = false;
      Future<RgbaImage> frame(
        List<LiquidGlassMaskFade> fades,
        double offset,
      ) async {
        await captureNothing(tester);
        final controller = ScrollController(initialScrollOffset: offset);
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _scene(controller, _fakeGlassRow(), fades: fades),
        );
        return binding.nextFramePixels(tester);
      }

      for (var step = 0; step <= 3; step++) {
        final unmasked = await frame(const [], step * 7.0);
        final masked = await frame(_erase, step * 7.0);
        expect(_mask(tester).seeded, isTrue);
        for (final (x, y) in const [(100, 100), (300, 100), (200, 180)]) {
          final drawn = unmasked.rgbaAt(x, y);
          final backdrop = _backdropAt(y.toDouble());
          expect(
            (drawn.r - (backdrop.r * 255).round()).abs() +
                (drawn.g - (backdrop.g * 255).round()).abs() +
                (drawn.b - (backdrop.b * 255).round()).abs(),
            greaterThan(3),
            reason:
                'the fake glass at ($x, $y) draws over the stripes, past '
                'what rounding gives its three channels',
          );
          final kept = masked.rgbaAt(x, y);
          expect(
            [kept.r, kept.g, kept.b, kept.a],
            pairwiseCompare<int, int>(
              [drawn.r, drawn.g, drawn.b, drawn.a],
              (a, b) => (a - b).abs() <= 1,
              'within a level of',
            ),
            reason:
                'the fake glass at ($x, $y), scrolled ${step * 7} points, '
                'reads what lies under the mask',
          );
        }
      }
    },
    skip: skipProperGlassTests,
  );

  group('where the composer plans,', () {
    testWidgets(
      'the mask seeds while its filters read the backdrop',
      (tester) async {
        debugLiquidGlassReadsCopies = false;
        useView(tester, _view);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(_scene(controller, _row(_Rows.renderer)));
        expect(_mask(tester).seeded, isTrue);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      'the mask draws as masks while copies serve its filters',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(_scene(controller, _row(_Rows.renderer)));
        await binding.nextFramePixels(tester);
        expect(_mask(tester).seeded, isFalse);
        expect(
          binding.backdropIds,
          isEmpty,
          reason: 'nothing reads the backdrop',
        );
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      "the mask seeds for Flutter's BackdropFilter, which no copy serves",
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(_scene(controller, _row(_Rows.flutter)));
        expect(_mask(tester).seeded, isTrue);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      "the mask seeds for Flutter's BackdropFilter beside filters copies "
      'serve',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        final reports = <LiquidGlassFrameReport>[];
        LiquidGlassFrameReports.addListener(reports.add);
        addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(_scene(controller, _row(_Rows.mixed)));
        await binding.nextFramePixels(tester);
        expect(_mask(tester).seeded, isTrue);
        expect(
          reports.last.reads.where(
            (read) => read.source != LiquidGlassReadSource.backdrop,
          ),
          isNotEmpty,
          reason: "copies serve the renderer's filters inside the mask",
        );
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      'a mask with nothing inside that reads the backdrop does not seed, '
      'and adds no read',
      (tester) async {
        debugLiquidGlassReadsCopies = false;
        useView(tester, _view);
        final reports = <LiquidGlassFrameReport>[];
        LiquidGlassFrameReports.addListener(reports.add);
        addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _stripes(),
                _Masked(fades: _erase, child: _stripes()),
                Positioned(
                  left: 40,
                  top: 120,
                  width: 120,
                  height: 60,
                  child: _filter(),
                ),
              ],
            ),
          ),
        );
        await binding.nextFramePixels(tester);
        expect(_mask(tester).seeded, isFalse);
        expect(
          binding.backdropIds,
          hasLength(1),
          reason: 'only the filter beside the mask reads the backdrop',
        );
        expect(reports.last.reads, hasLength(1));
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );
  });
}
