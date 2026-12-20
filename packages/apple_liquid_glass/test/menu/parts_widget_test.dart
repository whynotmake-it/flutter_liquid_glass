import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../presentations/support.dart' show isFocusedLabel, pressKey;

// What the builders of one test saw.
class _Seen() {
  int rows = 0;
  int headers = 0;
  int highlights = 0;
  final lit = <String>[];
  final highlightRects = <RRect?>[];
}

late _Seen _seen;

String _titleOf(GlassMenuEntry entry) => switch (entry) {
  GlassMenuItem(:final title) => title,
  GlassSubmenu(:final title) => title,
  _ => '',
};

Widget _row(BuildContext context, GlassMenuRowDetails details) {
  _seen.rows++;
  final title = _titleOf(details.entry);
  return ValueListenableBuilder<bool>(
    valueListenable: details.highlighted,
    builder: (context, lit, child) {
      if (lit && (_seen.lit.isEmpty || _seen.lit.last != title)) {
        _seen.lit.add(title);
      }
      return child!;
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text('drawn $title'),
      ),
    ),
  );
}

Widget _header(BuildContext context, GlassMenuHeaderDetails details) {
  _seen.headers++;
  return Text('drawn header ${details.title}');
}

Widget _highlight(BuildContext context, GlassMenuHighlightDetails details) {
  _seen.highlights++;
  return ValueListenableBuilder<RRect?>(
    valueListenable: details.rrect,
    builder: (context, rrect, child) {
      _seen.highlightRects.add(rrect);
      return const SizedBox.expand();
    },
  );
}

const _style = GlassMenuStyle(
  rowBuilder: _row,
  headerBuilder: _header,
  highlightBuilder: _highlight,
);

Widget _app(Widget home) => GlassTestApp(
  home: Align(alignment: const Alignment(0, -0.6), child: home),
);

List<GlassMenuEntry> _entries(List<String> log) => [
  GlassMenuItem(title: 'Copy', onPressed: () => log.add('Copy')),
  GlassMenuItem(title: 'Share', onPressed: () => log.add('Share')),
  const GlassMenuItem(title: 'Locked', enabled: false),
  GlassMenuSection(
    title: 'Edit',
    children: [
      GlassMenuItem(title: 'Paste', onPressed: () => log.add('Paste')),
    ],
  ),
  GlassSubmenu(
    title: 'Sort By',
    children: [
      GlassMenuItem(title: 'Name', onPressed: () => log.add('Name')),
      GlassMenuItem(title: 'Date', onPressed: () => log.add('Date')),
    ],
  ),
];

Widget _menu(List<String> log) => GlassMenuAnchor(
  style: _style,
  menuChildren: _entries(log),
  builder: (context, controller, child) => GlassButton(
    key: const Key('button'),
    onPressed: controller.open,
    child: const Text('More'),
  ),
);

Finder get _defaultHighlight => find.byWidgetPredicate(
  (widget) =>
      widget is CustomPaint &&
      widget.painter.runtimeType.toString() == '_HighlightPainter',
);

void main() {
  setUp(() {
    MotionClock.debugReset();
    _seen = _Seen();
  });

  testWidgets('each builder replaces its part inside the row, which keeps '
      'its semantics, its keys and its touch target', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.settleMotion();

    for (final title in ['Copy', 'Share', 'Locked', 'Paste', 'Sort By']) {
      expect(find.text('drawn $title'), findsOneWidget, reason: title);
      expect(find.text(title), findsNothing, reason: 'the default $title');
      expect(
        find.bySemanticsLabel('drawn $title'),
        findsNothing,
        reason: 'what the builder draws stays out of the row semantics',
      );
      expect(find.bySemanticsLabel(title), findsOneWidget, reason: title);
    }
    expect(find.text('drawn header Edit'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    expect(find.bySemanticsLabel('drawn header Edit'), findsNothing);
    final edit = tester
        .getSemantics(find.bySemanticsLabel('Edit'))
        .getSemanticsData();
    expect(edit.flagsCollection.isHeader, isTrue);
    final locked = tester
        .getSemantics(find.bySemanticsLabel('Locked'))
        .getSemanticsData();
    expect(locked.flagsCollection.isEnabled, Tristate.isFalse);

    expect(_defaultHighlight, findsNothing);
    expect(_seen.highlights, 1);

    expect(isFocusedLabel(tester, 'Copy'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocusedLabel(tester, 'Share'), isTrue);
    expect(_seen.highlightRects.last, isNotNull);
    expect(_seen.lit, ['Copy', 'Share']);
    await pressKey(tester, LogicalKeyboardKey.end);
    await pressKey(tester, LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(find.text('drawn Name'), findsOneWidget);
    expect(isFocusedLabel(tester, 'Name'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.enter);
    await tester.settleMotion();
    expect(log, ['Name']);

    await tester.tap(find.byKey(const Key('button')));
    await tester.settleMotion();
    await tester.tap(find.text('drawn Paste'));
    await tester.settleMotion();
    expect(
      log,
      ['Name', 'Paste'],
      reason: 'a touch on the row chooses it, though the row takes touches',
    );
    handle.dispose();
  });

  testWidgets('the builders run when the menu builds its rows, never as it '
      'morphs open, slides its highlight or pushes a card', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_menu([])));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('button'))),
    );
    for (var i = 0; i < 60 && _seen.rows == 0; i++) {
      await tester.pumpMotionFrames(1);
    }
    final opened = (_seen.rows, _seen.headers, _seen.highlights);
    expect(opened, (5, 1, 1), reason: 'each row, header and card once');
    await tester.pumpMotionFrames(30);
    expect(
      (_seen.rows, _seen.headers, _seen.highlights),
      opened,
      reason: 'none while the menu morphs open',
    );

    await gesture.moveTo(tester.getCenter(find.text('drawn Share')));
    await tester.pumpMotionFrames(20);
    await gesture.moveTo(tester.getCenter(find.text('drawn Paste')));
    await tester.pumpMotionFrames(20);
    expect(_seen.lit, containsAllInOrder(['Share', 'Paste']));
    expect(_seen.highlightRects.last, isNotNull);
    expect(
      (_seen.rows, _seen.headers, _seen.highlights),
      opened,
      reason: 'none while the highlight slides',
    );

    await gesture.moveTo(tester.getCenter(find.text('drawn Sort By')));
    await tester.pumpMotionFrames(2);
    await gesture.up();
    for (var i = 0; i < 60 && _seen.rows == opened.$1; i++) {
      await tester.pumpMotionFrames(1);
    }
    final pushed = (_seen.rows, _seen.headers, _seen.highlights);
    expect(
      pushed.$2,
      opened.$2,
      reason: "the card's header is no builder's",
    );
    await tester.pumpMotionFrames(40);
    expect(find.text('drawn Name'), findsOneWidget);
    expect(
      (_seen.rows, _seen.headers, _seen.highlights),
      pushed,
      reason: 'none while the card grows',
    );
  });

  testWidgets("a header builder draws the sections' headers, and a submenu "
      "card's header keeps its title, its chevron and its separator", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_menu([])));
    await tester.tap(find.byKey(const Key('button')));
    await tester.settleMotion();
    expect(find.text('drawn header Edit'), findsOneWidget);
    await tester.tap(find.text('drawn Sort By'));
    await tester.settleMotion();
    expect(find.text('drawn Name'), findsOneWidget);
    final card = find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == 'MenuCardHeader',
    );
    expect(card, findsOneWidget);
    expect(find.text('drawn header Sort By'), findsNothing);
    expect(
      find.descendant(of: card, matching: find.text('Sort By')),
      findsNWidgets(2),
      reason: "the title in the row's weight and in bold",
    );
    expect(
      find.descendant(
        of: card,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.painter.runtimeType.toString() == 'SubmenuChevronPainter',
        ),
      ),
      findsOneWidget,
      reason: 'the chevron that goes back',
    );
    expect(
      find.descendant(of: card, matching: find.byType(ColoredBox)),
      findsOneWidget,
      reason: 'the separator under the header',
    );
  });

  testWidgets("a theme's builder that keeps a part draws it in the menu's own "
      'colors', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const title = Color(0xFF1040C0);
    const destructive = Color(0xFFC01040);
    const pill = Color(0x6620C040);
    await tester.pumpWidget(
      GlassTestApp(
        theme: GlassThemeData(
          styles: [
            GlassMenuStyle(
              rowBuilder: (context, details) => GlassMenuRow(details: details),
              highlightBuilder: (context, details) =>
                  GlassMenuHighlight(details: details),
            ),
          ],
        ),
        home: Align(
          alignment: const Alignment(0, -0.6),
          child: GlassMenuAnchor(
            style: const GlassMenuStyle(
              textStyle: TextStyle(color: title),
              destructiveColor: destructive,
              highlightColor: pill,
            ),
            menuChildren: [
              GlassMenuItem(title: 'Copy', onPressed: () {}),
              GlassMenuItem(
                title: 'Delete',
                destructive: true,
                onPressed: () {},
              ),
            ],
            builder: (context, controller, child) => GlassButton(
              key: const Key('button'),
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.settleMotion();
    Color? colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style?.color;
    expect(colorOf('Copy'), title);
    expect(colorOf('Delete'), destructive);
    expect(
      tester.renderObject(_defaultHighlight),
      paints..rrect(color: pill),
      reason: 'the highlight under the focused row',
    );
  });
}
