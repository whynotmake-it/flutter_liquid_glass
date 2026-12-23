import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/capturing_view.dart';
import 'support/text_caret.dart';

const _size = Size(400, 600);
const _dpr = 2.0;
const _clear = Color(0x00000000);

CapturingView _view(WidgetTester tester) =>
    CapturingView(tester, logicalSize: _size, pixelRatio: _dpr);

/// Red grows with x across the view and green with y down it, so a pixel
/// tells where in the view it was drawn from.
class _Coded() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final view = Offset.zero & _size;
    canvas
      ..drawRect(
        view,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(_size.width, 0), [
            const Color(0xFF000000),
            const Color(0xFFFF0000),
          ]),
      )
      ..drawRect(
        view,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, _size.height), [
            const Color(0xFF000000),
            const Color(0xFF00FF00),
          ]),
      );
  }

  @override
  bool shouldRepaint(_Coded oldDelegate) => false;
}

Widget _bounded(bool boundary, Widget child) =>
    boundary ? RepaintBoundary(child: child) : child;

Widget _scene(
  CapturingView view,
  TextEditingController text,
  Offset inset, {
  bool boundary = false,
  Offset root = Offset.zero,
  GlassRenderer? renderer,
}) => View(
  view: view,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: _size, devicePixelRatio: _dpr),
      child: _scoped(
        renderer,
        Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _Coded())),
            Positioned.fill(
              left: root.dx,
              top: root.dy,
              child: Overlay.wrap(
                child: Stack(
                  children: [
                    Positioned.fill(
                      left: inset.dx,
                      top: inset.dy,
                      child: _bounded(
                        boundary,
                        Overlay.wrap(
                          child: Center(
                            child: SizedBox(
                              width: 240,
                              child: RawGlassTextField(
                                controller: text,
                                builder: (context, details) => details.text(
                                  style: const TextStyle(
                                    fontSize: 17,
                                    color: _clear,
                                  ),
                                  cursorColor: _clear,
                                  selectionColor: _clear,
                                  scale: GlassTextScale.of(context),
                                  loupeBuilder: (context, loupe) =>
                                      GlassMagnifier(
                                        frame: loupe.frame,
                                        lens: loupe.lens,
                                        origin: loupe.origin,
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _scoped(GlassRenderer? renderer, Widget child) => renderer == null
    ? GlassTestScope(child: child)
    : GlassScope(renderer: renderer, child: child);

/// Red grows with x across the view and green with y from 150 to 350, so
/// the line and the loupe 75 above it draw far apart colours.
class _Steep() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final view = Offset.zero & _size;
    canvas
      ..drawRect(
        view,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(_size.width, 0), [
            const Color(0xFF000000),
            const Color(0xFFFF0000),
          ]),
      )
      ..drawRect(
        view,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
            const Offset(0, 150),
            const Offset(0, 350),
            [const Color(0xFF000000), const Color(0xFF00FF00)],
          ),
      );
  }

  @override
  bool shouldRepaint(_Steep oldDelegate) => false;
}

Color _steepAt(Offset p) => Color.fromARGB(
  255,
  (p.dx / _size.width * 255).round().clamp(0, 255),
  ((p.dy - 150) / 200 * 255).round().clamp(0, 255),
  0,
);

/// Columns one device pixel wide, black and white in turn.
class _Columns() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final black = Paint()..color = const Color(0xFF000000);
    for (var x = 0.0; x < size.width; x += 2 / _dpr) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1 / _dpr, size.height), black);
    }
  }

  @override
  bool shouldRepaint(_Columns oldDelegate) => false;
}

Widget _app(
  CapturingView view,
  TextEditingController text,
  GlassRenderer renderer, {
  CustomPainter? under,
}) => View(
  view: view,
  child: MediaQuery(
    data: const MediaQueryData(size: _size, devicePixelRatio: _dpr),
    child: WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, child) =>
          GlassScope(renderer: renderer, child: child!),
      home: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: under ?? _Steep())),
          Center(
            child: SizedBox(
              width: 240,
              child: RawGlassTextField(
                controller: text,
                builder: (context, details) => details.text(
                  style: const TextStyle(fontSize: 17, color: _clear),
                  cursorColor: _clear,
                  selectionColor: _clear,
                  scale: GlassTextScale.of(context),
                  loupeBuilder: GlassTextLoupe.builder,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);

void main() {
  for (final (inset, boundary) in const [
    (Offset.zero, false),
    (Offset(30, 40), false),
    (Offset(30, 40), true),
  ]) {
    testWidgets(
      "the open loupe shows the caret's line 1.25 times larger, the point "
      'it reads at its centre 75 above the line, in an overlay at $inset'
      '${boundary ? ' under a repaint boundary of its own' : ''}',
      (tester) async {
        final view = _view(tester);
        final text = TextEditingController(text: '                        ');
        addTearDown(text.dispose);
        await tester.pumpWidget(
          _scene(view, text, inset, boundary: boundary),
          wrapWithView: false,
        );
        await pacedFrame(tester);
        final at = tester.getRect(find.byType(EditableText)).center;
        await tester.tapAt(at);
        await pacedFrame(tester, const Duration(seconds: 1));
        final gesture = await tester.startGesture(at);
        await pacedFrame(tester, const Duration(milliseconds: 600));
        await pacedFrame(tester, const Duration(seconds: 3));
        await pacedFrame(tester);
        final center = tester
            .widget<GlassMagnifier>(find.byType(GlassMagnifier))
            .frame
            .value
            .rect!
            .center;
        final focus = center + const Offset(0, 75);
        expect(focus.dy, closeTo(caretRect(tester).center.dy, 1e-6));
        final pixels = await view.pixels();
        // Read over a few pixels: the gradients are dithered, and the loupe
        // blends neighbouring pixels as it enlarges them.
        Offset drawnFrom(Offset q) {
          final x = (q.dx * _dpr).round();
          final y = (q.dy * _dpr).round();
          var red = 0;
          var green = 0;
          for (var dy = -2; dy <= 2; dy++) {
            for (var dx = -2; dx <= 2; dx++) {
              final (:r, :g, b: _, a: _) = pixels.rgbaAt(x + dx, y + dy);
              red += r;
              green += g;
            }
          }
          return Offset(
            red / 25 / 255 * _size.width,
            green / 25 / 255 * _size.height,
          );
        }

        // The line under the loupe is out of its body, so it shows there as
        // drawn; the floating cursor at the caret is left out.
        for (final d in const [
          Offset(-40, -20),
          Offset(40, 20),
          Offset(30, -25),
          Offset(-20, 10),
        ]) {
          final shown = drawnFrom(center + d);
          final source = drawnFrom(focus + d / 1.25);
          expect(shown.dx, closeTo(source.dx, 2), reason: 'x at $d');
          expect(shown.dy, closeTo(source.dy, 2.5), reason: 'y at $d');
        }
        final outside = center + const Offset(0, -60);
        expect(drawnFrom(outside).dy, closeTo(outside.dy, 4));
        await gesture.up();
        await pacedFrame(tester, const Duration(seconds: 1));
        await pacedFrame(tester);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  for (final copies in [false, true]) {
    testWidgets(
      'the loupe shows what it magnifies out to its edges, in a root overlay '
      'off the corner of the view, on the liquid renderer'
      '${copies ? ' reading copies' : ''}',
      (tester) async {
        debugLiquidGlassReadsCopies = copies;
        addTearDown(() => debugLiquidGlassReadsCopies = false);
        const root = Offset(80, 120);
        final view = _view(tester);
        final text = TextEditingController(text: '                        ');
        addTearDown(text.dispose);
        await tester.pumpWidget(
          _scene(
            view,
            text,
            Offset.zero,
            root: root,
            renderer: const LiquidGlassRenderer(),
          ),
          wrapWithView: false,
        );
        await pacedFrame(tester);
        final at = tester.getRect(find.byType(EditableText)).center;
        await tester.tapAt(at);
        await pacedFrame(tester, const Duration(seconds: 1));
        final gesture = await tester.startGesture(at);
        await pacedFrame(tester, const Duration(milliseconds: 600));
        await pacedFrame(tester, const Duration(seconds: 3));
        await pacedFrame(tester);
        final frame = tester
            .widget<GlassMagnifier>(find.byType(GlassMagnifier))
            .frame
            .value;
        final body = GlassBody.of(frame, _size).drawnRect.shift(root);
        final focus = body.center + const Offset(0, 75);
        final pixels = await view.pixels();
        Offset drawnFrom(Offset q) {
          final x = (q.dx * _dpr).round();
          final y = (q.dy * _dpr).round();
          var red = 0;
          var green = 0;
          for (var dy = -2; dy <= 2; dy++) {
            for (var dx = -2; dx <= 2; dx++) {
              final (:r, :g, b: _, a: _) = pixels.rgbaAt(x + dx, y + dy);
              red += r;
              green += g;
            }
          }
          return Offset(
            red / 25 / 255 * _size.width,
            green / 25 / 255 * _size.height,
          );
        }

        for (final q in [
          body.centerLeft + const Offset(3, 0),
          body.centerRight - const Offset(3, 0),
          body.topCenter + const Offset(0, 3),
          body.bottomCenter - const Offset(0, 3),
        ]) {
          final shown = drawnFrom(q);
          final source = focus + (q - body.center) / 1.25;
          expect(shown.dx, closeTo(source.dx, 2), reason: 'x at $q');
          expect(shown.dy, closeTo(source.dy, 2.5), reason: 'y at $q');
        }
        await gesture.up();
        await pacedFrame(tester, const Duration(seconds: 1));
        await pacedFrame(tester);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  for (final (renderer, copies) in const [
    (FlatGlassRenderer(), false),
    (LiquidGlassRenderer(), false),
    (LiquidGlassRenderer(), true),
  ]) {
    testWidgets(
      'the loupe enlarges smoothly: columns a device pixel wide show in the '
      'greys between them, not as columns doubled at every fourth, on the '
      '${renderer.runtimeType}${copies ? ' reading copies' : ''}',
      (tester) async {
        debugLiquidGlassReadsCopies = copies;
        addTearDown(() => debugLiquidGlassReadsCopies = false);
        final view = _view(tester);
        final text = TextEditingController(text: '                        ');
        addTearDown(text.dispose);
        await tester.pumpWidget(
          _app(view, text, renderer, under: _Columns()),
          wrapWithView: false,
        );
        await pacedFrame(tester);
        final at = tester.getRect(find.byType(EditableText)).center;
        await tester.tapAt(at);
        await pacedFrame(tester, const Duration(seconds: 1));
        final gesture = await tester.startGesture(at);
        await pacedFrame(tester, const Duration(milliseconds: 600));
        await pacedFrame(tester, const Duration(seconds: 1));
        await pacedFrame(tester);
        final center = caretRect(tester).center - const Offset(0, 75);
        final pixels = await view.pixels();
        final levels = <int>{
          for (var y = 0; y < 20; y++)
            for (var x = 0; x < 40; x++)
              pixels
                  .rgbaAt(
                    (center.dx * _dpr).round() - 20 + x,
                    (center.dy * _dpr).round() - 10 + y,
                  )
                  .r,
        };
        expect(levels.length, greaterThan(3), reason: '$levels');
        await gesture.up();
        await pacedFrame(tester, const Duration(seconds: 1));
        await pacedFrame(tester);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  for (final renderer in const <GlassRenderer>[
    FlatGlassRenderer(),
    LiquidGlassRenderer(),
  ]) {
    testWidgets(
      "under the field's lens of clear glass in an app, the loupe shows the "
      'line, not what lies under it, on the ${renderer.runtimeType}',
      (tester) async {
        final view = _view(tester);
        final text = TextEditingController(text: '                        ');
        addTearDown(text.dispose);
        await tester.pumpWidget(
          _app(view, text, renderer),
          wrapWithView: false,
        );
        await loadGlass(tester);
        await pacedFrame(tester);
        final at = tester.getRect(find.byType(EditableText)).center;
        await tester.tapAt(at);
        await pacedFrame(tester, const Duration(seconds: 1));
        final gesture = await tester.startGesture(at);
        await pacedFrame(tester, const Duration(milliseconds: 600));
        await pacedFrame(tester, const Duration(seconds: 1));
        await pacedFrame(tester);
        final focus = caretRect(tester).center;
        final center = focus - const Offset(0, 75);
        final pixels = await view.pixels();
        Color shownAt(Offset q) {
          final (:r, :g, :b, a: _) = pixels.rgbaAt(
            (q.dx * _dpr).round(),
            (q.dy * _dpr).round(),
          );
          return Color.fromARGB(255, r, g, b);
        }

        double apart(Color a, Color b) =>
            (Offset(a.r - b.r, a.g - b.g) * 255).distance;

        for (final d in const [Offset(-30, -15), Offset(30, 15)]) {
          final shown = shownAt(center + d);
          final line = _steepAt(focus + d / 1.25);
          final under = _steepAt(center + d);
          expect(
            apart(shown, line),
            lessThan(apart(shown, under)),
            reason: 'at $d: shown $shown, line $line, under $under',
          );
        }
        await gesture.up();
        await pacedFrame(tester, const Duration(seconds: 1));
        await pacedFrame(tester);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }
}
