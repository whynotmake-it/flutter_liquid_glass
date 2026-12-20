// Run with `flutter test --enable-impeller --enable-flutter-gpu`: without
// Impeller there is no glass to plan.
//
// A vibrant fill's colour lies over the glass it shifts at the share of
// the material that is not glass. Where that colour is opaque and the share
// whole, as on a docked sheet, nothing of the shifted glass shows, so it is
// left out and reads nothing; it comes back in the frame the share drops.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/capturing_view.dart';

const _viewSize = Size(402, 600);
const _dpr = 2.0;

Widget _stripes() => Column(
  children: [
    for (var i = 0; i < 12; i++)
      Expanded(
        child: ColoredBox(
          color: i.isEven ? const Color(0xFF20C040) : const Color(0xFFE0A020),
        ),
      ),
  ],
);

/// The reads of the glass on screen: those of the last frame that planned
/// glass since the last [forget], as a frame that changes none plans
/// nothing, and none where no frame did.
final class _Reads() {
  LiquidGlassFrameReport? _last;

  void listen() {
    void heard(LiquidGlassFrameReport report) => _last = report;
    LiquidGlassFrameReports.addListener(heard);
    addTearDown(() => LiquidGlassFrameReports.removeListener(heard));
  }

  int get count => _last?.reads.length ?? 0;

  void forget() => _last = null;
}

/// The pixels of [a] that differ from [b]'s.
int _differing(RgbaPixels a, RgbaPixels b) {
  expect((a.width, a.height), (b.width, b.height));
  var count = 0;
  for (var i = 0; i < a.bytes.length; i += 4) {
    if (a.bytes[i] != b.bytes[i] ||
        a.bytes[i + 1] != b.bytes[i + 1] ||
        a.bytes[i + 2] != b.bytes[i + 2] ||
        a.bytes[i + 3] != b.bytes[i + 3]) {
      count++;
    }
  }
  return count;
}

Future<void> _frames(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await pacedFrame(tester, glassPumpStep);
  }
}

/// A sheet docked at its one detent, large, over stripes, holding three
/// sections of cards scrolled by a fraction of a pixel; with [opaque] the
/// cards say they are on an opaque fill, and fill with their colour alone.
Future<(int, RgbaPixels)> _dockedList(
  WidgetTester tester,
  CapturingView view,
  GlassTraitsOverrideData traits, {
  required bool opaque,
}) async {
  final reads = _Reads()..listen();
  final navigator = GlobalKey<NavigatorState>();
  final scroll = ScrollController();
  await tester.pumpWidget(
    View(
      view: view,
      child: WidgetsApp(
        navigatorKey: navigator,
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => GlassScope(
          renderer: const LiquidGlassRenderer(),
          traits: traits,
          child: child!,
        ),
        home: _stripes(),
      ),
    ),
    wrapWithView: false,
  );
  await loadGlass(tester);
  showGlassSheet<void>(
    context: navigator.currentContext!,
    builder: (context) {
      final list = ListView(
        controller: scroll,
        children: [
          for (var s = 0; s < 3; s++)
            GlassListSection(
              header: Text('Section $s'),
              children: [
                for (var i = 0; i < 4; i++)
                  GlassListRow(title: Text('Row $s.$i'), onPressed: () {}),
              ],
            ),
        ],
      );
      return opaque ? GlassMaterialScope.opaque(child: list) : list;
    },
  ).ignore();
  await _frames(tester, 60);
  scroll.jumpTo(37.3);
  await _frames(tester, 4);
  final count = reads.count;
  final pixels = await view.pixels();
  await view.empty();
  await _frames(tester, 2);
  scroll.dispose();
  return (count, pixels);
}

Widget _fill(ValueListenable<double> glass, Color color) => MediaQuery(
  data: const MediaQueryData(size: _viewSize, devicePixelRatio: _dpr),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassScope(
      renderer: const LiquidGlassRenderer(),
      child: Stack(
        children: [
          Positioned.fill(child: _stripes()),
          Center(
            child: SizedBox(
              width: 300,
              height: 200,
              child: GlassMaterialScope(
                glass: glass,
                child: GlassVibrantFill(
                  color: color,
                  vibrancy: const GlassVibrancy(light: -40, dark: 40),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);

Future<void> _show(
  WidgetTester tester,
  CapturingView view,
  ValueListenable<double> glass,
  Color color,
) async {
  await tester.pumpWidget(
    View(view: view, child: _fill(glass, color)),
    wrapWithView: false,
  );
  await loadGlass(tester);
  await _frames(tester, 4);
}

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  for (final (name, traits) in [
    ('light', const GlassTraitsOverrideData(brightness: Brightness.light)),
    ('dark', const GlassTraitsOverrideData(brightness: Brightness.dark)),
    (
      'light at Increase Contrast',
      const GlassTraitsOverrideData(
        brightness: Brightness.light,
        highContrast: true,
      ),
    ),
    (
      'dark at Increase Contrast',
      const GlassTraitsOverrideData(
        brightness: Brightness.dark,
        highContrast: true,
      ),
    ),
    (
      'Reduce Transparency',
      const GlassTraitsOverrideData(reduceTransparency: true),
    ),
  ]) {
    testWidgets('the cards of a docked sheet in $name draw their colour '
        'alone and read nothing', (tester) async {
      final view = CapturingView(
        tester,
        logicalSize: _viewSize,
        pixelRatio: _dpr,
      );
      final (plainReads, plain) = await _dockedList(
        tester,
        view,
        traits,
        opaque: true,
      );
      final (reads, pixels) = await _dockedList(
        tester,
        view,
        traits,
        opaque: false,
      );
      expect(_differing(pixels, plain), 0);
      expect(reads, plainReads);
    }, skip: skipWithoutCopies);
  }

  testWidgets('a fill under an opaque colour reads nothing, and shows again '
      'in the frame the share of glass leaves 0', (tester) async {
    final reads = _Reads()..listen();
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    const white = Color(0xFFFFFFFF);

    final half = ValueNotifier<double>(0.5);
    addTearDown(half.dispose);
    reads.forget();
    await _show(tester, view, half, white);
    final shown = await view.pixels();
    expect(reads.count, 1);

    final glass = ValueNotifier<double>(0);
    addTearDown(glass.dispose);
    reads.forget();
    await _show(tester, view, glass, white);
    expect(reads.count, 0);
    final covered = await view.pixels();

    reads.forget();
    glass.value = 0.01;
    await pacedFrame(tester, glassPumpStep);
    expect(reads.count, 1);

    reads.forget();
    glass.value = 0;
    await pacedFrame(tester, glassPumpStep);
    expect(reads.count, 0);
    expect(_differing(await view.pixels(), covered), 0);

    reads.forget();
    glass.value = 0.5;
    await pacedFrame(tester, glassPumpStep);
    expect(reads.count, 1);
    expect(_differing(await view.pixels(), shown), 0);
  }, skip: skipWithoutCopies);

  testWidgets('a fill under a translucent colour reads at a whole share', (
    tester,
  ) async {
    final reads = _Reads()..listen();
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final glass = ValueNotifier<double>(0);
    addTearDown(glass.dispose);
    reads.forget();
    await _show(tester, view, glass, const Color(0x80FFFFFF));
    expect(reads.count, 1);
  }, skip: skipWithoutCopies);
}
