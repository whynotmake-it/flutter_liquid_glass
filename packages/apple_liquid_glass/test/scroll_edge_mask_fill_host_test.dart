import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/rendering.dart';

import 'support/capturing_view.dart';

// Run with `flutter test --enable-impeller --enable-flutter-gpu`: a row's
// card and its press shift the glass under them through backdrop fills,
// which only Impeller's compositor draws for real.

const _screen = ValueKey('screen');

// Mid-range colours, so neither the card's shift nor a press's clamps.
const _cells = [
  Color(0xFFC84B3C),
  Color(0xFF3C9A5A),
  Color(0xFF4664B4),
  Color(0xFFB4963C),
  Color(0xFF8250AA),
  Color(0xFF3CA0A0),
  Color(0xFFAA5A82),
];

enum _Scene(final String description) {
  floatingSheet('a floating sheet'),
  pageOnGlass('unscaled content on glass'),
}

Widget _checker() => Column(
  children: [
    for (var row = 0; row < 10; row++)
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var column = 0; column < 5; column++)
              Expanded(
                child: ColoredBox(
                  color: _cells[(row * 5 + column) % _cells.length],
                ),
              ),
          ],
        ),
      ),
  ],
);

Widget _list(
  ValueListenable<bool> band, {
  ScrollController? controller,
  Color? background,
}) => GlassPageScaffold(
  backgroundColor: background,
  navigationBar: const GlassNavigationBar(
    automaticallyImplyLeading: false,
    title: Text('Library'),
  ),
  child: ValueListenableBuilder<bool>(
    valueListenable: band,
    builder: (context, shows, list) => GlassContentScroll(
      edgeEffects: GlassScrollEdgeEffects(
        top: shows
            ? GlassScrollEdgeEffect.automatic
            : GlassScrollEdgeEffect.hidden,
        bottom: GlassScrollEdgeEffect.hidden,
      ),
      child: list!,
    ),
    child: ListView(
      controller: controller,
      children: [
        GlassListSection(
          children: [
            for (var i = 0; i < 48; i++)
              GlassListRow(
                title: Text('Row $i'),
                subtitle: const Text('Album'),
                onPressed: () {},
              ),
          ],
        ),
      ],
    ),
  ),
);

/// Shows the list of [scene] over the checker with its top band as [band]
/// says, and scrolls it so rows lie under its bar.
Future<void> _show(
  WidgetTester tester,
  _Scene scene,
  ValueListenable<bool> band,
) async {
  GlassTestWindows.iPhone.apply(tester);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      navigatorKey: navigator,
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, child) => GlassScope(
        renderer: const LiquidGlassRenderer(),
        child: RepaintBoundary(key: _screen, child: child),
      ),
      home: switch (scene) {
        _Scene.floatingSheet => _checker(),
        _Scene.pageOnGlass => Stack(
          fit: StackFit.expand,
          children: [
            _checker(),
            GlassMaterialScope(
              glass: const AlwaysStoppedAnimation<double>(1),
              child: _list(band, background: const Color(0x00000000)),
            ),
          ],
        ),
      },
    ),
  );
  if (scene == _Scene.floatingSheet) {
    unawaited(
      showGlassSheet<void>(
        context: navigator.currentState!.overlay!.context,
        detents: const [GlassSheetDetent.medium],
        scrollingExpandsSheet: false,
        builder: (context) =>
            _list(band, controller: GlassSheet.scrollControllerOf(context)),
      ),
    );
  }
  await tester.settleMotion();
  Scrollable.of(tester.element(find.text('Row 3'))).position.jumpTo(320);
  await tester.settleMotion();
}

/// The first row on screen at least 200 points below the top of the
/// scroll, far below the band.
Rect _row(WidgetTester tester) {
  final top = tester.getRect(find.byType(GlassContentScroll)).top;
  final bottom = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  for (var i = 0; i < 48; i++) {
    final title = find.text('Row $i');
    if (title.evaluate().isEmpty) continue;
    final row = tester.getRect(
      find.ancestor(of: title, matching: find.byType(GlassListRow)),
    );
    if (row.top >= top + 200 && row.bottom <= bottom - 20) return row;
  }
  throw StateError('No row lies 200 points below the top of the scroll.');
}

Future<List<int>> _rgb(WidgetTester tester, Offset at) async {
  final pixels = await boundaryPixels(
    tester,
    find.byKey(_screen),
    pixelRatio: tester.view.devicePixelRatio,
  );
  final (:r, :g, :b, a: _) = pixels.at(at);
  return [r, g, b];
}

/// How far a press at [press] shifts the pixel at [at], channel by channel.
Future<List<int>> _pressShift(
  WidgetTester tester,
  Offset at,
  Offset press,
) async {
  final before = await _rgb(tester, at);
  final finger = await tester.startGesture(press);
  await tester.pumpMotionFrames(90);
  final pressed = await _rgb(tester, at);
  await finger.up();
  await tester.settleMotion();
  return [for (var c = 0; c < 3; c++) pressed[c] - before[c]];
}

Matcher _within2Levels(List<int> expected) => pairwiseCompare<int, int>(
  expected,
  (e, a) => (e - a).abs() <= 2,
  'within 2 levels of',
);

void _expectBand(WidgetTester tester, {required bool shows}) => expect(
  tester.layers.whereType<LiquidGlassSeededMaskLayer>(),
  shows ? isNotEmpty : isEmpty,
  reason: shows
      ? "the band's mask is pushed while it shows"
      : 'a hidden band pushes no mask',
);

void main() {
  for (final (scene, copies) in const [
    (_Scene.floatingSheet, true),
    (_Scene.pageOnGlass, false),
    (_Scene.pageOnGlass, true),
  ]) {
    group('${scene.description}, '
        '${copies ? 'reading copies' : 'reading its backdrop'}:', () {
      Future<ValueNotifier<bool>> show(WidgetTester tester) async {
        debugLiquidGlassReadsCopies = copies;
        final band = ValueNotifier(true);
        addTearDown(band.dispose);
        await _show(tester, scene, band);
        _expectBand(tester, shows: true);
        if (scene == _Scene.pageOnGlass) {
          expect(
            tester.layers.whereType<LiquidGlassSeededMaskLayer>().single.seeded,
            !copies,
            reason: copies
                ? 'copies serve every row, and read past the masks'
                : 'the rows read their backdrop inside the mask',
          );
        }
        return band;
      }

      testWidgets("a row's card is the same with the top band shown and "
          'hidden', (tester) async {
        final band = await show(tester);
        final row = _row(tester);
        final inCard = Offset(row.right - 40, row.center.dy);
        final shown = await _rgb(tester, inCard);
        band.value = false;
        await tester.settleMotion();
        _expectBand(tester, shows: false);
        final hidden = await _rgb(tester, inCard);
        expect(
          shown,
          _within2Levels(hidden),
          reason:
              "the card's fill shifts the glass under it by 15.3 levels "
              'wherever the band shows',
        );
      });

      testWidgets("a pressed row's highlight is the same with the top band "
          'shown and hidden', (tester) async {
        final band = await show(tester);
        final row = _row(tester);
        final inCard = Offset(row.right - 40, row.center.dy);
        final press = Offset(row.left + 40, row.center.dy);
        final shown = await _pressShift(tester, inCard, press);
        band.value = false;
        await tester.settleMotion();
        _expectBand(tester, shows: false);
        final hidden = await _pressShift(tester, inCard, press);
        expect(
          hidden.reduce((a, b) => a + b),
          lessThan(-20),
          reason: 'a press darkens the card',
        );
        expect(
          shown,
          _within2Levels(hidden),
          reason:
              "a press shifts the card's glass by 15.3 more levels wherever "
              'the band shows',
        );
      });
    }, skip: skipWithoutCopies);
  }
}
