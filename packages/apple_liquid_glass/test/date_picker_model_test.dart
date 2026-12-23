import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class const _App({required final Widget home}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(child: child!),
    home: home,
  );
}

bool Function(DateTime day) _refusing(Iterable<DateTime> days) {
  final refused = days.toSet();
  return (day) => !refused.contains(day);
}

Iterable<DateTime> _daysOf(int year, int month) sync* {
  for (var d = 1; d <= DateTime(year, month + 1, 0).day; d++) {
    yield DateTime(year, month, d);
  }
}

Widget _plainDay(BuildContext context, GlassDatePickerDayDetails day) =>
    SizedBox.fromSize(
      size: day.size,
      child: Center(child: Text('${day.date.day}')),
    );

RawGlassDatePicker _raw({
  required DateTime value,
  ValueChanged<DateTime>? onChanged,
  bool Function(DateTime day)? selectableDayPredicate,
  ValueChanged<DateTime>? onDisplayedMonthChanged,
  GlassDatePickerDayBuilder dayBuilder = _plainDay,
  GlassDatePickerMonthYearBuilder? monthYearBuilder,
  DateTime? minimumDate,
  DateTime? maximumDate,
  FocusNode? focusNode,
  bool defersDays = false,
}) => RawGlassDatePicker(
  value: value,
  today: DateTime(2026, 10, 3),
  onChanged: onChanged,
  selectableDayPredicate: selectableDayPredicate,
  onDisplayedMonthChanged: onDisplayedMonthChanged,
  minimumDate: minimumDate,
  maximumDate: maximumDate,
  focusNode: focusNode,
  defersDays: defersDays,
  dayBuilder: dayBuilder,
  titleBuilder: (context, title) => Text(title.text),
  arrowBuilder: (context, arrow) => Center(child: Text(arrow.next ? '>' : '<')),
  weekdayBuilder: (context, weekday) => Text(weekday.label),
  monthYearBuilder:
      monthYearBuilder ?? (context, details) => const SizedBox.expand(),
);

String? _focusedLabel(WidgetTester tester) {
  String? found;
  bool visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.isFocused == Tristate.isTrue) {
      found = data.label;
      return false;
    }
    node.visitChildren(visit);
    return found == null;
  }

  final root = tester.binding.renderViews.first.owner!.semanticsOwner!;
  visit(root.rootSemanticsNode!);
  return found;
}

Object? _cellProperty(WidgetTester tester, String day, String name) {
  final cell = tester.widget(
    find
        .ancestor(
          of: find.text(day),
          matching: find.byWidgetPredicate(
            (Widget w) => w.runtimeType.toString() == '_DayCell',
          ),
        )
        .first,
  );
  return cell
      .toDiagnosticsNode()
      .getProperties()
      .firstWhere((DiagnosticsNode p) => p.name == name)
      .value;
}

void main() {
  group('selectableDayPredicate', () {
    testWidgets('a refused day is disabled, read as disabled and takes no '
        'tap', (tester) async {
      final handle = tester.ensureSemantics();
      final picked = <DateTime>[];
      final enabled = <int, bool>{};
      await tester.pumpWidget(
        _App(
          home: Center(
            child: _raw(
              value: DateTime(2026, 10, 15, 9, 41),
              onChanged: picked.add,
              selectableDayPredicate: _refusing([DateTime(2026, 10, 20)]),
              dayBuilder: (context, day) {
                enabled[day.date.day] = day.enabled;
                return _plainDay(context, day);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(enabled[20], isFalse);
      expect(enabled[19], isTrue);
      Tristate enabledFor(String date) => tester
          .getSemantics(find.bySemanticsLabel(RegExp(date)))
          .flagsCollection
          .isEnabled;
      expect(enabledFor('October 20, 2026'), Tristate.isFalse);
      expect(enabledFor('October 19, 2026'), Tristate.isTrue);
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      await tester.tap(find.text('19'));
      await tester.pumpAndSettle();
      expect(picked, [DateTime(2026, 10, 19, 9, 41)]);
      handle.dispose();
    });

    testWidgets('a value on a refused day asserts, as CalendarDatePicker '
        'does', (tester) async {
      await tester.pumpWidget(
        _App(
          home: Center(
            child: _raw(
              value: DateTime(2026, 10, 15, 9, 41),
              onChanged: (_) {},
              selectableDayPredicate: _refusing([DateTime(2026, 10, 15)]),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isAssertionError);

      late StateSetter setState;
      var refused = <DateTime>[];
      await tester.pumpWidget(
        _App(
          home: StatefulBuilder(
            builder: (context, set) {
              setState = set;
              return Center(
                child: _raw(
                  value: DateTime(2026, 10, 15, 9, 41),
                  onChanged: (_) {},
                  selectableDayPredicate: _refusing(refused),
                ),
              );
            },
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      setState(() => refused = [DateTime(2026, 10, 15)]);
      await tester.pump();
      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('a new predicate that refuses the same days builds no day '
        'again', (tester) async {
      var built = 0;
      Widget counted(BuildContext context, GlassDatePickerDayDetails day) {
        built++;
        return _plainDay(context, day);
      }

      late StateSetter setState;
      var refused = [DateTime(2026, 10, 20)];
      await tester.pumpWidget(
        _App(
          home: StatefulBuilder(
            builder: (context, set) {
              setState = set;
              return Center(
                child: _raw(
                  value: DateTime(2026, 10, 15, 9, 41),
                  onChanged: (_) {},
                  selectableDayPredicate: _refusing(refused),
                  dayBuilder: counted,
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final day = tester.widget(find.text('5'));
      final before = built;
      expect(before, greaterThanOrEqualTo(31));

      setState(() {});
      await tester.pump();
      expect(built, before);
      expect(identical(tester.widget(find.text('5')), day), isTrue);

      setState(
        () => refused = [DateTime(2026, 10, 20), DateTime(2026, 10, 21)],
      );
      await tester.pump();
      expect(built, before + 31);
    });

    testWidgets('the stock calendar keeps its days when a new predicate '
        'refuses the same days', (tester) async {
      late StateSetter setState;
      var refused = [DateTime(2026, 10, 20)];
      await tester.pumpWidget(
        _App(
          home: StatefulBuilder(
            builder: (context, set) {
              setState = set;
              return Center(
                child: GlassDatePicker(
                  value: DateTime(2026, 10, 15, 9, 41),
                  today: DateTime(2026, 10, 3),
                  onChanged: (_) {},
                  selectableDayPredicate: _refusing(refused),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      GlassDatePickerDayCell cell(String day) => tester.widget(
        find.ancestor(
          of: find.text(day),
          matching: find.byType(GlassDatePickerDayCell),
        ),
      );
      expect(find.byType(GlassDatePickerDayCell), findsNWidgets(31));
      final five = cell('5');
      expect(cell('20').details.enabled, isFalse);

      setState(() {});
      await tester.pump();
      expect(identical(cell('5'), five), isTrue);

      setState(() => refused = [DateTime(2026, 10, 21)]);
      await tester.pump();
      expect(identical(cell('5'), five), isFalse);
      expect(cell('20').details.enabled, isTrue);
      expect(cell('21').details.enabled, isFalse);
    });
  });

  group('arrow keys', () {
    for (final (name, value, refused, key, lands, title) in [
      (
        'skip the refused days of the row into the next week',
        DateTime(2026, 10, 7),
        [for (var d = 8; d <= 11; d++) DateTime(2026, 10, d)],
        LogicalKeyboardKey.arrowRight,
        'October 12, 2026',
        'October 2026',
      ),
      (
        'skip a refused week into the next month',
        DateTime(2026, 10, 28),
        [DateTime(2026, 11, 4)],
        LogicalKeyboardKey.arrowDown,
        'November 11, 2026',
        'November 2026',
      ),
      (
        'skip a month of refused days to the month after it',
        DateTime(2026, 10, 7),
        [..._daysOf(2026, 9)],
        LogicalKeyboardKey.arrowUp,
        'August 26, 2026',
        'August 2026',
      ),
    ]) {
      testWidgets(name, (tester) async {
        final handle = tester.ensureSemantics();
        final node = FocusNode();
        final months = <DateTime>[];
        await tester.pumpWidget(
          _App(
            home: Center(
              child: _raw(
                value: value,
                onChanged: (_) {},
                selectableDayPredicate: _refusing(refused),
                onDisplayedMonthChanged: months.add,
                focusNode: node,
              ),
            ),
          ),
        );
        node.requestFocus();
        await tester.pumpAndSettle();
        expect(_focusedLabel(tester), contains(' ${value.day}, 2026'));
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(_focusedLabel(tester), contains(lands));
        expect(find.text(title), findsOneWidget);
        expect(months, [
          if (title != 'October 2026')
            DateTime(value.year, title.startsWith('N') ? 11 : 8),
        ]);
        node.dispose();
        handle.dispose();
      });
    }

    testWidgets('stop at a bound when every day before it is refused', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final node = FocusNode();
      await tester.pumpWidget(
        _App(
          home: Center(
            child: _raw(
              value: DateTime(2026, 10, 7),
              onChanged: (_) {},
              maximumDate: DateTime(2026, 10, 12),
              selectableDayPredicate: _refusing([
                for (var d = 8; d <= 12; d++) DateTime(2026, 10, d),
              ]),
              focusNode: node,
            ),
          ),
        ),
      );
      node.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_focusedLabel(tester), contains('October 7, 2026'));
      node.dispose();
      handle.dispose();
    });
  });

  group('the month the wheels pick', () {
    Future<
      (
        GlassDatePickerMonthYearDetails Function(),
        List<DateTime>,
        List<DateTime>,
      )
    >
    pump(WidgetTester tester, {required bool Function(DateTime) allows}) async {
      GlassDatePickerMonthYearDetails? details;
      final picked = <DateTime>[];
      final months = <DateTime>[];
      var value = DateTime(2026, 10, 15, 9, 41);
      await tester.pumpWidget(
        _App(
          home: StatefulBuilder(
            builder: (context, setState) => Center(
              child: _raw(
                value: value,
                minimumDate: DateTime(2026, 3, 10),
                maximumDate: DateTime(2027, 6, 20),
                onChanged: (v) {
                  picked.add(v);
                  setState(() => value = v);
                },
                selectableDayPredicate: allows,
                onDisplayedMonthChanged: months.add,
                monthYearBuilder: (context, given) {
                  details = given;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (() => details!, picked, months);
    }

    testWidgets('keeps the day where it can be picked', (tester) async {
      final (details, picked, months) = await pump(
        tester,
        allows: (_) => true,
      );
      expect(
        details().bounds,
        GlassDateBounds(
          DateTime(2026, 3, 10),
          DateTime(2027, 6, 20),
        ),
      );
      details().onChanged(DateTime(2026, 11));
      await tester.pumpAndSettle();
      expect(picked, [DateTime(2026, 11, 15, 9, 41)]);
      expect(months, [DateTime(2026, 11)]);
    });

    testWidgets('moves to the nearest day that can be picked, the earlier of '
        'two as near', (tester) async {
      final (details, picked, months) = await pump(
        tester,
        allows: _refusing([
          for (var d = 14; d <= 16; d++) DateTime(2026, 11, d),
        ]),
      );
      details().onChanged(DateTime(2026, 11));
      await tester.pumpAndSettle();
      expect(picked, [DateTime(2026, 11, 13, 9, 41)]);
      expect(months, [DateTime(2026, 11)]);
    });

    testWidgets('looks for it inside the bounds', (tester) async {
      final (details, picked, _) = await pump(
        tester,
        allows: _refusing([
          for (var d = 10; d <= 12; d++) DateTime(2026, 3, d),
        ]),
      );
      details().onChanged(DateTime(2026));
      await tester.pumpAndSettle();
      expect(picked, [DateTime(2026, 3, 13, 9, 41)]);
    });

    testWidgets('leaves the pick where the month has no day to pick, and '
        'shows the month', (tester) async {
      final (details, picked, months) = await pump(
        tester,
        allows: _refusing(_daysOf(2026, 12)),
      );
      details().onChanged(DateTime(2026, 12));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      expect(months, [DateTime(2026, 12)]);
      expect(details().month, DateTime(2026, 12));
      expect(find.text('December 2026'), findsOneWidget);
    });
  });

  group('onDisplayedMonthChanged', () {
    testWidgets('hears the arrows, a page a swipe turns and not one it '
        'leaves, and not a new value', (tester) async {
      final months = <DateTime>[];
      late StateSetter setState;
      var value = DateTime(2026, 10, 15, 9, 41);
      await tester.pumpWidget(
        _App(
          home: StatefulBuilder(
            builder: (context, set) {
              setState = set;
              return Center(
                child: _raw(
                  value: value,
                  onChanged: (_) {},
                  onDisplayedMonthChanged: months.add,
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('>'));
      await tester.pumpAndSettle();
      expect(months, [DateTime(2026, 11)]);
      await tester.tap(find.text('<'));
      await tester.pumpAndSettle();
      expect(months, [DateTime(2026, 11), DateTime(2026, 10)]);

      await tester.timedDrag(
        find.text('15'),
        const Offset(-40, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      expect(months, hasLength(2));

      await tester.fling(find.text('15'), const Offset(-120, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(months, [
        DateTime(2026, 11),
        DateTime(2026, 10),
        DateTime(2026, 11),
      ]);

      setState(() => value = DateTime(2027, 2, 3, 9, 41));
      await tester.pumpAndSettle();
      expect(find.text('February 2027'), findsOneWidget);
      expect(months, hasLength(3));
    });
  });

  testWidgets('defersDays builds the days a frame after the rest', (
    tester,
  ) async {
    for (final calendar in [
      _raw(
        value: DateTime(2026, 10, 15),
        onChanged: (_) {},
        defersDays: true,
      ),
      GlassDatePicker(
        value: DateTime(2026, 10, 15),
        onChanged: (_) {},
        defersDays: true,
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_App(home: Center(child: calendar)));
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('15'), findsNothing);
      await tester.pump();
      expect(find.text('15'), findsOneWidget);
    }
  });

  group('GlassDatePickerDayCell', () {
    const label = Color(0xFF000001);
    const accent = Color(0xFF0000FF);
    const selected = Color(0xFFFFFFF0);
    const onAccent = Color(0xFFFFFFF1);
    const unavailable = Color(0x2D3C3C43);
    const todayFill = Color(0x1F0000FF);
    const style = TextStyle(fontSize: 20);
    const selectedStyle = TextStyle(fontSize: 20, fontWeight: FontWeight.w600);

    Future<void> pump(WidgetTester tester, DateTime value) => tester.pumpWidget(
      _App(
        home: Center(
          child: _raw(
            value: value,
            onChanged: (_) {},
            maximumDate: DateTime(2026, 10, 25),
            selectableDayPredicate: _refusing([DateTime(2026, 10, 20)]),
            dayBuilder: (context, day) => GlassDatePickerDayCell(
              details: day,
              color: label,
              accentColor: accent,
              selectedColor: selected,
              onAccentColor: onAccent,
              unavailableColor: unavailable,
              todayFillColor: todayFill,
              style: style,
              selectedStyle: selectedStyle,
            ),
          ),
        ),
      ),
    );

    TextStyle number(WidgetTester tester, String day) =>
        tester.widget<Text>(find.text(day)).style!;

    testWidgets('draws each state in the colors it is given', (tester) async {
      await pump(tester, DateTime(2026, 10, 15));
      expect(number(tester, '15').color, selected);
      expect(number(tester, '15').fontWeight, FontWeight.w600);
      expect(_cellProperty(tester, '15', 'fill'), label);
      expect(number(tester, '3').color, accent);
      expect(number(tester, '3').fontWeight, isNull);
      expect(_cellProperty(tester, '3', 'fill'), todayFill);
      expect(number(tester, '1').color, label);
      expect(_cellProperty(tester, '1', 'fill'), isNull);
      for (final day in ['20', '26']) {
        expect(number(tester, day).color, unavailable, reason: day);
        expect(_cellProperty(tester, day, 'fill'), isNull, reason: day);
      }

      await pump(tester, DateTime(2026, 10, 3));
      await tester.pump();
      expect(number(tester, '3').color, onAccent);
      expect(number(tester, '3').fontWeight, FontWeight.w600);
      expect(_cellProperty(tester, '3', 'fill'), accent);
    });

    testWidgets('the stock calendar draws its days with it, and a new look '
        'reaches the days it keeps', (tester) async {
      Future<void> pumpStock(Color labelColor) => tester.pumpWidget(
        _App(
          home: Center(
            child: GlassDatePicker(
              value: DateTime(2026, 10, 15),
              today: DateTime(2026, 10, 3),
              onChanged: (_) {},
              style: GlassDatePickerStyle(
                labelColor: labelColor,
                accentColor: accent,
                selectedDayTextColor: selected,
                unavailableDayTextColor: unavailable,
                todayFillColor: todayFill,
              ),
              selectableDayPredicate: _refusing([DateTime(2026, 10, 20)]),
            ),
          ),
        ),
      );

      await pumpStock(label);
      final cell = tester.widget<GlassDatePickerDayCell>(
        find.ancestor(
          of: find.text('15'),
          matching: find.byType(GlassDatePickerDayCell),
        ),
      );
      expect(cell.color, label);
      expect(cell.accentColor, accent);
      expect(cell.selectedColor, selected);
      expect(cell.unavailableColor, unavailable);
      expect(cell.todayFillColor, todayFill);
      expect(number(tester, '20').color, unavailable);
      expect(_cellProperty(tester, '15', 'fill'), label);

      const otherLabel = Color(0xFF00FF00);
      await pumpStock(otherLabel);
      expect(_cellProperty(tester, '15', 'fill'), otherLabel);
      expect(number(tester, '1').color, otherLabel);
    });
  });
}
