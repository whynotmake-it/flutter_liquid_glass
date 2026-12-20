import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show backGesture, backTo, sheetMotion;

const _card = Key('card');
const _sheet = Key('content');
const _cardRect = Rect.fromLTWH(121, 300, 160, 100);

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

void _show(
  BuildContext context,
  MotionSource? link, {
  List<GlassSheetDetent> detents = const [
    GlassSheetDetent.medium,
    GlassSheetDetent.large,
  ],
  double? fitted,
  bool isDismissible = true,
  VoidCallback? onDismissAttempt,
}) => showGlassSheet<void>(
  context: context,
  source: link,
  detents: detents,
  isDismissible: isDismissible,
  onDismissAttempt: onDismissAttempt,
  builder: (context) => ColoredBox(
    key: _sheet,
    color: const Color(0xFFFFFFFF),
    child: fitted == null
        ? const SizedBox.expand()
        : SizedBox(width: double.infinity, height: fitted),
  ),
);

// A finger that touches [from] and moves by [moves] a frame apart, its
// events stamped a frame apart, and stays down.
Future<(TestGesture, Duration)> _drag(
  WidgetTester tester,
  Offset from,
  List<Offset> moves,
) async {
  const step = Duration(milliseconds: 16);
  var time = Duration.zero;
  final gesture = await tester.createGesture();
  await gesture.down(from, timeStamp: time);
  await tester.pump(step);
  for (final move in moves) {
    time += step;
    await gesture.moveBy(move, timeStamp: time);
    await tester.pump(step);
  }
  return (gesture, time);
}

final _hold = List.filled(8, Offset.zero);

// The sheet's content and the source's look drawn over it.
Rect _drawn(WidgetTester tester) => tester.getRect(find.byKey(_sheet));
Finder get _look => find.byKey(_card).last;

void main() {
  for (final renderer in const [FlatGlassRenderer(), LiquidGlassRenderer()]) {
    group('${renderer.runtimeType}', () {
      setUp(() => _renderer = renderer);
      _cases();
    });
  }
}

void _cases() {
  Future<Rect> rest(WidgetTester tester) async {
    await tester.pumpWidget(_app(MotionSource(), (c) => _show(c, null)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final rect = _drawn(tester);
    Navigator.of(tester.element(find.byKey(_sheet))).pop();
    await tester.settleMotion();
    await tester.pumpWidget(const SizedBox());
    MotionClock.debugReset();
    return rect;
  }

  testWidgets('the sheet grows out of its source into its detent, the '
      'source hidden meanwhile and its look over the sheet at the start', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final resting = await rest(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.pump();
    final first = _drawn(tester);
    expect(first.left, moreOrLessEquals(_cardRect.left, epsilon: 0.5));
    expect(first.top, moreOrLessEquals(_cardRect.top, epsilon: 0.5));
    expect(first.width, moreOrLessEquals(_cardRect.width, epsilon: 0.5));
    expect(link.isHidden, isTrue);
    final look = tester.getRect(_look);
    expect(look.topLeft, offsetMoreOrLessEquals(_cardRect.topLeft));
    expect(look.width, moreOrLessEquals(_cardRect.width, epsilon: 0.5));
    expect(tester.renderObject(_look), paints..rect());
    await tester.pumpMotionFrames(8);
    final growing = _drawn(tester);
    expect(growing.width, greaterThan(_cardRect.width + 1));
    expect(growing.width, lessThan(resting.width));
    final settled = await tester.settleMotion();
    expect(_drawn(tester), rectMoreOrLessEquals(resting, epsilon: 0.01));
    expect(tester.renderObject(_look), paintsNothing);
    expect(link.isHidden, isTrue);
    expect(settled, lessThan(90), reason: 'rests within 90 frames');
  });

  testWidgets('dismissed, it zooms back into its source, which shows again', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final resting = await rest(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    Navigator.of(tester.element(find.byKey(_sheet))).pop();
    await tester.pumpMotionFrames(6);
    final shrinking = _drawn(tester);
    expect(shrinking.width, lessThan(resting.width - 20));
    expect(shrinking.width, greaterThan(_cardRect.width));
    expect(link.isHidden, isTrue);
    await tester.settleMotion();
    expect(find.byKey(_sheet), findsNothing);
    expect(link.isHidden, isFalse);
    expect(tester.getRect(find.byKey(_card)), _cardRect);
  });

  testWidgets('dragged below its smallest detent it shrinks under the '
      'finger, the shade kept, and let go past the threshold it zooms into '
      'its source from there', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final resting = _drawn(tester);
    final shade = sheetMotion(tester).dimming;
    final (gesture, time) = await _drag(
      tester,
      resting.topCenter + const Offset(0, 20),
      [for (var i = 0; i < 6; i++) const Offset(0, 30), ..._hold],
    );
    final held = _drawn(tester);
    expect(held.top, greaterThan(resting.top + 120));
    expect(held.width, lessThan(resting.width - 40));
    expect(held.center.dx, moreOrLessEquals(resting.center.dx, epsilon: 0.5));
    expect(sheetMotion(tester).dimming, moreOrLessEquals(shade, epsilon: 0.01));
    expect(link.isHidden, isTrue);
    await gesture.up(timeStamp: time);
    await tester.pump(glassPumpStep);
    final released = _drawn(tester);
    expect((released.top - held.top).abs(), lessThan(10));
    expect((released.width - held.width).abs(), lessThan(10));
    await tester.pumpMotionFrames(6);
    final shrinking = _drawn(tester);
    expect(shrinking.width, lessThan(held.width - 20));
    expect(shrinking.width, greaterThan(_cardRect.width));
    await tester.settleMotion();
    expect(find.byKey(_sheet), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('it shrinks about where the finger holds it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final resting = _drawn(tester);
    final touch = resting.topLeft + const Offset(60, 200);
    final (gesture, time) = await _drag(tester, touch, [
      for (var i = 0; i < 4; i++) const Offset(0, 30),
      ..._hold,
    ]);
    final held = _drawn(tester);
    expect(held.width, lessThan(resting.width - 30));
    expect(held.center.dx, lessThan(resting.center.dx - 5));
    final share = (touch.dx - resting.left) / resting.width;
    expect(
      (touch.dx - held.left) / held.width,
      moreOrLessEquals(share, epsilon: 0.01),
    );
    await gesture.up(timeStamp: time);
    await tester.settleMotion();
  });

  testWidgets('one that cannot be dismissed, caught on its way out and '
      'flung down, stays and reports the attempt', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final resting = await rest(tester);
    final link = MotionSource();
    var attempts = 0;
    await tester.pumpWidget(
      _app(
        link,
        (c) => _show(
          c,
          link,
          isDismissible: false,
          onDismissAttempt: () => attempts++,
        ),
      ),
    );
    await tester.tap(find.byKey(_card));
    await tester.pumpMotionFrames(4);
    final (gesture, time) = await _drag(tester, _drawn(tester).center, [
      for (var i = 0; i < 5; i++) const Offset(0, 30),
    ]);
    await gesture.up(timeStamp: time);
    await tester.settleMotion();
    expect(find.byKey(_sheet), findsOneWidget);
    expect(attempts, 1);
    expect(_drawn(tester), rectMoreOrLessEquals(resting, epsilon: 0.01));
    expect(sheetMotion(tester).zoom, isNull);
  });

  testWidgets("Android's predictive back scrubs it: cancelled it grows back "
      'to its detent, committed it zooms into its source from there', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final resting = _drawn(tester);
    await backTo(tester, 0.5);
    expect(_drawn(tester).width, lessThan(resting.width - 20));
    await backGesture(tester, 'cancelBackGesture');
    await tester.settleMotion();
    expect(_drawn(tester), rectMoreOrLessEquals(resting, epsilon: 0.01));
    expect(sheetMotion(tester).zoom, isNull);
    await backTo(tester, 0.5);
    final held = _drawn(tester);
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpMotionFrames(6);
    final shrinking = _drawn(tester);
    expect(shrinking.width, lessThan(held.width - 20));
    expect(shrinking.width, greaterThan(_cardRect.width));
    await tester.settleMotion();
    expect(find.byKey(_sheet), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('let go short of the threshold it grows back to its detent, '
      'where the zoom ends', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final resting = _drawn(tester);
    final (gesture, time) = await _drag(
      tester,
      resting.topCenter + const Offset(0, 20),
      [for (var i = 0; i < 3; i++) const Offset(0, 30), ..._hold],
    );
    expect(_drawn(tester).width, lessThan(resting.width - 10));
    await gesture.up(timeStamp: time);
    final settled = await tester.settleMotion();
    expect(find.byKey(_sheet), findsOneWidget);
    expect(_drawn(tester), rectMoreOrLessEquals(resting, epsilon: 0.01));
    expect(sheetMotion(tester).zoom, isNull);
    expect(link.isHidden, isTrue);
    expect(settled, lessThan(60), reason: 'rests within 60 frames');
  });

  testWidgets('let go moving, it dismisses where its travel and speed '
      'together project past the threshold, neither alone', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final resting = _drawn(tester);
    final (gesture, time) = await _drag(
      tester,
      resting.topCenter + const Offset(0, 20),
      [for (var i = 0; i < 10; i++) const Offset(0, 12)],
    );
    await gesture.up(timeStamp: time);
    await tester.settleMotion();
    expect(find.byKey(_sheet), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('scrubbed and brought back up it rises to the larger detent as '
      'a sliding sheet does, the zoom ending there', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.settleMotion();
    final resting = _drawn(tester);
    final (gesture, time) = await _drag(
      tester,
      resting.topCenter + const Offset(0, 20),
      [
        for (var i = 0; i < 3; i++) const Offset(0, 20),
        for (var i = 0; i < 12; i++) const Offset(0, -30),
        ..._hold,
      ],
    );
    await gesture.up(timeStamp: time);
    final settled = await tester.settleMotion();
    final large = _drawn(tester);
    expect(large.top, lessThan(resting.top - 200));
    expect(large.width, greaterThanOrEqualTo(resting.width));
    expect(sheetMotion(tester).zoom, isNull);
    expect(settled, lessThan(90), reason: 'rests within 90 frames');
  });

  testWidgets('a finger that catches it on its way out takes it from where '
      'it is, and let go it grows on to its detent', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final resting = await rest(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.pumpMotionFrames(4);
    final flying = _drawn(tester);
    expect(flying.width, lessThan(resting.width - 60));
    final gesture = await tester.createGesture();
    await gesture.down(flying.center);
    await tester.pump(glassPumpStep);
    final before = _drawn(tester);
    var time = const Duration(milliseconds: 16);
    await gesture.moveBy(const Offset(0, 24), timeStamp: time);
    await tester.pump(glassPumpStep);
    final caught = _drawn(tester);
    expect((caught.width - before.width).abs(), lessThan(40));
    expect(caught.width, lessThan(resting.width - 15));
    for (final move in _hold) {
      time += const Duration(milliseconds: 16);
      await gesture.moveBy(move, timeStamp: time);
      await tester.pump(glassPumpStep);
    }
    await gesture.up(timeStamp: time);
    await tester.settleMotion();
    expect(_drawn(tester), rectMoreOrLessEquals(resting, epsilon: 0.01));
    expect(sheetMotion(tester).zoom, isNull);
    expect(tester.renderObject(_look), paintsNothing);
  });

  testWidgets('under Reduce Motion it slides in and out, the source showing', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final resting = await rest(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(link, (c) => _show(c, link), reduceMotion: true),
    );
    await tester.tap(find.byKey(_card));
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(_drawn(tester).width, resting.width);
    expect(link.isHidden, isFalse);
    expect(tester.renderObject(_look), paintsNothing);
    await tester.settleMotion();
    expect(_drawn(tester), rectMoreOrLessEquals(resting, epsilon: 0.01));
    Navigator.of(tester.element(find.byKey(_sheet))).pop();
    await tester.pumpMotionFrames(4);
    expect(_drawn(tester).width, resting.width);
    await tester.settleMotion();
    expect(find.byKey(_sheet), findsNothing);
  });

  testWidgets('a source taller than a short detent leaves no container '
      'past the sheet: the sheet covers it and the look stretches over it', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        link,
        (c) => _show(c, link, detents: const [GlassSheetDetent.height(80)]),
      ),
    );
    await tester.tap(find.byKey(_card));
    await tester.pump();
    final first = _drawn(tester);
    expect(first.left, moreOrLessEquals(_cardRect.left, epsilon: 0.5));
    expect(first.top, moreOrLessEquals(_cardRect.top, epsilon: 0.5));
    expect(first.right, greaterThanOrEqualTo(_cardRect.right - 0.5));
    expect(first.bottom, greaterThanOrEqualTo(_cardRect.bottom - 0.5));
    expect(
      tester.getRect(_look),
      rectMoreOrLessEquals(_cardRect, epsilon: 0.5),
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final rect = _drawn(tester);
      final look = tester.getRect(_look);
      expect(look.width, lessThanOrEqualTo(rect.width + 0.5));
      expect(look.height, lessThanOrEqualTo(rect.height + 0.5));
    }
  });

  testWidgets('a fitted detent whose height arrives a frame late lands '
      'without a step', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        link,
        (c) => _show(
          c,
          link,
          detents: const [GlassSheetDetent.fitted],
          fitted: 300,
        ),
      ),
    );
    await tester.tap(find.byKey(_card));
    await tester.pump();
    var last = _drawn(tester);
    for (var i = 0; i < 90; i++) {
      await tester.pump(glassPumpStep);
      final rect = _drawn(tester);
      if (i >= 20) {
        expect((rect.top - last.top).abs(), lessThan(1.5), reason: 'frame $i');
        expect(
          (rect.height - last.height).abs(),
          lessThan(1.5),
          reason: 'frame $i',
        );
      }
      last = rect;
    }
    expect(last.height * 402 / last.width, moreOrLessEquals(300, epsilon: 1));
  });

  testWidgets("a sheet that stands clear of an iPad's edges grows out of "
      'the source where the source is', (tester) async {
    const GlassTestWindow(
      'iPad Pro 13 portrait',
      size: Size(1032, 1376),
      padding: EdgeInsets.only(top: 24, bottom: 20),
      devicePixelRatio: 2,
    ).apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app(link, (c) => _show(c, link)));
    await tester.tap(find.byKey(_card));
    await tester.pump();
    final first = _drawn(tester);
    expect(first.left, moreOrLessEquals(_cardRect.left, epsilon: 0.5));
    expect(first.top, moreOrLessEquals(_cardRect.top, epsilon: 0.5));
    expect(first.width, moreOrLessEquals(_cardRect.width, epsilon: 0.5));
    await tester.settleMotion();
    final resting = _drawn(tester);
    expect(resting.left, greaterThan(40));
    expect(resting.width, lessThan(1000));
  });

  testWidgets('a sheet at the large detent alone grows out of its source '
      'to the large detent', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        link,
        (c) => _show(c, link, detents: const [GlassSheetDetent.large]),
      ),
    );
    await tester.tap(find.byKey(_card));
    await tester.pump();
    final first = _drawn(tester);
    expect(first.left, moreOrLessEquals(_cardRect.left, epsilon: 0.5));
    expect(first.top, moreOrLessEquals(_cardRect.top, epsilon: 0.5));
    final settled = await tester.settleMotion();
    final resting = _drawn(tester);
    expect(resting.width, moreOrLessEquals(402, epsilon: 0.5));
    expect(resting.top, lessThan(80));
    expect(settled, lessThan(90), reason: 'rests within 90 frames');
  });
}
