import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../motion_laws/support/trace.dart';
import 'support.dart' show screenWindow;

const _source = Key('source');

Widget _app({
  required void Function(BuildContext context) onPresent,
  GlassRenderer renderer = const FlatGlassRenderer(),
  Alignment at = Alignment.bottomCenter,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassScope(renderer: renderer, child: child!),
  home: ColoredBox(
    color: const Color(0xFFF2F2F7),
    child: Align(
      alignment: at,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 120),
        child: Builder(
          builder: (context) => GestureDetector(
            key: _source,
            behavior: HitTestBehavior.opaque,
            onTap: () => onPresent(context),
            child: const SizedBox(width: 120, height: 48),
          ),
        ),
      ),
    ),
  ),
);

// The content's box: the second child of the popover core's render object,
// which clips it to the popover's body.
Rect _card(WidgetTester tester) {
  final popover = tester.renderObject(find.byType(RawGlassPopover));
  late RenderBox card;
  popover.visitChildren((child) => card = child as RenderBox);
  return MatrixUtils.transformRect(
    card.getTransformTo(null),
    Offset.zero & card.size,
  );
}

void main() {
  testWidgets('a popover that is not modal leaves the page live: a tap '
      'outside reaches the page and the popover stays', (tester) async {
    screenWindow(const Size(1024, 768)).apply(tester);
    var presses = 0;
    await tester.pumpWidget(
      _app(
        onPresent: (context) {
          presses++;
          if (presses > 1) return;
          unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: GlassAnchor.context(context),
              modal: false,
              builder: (context) => const SizedBox(
                width: 200,
                height: 60,
                child: Text('pop'),
              ),
            ),
          );
        },
      ),
    );
    await tester.tap(find.byKey(_source));
    await tester.settleMotion();
    expect(find.text('pop'), findsOneWidget);
    await tester.tap(find.byKey(_source));
    await tester.tapAt(const Offset(40, 400));
    await tester.settleMotion();
    expect(presses, 2);
    expect(find.text('pop'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('pop'), findsNothing);
  });

  testWidgets("a style's margin keeps the popover further in from the "
      'sides', (tester) async {
    screenWindow(const Size(1024, 768)).apply(tester);
    await tester.pumpWidget(
      _app(
        at: Alignment.bottomLeft,
        onPresent: (context) => unawaited(
          showGlassPopover<void>(
            context: context,
            anchor: GlassAnchor.context(context),
            style: const GlassPopoverStyle(margin: EdgeInsets.only(left: 40)),
            builder: (context) => const SizedBox(
              key: Key('card'),
              width: 300,
              height: 60,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(_source));
    await tester.settleMotion();
    expect(
      tester.getTopLeft(find.byKey(const Key('card'))).dx,
      greaterThanOrEqualTo(10 + 40 - 0.01),
    );
  });

  testWidgets('content with no size of its own takes 320 across and 480 '
      'down; content of its own size keeps it, at most 1024', (tester) async {
    screenWindow(const Size(1366, 1024)).apply(tester);
    Future<Size> shown(Widget content) async {
      await tester.pumpWidget(
        _app(
          at: Alignment.topCenter,
          onPresent: (context) => unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: GlassAnchor.context(context),
              builder: (context) => KeyedSubtree(
                key: const Key('card'),
                child: content,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      final size = tester.getSize(find.byKey(const Key('card')));
      await tester.tapAt(const Offset(4, 1000));
      await tester.settleMotion();
      return size;
    }

    expect(await shown(const SizedBox.expand()), const Size(320, 480));
    expect(
      await shown(
        ListView(children: const [SizedBox(height: 44), SizedBox(height: 44)]),
      ),
      const Size(320, 480),
    );
    expect(
      await shown(const SizedBox(width: double.infinity, height: 60)),
      const Size(320, 60),
    );
    expect(
      await shown(const SizedBox(width: 500, height: 200)),
      const Size(500, 200),
    );
    expect(
      await shown(const SizedBox(width: 1100, height: 200)),
      const Size(1024, 200),
    );
  });

  testWidgets('content larger than the screen takes the screen less 10 a '
      'side, not the default', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        at: Alignment.topCenter,
        onPresent: (context) => unawaited(
          showGlassPopover<void>(
            context: context,
            anchor: GlassAnchor.context(context),
            adaptation: GlassPopoverAdaptation.none,
            builder: (context) => const SizedBox(
              key: Key('card'),
              width: 500,
              height: 100,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(_source));
    await tester.settleMotion();
    expect(tester.getSize(find.byKey(const Key('card'))), const Size(382, 100));
  });

  testWidgets('on a phone a tall popover beside its source is squeezed into '
      "the room from the source's middle, or keeps its size over the source "
      'when it may overlap it (popover passport, runtime check)', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<Rect> shown({required bool overlap}) async {
      await tester.pumpWidget(
        _app(
          onPresent: (context) => unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: const GlassAnchor.rect(Rect.fromLTWH(179, 428, 44, 44)),
              adaptation: GlassPopoverAdaptation.none,
              canOverlapAnchor: overlap,
              builder: (context) => const SizedBox(
                key: Key('card'),
                width: 300,
                height: 700,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      final rect = tester.getRect(find.byKey(const Key('card')));
      await tester.tapAt(const Offset(4, 860));
      await tester.settleMotion();
      return rect;
    }

    expect(
      await shown(overlap: false),
      const Rect.fromLTWH(214, 100, 178, 700),
    );
    expect(
      await shown(overlap: true),
      const Rect.fromLTWH(92, 100, 300, 700),
    );
  });

  group('an action sheet from a source', () {
    testWidgets("onDismissed runs after the chosen action's onPressed, once "
        'it has gone, and after a tap outside chooses none', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final log = <String>[];
      await tester.pumpWidget(
        _app(
          at: Alignment.topCenter,
          onPresent: (context) => unawaited(
            showGlassActionSheet(
              context: context,
              title: const Text('Share'),
              anchor: GlassAnchor.context(context),
              onDismissed: () => log.add('dismissed'),
              actions: [
                GlassAlertAction(
                  child: const Text('Copy'),
                  onPressed: () => log.add('Copy'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(log, isEmpty);
      await tester.settleMotion();
      expect(log, ['Copy', 'dismissed']);
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      await tester.tapAt(const Offset(200, 800));
      await tester.settleMotion();
      expect(find.text('Copy'), findsNothing);
      expect(log, ['Copy', 'dismissed', 'dismissed']);
    });

    testWidgets('is a popover 240 wide above its source without the cancel '
        'action, which a tap outside chooses', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      GlassAlertAction? result;
      const cancel = GlassAlertAction.cancel(child: Text('Cancel'));
      await tester.pumpWidget(
        _app(
          onPresent: (context) => unawaited(
            showGlassActionSheet(
              context: context,
              title: const Text('Share'),
              anchor: GlassAnchor.context(context),
              actions: const [
                cancel,
                GlassAlertAction(child: Text('Copy')),
                GlassAlertAction(child: Text('Mail')),
              ],
            ).then((value) => result = value),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(find.text('Cancel'), findsNothing);
      final source = tester.getRect(find.byKey(_source));
      final copy = tester.getRect(find.text('Copy'));
      final mail = tester.getRect(find.text('Mail'));
      expect(mail.bottom, lessThan(source.top));
      expect(copy.top, lessThan(mail.top));
      final card = _card(tester);
      expect(card.width, 240);
      expect(card.center.dx, closeTo(source.center.dx, 0.5));
      expect(source.top - card.bottom, closeTo(13, 0.5));
      await tester.tapAt(const Offset(20, 100));
      await tester.settleMotion();
      expect(result, same(cancel));
      expect(find.text('Copy'), findsNothing);
    });

    testWidgets("a finger held on an action and slid onto the next, as the "
        "device's ash-press recording moves it, neither lifts nor leans the "
        'popover; the lift chooses the action under it', (tester) async {
      final trace = Trace.load(
        'test/fixtures/ios27-device/alert/ash-press.jsonl',
      );
      final down = trace.touches.first;
      final up = trace.touches.last;
      expect((down.phase, up.phase), (TraceTouch.began, TraceTouch.ended));
      // The device's popover, logged as it changes, holds its rest box from
      // the touch-down to the release.
      final popover = [
        for (final r in trace.rows)
          if (r.kind == 'V' && r['cls'] == 'popover') r,
      ];
      final atRest = popover.lastWhere((r) => r.t < down.t);
      final held = [
        for (final r in popover)
          if (r.t >= down.t && r.t <= up.t) r,
      ];
      expect(held, isNotEmpty);
      for (final r in held) {
        expect(
          [r.d('x'), r.d('y'), r.d('w'), r.d('h')],
          [atRest.d('x'), atRest.d('y'), atRest.d('bw'), atRest.d('bh')],
        );
      }

      GlassTestWindows.iPhone.apply(tester);
      GlassAlertAction? result;
      await tester.pumpWidget(
        _app(
          onPresent: (context) => unawaited(
            showGlassActionSheet(
              context: context,
              anchor: GlassAnchor.context(context),
              actions: const [
                GlassAlertAction(child: Text('Copy')),
                GlassAlertAction(child: Text('Mail')),
              ],
            ).then((value) => result = value),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      Rect copy() => tester.getRect(find.text('Copy'));
      Rect mail() => tester.getRect(find.text('Mail'));
      final (copyAtRest, mailAtRest) = (copy(), mail());
      Offset at(TraceTouch touch) =>
          copyAtRest.center + Offset(touch.x - down.x, touch.y - down.y);
      final gesture = await tester.startGesture(at(down));
      var now = down.t;
      var still = true;
      for (final touch in trace.touches.skip(1)) {
        while (now + glassPumpStep.inMicroseconds / 1e6 <= touch.t) {
          await tester.pump(glassPumpStep);
          now += glassPumpStep.inMicroseconds / 1e6;
          expect(copy(), copyAtRest, reason: '${now - down.t} s in');
          expect(mail(), mailAtRest, reason: '${now - down.t} s in');
        }
        if (touch.phase == TraceTouch.ended) break;
        if (still && (touch.x, touch.y) != (down.x, down.y)) {
          still = false;
          expect(
            tester.binding.hasScheduledFrame,
            isFalse,
            reason: 'nothing moves under the held finger',
          );
        }
        await gesture.moveTo(at(touch));
      }
      await gesture.up();
      await tester.settleMotion();
      expect((result?.child as Text?)?.data, 'Mail');
    });

    testWidgets('an anchor that is gone is refused', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      late BuildContext stale;
      Widget app({required bool shown}) => WidgetsApp(
        navigatorKey: navigator,
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        home: shown
            ? Builder(
                builder: (context) {
                  stale = context;
                  return const SizedBox();
                },
              )
            : const SizedBox(),
      );
      await tester.pumpWidget(app(shown: true));
      await tester.pumpWidget(app(shown: false));
      expect(
        () => showGlassActionSheet(
          context: navigator.currentContext!,
          anchor: GlassAnchor.context(stale),
          actions: const [GlassAlertAction(child: Text('Copy'))],
        ),
        throwsFlutterError,
      );
    });
  });

  group('showGlassPopover', () {
    testWidgets('on a wide screen points its content at the source and '
        'closes on a tap outside and on Escape', (tester) async {
      screenWindow(const Size(1024, 1366)).apply(tester);
      Object? result = 'pending';
      await tester.pumpWidget(
        _app(
          at: Alignment.topCenter,
          onPresent: (context) => unawaited(
            showGlassPopover<String>(
              context: context,
              anchor: GlassAnchor.context(context),
              builder: (context) => const SizedBox(
                width: 300,
                height: 200,
                child: Center(child: Text('Details')),
              ),
            ).then((value) => result = value),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      final source = tester.getRect(find.byKey(_source));
      final content = _card(tester);
      expect(content.size, const Size(300, 200));
      expect(content.top - source.bottom, closeTo(13, 0.5));
      expect(content.center.dx, closeTo(source.center.dx, 0.5));
      await tester.tapAt(const Offset(40, 1200));
      await tester.settleMotion();
      expect(find.text('Details'), findsNothing);
      expect(result, isNull);

      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(find.text('Details'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settleMotion();
      expect(find.text('Details'), findsNothing);
    });

    testWidgets('in a navigator away from the corner of the screen it points '
        'at the source in its first frame', (tester) async {
      screenWindow(const Size(1024, 1366)).apply(tester);
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: (context, child) => GlassTestScope(
            child: Padding(
              padding: const EdgeInsets.only(left: 240, top: 160),
              child: Navigator(
                onGenerateRoute: (settings) => GlassPageRoute<void>(
                  builder: (context) => Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(100),
                      child: Builder(
                        builder: (context) => GestureDetector(
                          key: _source,
                          behavior: HitTestBehavior.opaque,
                          onTap: () => unawaited(
                            showGlassPopover<void>(
                              context: context,
                              anchor: GlassAnchor.context(context),
                              level: PresentationLevel.page,
                              builder: (context) => const SizedBox(
                                width: 300,
                                height: 200,
                                child: Center(child: Text('Details')),
                              ),
                            ),
                          ),
                          child: const SizedBox(width: 120, height: 48),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.pump();
      final source = tester.getRect(find.byKey(_source));
      Rect content() => _card(tester);
      final first = content();
      await tester.settleMotion();
      final settled = content();
      expect(settled.top - source.bottom, closeTo(13, 0.5));
      expect(settled.center.dx, closeTo(source.center.dx, 0.5));
      // It grows out of the arrow's tip under the source's center.
      expect(first.center.dx, closeTo(source.center.dx, 0.5));
      expect(first.top, greaterThanOrEqualTo(source.bottom));
    });

    testWidgets('on a phone presents a sheet unless it is told not to', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      var adapts = true;
      await tester.pumpWidget(
        _app(
          at: Alignment.topCenter,
          onPresent: (context) => unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: GlassAnchor.context(context),
              adaptation: adapts
                  ? const GlassPopoverAdaptation()
                  : GlassPopoverAdaptation.none,
              builder: (context) =>
                  const SizedBox(width: 200, height: 100, child: Text('Hi')),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(GlassSheet.maybeOf(tester.element(find.text('Hi'))), isNotNull);
      Navigator.of(tester.element(find.text('Hi'))).pop();
      await tester.settleMotion();
      adapts = false;
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(GlassSheet.maybeOf(tester.element(find.text('Hi'))), isNull);
      expect(tester.getSize(find.text('Hi')).width, 200);
    });

    testWidgets('presents a sheet where the window is compact across and '
        'a popover where it is regular, whatever the size of the screen', (
      tester,
    ) async {
      Future<bool> adapts({
        required Size screen,
        GlassSizeClass? across,
      }) async {
        screenWindow(screen).apply(tester);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          GlassEnvironmentOverride(
            horizontalSizeClass: across,
            child: _app(
              at: Alignment.topCenter,
              onPresent: (context) => unawaited(
                showGlassPopover<void>(
                  context: context,
                  anchor: GlassAnchor.context(context),
                  builder: (context) => const SizedBox(
                    width: 200,
                    height: 100,
                    child: Text('Hi'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(_source));
        await tester.settleMotion();
        return GlassSheet.maybeOf(tester.element(find.text('Hi'))) != null;
      }

      // A narrow window on a tablet, as an iPad's in Split View.
      expect(
        await adapts(
          screen: const Size(1024, 1366),
          across: GlassSizeClass.compact,
        ),
        isTrue,
      );
      // A phone regular across in landscape, as the Pro Max is.
      expect(await adapts(screen: const Size(956, 440)), isFalse);
      expect(await adapts(screen: const Size(402, 874)), isTrue);
    });

    testWidgets('with isDismissible false a tap outside leaves it up and '
        'calls onDismissAttempt, Escape leaves it up; Back closes it and '
        'onDismissed runs once it has gone', (tester) async {
      screenWindow(const Size(1024, 1366)).apply(tester);
      var attempts = 0;
      var dismissed = 0;
      Object? result = 'pending';
      await tester.pumpWidget(
        _app(
          at: Alignment.topCenter,
          onPresent: (context) => unawaited(
            showGlassPopover<String>(
              context: context,
              anchor: GlassAnchor.context(context),
              isDismissible: false,
              onDismissAttempt: () => attempts++,
              onDismissed: () => dismissed++,
              builder: (context) =>
                  const SizedBox(width: 300, height: 200, child: Text('Kept')),
            ).then((value) => result = value),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      await tester.tapAt(const Offset(40, 1200));
      await tester.settleMotion();
      expect(find.text('Kept'), findsOneWidget);
      expect(attempts, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settleMotion();
      expect(find.text('Kept'), findsOneWidget);
      expect(attempts, 1);
      expect(dismissed, 0);

      unawaited(Navigator.maybePop(tester.element(find.text('Kept'))));
      await tester.pump();
      expect(result, isNull);
      expect(dismissed, 0);
      await tester.settleMotion();
      expect(find.text('Kept'), findsNothing);
      expect(dismissed, 1);
      expect(attempts, 1);
    });

    testWidgets('a scroll of what it was shown from closes a popover that '
        'is not modal, unless it may not be dismissed, which hears no attempt '
        'for it', (tester) async {
      screenWindow(const Size(1024, 1366)).apply(tester);
      for (final dismissible in [true, false]) {
        var attempts = 0;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          WidgetsApp(
            color: const Color(0xFF000000),
            builder: (context, _) => GlassTestScope(
              child: Navigator(
                onGenerateRoute: (_) => PageRouteBuilder<void>(
                  pageBuilder: (context, _, _) => ListView(
                    children: [
                      Builder(
                        builder: (context) => GestureDetector(
                          key: _source,
                          behavior: HitTestBehavior.opaque,
                          onTap: () => unawaited(
                            showGlassPopover<void>(
                              context: context,
                              anchor: GlassAnchor.context(context),
                              modal: false,
                              isDismissible: dismissible,
                              onDismissAttempt: () => attempts++,
                              builder: (context) => const SizedBox(
                                width: 200,
                                height: 100,
                                child: Text('Hi'),
                              ),
                            ),
                          ),
                          child: const SizedBox(height: 48),
                        ),
                      ),
                      for (var i = 0; i < 60; i++) const SizedBox(height: 50),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(_source));
        await tester.settleMotion();
        expect(find.text('Hi'), findsOneWidget);
        await tester.dragFrom(const Offset(512, 1000), const Offset(0, -200));
        await tester.settleMotion();
        expect(find.text('Hi'), dismissible ? findsNothing : findsOneWidget);
        expect(attempts, 0);
      }
    });

    testWidgets('adapted to a sheet it takes the same dismissal options', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      var attempts = 0;
      var dismissed = 0;
      await tester.pumpWidget(
        _app(
          at: Alignment.topCenter,
          onPresent: (context) => unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: GlassAnchor.context(context),
              isDismissible: false,
              onDismissAttempt: () => attempts++,
              onDismissed: () => dismissed++,
              builder: (context) => const Text('Kept'),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(GlassSheet.maybeOf(tester.element(find.text('Kept'))), isNotNull);
      await tester.tapAt(const Offset(200, 20));
      await tester.settleMotion();
      expect(find.text('Kept'), findsOneWidget);
      expect(attempts, 1);
      Navigator.of(tester.element(find.text('Kept'))).pop();
      await tester.settleMotion();
      expect(dismissed, 1);
    });

    testWidgets('on the liquid renderer the glass is shaded from the '
        "popover's outline, arrow included", (tester) async {
      screenWindow(const Size(1024, 1366)).apply(tester);
      await tester.pumpWidget(
        _app(
          at: Alignment.topCenter,
          renderer: const LiquidGlassRenderer(),
          onPresent: (context) => unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: GlassAnchor.context(context),
              builder: (context) => const SizedBox(width: 300, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      final layer = tester
          .widgetList<LiquidGlassLayer>(find.byType(LiquidGlassLayer))
          .last
          .frame!
          .value;
      expect(layer.field, isNotNull);
      final shape = tester
          .widgetList<LiquidGlass>(find.byType(LiquidGlass))
          .last
          .frame!
          .value;
      expect(shape.rect!.size, const Size(300, 213));
    });
  });

  testWidgets('a popover whose source goes in the frame it opens stands where '
      'the source was', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: ValueListenableBuilder(
          valueListenable: shown,
          builder: (context, isShown, _) => Center(
            child: !isShown
                ? null
                : Builder(
                    builder: (context) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        shown.value = false;
                        unawaited(
                          showGlassPopover<void>(
                            context: context,
                            anchor: GlassAnchor.context(context),
                            adaptation: GlassPopoverAdaptation.none,
                            builder: (context) => const SizedBox(
                              key: ValueKey('content'),
                              width: 200,
                              height: 80,
                            ),
                          ),
                        );
                      },
                      child: const SizedBox.square(
                        key: ValueKey('source'),
                        dimension: 40,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
    final source = tester.getRect(find.byKey(const ValueKey('source')));
    await tester.tap(find.byKey(const ValueKey('source')));
    await tester.settleMotion();
    expect(find.byKey(const ValueKey('source')), findsNothing);
    final content = tester.getRect(find.byKey(const ValueKey('content')));
    expect(content.size, const Size(200, 80));
    expect(content.center.dx, closeTo(source.center.dx, 1));
    expect(content.overlaps(source), isFalse);
  });
}
