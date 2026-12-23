import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _held = Key('held');
const _page = Key('page');

Widget _app({required ValueChanged<MotionSource> onPreviewPressed}) =>
    GlassTestApp(
      home: ColoredBox(
        color: const Color(0xFFF2F2F7),
        child: Align(
          alignment: const Alignment(0, -0.5),
          child: GlassContextMenu(
            onPreviewPressed: onPreviewPressed,
            menuChildren: [
              GlassMenuItem(title: 'Copy', onPressed: () {}),
              GlassMenuItem(title: 'Share', onPressed: () {}),
            ],
            child: const SizedBox(
              key: _held,
              width: 120,
              height: 80,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );

Future<Rect> _open(WidgetTester tester) async {
  await tester.openGlassContextMenu(find.byKey(_held));
  expect(find.text('Copy').hitTestable(), findsOneWidget);
  return tester.getRect(find.byKey(_held).last);
}

void main() {
  testWidgets('a tap on the preview of a menu whose app pushes a page with '
      'it commits: the menu goes at once and the page grows out of the '
      'preview to the screen, and popped it zooms back into the held view', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    late NavigatorState navigator;
    var presses = 0;
    await tester.pumpWidget(
      _app(
        onPreviewPressed: (preview) {
          presses++;
          navigator.push(
            GlassPageRoute<void>(
              source: preview,
              builder: (_) => const ColoredBox(
                key: _page,
                color: Color(0xFFFFFFFF),
                child: SizedBox.expand(),
              ),
            ),
          );
        },
      ),
    );
    navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final rest = tester.getRect(find.byKey(_held));
    final preview = await _open(tester);

    await tester.tapAt(preview.center);
    await tester.pump();
    expect(presses, 1);
    expect(find.text('Copy').hitTestable(), findsNothing);
    await tester.pump();
    final first = tester.getRect(find.byKey(_page));
    expect(first.center.dx, closeTo(preview.center.dx, 6));
    expect(first.center.dy, closeTo(preview.center.dy, 6));
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );

    navigator.pop();
    await tester.pump();
    await tester.pumpMotionFrames(12);
    final leaving = tester.getRect(find.byKey(_page)).center;
    expect(
      (leaving - rest.center).distance,
      lessThan((const Offset(201, 437) - rest.center).distance),
      reason: 'it heads back into the held view',
    );
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets("an app's own preview source grows its page as a context "
      "menu's preview commits, filling the container from the preview's "
      'centre, and a source that is no preview zooms the page from its top', (
    tester,
  ) async {
    for (final preview in [true, false]) {
      GlassTestWindows.iPhone.apply(tester);
      final source = MotionSource();
      await tester.pumpWidget(
        GlassTestApp(
          home: Align(
            alignment: const Alignment(0, -0.5),
            child: GlassZoomSource(
              source: source,
              preview: preview,
              child: const SizedBox(
                key: _held,
                width: 120,
                height: 80,
                child: ColoredBox(color: Color(0xFF3478F6)),
              ),
            ),
          ),
        ),
      );
      final rest = tester.getRect(find.byKey(_held));
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              GlassPageRoute<void>(
                source: source,
                builder: (_) => const ColoredBox(
                  key: _page,
                  color: Color(0xFFFFFFFF),
                  child: SizedBox.expand(),
                ),
              ),
            ),
      );
      await tester.pump();
      await tester.pump();
      final first = tester.getRect(find.byKey(_page));
      final off = (first.center.dy - rest.center.dy).abs();
      if (preview) {
        expect(first.center.dx, closeTo(rest.center.dx, 6));
        expect(off, lessThan(6), reason: 'the page fills from the centre');
      } else {
        expect(first.top, closeTo(rest.top, 6));
        expect(off, greaterThan(40), reason: 'the page hangs from the top');
      }
      await tester.settleMotion();
      expect(
        tester.getRect(find.byKey(_page)),
        const Rect.fromLTWH(0, 0, 402, 874),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a tap on the preview of a menu whose app pushes nothing '
      'closes the menu', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var presses = 0;
    await tester.pumpWidget(_app(onPreviewPressed: (_) => presses++));
    final preview = await _open(tester);
    await tester.tapAt(preview.center);
    await tester.settleMotion();
    expect(presses, 1);
    expect(find.text('Copy'), findsNothing);
  });
}
