import 'dart:ui' show PointerDeviceKind;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _letters = [
  for (var c = 'A'.codeUnitAt(0); c <= 'Z'.codeUnitAt(0); c++)
    String.fromCharCode(c),
];

const _safe = EdgeInsets.only(top: 62, bottom: 34);

Widget _scope(
  Widget child, {
  EdgeInsets padding = _safe,
  TextDirection direction = TextDirection.ltr,
  GlassThemeData theme = const GlassThemeData(),
}) => MediaQuery(
  data: MediaQueryData(size: const Size(402, 874), padding: padding),
  child: Directionality(
    textDirection: direction,
    child: GlassTestScope(
      theme: theme,
      child: child,
    ),
  ),
);

// The host's MediaQuery lays out at 1x, and so does the view.
const _phone = GlassTestWindow(
  '402 x 874 at 1x',
  size: Size(402, 874),
  devicePixelRatio: 1,
);

Rect _strip(WidgetTester tester) =>
    tester.getRect(find.byType(InputRegion).last);

Widget _app(List<int> picked) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, 874),
    padding: EdgeInsets.only(top: 62, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: GlassSectionIndex(
        titles: _letters,
        onSelected: picked.add,
        child: ListView(
          children: [
            for (var i = 0; i < 80; i++)
              SizedBox(height: 44, child: Text('Row $i')),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('a 15 point strip at the trailing edge of the safe area holds '
      'the titles 13.79 apart around its middle', (tester) async {
    _phone.apply(tester);
    await tester.pumpWidget(_app([]));
    final strip = tester.getRect(find.byType(InputRegion).last);
    expect(strip, const Rect.fromLTRB(387, 62, 402, 840));
    final a = tester.getCenter(find.text('A'));
    final z = tester.getCenter(find.text('Z'));
    expect(z.dy - a.dy, moreOrLessEquals(25 * 13.79, epsilon: 0.01));
    expect((a.dy + z.dy) / 2, moreOrLessEquals(strip.center.dy));
    final style = tester.widget<Text>(find.text('M')).style!;
    expect(style.fontSize, 11);
    expect(style.fontWeight, FontWeight.w600);
  });

  testWidgets('a touch picks the title under it at once, a slide picks each '
      'it passes, past the ends the first and the last, beyond the strip '
      'nothing', (tester) async {
    _phone.apply(tester);
    final picked = <int>[];
    await tester.pumpWidget(_app(picked));
    final strip = tester.getRect(find.byType(InputRegion).last);
    final first = strip.center.dy - 13 * 13.56;
    Offset at(double y) => Offset(strip.center.dx, y);

    final gesture = await tester.startGesture(at(first + 13 * 13.56 + 2));
    await tester.pump();
    expect(picked, [13]);
    for (final y in [
      first + 14 * 13.56 + 2,
      first + 15 * 13.56 + 2,
      first + 15 * 13.56 + 6,
    ]) {
      await gesture.moveTo(at(y));
      await tester.pump();
    }
    expect(picked, [13, 14, 15]);
    await gesture.moveTo(at(strip.top + 4));
    await tester.pump();
    expect(picked.last, 0);
    await gesture.moveTo(at(strip.top - 20));
    await tester.pump();
    await gesture.moveTo(at(strip.bottom - 4));
    await tester.pump();
    expect(picked.last, 25);
    final count = picked.length;
    await gesture.up();
    await tester.pump();
    expect(picked, hasLength(count));
  });

  testWidgets(
    'each title a touch or a slide picks plays the selection haptic',
    (tester) async {
      _phone.apply(tester);
      final haptics = MotionHapticRecorder();
      final picked = <int>[];
      await tester.pumpWidget(
        MotionHapticScope(player: haptics, child: _app(picked)),
      );
      final strip = tester.getRect(find.byType(InputRegion).last);
      final first = strip.center.dy - 13 * 13.56;
      Offset at(double y) => Offset(strip.center.dx, y);
      final gesture = await tester.startGesture(at(first + 13 * 13.56 + 2));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(at(first + 14 * 13.56 + 2));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(at(first + 15 * 13.56 + 2));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 100));
      expect(picked, [13, 14, 15]);
      expect(haptics.played, List.filled(3, MotionHaptic.selection));
    },
  );

  testWidgets('a screen reader hears the index by its name, adjusts it title '
      'by title, from the first or the last while none is picked, and hears '
      'the title it stands on', (tester) async {
    _phone.apply(tester);
    final semantics = tester.ensureSemantics();
    final picked = <int>[];
    await tester.pumpWidget(_app(picked));
    final strip = find.byType(InputRegion).last;
    SemanticsNode node() => tester.getSemantics(strip);

    expect(node().label, 'Section index');
    expect(node().value, isEmpty);
    expect(node().getSemanticsData().hasAction(SemanticsAction.increase), true);
    expect(node().getSemanticsData().hasAction(SemanticsAction.decrease), true);
    tester.semantics.decrease(
      find.semantics.byAction(SemanticsAction.decrease),
    );
    await tester.pump();
    expect(picked, [25]);
    expect(node().value, 'Z');
    expect(node().increasedValue, isEmpty);
    expect(node().decreasedValue, 'Y');
    picked.clear();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(picked));
    tester.semantics.increase(
      find.semantics.byAction(SemanticsAction.increase),
    );
    await tester.pump();
    expect(picked, [0]);
    expect(node().value, 'A');
    expect(node().increasedValue, 'B');
    expect(node().decreasedValue, isEmpty);
    tester.semantics.increase(
      find.semantics.byAction(SemanticsAction.increase),
    );
    await tester.pump();
    tester.semantics.decrease(
      find.semantics.byAction(SemanticsAction.decrease),
    );
    await tester.pump();
    expect(picked, [0, 1, 0]);
    expect(node().value, 'A');
    semantics.dispose();
  });

  testWidgets('the down arrow picks the next title and the up arrow the one '
      'before, as the titles run down the strip', (tester) async {
    _phone.apply(tester);
    final picked = <int>[];
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(402, 874),
          padding: EdgeInsets.only(top: 62, bottom: 34),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: GlassSectionIndex(
              titles: _letters,
              onSelected: picked.add,
              focusNode: focus,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    for (final key in [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.pageDown,
      LogicalKeyboardKey.end,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }
    expect(picked, [0, 1, 0, 6, 25]);
  });

  group('layout', () {
    var builds = 0;
    var layouts = 0;
    setUp(() => builds = layouts = 0);

    Widget counted(List<String> titles) => _scope(
      RawGlassSectionIndex(
        titles: titles,
        titleBuilder: (context, details) {
          builds += 1;
          return _CountLayouts(() => layouts += 1, child: Text(details.title));
        },
        child: CustomScrollView(
          slivers: [
            for (final title in titles)
              GlassSectionIndexTarget(
                sliver: SliverList.builder(
                  itemCount: 8,
                  itemBuilder: (context, row) =>
                      SizedBox(height: 44, child: Text('$title$row')),
                ),
              ),
          ],
        ),
      ),
    );

    testWidgets('a scrub, the jumps it makes and a scroll of the list build '
        'and lay out no title; new titles lay out only what is new', (
      tester,
    ) async {
      _phone.apply(tester);
      await tester.pumpWidget(counted(_letters));
      expect((builds, layouts), (26, 26));

      final strip = _strip(tester);
      final first = strip.center.dy - 13 * 13.56;
      Offset at(int title) =>
          Offset(strip.center.dx, first + title * 13.56 + 6);
      final gesture = await tester.startGesture(at(13));
      await tester.pump();
      for (final title in [14, 15, 2]) {
        await gesture.moveTo(at(title));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      expect(find.text('C0'), findsOneWidget);
      await tester.drag(find.text('C0'), const Offset(0, -300));
      await tester.pump();
      expect((builds, layouts), (26, 26));

      tester.view.physicalSize = const Size(402, 700);
      await tester.pump();
      expect(layouts, 26);

      await tester.pumpWidget(counted([..._letters, '#']));
      expect(layouts, 27);
    });

    testWidgets('a rebuild from above with the same look builds no title', (
      tester,
    ) async {
      _phone.apply(tester);
      Widget index() =>
          _scope(GlassSectionIndex(titles: _letters, child: ListView()));
      await tester.pumpWidget(index());
      final before = tester.widget<Text>(find.text('M'));
      await tester.pumpWidget(index());
      expect(tester.widget<Text>(find.text('M')), same(before));
    });
  });

  testWidgets('beside inset grouped cards the strip is 18.33 wide and the '
      'cards end where it starts', (tester) async {
    _phone.apply(tester);
    await tester.pumpWidget(
      _scope(
        GlassSectionIndex(
          titles: const ['A', 'B'],
          layout: GlassListLayout.insetGrouped,
          child: ListView(
            children: const [
              GlassListSection(children: [GlassListRow(title: Text('One'))]),
            ],
          ),
        ),
      ),
    );
    final strip = _strip(tester);
    expect(strip.left, moreOrLessEquals(383.67));
    expect(strip.width, moreOrLessEquals(18.33));
    final card = tester.getRect(find.byType(GlassListRow));
    expect(card.left, 16);
    expect(card.width, moreOrLessEquals(367.67));
    expect(card.right, moreOrLessEquals(strip.left));
  });

  group('the list sees its trailing padding grown', () {
    late EdgeInsets seen;
    Widget index({
      GlassListLayout layout = GlassListLayout.plain,
      EdgeInsets padding = _safe,
      TextDirection direction = TextDirection.ltr,
      GlassThemeData theme = const GlassThemeData(),
    }) => _scope(
      GlassSectionIndex(
        titles: const ['A', 'B'],
        layout: layout,
        child: Builder(
          builder: (context) {
            seen = MediaQuery.paddingOf(context);
            return const SizedBox.expand();
          },
        ),
      ),
      padding: padding,
      direction: direction,
      theme: theme,
    );

    testWidgets('by the strip beside plain sections, at the end of the '
        'reading direction', (tester) async {
      _phone.apply(tester);
      await tester.pumpWidget(index());
      expect(seen, _safe.copyWith(right: 15));
      await tester.pumpWidget(index(direction: TextDirection.rtl));
      expect(seen, _safe.copyWith(left: 15));
      expect(_strip(tester).left, 0);
    });

    testWidgets('by what of the strip the inset grouped cards margin leaves', (
      tester,
    ) async {
      _phone.apply(tester);
      await tester.pumpWidget(index(layout: GlassListLayout.insetGrouped));
      expect(seen.right, moreOrLessEquals(18.33 - 16));
      await tester.pumpWidget(
        index(
          layout: GlassListLayout.insetGrouped,
          theme: const GlassThemeData(
            styles: [GlassListStyle(sectionMargin: 20)],
          ),
        ),
      );
      await tester.settleMotion();
      expect(seen.right, 0);
    });

    testWidgets('past the safe area, inside which the strip stands', (
      tester,
    ) async {
      _phone.apply(tester);
      const landscape = EdgeInsets.only(top: 62, bottom: 34, right: 47);
      await tester.pumpWidget(index(padding: landscape));
      expect(seen, landscape.copyWith(right: 47 + 15));
      expect(_strip(tester).right, 402 - 47);
    });
  });

  testWidgets('the style colors the titles and fills the strip at rest and '
      'while a finger is on it', (tester) async {
    _phone.apply(tester);
    const rest = Color(0xFF0000FF);
    const tracking = Color(0xFF00FF00);
    await tester.pumpWidget(
      _scope(
        GlassSectionIndex(
          titles: _letters,
          style: const GlassSectionIndexStyle(
            foregroundColor: Color(0xFFFF0000),
            backgroundColor: WidgetStateMapper<Color?>({
              WidgetState.pressed: tracking,
              WidgetState.any: rest,
            }),
            textStyle: TextStyle(fontSize: 13),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    final style = tester.widget<Text>(find.text('M')).style!;
    expect(style.color, const Color(0xFFFF0000));
    expect((style.fontSize, style.fontWeight), (13, FontWeight.w600));
    Color fill() => tester
        .widget<ColoredBox>(
          find.descendant(
            of: find.byType(InputRegion).last,
            matching: find.byType(ColoredBox),
          ),
        )
        .color;
    expect(fill(), rest);
    expect(
      tester.getRect(
        find.descendant(
          of: find.byType(InputRegion).last,
          matching: find.byType(ColoredBox),
        ),
      ),
      _strip(tester),
    );
    final gesture = await tester.startGesture(_strip(tester).center);
    await tester.pump();
    expect(fill(), tracking);
    await gesture.up();
    await tester.pump();
    expect(fill(), rest);
  });

  testWidgets("a mouse over the strip draws no hover by default, as UIKit's "
      "index draws nothing behind its titles, and the style's hover color "
      'when it has one', (tester) async {
    _phone.apply(tester);
    const hover = Color(0x3300FF00);
    var fills = 0;
    Future<void> hovered(GlassSectionIndexStyle? style) async {
      await tester.pumpWidget(
        _scope(
          GlassSectionIndex(
            titles: _letters,
            style: style,
            child: const SizedBox.expand(),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: _strip(tester).center);
      await tester.settleMotion();
      fills = 0;
      expect(
        find.byType(InputRegion).last,
        paints..everything((method, arguments) {
          if (method == #drawPath || method == #drawRRect) {
            final paint = arguments[1] as Paint;
            if (paint.style == PaintingStyle.fill && paint.color.a > 0) {
              expect(paint.color.toARGB32(), hover.toARGB32());
              fills += 1;
            }
          }
          return true;
        }),
      );
      await mouse.removePointer();
    }

    await hovered(null);
    expect(fills, 0);
    await hovered(const GlassSectionIndexStyle(hoverColor: hover));
    expect(fills, greaterThan(0));
  });

  testWidgets('a title builder draws each title in its band', (tester) async {
    _phone.apply(tester);
    await tester.pumpWidget(
      _scope(
        RawGlassSectionIndex(
          titles: const ['A', 'B', 'C'],
          titleBuilder: (context, details) =>
              SizedBox.square(dimension: 8, child: Text('${details.index}')),
          child: const SizedBox.expand(),
        ),
      ),
    );
    final strip = _strip(tester);
    for (var i = 0; i < 3; i++) {
      expect(
        tester.getCenter(find.text('$i')),
        within<Offset>(
          distance: 1e-6,
          from: Offset(strip.center.dx, strip.center.dy + (i - 1) * 13.79),
        ),
      );
    }
  });
}

class const _CountLayouts(
  final VoidCallback onLayout, {
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCountLayouts(onLayout);
}

class _RenderCountLayouts(final VoidCallback onLayout) extends RenderProxyBox {
  @override
  void performLayout() {
    onLayout();
    super.performLayout();
  }
}
