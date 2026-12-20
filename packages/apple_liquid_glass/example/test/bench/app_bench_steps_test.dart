import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/app.dart';
import 'package:apple_liquid_glass_example/bench/app_bench.dart'
    show debugRunAppBenchStep;
import 'package:apple_liquid_glass_example/bench/stand/bars_page.dart';
import 'package:apple_liquid_glass_example/bench/stand/stand_home.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _frame = Duration(milliseconds: 16);

// The stand on a Pixel 6a, the bench's phone.
Future<void> _stand(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  tester.view.padding = const FakeViewPadding(top: 90, bottom: 63);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const GalleryApp(home: StandHome()),
  );
  for (var i = 0; i < 60; i++) {
    await tester.pump(_frame);
  }
}

// Runs [step]'s enter, then [rounds] rounds of its act a frame at a time,
// calling [onFrame] after every frame; returns what [atRound] saw where each
// round would begin and where the act ended, read inside the step's pump.
Future<List<T>> _run<T>(
  WidgetTester tester,
  String step, {
  required T Function() atRound,
  int rounds = 3,
  void Function()? onFrame,
}) async {
  final seen = <T>[];
  var round = 0;
  var done = false;
  Object? failure;
  StackTrace? trace;
  unawaited(
    debugRunAppBenchStep(
      step,
      open: () {
        seen.add(atRound());
        return round++ < rounds;
      },
    ).then(
      (_) => done = true,
      onError: (Object error, StackTrace stack) {
        failure = error;
        trace = stack;
        done = true;
      },
    ),
  );
  for (var i = 0; !done && i < 4000; i++) {
    await tester.pump(_frame);
    onFrame?.call();
  }
  if (failure case final error?) Error.throwWithStackTrace(error, trace!);
  expect(done, isTrue, reason: '$step ends');
  expect(round, rounds + 1, reason: '$step runs its rounds');
  return seen;
}

bool _shows(Finder finder) => finder.hitTestable().evaluate().isNotEmpty;

bool _gone(Finder finder) => finder.evaluate().isEmpty;

Rect _rect(Finder finder) {
  final box = finder.evaluate().single.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

final _watering = find.byWidgetPredicate(
  (widget) => widget is GlassButton && widget.semanticLabel == 'Watering',
);

void main() {
  testWidgets('bar_push_pop pushes a page whose bars replace the '
      "mailbox's, and pops back to them, every round", (tester) async {
    await _stand(tester);
    var pushes = 0;
    var letter = false;
    final rounds = await _run(
      tester,
      'bar_push_pop',
      atRound: () =>
          _shows(find.text('Letter')) &&
          _shows(find.byIcon(CupertinoIcons.archivebox)) &&
          _gone(find.byIcon(CupertinoIcons.chevron_up)),
      onFrame: () {
        final now =
            _shows(find.text('Dear reader,')) &&
            _shows(find.byIcon(CupertinoIcons.chevron_up)) &&
            _gone(find.byIcon(CupertinoIcons.archivebox));
        if (now && !letter) pushes++;
        letter = now;
      },
    );
    expect(rounds, [
      true,
      true,
      true,
      true,
    ], reason: 'the mailbox and its bars');
    expect(pushes, 3);
    expect(find.byType(BarsLetterPage), findsNothing);
  });

  testWidgets('bar_hide hides the toolbar under a page with none and shows '
      'it again as it pops, every round', (tester) async {
    await _stand(tester);
    var hides = 0;
    var hidden = false;
    final rounds = await _run(
      tester,
      'bar_hide',
      atRound: () =>
          _shows(find.byIcon(CupertinoIcons.trash)) &&
          _shows(find.byIcon(CupertinoIcons.tray)) &&
          _gone(find.byType(BarsPhotoPage)),
      onFrame: () {
        final now =
            _shows(find.byType(BarsPhotoPage)) &&
            !_shows(find.byIcon(CupertinoIcons.trash)) &&
            !_shows(find.byIcon(CupertinoIcons.tray));
        if (now && !hidden) hides++;
        hidden = now;
      },
    );
    expect(rounds, [true, true, true, true], reason: 'the mailbox bars show');
    expect(hides, 3);
  });

  testWidgets("toolbar_search_focus focuses the toolbar's search, whose row "
      'rides up over the keyboard, and lets it go, every round', (
    tester,
  ) async {
    await _stand(tester);
    final field = find.byType(GlassSearchField);
    var risen = double.infinity;
    var focuses = 0;
    var keyboard = false;
    final rounds = await _run(
      tester,
      'toolbar_search_focus',
      atRound: () => (
        field: _rect(field),
        keyboard: tester.testTextInput.isVisible,
        focused:
            FocusManager.instance.primaryFocus?.context?.widget is EditableText,
      ),
      onFrame: () {
        final now = tester.testTextInput.isVisible;
        if (now && !keyboard) focuses++;
        if (now != keyboard) {
          tester.view.viewInsets = FakeViewPadding(
            bottom: now ? 336 * 2.625 : 0,
          );
        }
        keyboard = now;
        if (now) risen = math.min(risen, tester.getRect(field).bottom);
      },
    );
    final rest = rounds.first.field;
    expect(rounds, [
      for (var i = 0; i < 4; i++)
        (field: rest, keyboard: false, focused: false),
    ]);
    expect(focuses, 3);
    expect(risen, lessThan(rest.bottom - 300));
  });

  testWidgets('bars_scroll_under scrolls the mailbox under bars that stand '
      'still', (tester) async {
    await _stand(tester);
    final scroll = find
        .descendant(
          of: find.byType(BarsPage),
          matching: find.byType(Scrollable),
        )
        .first;
    final bars = <Rect>{};
    var farthest = 0.0;
    var acting = false;
    await _run(
      tester,
      'bars_scroll_under',
      atRound: () => acting = true,
      rounds: 2,
      onFrame: () {
        if (!acting) return;
        final state = tester.state<ScrollableState>(scroll);
        if (state.position.pixels > farthest) {
          farthest = state.position.pixels;
        }
        bars
          ..add(tester.getRect(find.byIcon(CupertinoIcons.trash)))
          ..add(tester.getRect(find.byIcon(CupertinoIcons.tray)));
      },
    );
    expect(
      farthest,
      greaterThan(200),
      reason:
          'the drag carries the mailbox about 300 points; the fling past it '
          'counts on the moves a host fits in its 180 ms',
    );
    expect(bars, hasLength(2), reason: 'each bar stood in one place');
  });

  testWidgets('sheet_liquid_zoom opens the sheet out of the glass button '
      'and closes it back into it, every round', (tester) async {
    await _stand(tester);
    var opens = 0;
    var open = false;
    final rounds = await _run(
      tester,
      'sheet_liquid_zoom',
      atRound: () => _shows(_watering) && _gone(find.text('Fern')),
      onFrame: () {
        final now = _shows(find.text('Fern'));
        if (now && !open) opens++;
        open = now;
      },
    );
    expect(rounds, [true, true, true, true], reason: 'the sheet is closed');
    expect(opens, 3);
  });
}
