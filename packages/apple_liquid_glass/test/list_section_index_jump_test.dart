import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _letters = [
  for (var c = 'A'.codeUnitAt(0); c <= 'Z'.codeUnitAt(0); c++)
    String.fromCharCode(c),
];

const _header = 28.0;
const _rows = 6;
const _height = 874.0;
const _top = 62.0;

typedef _RowHeight = double Function(int section, int row);

// A lazy list estimates the rows it has not built from those it has: the
// first row of each section shorter than the rest puts the sections below
// higher than they are, taller puts them lower.
final _shorterFirst = (
  'shorter',
  (int s, int r) => r == 0 ? 20.0 : 60.0 + (s * 7 + r * 13) % 30,
);
final _tallerFirst = (
  'taller',
  (int s, int r) => r == 0 ? 90.0 : 30.0 + (s * 5 + r * 11) % 20,
);

Widget _app({
  required _RowHeight rowHeight,
  required ScrollController controller,
  int from = 0,
  int sections = 26,
  int Function(int index)? sectionForTitle,
}) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, _height),
    padding: EdgeInsets.only(top: _top, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: GlassSectionIndex(
        titles: _letters,
        sectionForTitle: sectionForTitle,
        child: CustomScrollView(
          controller: controller,
          slivers: [
            for (var section = from; section < sections; section++)
              GlassSectionIndexTarget(
                key: ValueKey(section),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: _header,
                        child: Text('Section $section'),
                      ),
                    ),
                    SliverList.builder(
                      itemCount: _rows,
                      itemBuilder: (context, row) => SizedBox(
                        height: rowHeight(section, row),
                        child: Text('Row $section.$row'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);

// The list's own plain sections, which register with the index, each
// header 22 points below the rows above it.
Widget _listApp({
  required _RowHeight rowHeight,
  required ScrollController controller,
}) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, _height),
    padding: EdgeInsets.only(top: _top, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: GlassSectionIndex(
        titles: _letters,
        child: CustomScrollView(
          controller: controller,
          slivers: [
            for (var section = 0; section < 26; section++)
              GlassSliverListSection(
                layout: GlassListLayout.plain,
                header: Text('Section $section'),
                itemCount: _rows,
                itemBuilder: (context, row) => SizedBox(
                  height: 44 + rowHeight(section, row),
                  child: Text('Row $section.$row'),
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);

// Where [section] starts in the content, all rows laid out.
double _start(int section, _RowHeight rowHeight) {
  var at = 0.0;
  for (var s = 0; s < section; s++) {
    at += _header;
    for (var r = 0; r < _rows; r++) {
      at += rowHeight(s, r);
    }
  }
  return at;
}

Future<void> _pick(WidgetTester tester, int title) async {
  final strip = tester.getRect(find.byType(InputRegion).last);
  final first = strip.center.dy - _letters.length * 13.56 / 2;
  await tester.tapAt(Offset(strip.center.dx, first + title * 13.56 + 6));
  await tester.pump();
}

Future<ScrollController> _pumpList(
  WidgetTester tester,
  _RowHeight rowHeight, {
  int sections = 26,
  int Function(int index)? sectionForTitle,
}) async {
  tester.view.physicalSize = const Size(402, _height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    _app(
      rowHeight: rowHeight,
      controller: controller,
      sections: sections,
      sectionForTitle: sectionForTitle,
    ),
  );
  return controller;
}

void main() {
  for (final (name, rowHeight) in [_shorterFirst, _tallerFirst]) {
    testWidgets('a pick puts the top of a section not built yet at the top '
        'of the safe area in the frame of the jump, its first row $name than '
        'the rest', (tester) async {
      final controller = await _pumpList(tester, rowHeight);
      expect(find.text('Section 12'), findsNothing);
      expect(
        controller.position.maxScrollExtent,
        isNot(moreOrLessEquals(_start(26, rowHeight) - _height, epsilon: 1)),
      );

      await _pick(tester, 12);
      expect(tester.getTopLeft(find.text('Section 12')).dy, _top);
      expect(controller.offset, moreOrLessEquals(_start(12, rowHeight) - _top));
      expect(controller.position.activity, isA<IdleScrollActivity>());
      await tester.pump();
      expect(controller.offset, moreOrLessEquals(_start(12, rowHeight) - _top));

      await _pick(tester, 3);
      expect(tester.getTopLeft(find.text('Section 3')).dy, _top);
      expect(controller.position.activity, isA<IdleScrollActivity>());
    });

    testWidgets('a pick of a section too near the end to reach the top stops '
        'at the end in the frame of the jump, without a bounce, its first '
        'row $name than the rest', (tester) async {
      final controller = await _pumpList(tester, rowHeight);
      await _pick(tester, 25);
      final end = _start(26, rowHeight) - _height;
      expect(controller.offset, moreOrLessEquals(end));
      expect(controller.position.maxScrollExtent, moreOrLessEquals(end));
      expect(tester.getBottomLeft(find.text('Row 25.5')).dy, _height);
      expect(controller.position.activity, isA<IdleScrollActivity>());
      expect(tester.binding.transientCallbackCount, 0);
    });
  }

  testWidgets('sectionForTitle names the section a title jumps to', (
    tester,
  ) async {
    final (_, rowHeight) = _shorterFirst;
    final controller = await _pumpList(
      tester,
      rowHeight,
      sectionForTitle: (index) => math.max(0, 25 - index - 4),
    );
    await _pick(tester, 5);
    expect(tester.getTopLeft(find.text('Section 16')).dy, _top);
    expect(controller.offset, moreOrLessEquals(_start(16, rowHeight) - _top));
  });

  testWidgets('a pick with no section to go to leaves the list where it is', (
    tester,
  ) async {
    final (_, rowHeight) = _shorterFirst;
    final controller = await _pumpList(tester, rowHeight, sections: 10);
    await _pick(tester, 20);
    expect(controller.offset, 0);
  });

  testWidgets('a section put in above the others takes the first title', (
    tester,
  ) async {
    final (_, rowHeight) = _tallerFirst;
    tester.view.physicalSize = const Size(402, _height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(rowHeight: rowHeight, controller: controller, from: 1),
    );
    await tester.pumpWidget(_app(rowHeight: rowHeight, controller: controller));
    await _pick(tester, 4);
    expect(tester.getTopLeft(find.text('Section 4')).dy, _top);
    await _pick(tester, 0);
    expect(controller.offset, 0);
    expect(tester.getTopLeft(find.text('Section 0')).dy, 0);
  });

  for (final (name, rowHeight) in [_shorterFirst, _tallerFirst]) {
    testWidgets('a pick puts the header of a plain list section not built '
        'yet at the top of the safe area in the frame of the jump, its first '
        'row $name than the rest', (tester) async {
      tester.view.physicalSize = const Size(402, _height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _listApp(rowHeight: rowHeight, controller: controller),
      );
      final label = tester.getTopLeft(find.text('Section 0')).dy - 22;
      expect(find.text('Section 12'), findsNothing);

      await _pick(tester, 12);
      expect(
        tester.getTopLeft(find.text('Section 12')).dy,
        moreOrLessEquals(_top + label),
      );
      expect(controller.position.activity, isA<IdleScrollActivity>());
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('Section 12')).dy,
        moreOrLessEquals(_top + label),
      );

      await _pick(tester, 3);
      expect(
        tester.getTopLeft(find.text('Section 3')).dy,
        moreOrLessEquals(_top + label),
      );
    });
  }
}
