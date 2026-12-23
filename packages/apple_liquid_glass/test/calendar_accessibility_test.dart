import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/raw/date_picker_header.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pickers.dart';

const double _ax3 = 40 / 17;
const double _xxxl = 23 / 17;

Widget _app(Widget child, {required double textScale}) => MediaQuery(
  data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
  child: WidgetsApp(
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(
      child: child!,
    ),
    home: child,
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  required double textScale,
  DateTime? value,
}) async {
  await tester.binding.setSurfaceSize(const Size(402, 874));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    _app(
      Center(
        child: GlassDatePicker(
          value: value ?? DateTime(2026, 10, 3, 9, 41),
          today: DateTime(2026, 10, 3),
          firstDayOfWeek: DateTime.sunday,
          onChanged: (_) {},
        ),
      ),
      textScale: textScale,
    ),
  );
  await tester.pumpAndSettle();
}

/// The size [text]'s first match is drawn at.
double _drawn(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(text.first);
  return paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
}

/// The cell of the shown month's [day].
Finder _cell(String day) => find
    .ancestor(
      of: find.text(day),
      matching: find.byWidgetPredicate(
        (Widget w) => w.runtimeType.toString() == '_DayCell',
      ),
    )
    .first;

/// The weekday labels, from the first column to the last.
List<RenderParagraph> _weekdays(WidgetTester tester) {
  final labels = [
    for (final element in find.byType(RichText).evaluate())
      if (element.renderObject case final RenderParagraph paragraph
          when RegExp(r'^[A-Z]{1,3}$').hasMatch(paragraph.text.toPlainText()))
        paragraph,
  ];
  double left(RenderParagraph p) => p.localToGlobal(Offset.zero).dx;
  return labels..sort((a, b) => left(a).compareTo(left(b)));
}

/// How much narrower than its box the clip the month pages paint in is, and
/// how far above the box it reaches.
({double narrower, double above}) _pageClip(WidgetTester tester) {
  final box = tester.getSize(
    find.byWidgetPredicate(
      (Widget w) => w.runtimeType.toString() == '_PageClip',
    ),
  );
  final clips = [
    for (final layer in tester.layers.whereType<ClipRectLayer>())
      if (layer.clipRect case final rect?
          when rect.width > box.width - 2 &&
              rect.width < box.width + 0.01 &&
              rect.height > box.height - 0.01 &&
              rect.height < box.height + 10)
        rect.size,
  ];
  expect(clips, hasLength(1));
  return (
    narrower: box.width - clips.single.width,
    above: clips.single.height - box.height,
  );
}

/// Where the bottom of [day]'s cell is, from the calendar's top.
double _bottomOf(WidgetTester tester, String day) =>
    tester.getBottomLeft(_cell(day)).dy -
    tester.getTopLeft(find.byType(RawGlassDatePicker)).dy;

void main() {
  testWidgets("at AX3 the title, weekdays and days draw at their roles' AX1 "
      'sizes, 28, 23 and 31; at xxxL as the 1.2 cap gives, the days fixed', (
    tester,
  ) async {
    await _pump(tester, textScale: _ax3);
    expect(_drawn(tester, find.text('October 2026')), moreOrLessEquals(28));
    expect(_drawn(tester, find.text('W')), moreOrLessEquals(23));
    expect(_drawn(tester, find.text('15')), moreOrLessEquals(31));
    expect(_drawn(tester, find.text('3')), moreOrLessEquals(31));

    await _pump(tester, textScale: _xxxl);
    expect(_drawn(tester, find.text('October 2026')), moreOrLessEquals(20.4));
    expect(_drawn(tester, find.text('WED')), moreOrLessEquals(16.4));
    expect(_drawn(tester, find.text('15')), moreOrLessEquals(20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('at AX3 the weekdays are one letter each, centered over their '
      'columns, each within its column less 8 points a side', (tester) async {
    await _pump(tester, textScale: _ax3);
    final labels = _weekdays(tester);
    expect(
      [for (final label in labels) label.text.toPlainText()],
      ['S', 'M', 'T', 'W', 'T', 'F', 'S'],
    );
    for (final (i, label) in labels.indexed) {
      final column = tester.getSize(_cell('${4 + i}')).width;
      expect(
        label.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(column - 2 * 8),
      );
      expect(
        label.localToGlobal(label.size.center(Offset.zero)).dx,
        moreOrLessEquals(tester.getCenter(_cell('${4 + i}')).dx),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('at AX3 the picked day draws a 44 point disc centered in its '
      'cell, the columns keep 42.67, and the rows share what the five '
      'default rows leave, so the last row ends where it ends today', (
    tester,
  ) async {
    await _pump(tester, textScale: 1);
    final standardClip = _pageClip(tester);
    expect(standardClip.above, moreOrLessEquals(0));
    expect(standardClip.narrower, moreOrLessEquals(44 - 42.67, epsilon: 0.01));
    final fiveWeeksEnd = _bottomOf(tester, '31');
    expect(fiveWeeksEnd, moreOrLessEquals(314.69, epsilon: 0.01));

    await _pump(tester, textScale: _ax3);
    final cell = tester.getSize(_cell('3'));
    final clip = _pageClip(tester);
    expect(clip.above, moreOrLessEquals((44 - 33.84) / 2, epsilon: 0.01));
    expect(clip.narrower, moreOrLessEquals(0, epsilon: 0.01));
    expect(
      tester.renderObject(_cell('3')),
      paints..circle(x: cell.width / 2, y: cell.height / 2, radius: 22),
    );
    expect(cell.width, moreOrLessEquals(42.67));
    expect(
      tester.getTopLeft(_cell('10')).dx - tester.getTopLeft(_cell('4')).dx,
      moreOrLessEquals(6 * 42.67),
    );
    expect(
      tester.getTopLeft(_cell('10')).dy - tester.getTopLeft(_cell('3')).dy,
      moreOrLessEquals(40.60, epsilon: 0.01),
    );
    expect(cell.height, moreOrLessEquals(40.60, epsilon: 0.01));
    expect(_bottomOf(tester, '31'), moreOrLessEquals(fiveWeeksEnd));

    await _pump(tester, textScale: _ax3, value: DateTime(2026, 8, 3, 9, 41));
    expect(
      tester.getTopLeft(_cell('8')).dy - tester.getTopLeft(_cell('1')).dy,
      moreOrLessEquals(33.84, epsilon: 0.01),
    );
    expect(_bottomOf(tester, '31'), moreOrLessEquals(fiveWeeksEnd));
    final sixWeekCell = tester.getSize(_cell('3'));
    expect(
      tester.renderObject(_cell('3')),
      paints..circle(
        x: sixWeekCell.width / 2,
        y: sixWeekCell.height / 2,
        radius: 22,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('at AX3 a month of four weeks keeps the rows of five, as it '
      'does at the standard sizes', (tester) async {
    final february = DateTime(2026, 2, 3, 9, 41);
    await _pump(tester, textScale: 1, value: february);
    expect(
      tester.getTopLeft(_cell('8')).dy - tester.getTopLeft(_cell('1')).dy,
      moreOrLessEquals(45.67, epsilon: 0.01),
    );
    await _pump(tester, textScale: _ax3, value: february);
    expect(
      tester.getTopLeft(_cell('8')).dy - tester.getTopLeft(_cell('1')).dy,
      moreOrLessEquals(40.60, epsilon: 0.01),
    );
  });

  testWidgets('at AX3 the month arrows are 51.67 x 51 and the title still '
      'opens the month and year wheels', (tester) async {
    await _pump(tester, textScale: _ax3);
    final parts = find.byType(DatePickerHeaderPart);
    expect(parts, findsNWidgets(3));
    expect(tester.getSize(parts.at(1)), const Size(51.67, 51));
    expect(tester.getSize(parts.at(2)), const Size(51.67, 51));
    final title = tester.getCenter(find.text('October 2026'));
    final hits = tester.hitTestOnBinding(title).path.map((e) => e.target);
    expect(
      hits,
      contains(tester.renderObject(find.text('October 2026'))),
    );
    await tester.tapAt(title);
    await tester.pump();
    expect(find.byType(ListWheelScrollView), findsNWidgets(2));
    await tester.pumpAndSettle();
    expect(_drawn(tester, find.text('2026')), moreOrLessEquals(21));
    expect(_drawn(tester, find.text('October')), moreOrLessEquals(21));
  });

  testWidgets('the calendar keeps its 320 x 332 frame at AX3', (tester) async {
    await _pump(tester, textScale: _ax3);
    expect(
      tester.getSize(find.byType(RawGlassDatePicker)),
      const Size(320, 332),
    );
    await _pump(tester, textScale: _ax3, value: DateTime(2026, 8, 3, 9, 41));
    expect(
      tester.getSize(find.byType(RawGlassDatePicker)),
      const Size(320, 332),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets("the compact picker's calendar takes the accessibility layout "
      'at AX3', (tester) async {
    await tester.binding.setSurfaceSize(const Size(440, 956));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        Align(
          alignment: const Alignment(0, -0.6),
          child: GlassCompactDatePicker(
            value: DateTime(2026, 10, 3, 9, 41),
            today: DateTime(2026, 10, 3),
            onChanged: (_) {},
          ),
        ),
        textScale: _ax3,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GlassCompactDatePicker));
    await settlePicker(tester);
    expect(_drawn(tester, find.text('October 2026')), moreOrLessEquals(28));
    expect(_drawn(tester, find.text('W')), moreOrLessEquals(23));
    expect(tester.takeException(), isNull);
  });
}
