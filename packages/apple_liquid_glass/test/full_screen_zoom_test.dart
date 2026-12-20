import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _card = Key('card');
const _page = Key('page');
const _cardRect = Rect.fromLTWH(121, 300, 160, 100);
const _screen = Rect.fromLTWH(0, 0, 402, 874);

// Each case runs on flat glass and on the liquid renderer.
GlassRenderer _renderer = const FlatGlassRenderer();

Widget _app(
  MotionSource link,
  void Function(BuildContext context) onPresent, {
  bool reduceMotion = false,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: GlassScope(renderer: _renderer, child: child!),
  ),
  home: Builder(
    builder: (context) => ColoredBox(
      color: const Color(0xFFF2F2F7),
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: _cardRect,
            child: GestureDetector(
              onTap: () => onPresent(context),
              child: GlassZoomSource(
                source: link,
                borderRadius: BorderRadius.circular(16),
                child: const SizedBox(
                  key: _card,
                  child: ColoredBox(color: Color(0xFF3478F6)),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);

Future<String?> _show(
  BuildContext context,
  MotionSource? link, {
  bool isDismissible = true,
  ValueGetter<bool>? zoomDismissShouldBegin,
  Color? zoomDimmingColor,
  VoidCallback? onDismissed,
}) => showGlassFullScreen<String>(
  context: context,
  source: link,
  isDismissible: isDismissible,
  zoomDismissShouldBegin: zoomDismissShouldBegin,
  zoomDimmingColor: zoomDimmingColor,
  onDismissed: onDismissed,
  builder: (context) => const SizedBox.expand(
    key: _page,
    child: Center(child: Text('Detail')),
  ),
);

Rect _drawn(WidgetTester tester) => tester.getRect(find.byKey(_page));

// The zoom's own render object, which paints the dimming.
RenderObject _zoom(WidgetTester tester) => tester.allRenderObjects.firstWhere(
  (object) => object.runtimeType.toString() == '_RenderZoom',
);

void main() {
  for (final renderer in const [FlatGlassRenderer(), LiquidGlassRenderer()]) {
    group('${renderer.runtimeType}', () {
      setUp(() => _renderer = renderer);
      _cases();
    });
  }
}

void _cases() {
  testWidgets('given a source the page grows out of it and fills the '
      'screen, the source hidden meanwhile; a pop zooms it back into the '
      'source, which shows again, and completes with the result', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    Object? result = 'none';
    await tester.pumpWidget(
      _app(link, (c) => unawaited(_show(c, link).then((r) => result = r))),
    );
    await tester.tap(find.byKey(_card));
    await tester.pump();
    await tester.pumpMotionFrames(2);
    final early = _drawn(tester);
    expect(early.width, lessThan(402));
    expect(early.width, greaterThan(_cardRect.width - 1));
    expect(link.isHidden, isTrue);
    expect(await tester.settleMotion(), lessThan(90));
    expect(_drawn(tester), _screen);
    Navigator.of(tester.element(find.byKey(_page))).pop('done');
    await tester.pumpMotionFrames(10);
    expect(_drawn(tester).width, lessThan(402));
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
    expect(tester.getRect(find.byKey(_card)), _cardRect);
    expect(result, 'done');
  });

  testWidgets('a drag down shrinks it; let go short of the threshold it '
      'returns, flung past it zooms into the source and onDismissed runs', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    var dismissed = 0;
    await tester.pumpWidget(
      _app(link, (c) => _show(c, link, onDismissed: () => dismissed++)),
    );
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, 8));
      await tester.pump(glassPumpStep);
    }
    expect(_drawn(tester).width, lessThan(402));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.settleMotion();
    expect(_drawn(tester), _screen, reason: 'a short drag returns');
    expect(dismissed, 0);
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.pumpMotionFrames(10);
    expect(_drawn(tester).width, lessThan(402));
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
    expect(dismissed, 1);
  });

  testWidgets('Escape zooms it back into the source', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpMotionFrames(10);
    final shrinking = _drawn(tester);
    expect(shrinking.width, lessThan(402));
    expect(shrinking.width, greaterThan(_cardRect.width));
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('with isDismissible false no drag or pinch shrinks it and '
      'Escape leaves it up; Back still zooms it back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(link, (c) => _show(c, link, isDismissible: false)),
    );
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, 8));
      await tester.pump(glassPumpStep);
    }
    expect(_drawn(tester), _screen);
    await gesture.up();
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(_drawn(tester), _screen);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(_drawn(tester), _screen);
    await tester.binding.handlePopRoute();
    await tester.pumpMotionFrames(10);
    expect(_drawn(tester).width, lessThan(402));
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('a gate that refuses keeps it under a drag, and a dimming '
      'color of its own dims the screen below', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    const dim = Color(0x40FF0000);
    await tester.pumpWidget(
      _app(
        link,
        (c) => _show(
          c,
          link,
          zoomDismissShouldBegin: () => false,
          zoomDimmingColor: dim,
        ),
      ),
    );
    await tester.tap(find.byKey(_card));
    await tester.pump();
    await tester.pumpMotionFrames(20);
    expect(
      _zoom(tester),
      paints..something((method, arguments) {
        if (method != #drawRect) return false;
        final color = (arguments[1]! as Paint).color;
        return (arguments[0]! as Rect).size == const Size(402, 874) &&
            color.withValues(alpha: dim.a) == dim &&
            color.a > dim.a * 0.9;
      }),
      reason: 'the dimming color of its own, near full strength',
    );
    await tester.settleMotion();
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(_drawn(tester), _screen);
  });

  testWidgets('under Reduce Motion it fades in and out in place, the source '
      'left showing', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(link, (c) => _show(c, link), reduceMotion: true),
    );
    await tester.tap(find.byKey(_card));
    await tester.pump();
    await tester.pumpMotionFrames(3);
    expect(_drawn(tester), _screen);
    expect(link.isHidden, isFalse);
    await tester.settleMotion();
    Navigator.of(tester.element(find.byKey(_page))).pop();
    await tester.pumpMotionFrames(3);
    expect(_drawn(tester), _screen);
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('over a list at its top a swipe down shrinks it and a fling '
      'lets it go; one that may not be dismissed leaves the swipe to the '
      'list', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    var dismissible = false;
    await tester.pumpWidget(
      _app(
        link,
        (c) => showGlassFullScreen<void>(
          context: c,
          source: link,
          isDismissible: dismissible,
          builder: (context) => ListView(
            key: _page,
            children: [
              for (var i = 0; i < 40; i++)
                SizedBox(height: 44, child: Text('Row $i')),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(_drawn(tester), _screen);
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    dismissible = true;
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump(glassPumpStep);
    }
    expect(_drawn(tester).width, lessThan(395));
    await gesture.up();
    await tester.settleMotion();
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('a source that shows nowhere leaves it to its transition: it '
      'slides up, and no drag shrinks it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, MotionSource())));
    await tester.tap(find.byKey(_card));
    await tester.pump();
    await tester.pumpMotionFrames(3);
    final early = _drawn(tester);
    expect(early.width, 402);
    expect(early.top, greaterThan(0));
    await tester.settleMotion();
    expect(_drawn(tester), _screen);
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(_drawn(tester), _screen);
  });
}
