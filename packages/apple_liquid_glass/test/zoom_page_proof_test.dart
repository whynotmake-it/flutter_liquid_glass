import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_route.dart'
    show zoomSourceOf;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'motion/fixtures/work_meter.dart';

// The page zoom's proof: what a frame of it costs against a slide's, what it
// leaves at rest, and what it draws of its source.

const _card = Key('card');
const _home = Key('home');
const _page = Key('page');

Widget _app(
  GlobalKey<NavigatorState> navigator,
  MotionSource link, {
  GlassRenderer renderer = const FlatGlassRenderer(),
}) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassScope(renderer: renderer, child: child!),
  home: ColoredBox(
    key: _home,
    color: const Color(0xFFF2F2F7),
    child: Align(
      alignment: const Alignment(0, -0.3),
      child: GlassZoomSource(
        source: link,
        borderRadius: BorderRadius.circular(16),
        child: const SizedBox(
          key: _card,
          width: 160,
          height: 100,
          child: ColoredBox(
            color: Color(0xFF3478F6),
            child: Center(child: Text('Card')),
          ),
        ),
      ),
    ),
  ),
);

// A page with no glass of its own.
Route<void> _plain(MotionSource? link) => GlassPageRoute<void>(
  source: link,
  builder: (context) => const ColoredBox(
    key: _page,
    color: Color(0xFFFFFFFF),
    child: Center(child: Text('Detail')),
  ),
);

// A page under the navigation bar's glass, as the conformance entry's.
Route<void> _barred(MotionSource? link) => GlassPageRoute<void>(
  source: link,
  title: 'Detail',
  builder: (context) => const GlassPageScaffold(
    key: _page,
    navigationBar: GlassNavigationBar(
      title: Text('Detail'),
      previousPageTitle: 'Home',
    ),
    child: SizedBox.expand(),
  ),
);

// The worst frame of each count the composer reports while it listens.
final class _Worst() {
  int passes = 0;
  int reads = 0;
  int filters = 0;
  int pictures = 0;
  int layers = 0;

  void _hear(LiquidGlassFrameReport report) {
    if (!report.planned) return;
    if (report.passes > passes) passes = report.passes;
    if (report.reads.length > reads) reads = report.reads.length;
    if (report.filtersBuilt > filters) filters = report.filtersBuilt;
    if (report.picturesRecorded > pictures) pictures = report.picturesRecorded;
    if (report.layersReplayed > layers) layers = report.layersReplayed;
  }

  void listen() => LiquidGlassFrameReports.addListener(_hear);

  void stop() => LiquidGlassFrameReports.removeListener(_hear);

  @override
  String toString() => '$passes $reads $filters $pictures $layers';
}

// The worst frame of a push, a rest and a pop of [route] on the liquid
// renderer, reading copies as a device does.
Future<_Worst> _cost(
  WidgetTester tester,
  Route<void> Function(MotionSource? link) route, {
  required bool zoom,
}) async {
  GlassTestWindows.iPhone.apply(tester);
  debugLiquidGlassReadsCopies = true;
  final navigator = GlobalKey<NavigatorState>();
  final link = MotionSource();
  await tester.pumpWidget(
    _app(navigator, link, renderer: const LiquidGlassRenderer()),
  );
  await tester.pump(glassPumpStep);
  final worst = _Worst()..listen();
  try {
    navigator.currentState!.push(route(zoom ? link : null));
    await tester.pumpMotionFrames(100);
    navigator.currentState!.pop();
    await tester.pumpMotionFrames(100);
  } finally {
    worst.stop();
  }
  return worst;
}

// The layers from the page's own layer up to the view's, by type.
List<String> _layersAbove(WidgetTester tester) {
  RenderObject? object = tester.renderObject(find.byKey(_page));
  while (object != null && !object.isRepaintBoundary) {
    object = object.parent;
  }
  final types = <String>[];
  for (Layer? layer = object?.debugLayer; layer != null; layer = layer.parent) {
    types.add('${layer.runtimeType}');
  }
  return types;
}

// The clip the page is drawn in: the zoom's container.
RRect? _container(WidgetTester tester) {
  RenderObject? object = tester.renderObject(find.byKey(_page));
  while (object != null && !object.isRepaintBoundary) {
    object = object.parent;
  }
  for (Layer? layer = object?.debugLayer; layer != null; layer = layer.parent) {
    if (layer is ClipRRectLayer) return layer.clipRRect;
  }
  return null;
}

// How many nodes of the semantics tree carry [label].
int _labelled(WidgetTester tester, String label) {
  var count = 0;
  bool visit(SemanticsNode node) {
    if (node.label == label) count++;
    node.visitChildren(visit);
    return true;
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return count;
}

void main() {
  testWidgets('a frame of the zoom builds no widget and lays nothing out: '
      'its push, a finger dragging it and its pop', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_plain(link));
    await tester.pump();
    await tester.pumpMotionFrames(2);
    final before = tester.getRect(find.byKey(_page));
    final push = await WorkMeter.watch(() => tester.pumpMotionFrames(16));
    expect(tester.getRect(find.byKey(_page)), isNot(before));
    expect(push.rebuilt, isEmpty, reason: 'the push builds nothing');
    expect(push.laidOut, isEmpty, reason: 'the push lays nothing out');
    await tester.settleMotion();

    final gesture = await tester.startGesture(const Offset(200, 400));
    await gesture.moveBy(const Offset(0, 12));
    await tester.pumpMotionFrames(2);
    final drag = await WorkMeter.watch(() async {
      for (var i = 0; i < 8; i++) {
        await gesture.moveBy(const Offset(0, 8));
        await tester.pump(glassPumpStep);
      }
    });
    expect(tester.getRect(find.byKey(_page)).width, lessThan(402));
    expect(drag.rebuilt, isEmpty, reason: 'the drag builds nothing');
    expect(drag.laidOut, isEmpty, reason: 'the drag lays nothing out');
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.settleMotion();

    navigator.currentState!.pop();
    await tester.pumpMotionFrames(2);
    final pop = await WorkMeter.watch(() => tester.pumpMotionFrames(10));
    expect(pop.rebuilt, isEmpty, reason: 'the pop builds nothing');
    expect(pop.laidOut, isEmpty, reason: 'the pop lays nothing out');
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets('the page grows on the page tuning: drawn in the container '
      'from its top at its width, the width ahead of the height, which '
      'rides a spring of its own', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    final card = tester.getRect(find.byKey(_card));
    navigator.currentState!.push(_plain(link));
    await tester.pump();
    var lead = 0.0;
    for (var i = 0; i < 24; i++) {
      await tester.pump(glassPumpStep);
      final page = tester.getRect(find.byKey(_page));
      final container = _container(tester)!.outerRect;
      expect(page.topLeft, offsetMoreOrLessEquals(container.topLeft));
      expect(page.width, moreOrLessEquals(container.width, epsilon: 0.01));
      final width = (container.width - card.width) / (402 - card.width);
      final height = (container.height - card.height) / (874 - card.height);
      if (width - height > lead) lead = width - height;
    }
    expect(lead, greaterThan(0.05));
    await tester.settleMotion();
  });

  testWidgets("the source's look spans the container in every frame, while "
      'the source recedes with the page underneath', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_plain(link));
    await tester.pump();
    var receded = false;
    for (var i = 0; i < 30; i++) {
      await tester.pump(glassPumpStep);
      final source = tester.getRect(find.byKey(_card).first);
      final look = tester.getRect(find.byKey(_card).last);
      final page = tester.getRect(find.byKey(_page));
      if (source.width < 159) receded = true;
      expect(look.width, moreOrLessEquals(page.width, epsilon: 0.01));
      expect(look.topLeft, offsetMoreOrLessEquals(page.topLeft));
    }
    expect(receded, isTrue, reason: 'the source shrank with the page under');
    await tester.settleMotion();
  });

  testWidgets('a screen reader finds no copy of the source in the zooming '
      'page: the look drawn over it is no node of its own', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    expect(_labelled(tester, 'Card'), 1);
    navigator.currentState!.push(_plain(link));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      expect(_labelled(tester, 'Detail'), 1, reason: 'frame $i');
      expect(_labelled(tester, 'Card'), 0, reason: 'frame $i');
    }
    await tester.settleMotion();
    semantics.dispose();
  });

  testWidgets('at rest the zoomed page is drawn as a slid one: the zoom adds '
      'no layer above it, and the page underneath stops painting', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_plain(null));
    await tester.settleMotion();
    final slid = _layersAbove(tester);
    expect(find.byKey(_home), findsNothing);
    navigator.currentState!.pop();
    await tester.settleMotion();

    navigator.currentState!.push(_plain(link));
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    expect(_layersAbove(tester), slid);
    expect(find.byKey(_home), findsNothing);
    expect(link.isHidden, isTrue);
  });

  testWidgets('a resting zoomed page takes a new screen size at once, as a '
      'slid page does', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_plain(link));
    await tester.settleMotion();
    tester.view.physicalSize = const Size(874, 402) * 3;
    await tester.pump(glassPumpStep);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 874, 402),
    );
    // The page underneath, laid out again as the pop begins, gives the
    // source's new place, which the page lands in.
    navigator.currentState!.pop();
    var last = Rect.zero;
    for (var i = 0; i < 90 && find.byKey(_page).evaluate().isNotEmpty; i++) {
      last = tester.getRect(find.byKey(_page));
      await tester.pump(glassPumpStep);
    }
    expect(find.byKey(_page), findsNothing);
    final card = tester.getRect(find.byKey(_card));
    expect(card.center.dx, moreOrLessEquals(437, epsilon: 0.01));
    expect(last.topLeft, offsetMoreOrLessEquals(card.topLeft, epsilon: 1));
    expect(last.width, moreOrLessEquals(card.width, epsilon: 1));
  });

  testWidgets('no glass on a push: a page without glass zooms without a '
      'read or a pass', (tester) async {
    final plain = await _cost(tester, _plain, zoom: true);
    expect(plain.reads, 0);
    expect(plain.passes, 0);
  });

  testWidgets("a zoom's worst frame costs a slide's, reading no backdrop of "
      "its own beside the bar's, but one pass where the page crossfades "
      "under the bar's glass", (tester) async {
    final zoom = await _cost(tester, _barred, zoom: true);
    await tester.pumpWidget(const SizedBox());
    MotionClock.debugReset();
    final slide = await _cost(tester, _barred, zoom: false);
    expect(
      (zoom.reads, zoom.filters, zoom.pictures, zoom.layers),
      (slide.reads, slide.filters, slide.pictures, slide.layers),
      reason: 'zoom $zoom, slide $slide',
    );
    expect(
      zoom.passes,
      lessThanOrEqualTo(slide.passes + 1),
      reason:
          "the page's fade over its layers is an opacity in the bar's "
          'copy: zoom $zoom, slide $slide',
    );
  });

  testWidgets('a source reads as the zoom source it was last built by', (
    tester,
  ) async {
    final link = MotionSource();
    expect(zoomSourceOf(link), isNull);
    const look = SizedBox(width: 10, height: 10);
    await tester.pumpWidget(
      GlassZoomSource(source: link, preview: true, child: look),
    );
    expect(zoomSourceOf(link)?.child, same(look));
    expect(zoomSourceOf(link)?.preview, isTrue);
    await tester.pumpWidget(
      GlassZoomSource(
        source: link,
        borderRadius: BorderRadius.circular(8),
        child: look,
      ),
    );
    expect(zoomSourceOf(link)?.preview, isFalse);
    expect(zoomSourceOf(link)?.borderRadius, BorderRadius.circular(8));
    await tester.pumpWidget(const SizedBox());
    expect(zoomSourceOf(link)?.child, same(look));
  });
}
