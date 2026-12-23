import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pickers.dart';

const _accent = Color(0xFF0088FF);
const _black = Color(0xFF000000);
const _white = Color(0xFFFFFFFF);
const _todayFill = Color(0x1F0088FF);

class const _App({
  required final Widget home,
  final TransitionBuilder? builder,
  final Brightness? brightness,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(
      traits: GlassTraitsOverrideData(brightness: brightness),
      child: Builder(
        builder: (context) => builder?.call(context, child) ?? child!,
      ),
    ),
    home: home,
  );
}

/// A property of the day cell drawing [day]'s disc and number.
Object? _dayCell(WidgetTester tester, String day, String name) {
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

/// The render objects [frame] lays out.
Future<int> _layoutsOf(Future<void> Function() frame) async {
  debugProfileLayoutsEnabled = true;
  FlutterTimeline.debugCollectionEnabled = true;
  FlutterTimeline.debugReset();
  try {
    await frame();
    return FlutterTimeline.debugCollect().timedBlocks
        .where((TimedBlock b) => b.name.contains('Render'))
        .length;
  } finally {
    FlutterTimeline.debugCollectionEnabled = false;
    debugProfileLayoutsEnabled = false;
  }
}

/// The overlay's platter as drawn, in global coordinates, and its opacity.
(Rect, double) _platter(WidgetTester tester) {
  final glass = find.byWidgetPredicate(
    (Widget w) => w is GlassSurface && w.role == GlassRole.panel,
  );
  final frame = tester.widget<GlassSurface>(glass).frame!.value;
  final box = tester.renderObject<RenderBox>(glass);
  final rect = frame.rect;
  return (
    rect == null
        ? MatrixUtils.transformRect(
            box.getTransformTo(null),
            Offset.zero & box.size,
          )
        : Rect.fromCenter(
            center: box.localToGlobal(rect.center),
            width: rect.width * frame.scaleX,
            height: rect.height * frame.scaleY,
          ),
    frame.opacity,
  );
}

/// The paragraph [text] draws.
RenderParagraph _paragraphOf(WidgetTester tester, String text) {
  RenderParagraph? found;
  void visit(Element element) {
    if (found != null) return;
    final object = element.renderObject;
    if (element is RenderObjectElement && object is RenderParagraph) {
      found = object;
      return;
    }
    element.visitChildren(visit);
  }

  tester.element(find.text(text)).visitChildren(visit);
  return found!;
}

void main() {
  testWidgets("the week starts on the locale's first weekday unless the "
      'picker sets its own', (tester) async {
    Future<double> left(String weekday, {int? first}) async {
      await tester.pumpWidget(
        _App(
          home: Localizations(
            locale: const Locale('en', 'GB'),
            delegates: const [
              DefaultWidgetsLocalizations.delegate,
              _MondayFirst.delegate,
            ],
            child: Center(
              child: GlassDatePicker(
                value: DateTime(2026, 11, 27),
                onChanged: (_) {},
                firstDayOfWeek: first,
              ),
            ),
          ),
        ),
      );
      return tester.getCenter(find.text(weekday)).dx;
    }

    expect(await left('MON'), lessThan(await left('SUN')));
    expect(
      await left('SUN', first: DateTime.sunday),
      lessThan(await left('MON', first: DateTime.sunday)),
    );
  });

  testWidgets("a style's builders draw the days, the title, the arrows and "
      'the weekdays', (tester) async {
    await tester.pumpWidget(
      _App(
        home: Center(
          child: GlassDatePicker(
            value: DateTime(2026, 10, 20),
            onChanged: (_) {},
            style: GlassDatePickerStyle(
              dayBuilder: (context, details) => SizedBox.fromSize(
                size: details.size,
                child: Text('#${details.date.day}'),
              ),
              titleBuilder: (context, details) => const Text('title'),
              arrowBuilder: (context, details) => const Text('<'),
              weekdayBuilder: (context, details) =>
                  Text(details.label.toLowerCase()),
            ),
          ),
        ),
      ),
    );
    expect(find.text('#20'), findsOneWidget);
    expect(find.text('#31'), findsOneWidget);
    expect(find.byType(GlassDatePickerDayCell), findsNothing);
    expect(find.text('title'), findsOneWidget);
    expect(find.byType(GlassDatePickerTitleLabel), findsNothing);
    expect(find.text('<'), findsNWidgets(2));
    expect(find.text('mon'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets("today's disc is the accent at 12 percent and a day the "
        'picker does not offer draws in quaternaryLabel with no disc, '
        '${dark ? 'dark' : 'light'} (iOS 27.2 simulator)', (tester) async {
      await tester.pumpWidget(
        _App(
          brightness: dark ? Brightness.dark : Brightness.light,
          home: Center(
            child: GlassDatePicker(
              value: DateTime(2026, 10, 20),
              minimumDate: DateTime(2026, 10, 2),
              today: DateTime(2026, 10, 3),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      final todayFill = _dayCell(tester, '3', 'fill')! as Color;
      expect(todayFill.a, moreOrLessEquals(0x1F / 255, epsilon: 0.002));
      expect(_dayCell(tester, '1', 'fill'), isNull);
      expect(
        tester.widget<Text>(find.text('1')).style!.color,
        isSameColorAs(dark ? const Color(0x28EBEBF5) : const Color(0x2D3C3C43)),
      );
    });
  }

  group('GlassDatePicker', () {
    Future<void> pump(
      WidgetTester tester, {
      DateTime? value,
      ValueChanged<DateTime>? onChanged,
      GlassDatePickerMode mode = GlassDatePickerMode.date,
      Brightness? brightness,
      TextDirection direction = TextDirection.ltr,
      double textScale = 1,
      bool use24 = true,
      Alignment alignment = const Alignment(0, -0.4),
      GlassDatePickerStyle? style,
    }) async {
      await tester.binding.setSurfaceSize(const Size(440, 956));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var current = value ?? DateTime(2026, 10, 3, 9, 41);
      await tester.pumpWidget(
        _App(
          brightness: brightness,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Directionality(textDirection: direction, child: child!),
          ),
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => Align(
              alignment: alignment,
              child: GlassCompactDatePicker(
                value: current,
                mode: mode,
                style: style,
                use24HourFormat: use24,
                today: DateTime(2026, 10, 3),
                semanticLabel: 'Date',
                onChanged: onChanged == null
                    ? null
                    : (DateTime v) {
                        onChanged(v);
                        setState(() => current = v);
                      },
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('a style colors the label and its open accent', (
      tester,
    ) async {
      const accent = Color(0xFFAA0000);
      const label = Color(0xFF00AA00);
      await pump(
        tester,
        onChanged: (_) {},
        style: const GlassDatePickerStyle(
          accentColor: accent,
          labelColor: label,
        ),
      );
      Color? color() =>
          tester.widget<Text>(find.text('Oct 3, 2026')).style?.color;
      expect(color(), label);
      await tester.tap(find.text('Oct 3, 2026'));
      await settlePicker(tester);
      expect(color(), accent);
    });

    testWidgets('opens the calendar, picks a day, stays open, closes', (
      tester,
    ) async {
      final picked = <DateTime>[];
      await pump(tester, onChanged: picked.add);
      expect(find.text('Oct 3, 2026'), findsOneWidget);
      await tester.tap(find.text('Oct 3, 2026'));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsOneWidget);
      final label = tester.widget<Text>(find.text('Oct 3, 2026'));
      expect(label.style?.color, _accent);
      await tester.tap(find.text('15'));
      await settlePicker(tester);
      expect(picked.single, DateTime(2026, 10, 15, 9, 41));
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('Oct 15, 2026'), findsOneWidget);
      await tester.tapAt(const Offset(220, 900));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsNothing);
    });

    testWidgets('a tap on the label while it closes opens a new overlay', (
      tester,
    ) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.text('Oct 3, 2026'));
      await settlePicker(tester);
      await tester.tapAt(const Offset(220, 900));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('October 2026'), findsOneWidget);
      await tester.tap(find.text('Oct 3, 2026'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('October 2026'), findsNWidgets(2));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsOneWidget);
      final label = tester.widget<Text>(find.text('Oct 3, 2026'));
      expect(label.style?.color, _accent);
      await tester.tapAt(const Offset(220, 900));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsNothing);
    });

    testWidgets('the open spring leaves the days unbuilt', (tester) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.text('Oct 3, 2026'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final day = find.text('15');
      expect(day, findsOneWidget);
      final before = tester.widget(day);
      await tester.pump(glassPumpStep);
      expect(identical(tester.widget(day), before), isTrue);
      await settlePicker(tester);
    });

    testWidgets('the label dims its text color, not through a layer', (
      tester,
    ) async {
      await pump(tester, onChanged: (_) {});
      double alpha() {
        final paragraph = _paragraphOf(tester, 'Oct 3, 2026');
        return (paragraph.text as TextSpan).style!.color!.a;
      }

      int fades() {
        var count = 0;
        void walk(Layer layer) {
          if (layer is OpacityLayer && (layer.alpha ?? 255) < 255) count++;
          if (layer is ContainerLayer) {
            for (var c = layer.firstChild; c != null; c = c.nextSibling) {
              walk(c);
            }
          }
        }

        walk(tester.binding.renderViews.first.debugLayer!);
        return count;
      }

      final press = await tester.startGesture(
        tester.getCenter(find.text('Oct 3, 2026')),
      );
      await tester.pumpMotionFrames(15);
      expect(alpha(), lessThan(0.9));
      expect(fades(), 0);
      await press.cancel();
      await settlePicker(tester);
      expect(alpha(), 1);
    });

    testWidgets('the label dims its text in a selectable region too', (
      tester,
    ) async {
      await tester.pumpWidget(
        _App(
          home: SelectableRegion(
            selectionControls: emptyTextSelectionControls,
            child: Align(
              alignment: const Alignment(0, -0.4),
              child: GlassCompactDatePicker(
                value: DateTime(2026, 10, 3, 9, 41),
                today: DateTime(2026, 10, 3),
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      double alpha() => (_paragraphOf(tester, 'Oct 3, 2026').text as TextSpan)
          .style!
          .color!
          .a;
      final press = await tester.startGesture(
        tester.getCenter(find.text('Oct 3, 2026')),
      );
      await tester.pumpMotionFrames(15);
      expect(alpha(), lessThan(0.9));
      await press.cancel();
      await settlePicker(tester);
      expect(alpha(), 1);
    });

    testWidgets('the open lays out the overlay and its days on two frames', (
      tester,
    ) async {
      await pump(tester, onChanged: (_) {});
      final press = await tester.startGesture(
        tester.getCenter(find.text('Oct 3, 2026')),
      );
      await tester.pump(glassPumpStep);
      // The overlay and every day of the month mounted on one frame lay
      // out about 400 render objects there.
      final open = await _layoutsOf(() async {
        await press.up();
        await tester.pump(glassPumpStep);
      });
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('15'), findsNothing);
      final days = await _layoutsOf(
        () => tester.pump(glassPumpStep),
      );
      expect(find.text('15'), findsOneWidget);
      expect(open, lessThanOrEqualTo(120));
      expect(days, lessThanOrEqualTo(120));
      await settlePicker(tester);
    });

    testWidgets('a tap outside while it opens closes it', (tester) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.text('Oct 3, 2026'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(220, 900));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsNothing);
    });

    testWidgets('a tap beside the growing platter closes it', (tester) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.text('Oct 3, 2026'));
      await tester.pump();
      await tester.pumpMotionFrames(12);
      final (drawn, opacity) = _platter(tester);
      expect(opacity, greaterThan(0.2));
      expect(drawn.width, lessThan(300));
      await tester.tapAt(drawn.centerLeft - const Offset(3, 0));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsNothing);
    });

    testWidgets('a frame of the open lays nothing out', (tester) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.text('Oct 3, 2026'));
      await tester.pump();
      await tester.pumpMotionFrames(12);
      final before = _platter(tester).$1;
      final layouts = await _layoutsOf(
        () => tester.pump(glassPumpStep),
      );
      expect(_platter(tester).$1, isNot(before));
      expect(layouts, 0);
      await settlePicker(tester);
    });

    testWidgets('the overlay follows its label in the frame the label moves, '
        'and stays where it was once the label leaves', (tester) async {
      await tester.binding.setSurfaceSize(const Size(440, 956));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final shift = ValueNotifier(Offset.zero);
      addTearDown(shift.dispose);
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await tester.pumpWidget(
        _App(
          home: ListenableBuilder(
            listenable: Listenable.merge([shift, shown]),
            builder: (BuildContext context, Widget? _) => Align(
              alignment: const Alignment(0, -0.4),
              child: shown.value
                  ? Transform.translate(
                      offset: shift.value,
                      child: GlassCompactDatePicker(
                        value: DateTime(2026, 10, 3, 9, 41),
                        today: DateTime(2026, 10, 3),
                        onChanged: (_) {},
                      ),
                    )
                  : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Oct 3, 2026'));
      await settlePicker(tester);
      final before = tester.getRect(find.text('October 2026'));
      final platter = _platter(tester).$1;
      shift.value = const Offset(0, 37.25);
      await tester.pump();
      final moved = tester.getRect(find.text('October 2026'));
      expect(moved.top - before.top, closeTo(37.25, 0.01));
      expect(moved.left, closeTo(before.left, 0.01));
      expect(_platter(tester).$1.top - platter.top, closeTo(37.25, 0.01));
      shown.value = false;
      await tester.pump();
      await tester.pump(glassPumpStep);
      expect(tester.getRect(find.text('October 2026')), moved);
    });

    testWidgets('the overlay hangs below and extends to the leading side', (
      tester,
    ) async {
      await pump(tester, onChanged: (_) {});
      final label = tester.getRect(find.byType(GlassCompactDatePicker));
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      final title = tester.getRect(find.text('October 2026'));
      expect(title.top, greaterThan(label.center.dy));
      expect(title.left, closeTo(20 + 20.33, 1));
    });

    testWidgets('in right-to-left the overlay extends to the right', (
      tester,
    ) async {
      await pump(
        tester,
        onChanged: (_) {},
        direction: TextDirection.rtl,
        alignment: const Alignment(-0.6, -0.4),
      );
      final label = tester.getRect(find.byType(GlassCompactDatePicker));
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      final title = tester.getRect(find.text('October 2026'));
      expect(title.right, greaterThan(label.center.dx));
    });

    testWidgets('right to left English labels still read left to right, as '
        "UIKit's label sets its direction by its first letter", (
      tester,
    ) async {
      await pump(
        tester,
        mode: GlassDatePickerMode.dateAndTime,
        use24: false,
        direction: TextDirection.rtl,
      );
      for (final (text, first, last) in [
        ('9:41 AM', '9', 'AM'),
        ('Oct 3, 2026', 'Oct', '2026'),
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(text),
        );
        double left(String part) {
          final start = text.indexOf(part);
          return paragraph
              .getBoxesForSelection(
                TextSelection(
                  baseOffset: start,
                  extentOffset: start + part.length,
                ),
              )
              .first
              .left;
        }

        expect(left(first), lessThan(left(last)), reason: text);
      }
    });

    testWidgets('the chevrons turn the month', (tester) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('November 2026'), findsOneWidget);
      await settlePicker(tester);
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsOneWidget);
    });

    testWidgets('a finger pages the month: the grid follows it, a slow '
        'release short of half a page goes back, past half turns, a quick '
        'flick turns, and the title names the nearer page', (tester) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      Future<void> settle() => tester.pumpAndSettle(
        const Duration(milliseconds: 16),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );
      final start = tester.getCenter(find.text('14'));
      final rest = tester.getTopLeft(find.text('14')).dx;
      var finger = await tester.startGesture(start);
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(const Offset(-10, 0));
        await tester.pump(glassPumpStep);
      }
      expect(
        tester.getTopLeft(find.text('14').first).dx,
        moreOrLessEquals(rest - 90, epsilon: 1),
      );
      expect(find.text('October 2026'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await finger.moveBy(const Offset(-10, 0));
        await tester.pump(glassPumpStep);
      }
      expect(find.text('November 2026'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await finger.moveBy(const Offset(10, 0));
        await tester.pump(glassPumpStep);
      }
      expect(find.text('October 2026'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await settle();
      expect(find.text('October 2026'), findsOneWidget);
      expect(tester.getTopLeft(find.text('14')).dx, rest);

      finger = await tester.startGesture(start);
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(-9, 0));
        await tester.pump(glassPumpStep);
      }
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await settle();
      expect(find.text('November 2026'), findsOneWidget);

      await tester.flingFrom(start, const Offset(70, 0), 1200);
      await settle();
      expect(find.text('October 2026'), findsOneWidget);
    });

    testWidgets('the days keep their focus node while the overlay leaves', (
      tester,
    ) async {
      await pump(tester, onChanged: (_) {});
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      final days = FocusManager.instance.rootScope.descendants.singleWhere(
        (node) => node.debugLabel == 'GlassCompactDatePicker days',
      );
      expect(days.hasFocus, isTrue);
      expect(days.hasPrimaryFocus, isFalse);
      expect(
        FocusManager.instance.primaryFocus!.context!
            .findAncestorWidgetOfExactType<InputZones<DateTime>>(),
        isNotNull,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(glassPumpStep);
      await tester.pump(glassPumpStep);
      expect(find.text('October 2026'), findsOneWidget);
      void listener() {}
      expect(() {
        days.addListener(listener);
        days.removeListener(listener);
      }, returnsNormally);
      await settlePicker(tester);
      expect(find.text('October 2026'), findsNothing);
    });

    testWidgets('time mode opens the wheels', (tester) async {
      final picked = <DateTime>[];
      await pump(tester, mode: GlassDatePickerMode.time, onChanged: picked.add);
      expect(find.text('09:41'), findsOneWidget);
      await tester.tap(find.text('09:41'));
      await settlePicker(tester);
      expect(find.byType(ListWheelScrollView), findsNWidgets(2));
      // The probe's drag on an iPhone 16 Pro (rec-vid-time): 64 points up
      // in 0.375 s turns UIKit's wheel by exactly two rows, and UIKit sends
      // one value change once the wheel stops.
      await tester.timedDrag(
        find.byType(ListWheelScrollView).last,
        const Offset(0, -64),
        const Duration(milliseconds: 375),
      );
      await settlePicker(tester);
      expect(picked.single.minute, 43);
    });

    testWidgets('formats twelve-hour times and both labels', (tester) async {
      await pump(
        tester,
        mode: GlassDatePickerMode.dateAndTime,
        use24: false,
        onChanged: (_) {},
      );
      expect(find.text('Oct 3, 2026'), findsOneWidget);
      expect(find.text('9:41 AM'), findsOneWidget);
    });

    testWidgets('at the accessibility sizes the date stands 4 points above '
        'the time, both at the trailing side, even with room for a row', (
      tester,
    ) async {
      await pump(
        tester,
        mode: GlassDatePickerMode.dateAndTime,
        textScale: 28 / 17,
        alignment: Alignment.centerRight,
        onChanged: (_) {},
      );
      final date = tester.getRect(
        find
            .ancestor(
              of: find.text('Oct 3, 2026'),
              matching: find.byType(Container),
            )
            .first,
      );
      final time = tester.getRect(
        find
            .ancestor(of: find.text('09:41'), matching: find.byType(Container))
            .first,
      );
      expect(time.top - date.bottom, moreOrLessEquals(4, epsilon: 0.01));
      expect(date.right, moreOrLessEquals(time.right, epsilon: 0.01));
      await pump(
        tester,
        mode: GlassDatePickerMode.dateAndTime,
        textScale: 23 / 17,
        onChanged: (_) {},
      );
      expect(
        tester.getCenter(find.text('Oct 3, 2026')).dy,
        moreOrLessEquals(tester.getCenter(find.text('09:41')).dy),
      );
    });

    testWidgets('screen readers see a button that expands', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, onChanged: (_) {});
      expect(
        tester.getSemantics(find.bySemanticsLabel('Date, Oct 3, 2026')),
        isSemantics(
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('in dark the label is white, and at text scale 2 the '
        'picker opens', (tester) async {
      await pump(
        tester,
        onChanged: (_) {},
        brightness: Brightness.dark,
        textScale: 2,
      );
      final label = tester.widget<Text>(find.text('Oct 3, 2026'));
      expect(label.style?.color, _white);
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsOneWidget);
    });
  });

  group('GlassDatePicker on an iPhone 16 Pro', () {
    Future<void> pump(
      WidgetTester tester,
      GlassDatePickerMode mode, {
      DateTime? start,
    }) async {
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var value = start ?? DateTime(2026, 10, 3, 7, 41);
      await tester.pumpWidget(
        _App(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => Align(
              alignment: const Alignment(0, -0.3135),
              child: GlassCompactDatePicker(
                value: value,
                mode: mode,
                use24HourFormat: true,
                today: DateTime(2026, 10, 3),
                onChanged: (DateTime v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('the calendar keeps 16 points from the side, title whole', (
      tester,
    ) async {
      await pump(
        tester,
        GlassDatePickerMode.date,
        start: DateTime(2026, 5, 3, 7, 41),
      );
      await tester.tap(find.text('May 3, 2026'));
      await settlePicker(tester);
      final title = find.text('May 2026');
      expect(
        tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
        isFalse,
      );
      // The screen recording: the platter's left edge at 16, the title's
      // ink at 37.
      expect(tester.getRect(title).left, closeTo(16 + 20.33, 0.5));
    });

    testWidgets('a chosen day that is not today sits on a label disc', (
      tester,
    ) async {
      await pump(tester, GlassDatePickerMode.date);
      await tester.tap(find.text('Oct 3, 2026'));
      await settlePicker(tester);
      await tester.tap(find.text('15'));
      await settlePicker(tester);
      expect(
        _dayCell(tester, '15', 'fill'),
        _black,
      );
      expect(
        _dayCell(tester, '3', 'fill'),
        _todayFill,
      );
      final text = tester.widget<Text>(find.text('15'));
      expect(
        text.style?.color,
        _white,
      );
    });

    testWidgets('the overlay opens 0.14 s after the lift', (tester) async {
      await pump(tester, GlassDatePickerMode.date);
      await tester.tap(find.text('Oct 3, 2026'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      double opacity() => _platter(tester).$2;
      expect(opacity(), 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(), greaterThan(0.1));
    });

    testWidgets('the other label turns the open overlay into its picker', (
      tester,
    ) async {
      await pump(tester, GlassDatePickerMode.dateAndTime);
      await tester.tap(find.text('Oct 3, 2026'));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsOneWidget);
      await tester.tap(find.text('07:41').first, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.byType(ListWheelScrollView), findsNWidgets(2));
      await settlePicker(tester);
      expect(find.text('October 2026'), findsNothing);
      expect(find.byType(ListWheelScrollView), findsNWidgets(2));
      final label = tester.widget<Text>(find.text('07:41').first);
      expect(label.style?.color, _accent);
      final date = tester.widget<Text>(find.text('Oct 3, 2026'));
      expect(date.style?.color, _black);
      await tester.tapAt(const Offset(201, 800));
      await settlePicker(tester);
      expect(find.byType(ListWheelScrollView), findsNothing);
    });
  });

  group('GlassDatePicker time wheels', () {
    testWidgets("rows sit on UIKit's cylinder", (tester) async {
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _App(
          home: Align(
            alignment: const Alignment(0, -0.3135),
            child: GlassCompactDatePicker(
              value: DateTime(2026, 10, 3, 7, 41),
              mode: GlassDatePickerMode.time,
              use24HourFormat: true,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      final center = tester.getRect(find.text('07').last);
      // UIKit's labels on an iPhone 16 Pro (rec-vid-time): neighbours 31.3
      // and 56.7 points from the selected row, 0.905 and 0.647 of its
      // height; the hour column 73.5 and the minute column 148.5 points
      // from the platter's leading edge (16 on this screen).
      for (final (text, dy, h) in [
        ('06', -31.3, 0.905),
        ('08', 31.3, 0.905),
        ('05', -56.9, 0.647),
        ('09', 56.6, 0.647),
      ]) {
        final r = tester.getRect(find.text(text).last);
        expect(r.center.dy - center.center.dy, closeTo(dy, 0.6), reason: text);
        expect(r.height / center.height, closeTo(h, 0.03), reason: text);
        expect(r.center.dx, closeTo(16 + 73.5, 0.5), reason: text);
      }
      expect(
        tester.getRect(find.text('41').last).center.dx,
        closeTo(16 + 148.5, 0.5),
      );
    });
  });

  group('GlassDatePicker 12-hour wheels', () {
    Future<List<DateTime>> open(
      WidgetTester tester, {
      TextDirection direction = TextDirection.ltr,
    }) async {
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final changes = <DateTime>[];
      var value = DateTime(2026, 10, 3, 7, 41);
      await tester.pumpWidget(
        _App(
          builder: (context, child) =>
              Directionality(textDirection: direction, child: child!),
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => Align(
              alignment: const Alignment(0, -0.3135),
              child: GlassCompactDatePicker(
                value: value,
                mode: GlassDatePickerMode.time,
                use24HourFormat: false,
                onChanged: (DateTime v) {
                  changes.add(v);
                  setState(() => value = v);
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('7:41 AM'));
      await settlePicker(tester);
      return changes;
    }

    testWidgets('an AM/PM wheel sits where UIKit puts it', (tester) async {
      await open(tester);
      expect(find.byType(ListWheelScrollView), findsNWidgets(3));
      // UIKit's labels on an iPhone 16 Pro (en_US@hours=h12, platter at
      // 16): hours end 51.33 points in, minutes centered 110.67, AM and PM
      // start 158.
      expect(
        tester.getRect(find.text('8').last).right,
        closeTo(16 + 51.33, 0.5),
      );
      expect(
        tester.getRect(find.text('6').last).right,
        closeTo(16 + 51.33, 0.5),
      );
      expect(
        tester.getRect(find.text('42').last).center.dx,
        closeTo(16 + 110.67, 0.5),
      );
      expect(tester.getRect(find.text('PM')).left, closeTo(16 + 158, 0.5));
      final am = tester.getRect(find.text('AM'));
      expect(
        am.center.dy,
        closeTo(tester.getRect(find.text('41').last).center.dy, 1),
      );
    });

    testWidgets('right to left the AM/PM wheel swaps sides and hours stay '
        'left of minutes, as UIKit lays them out', (tester) async {
      await open(tester, direction: TextDirection.rtl);
      // UIKit's labels right to left on the iOS 27.2 simulator
      // (en_US@hours=h12), the platter mirrored to 154: AM and PM within
      // 1.3 points of their mirror on the left, hours and minutes both 70
      // points right.
      const platter = 402.0 - 16 - 232;
      expect(
        tester.getRect(find.text('PM')).right,
        closeTo(platter + 232 - 158, 0.5),
      );
      expect(
        tester.getRect(find.text('8').last).right,
        closeTo(platter + 51.33 + 70, 0.5),
      );
      expect(
        tester.getRect(find.text('42').last).center.dx,
        closeTo(platter + 110.67 + 70, 0.5),
      );
      expect(
        tester.getRect(find.text('AM')).right,
        lessThan(tester.getRect(find.text('7').last).left),
      );
    });

    testWidgets('the hour wheel turns AM into PM between 11 and 12', (
      tester,
    ) async {
      final changes = await open(tester);
      final hour = tester.getCenter(find.text('7').last);
      await tester.timedDragFrom(
        hour,
        const Offset(0, -5 * 32.4),
        const Duration(seconds: 1),
      );
      await settlePicker(tester);
      expect(changes.last, DateTime(2026, 10, 3, 12, 41));
      expect(find.text('12:41 PM'), findsOneWidget);
      await tester.timedDragFrom(
        hour,
        const Offset(0, 3 * 32.4),
        const Duration(seconds: 1),
      );
      await settlePicker(tester);
      expect(changes.last, DateTime(2026, 10, 3, 9, 41));
      expect(find.text('9:41 AM'), findsOneWidget);
    });

    testWidgets('the AM/PM wheel moves twelve hours', (tester) async {
      final changes = await open(tester);
      await tester.timedDragFrom(
        tester.getCenter(find.text('AM')),
        const Offset(0, -32.4),
        const Duration(milliseconds: 600),
      );
      await settlePicker(tester);
      expect(changes.last, DateTime(2026, 10, 3, 19, 41));
    });
  });

  group('GlassTimePicker turned by a finger', () {
    Future<List<DateTime>> pumpTime(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final changes = <DateTime>[];
      var value = DateTime(2026, 10, 3, 9, 41);
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _App(
            home: Center(
              child: GlassTimePicker(
                value: value,
                use24HourFormat: false,
                onChanged: (next) {
                  changes.add(next);
                  setState(() => value = next);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return changes;
    }

    testWidgets('a full lap of the hour wheel reports once, the day period '
        'turned', (tester) async {
      final changes = await pumpTime(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('9').last),
      );
      for (var i = 0; i < 24; i++) {
        await gesture.moveBy(const Offset(0, -32.4 / 2));
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await settlePicker(tester);
      expect(changes, [DateTime(2026, 10, 3, 21, 41)]);
    });

    testWidgets('a turn that comes back to its hour reports nothing', (
      tester,
    ) async {
      final changes = await pumpTime(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('9').last),
      );
      for (final dy in [-32.4, -32.4, 32.4, 32.4]) {
        await gesture.moveBy(Offset(0, dy));
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await settlePicker(tester);
      expect(changes, isEmpty);
    });
  });

  group('GlassTimePicker with a value the app sets', () {
    testWidgets('an hour across noon jumps the AM/PM wheel', (tester) async {
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Widget picker(DateTime value) => _App(
        home: Center(
          child: GlassTimePicker(
            value: value,
            use24HourFormat: false,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpWidget(picker(DateTime(2026, 10, 3, 9, 41)));
      await tester.pump();
      FixedExtentScrollController meridiem() =>
          tester
                  .widgetList<ListWheelScrollView>(
                    find.byType(ListWheelScrollView),
                  )
                  .last
                  .controller!
              as FixedExtentScrollController;
      expect(meridiem().selectedItem, 0);
      await tester.pumpWidget(picker(DateTime(2026, 10, 3, 21, 41)));
      expect(meridiem().selectedItem, 1);
    });
  });

  testWidgets('the time wheels turn back to the value an app keeps when the '
      'time they show is out of bounds', (tester) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final time = ValueNotifier(DateTime(2026, 10, 3, 15));
    addTearDown(time.dispose);
    final asked = <DateTime>[];
    await tester.pumpWidget(
      _App(
        home: Center(
          child: ValueListenableBuilder(
            valueListenable: time,
            builder: (context, value, _) => GlassTimePicker(
              value: value,
              minimumDate: DateTime(2026, 10, 3, 15),
              use24HourFormat: true,
              onChanged: (next) {
                asked.add(next);
                time.value = next;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    int hour() =>
        (tester
                    .widgetList<ListWheelScrollView>(
                      find.byType(ListWheelScrollView),
                    )
                    .first
                    .controller!
                as FixedExtentScrollController)
            .selectedItem %
        24;
    expect(hour(), 15);
    await tester.drag(
      find.byType(ListWheelScrollView).first,
      const Offset(0, 70),
      touchSlopY: 0,
    );
    await settlePicker(tester);
    expect(asked, [time.value]);
    expect(hour(), 15);
  });

  group('GlassDatePicker month and year wheels', () {
    Future<List<DateTime>> open(
      WidgetTester tester, {
      DateTime? start,
      DateTime? maximumDate,
      TextDirection direction = TextDirection.ltr,
    }) async {
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final changes = <DateTime>[];
      var value = start ?? DateTime(2026, 10, 3, 7, 41);
      await tester.pumpWidget(
        _App(
          builder: (BuildContext context, Widget? child) =>
              Directionality(textDirection: direction, child: child!),
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => Align(
              alignment: const Alignment(0, -0.3135),
              child: GlassCompactDatePicker(
                value: value,
                today: DateTime(2026, 10, 3),
                maximumDate: maximumDate,
                onChanged: (DateTime v) {
                  changes.add(v);
                  setState(() => value = v);
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(GlassCompactDatePicker));
      await settlePicker(tester);
      return changes;
    }

    Finder title(String text) => find.descendant(
      of: find.bySemanticsLabel(RegExp('year picker')),
      matching: find.text(text),
    );

    testWidgets('a tap on the month title shows the wheels', (tester) async {
      final changes = await open(tester);
      expect(find.byType(ListWheelScrollView), findsNothing);
      await tester.tap(find.text('October 2026'));
      await tester.pump();
      expect(find.byType(ListWheelScrollView), findsNWidgets(2));
      final accent = tester.widget<Text>(find.text('October 2026'));
      expect(accent.style?.color, _accent);
      await settlePicker(tester);
      expect(find.bySemanticsLabel('Hide year picker'), findsOneWidget);
      expect(find.text('October'), findsWidgets);
      expect(find.text('2026'), findsWidgets);
      // The day grid is hidden and does not take taps.
      await tester.tapAt(tester.getCenter(find.text('15')));
      await settlePicker(tester);
      expect(changes, isEmpty);
      // The chevron points down.
      final m = tester
          .renderObject(
            find
                .descendant(
                  of: find.bySemanticsLabel('Hide year picker'),
                  matching: find.byType(CustomPaint),
                )
                .first,
          )
          .getTransformTo(null);
      expect(
        math.atan2(m.entry(1, 0), m.entry(0, 0)),
        closeTo(math.pi / 2, 1e-6),
      );
      await tester.tap(find.text('October 2026'));
      await settlePicker(tester);
      expect(find.byType(ListWheelScrollView), findsNothing);
      expect(find.bySemanticsLabel('Show year picker'), findsOneWidget);
      final label = tester.widget<Text>(find.text('October 2026'));
      expect(label.style?.color, _black);
    });

    testWidgets("the change runs 0.25 s after UIKit's delay", (tester) async {
      await open(tester);
      await tester.tap(find.text('October 2026'));
      await tester.pump();
      double wheels() => tester
          .widgetList<MotionTransition>(
            find.ancestor(
              of: find.byType(ListWheelScrollView).first,
              matching: find.byType(MotionTransition),
            ),
          )
          .where((w) => w.opacity != null)
          .first
          .opacity!
          .value;
      await tester.pump(const Duration(milliseconds: 60));
      expect(wheels(), 0);
      await tester.pump(const Duration(milliseconds: 134));
      expect(wheels(), closeTo(0.5, 0.08));
      await tester.pump(const Duration(milliseconds: 150));
      expect(wheels(), 1);
    });

    testWidgets('the wheels sit where UIKit puts them', (tester) async {
      await open(tester);
      await tester.tap(find.text('October 2026'));
      await settlePicker(tester);
      // month-year.json, relative to the platter's top-left (16 points
      // from the side; its top from the title, centered 34.84 down): the
      // rows outside the band start their month 57.95 points in and center
      // their year 229.83 in, the selected row 184.84 down, its neighbours
      // 31.2 and 58.3 away. The band's larger copy is the same row
      // magnified about the month box's center, so its month starts at 54.
      const left = 16.0;
      final top = tester.getRect(find.text('October 2026')).center.dy - 34.84;
      final october = tester.getRect(find.text('October').last);
      expect(october.left, closeTo(left + 57.95, 0.6));
      expect(october.center.dy, closeTo(top + 184.84, 0.6));
      final year = tester.getRect(find.text('2026').last);
      expect(year.center.dx, closeTo(left + 229.83, 0.6));
      final november = tester.getRect(find.text('November').last);
      expect(november.left, closeTo(left + 57.95, 0.6));
      expect(november.center.dy - october.center.dy, closeTo(31.2, 0.8));
      final august = tester.getRect(find.text('August').last);
      expect(august.center.dy - october.center.dy, closeTo(-58.3, 0.8));
    });

    testWidgets('a turned wheel moves the shown month and the value', (
      tester,
    ) async {
      final changes = await open(tester);
      await tester.tap(find.text('October 2026'));
      // The wheels fade in after UIKit's delay, which the clock waits
      // out on a timer that pumpAndSettle alone does not reach.
      await tester.pump();
      await settlePicker(tester);
      await tester.timedDrag(
        find.text('October').last,
        const Offset(0, -50),
        const Duration(milliseconds: 800),
      );
      await settlePicker(tester);
      expect(changes.last, DateTime(2026, 11, 3, 7, 41));
      expect(title('November 2026'), findsOneWidget);
      await tester.timedDrag(
        find.text('2026').last,
        const Offset(0, 50),
        const Duration(milliseconds: 800),
      );
      await settlePicker(tester);
      expect(changes.last, DateTime(2025, 11, 3, 7, 41));
      await tester.tap(find.text('November 2025'));
      await settlePicker(tester);
      expect(find.byType(ListWheelScrollView), findsNothing);
      expect(find.text('Nov 3, 2025'), findsOneWidget);
    });

    testWidgets('the bounds do not limit the wheels; a month past them turns '
        'the wheels back', (tester) async {
      await open(tester, maximumDate: DateTime(2026, 10, 20));
      await tester.tap(find.text('October 2026'));
      await tester.pump();
      await settlePicker(tester);
      expect(find.text('2027'), findsWidgets);
      FixedExtentScrollController month() =>
          tester
                  .widgetList<ListWheelScrollView>(
                    find.byType(ListWheelScrollView),
                  )
                  .first
                  .controller!
              as FixedExtentScrollController;
      final october = month().selectedItem;
      await tester.timedDrag(
        find.text('October').last,
        const Offset(0, -50),
        const Duration(milliseconds: 800),
      );
      await settlePicker(tester);
      expect(month().selectedItem, october);
      expect(title('October 2026'), findsOneWidget);
    });

    testWidgets('the 31st turned to November is the 30th', (tester) async {
      final changes = await open(tester, start: DateTime(2026, 10, 31, 8, 41));
      await tester.tap(find.text('October 2026'));
      // The wheels fade in after UIKit's delay, which the clock waits
      // out on a timer that pumpAndSettle alone does not reach.
      await tester.pump();
      await settlePicker(tester);
      await tester.timedDrag(
        find.text('October').last,
        const Offset(0, -50),
        const Duration(milliseconds: 800),
      );
      await settlePicker(tester);
      expect(changes.last, DateTime(2026, 11, 30, 8, 41));
      await tester.timedDrag(
        find.text('November').last,
        const Offset(0, 50),
        const Duration(milliseconds: 800),
      );
      await settlePicker(tester);
      expect(changes.last, DateTime(2026, 10, 30, 8, 41));
    });

    testWidgets('the wheels open on the shown month', (tester) async {
      final changes = await open(tester);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await settlePicker(tester);
      await tester.tap(find.text('November 2026'));
      // The wheels fade in after UIKit's delay, which the clock waits
      // out on a timer that pumpAndSettle alone does not reach.
      await tester.pump();
      await settlePicker(tester);
      expect(changes, isEmpty);
      final november = tester.getRect(find.text('November').last);
      final band = tester.getRect(find.text('2026').last);
      expect(november.center.dy, closeTo(band.center.dy, 0.5));
      await tester.timedDrag(
        find.text('November').last,
        const Offset(0, -50),
        const Duration(milliseconds: 800),
      );
      await settlePicker(tester);
      expect(changes, [DateTime(2026, 12, 3, 7, 41)]);
    });

    testWidgets('a second tap turns the change around', (tester) async {
      await open(tester);
      await tester.tap(find.text('October 2026'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('October 2026'));
      await tester.pump();
      await settlePicker(tester);
      expect(find.byType(ListWheelScrollView), findsNothing);
      expect(find.bySemanticsLabel('Show year picker'), findsOneWidget);
    });

    testWidgets('screen readers adjust the month and the year', (tester) async {
      final semantics = tester.ensureSemantics();
      final changes = await open(tester);
      await tester.tap(find.text('October 2026'));
      // The wheels fade in after UIKit's delay, which the clock waits
      // out on a timer that pumpAndSettle alone does not reach.
      await tester.pump();
      await settlePicker(tester);
      final month = find.bySemanticsLabel('Month');
      expect(tester.getSemantics(month).value, 'October');
      tester.semantics.increase(find.semantics.byLabel('Month'));
      await settlePicker(tester);
      expect(changes.last, DateTime(2026, 11, 3, 7, 41));
      final year = find.bySemanticsLabel('Year');
      expect(tester.getSemantics(year).value, '2026');
      tester.semantics.decrease(find.semantics.byLabel('Year'));
      await settlePicker(tester);
      expect(changes.last, DateTime(2025, 11, 3, 7, 41));
      semantics.dispose();
    });

    testWidgets('a six-week month keeps the platter and packs its rows', (
      tester,
    ) async {
      await open(tester, start: DateTime(2026, 8, 15, 7, 41));
      // August 2026 on an iPhone 16 Pro: the platter stays 320 x 332, the
      // six rows 38 apart, the chosen day's disc 38 across.
      final one = tester.getCenter(find.text('1'));
      final eight = tester.getCenter(find.text('8'));
      expect(eight.dy - one.dy, closeTo(38, 0.01));
      expect(_dayCell(tester, '15', 'disc'), 38);
      final top = tester.getRect(find.text('August 2026')).center.dy - 34.84;
      expect(tester.getCenter(find.text('1')).dy, closeTo(top + 105.34, 0.6));
      expect(tester.getCenter(find.text('31')).dy, closeTo(top + 295.34, 0.6));
    });
  });

  group('RawGlassDatePicker', () {
    Future<List<DateTime>> pump(
      WidgetTester tester, {
      TextDirection direction = TextDirection.ltr,
      DateTime? value,
      FocusNode? focusNode,
    }) async {
      final picked = <DateTime>[];
      var current = value ?? DateTime(2026, 10, 3, 9, 41);
      await tester.pumpWidget(
        _App(
          builder: (BuildContext context, Widget? child) =>
              Directionality(textDirection: direction, child: child!),
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => Center(
              child: RawGlassDatePicker(
                value: current,
                today: DateTime(2026, 10, 3),
                focusNode: focusNode,
                onChanged: (DateTime v) {
                  picked.add(v);
                  setState(() => current = v);
                },
                dayBuilder: (context, day) => SizedBox.fromSize(
                  size: day.size,
                  child: Center(child: Text('${day.date.day}')),
                ),
                titleBuilder: (context, title) => Text(title.text),
                arrowBuilder: (context, arrow) =>
                    Center(child: Text(arrow.next ? '>' : '<')),
                weekdayBuilder: (context, weekday) => Text(weekday.label),
                monthYearBuilder: (context, details) => const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return picked;
    }

    testWidgets('the outer columns keep 44-point targets', (tester) async {
      final handle = tester.ensureSemantics();
      final picked = await pump(tester);
      // October 2026 in weeks from Sunday: the 4th opens a row, the 3rd
      // closes one.
      for (final (day, edge) in [('4', -0.5), ('3', 0.5)]) {
        final node = tester.getSemantics(find.text(day));
        final rect = switch (node.transform) {
          final transform? => MatrixUtils.transformRect(transform, node.rect),
          null => node.rect,
        };
        expect(rect.width, greaterThanOrEqualTo(44 - 0.01), reason: day);
        final cell = tester.getRect(
          find
              .ancestor(of: find.text(day), matching: find.byType(SizedBox))
              .first,
        );
        await tester.tapAt(
          (edge < 0 ? cell.centerLeft : cell.centerRight) + Offset(edge, 0),
        );
        await tester.pumpAndSettle();
        expect(picked.last.day, int.parse(day));
      }
      handle.dispose();
    });

    String? focusedLabel(WidgetTester tester) {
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

    testWidgets('an arrow that turns the month takes the focus along', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      // Weeks from Sunday: October 2026 ends on a Saturday, November 2026
      // starts on a Sunday.
      for (final (direction, month, start, key, lands) in [
        (TextDirection.ltr, 10, 31, LogicalKeyboardKey.arrowDown, 'November 7'),
        (TextDirection.ltr, 10, 3, LogicalKeyboardKey.arrowUp, 'September 26'),
        (
          TextDirection.ltr,
          10,
          31,
          LogicalKeyboardKey.arrowRight,
          'November 1',
        ),
        (TextDirection.ltr, 11, 1, LogicalKeyboardKey.arrowLeft, 'October 31'),
        (TextDirection.rtl, 10, 31, LogicalKeyboardKey.arrowLeft, 'November 1'),
        (TextDirection.rtl, 11, 1, LogicalKeyboardKey.arrowRight, 'October 31'),
        (TextDirection.rtl, 10, 31, LogicalKeyboardKey.arrowDown, 'November 7'),
      ]) {
        final node = FocusNode();
        await tester.pumpWidget(const SizedBox());
        final picked = await pump(
          tester,
          direction: direction,
          value: DateTime(2026, month, start, 9, 41),
          focusNode: node,
        );
        node.requestFocus();
        await tester.pumpAndSettle();
        expect(focusedLabel(tester), contains(' $start, 2026'));
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(
          focusedLabel(tester),
          contains('$lands, 2026'),
          reason: '$direction $key',
        );
        expect(picked, isEmpty);
        await tester.pumpWidget(const SizedBox());
        node.dispose();
      }
      handle.dispose();
    });
  });

  group('GlassCompactDatePicker in a narrow box', () {
    Future<void> pumpIn(
      WidgetTester tester,
      double? width, {
      GlassDatePickerMode mode = GlassDatePickerMode.dateAndTime,
      double textScale = 1,
    }) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: _App(
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GlassCompactDatePicker(
                    value: DateTime(2026, 10, 3, 9, 41),
                    mode: mode,
                    use24HourFormat: true,
                    today: DateTime(2026, 10, 3),
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Rect label(WidgetTester tester, String text) => tester.getRect(
      find
          .ancestor(of: find.text(text), matching: find.byType(Container))
          .first,
    );

    testWidgets('a date alone is its line and 7 points above and below; '
        'with the time both labels are 36 tall, 4 apart', (tester) async {
      await pumpIn(tester, null, mode: GlassDatePickerMode.date);
      expect(label(tester, 'Oct 3, 2026').height, closeTo(34.33, 0.01));
      await pumpIn(tester, null);
      final date = label(tester, 'Oct 3, 2026');
      final time = label(tester, '09:41');
      expect(date.height, 36);
      expect(time.height, 36);
      expect(time.left - date.right, closeTo(4, 0.01));
      expect(time.top, date.top);
    });

    testWidgets('at AX3 the labels grow with their 40-point text, and the '
        'time wraps under the date, 4 below, at its trailing side', (
      tester,
    ) async {
      await pumpIn(tester, 600, textScale: 40 / 17);
      final date = label(tester, 'Oct 3, 2026');
      final time = label(tester, '09:41');
      expect(date.height, closeTo(62, 0.5));
      expect(time.height, date.height);
      expect(time.top - date.bottom, closeTo(4, 0.01));
      expect(time.right, closeTo(date.right, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('both labels stay on one line in a list row and in a box '
        'that sizes them by their intrinsic width', (tester) async {
      Widget picker() => GlassCompactDatePicker(
        value: DateTime(2026, 10, 3, 9, 41),
        mode: GlassDatePickerMode.dateAndTime,
        use24HourFormat: true,
        today: DateTime(2026, 10, 3),
        onChanged: (_) {},
      );
      for (final host in [
        Align(
          alignment: Alignment.topLeft,
          child: IntrinsicWidth(child: picker()),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Starts'),
                accessories: [GlassListAccessory.custom(picker())],
              ),
            ],
          ),
        ),
      ]) {
        await tester.pumpWidget(_App(home: host));
        await tester.pumpAndSettle();
        final date = label(tester, 'Oct 3, 2026');
        final time = label(tester, '09:41');
        expect(time.top, date.top);
        expect(time.left - date.right, closeTo(4, 0.01));
      }
    });

    testWidgets('a label that does not fit alone is cut short at its end, '
        'never drawn smaller, as iOS 27.2 does', (tester) async {
      await pumpIn(tester, null, mode: GlassDatePickerMode.date);
      final natural = tester.getSize(find.text('Oct 3, 2026')).height;
      await pumpIn(tester, 60, mode: GlassDatePickerMode.date);
      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.text('10/3/2026'));
      expect(text.overflow, TextOverflow.ellipsis);
      expect(find.text('10/3/2026').hitTestable(), findsOneWidget);
      expect(find.byType(FittedBox), findsNothing);
      expect(label(tester, '10/3/2026').right, lessThanOrEqualTo(60));
      expect(tester.getSize(find.text('10/3/2026')).height, natural);
      await pumpIn(tester, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('beside the time, a date that does not fit shows its numeric '
        'form, then is cut at its end, and the time never wraps under it '
        '(iOS 27.2 simulator: "Nov 14, 2026", then "14/11/2026", then cut)', (
      tester,
    ) async {
      await pumpIn(tester, null);
      final medium = label(tester, 'Oct 3, 2026').width;
      final time = label(tester, '09:41').width;
      expect(find.text('Oct 3, 2026').hitTestable(), findsOneWidget);

      Future<(Rect, Rect)> row(double width) async {
        await pumpIn(tester, width);
        expect(tester.takeException(), isNull);
        final date = label(tester, '10/3/2026');
        final clock = label(tester, '09:41');
        expect(clock.top, date.top, reason: 'one row at $width');
        expect(clock.left - date.right, closeTo(4, 0.01));
        expect(clock.width, time);
        return (date, clock);
      }

      await pumpIn(tester, time + 4 + medium);
      expect(find.text('Oct 3, 2026').hitTestable(), findsOneWidget);

      final (numeric, _) = await row(time + 4 + medium - 1);
      expect(find.text('Oct 3, 2026').hitTestable(), findsNothing);
      expect(find.text('10/3/2026').hitTestable(), findsOneWidget);
      expect(numeric.width, lessThan(medium - 1));
      final whole = tester.getSize(find.text('10/3/2026')).width;

      final (cut, clock) = await row(time + 4 + 40);
      expect(find.text('10/3/2026').hitTestable(), findsOneWidget);
      expect(cut.width, closeTo(40, 0.01));
      expect(tester.getSize(find.text('10/3/2026')).width, lessThan(whole));
      expect(clock.right, closeTo(time + 4 + 40, 0.01));
    });
  });

  testWidgets('a compact time between two multiples shows floored, or as it '
      'is with roundsToMinuteInterval false', (tester) async {
    Future<void> show({required bool rounds}) => tester.pumpWidget(
      _App(
        key: ValueKey(rounds),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
        home: Center(
          child: GlassCompactDatePicker(
            value: DateTime(2026, 11, 27, 12, 7),
            mode: GlassDatePickerMode.time,
            minuteInterval: 15,
            roundsToMinuteInterval: rounds,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await show(rounds: true);
    expect(find.text('12:00'), findsOneWidget);
    await show(rounds: false);
    expect(find.text('12:07'), findsOneWidget);
  });

  group('GlassCompactDatePicker controllers', () {
    Widget picker({
      FocusNode? focusNode,
      WidgetStatesController? statesController,
      bool autofocus = false,
      bool enabled = true,
    }) => _App(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
      home: Center(
        child: GlassCompactDatePicker(
          value: DateTime(2026, 10, 3, 9, 41),
          mode: GlassDatePickerMode.dateAndTime,
          focusNode: focusNode,
          autofocus: autofocus,
          statesController: statesController,
          onChanged: enabled ? (_) {} : null,
        ),
      ),
    );
    final time = find.text('09:41');
    final date = find.textContaining('2026').first;

    void traditionalFocus() {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
    }

    testWidgets("its focus node is the labels' group: focusing it focuses "
        'the date, and it has focus while Tab walks to the time; its states '
        'show focused meanwhile', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final states = WidgetStatesController({WidgetState.error});
      addTearDown(states.dispose);
      await tester.pumpWidget(
        picker(focusNode: focus, statesController: states),
      );
      expect(states.value, {WidgetState.error});
      traditionalFocus();
      focus.requestFocus();
      await tester.pump();
      final first = FocusManager.instance.primaryFocus;
      expect(first, isNot(focus));
      expect(focus.hasFocus, isTrue);
      expect(states.value, {WidgetState.error, WidgetState.focused});
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, isNot(first));
      expect(focus.hasFocus, isTrue);
      expect(states.value, {WidgetState.error, WidgetState.focused});
      focus.unfocus();
      await tester.pump();
      expect(focus.hasFocus, isFalse);
      expect(states.value, {WidgetState.error});
    });

    testWidgets('autofocus focuses the date', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(picker(focusNode: focus, autofocus: true));
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      expect(focus.hasPrimaryFocus, isFalse);
    });

    testWidgets('its states show pressed while a finger holds either label, '
        'hovered under a mouse, and disabled without onChanged', (
      tester,
    ) async {
      final states = WidgetStatesController({WidgetState.error});
      addTearDown(states.dispose);
      await tester.pumpWidget(picker(statesController: states));
      for (final label in [date, time]) {
        final finger = await tester.startGesture(tester.getCenter(label));
        await tester.pump();
        expect(states.value, {WidgetState.error, WidgetState.pressed});
        await finger.cancel();
        await tester.pump();
        expect(states.value, {WidgetState.error});
      }
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(time));
      await tester.pump();
      expect(states.value, {WidgetState.error, WidgetState.hovered});
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      expect(states.value, {WidgetState.error});
      await tester.pumpWidget(
        picker(statesController: states, enabled: false),
      );
      expect(states.value, {WidgetState.error, WidgetState.disabled});
    });

    testWidgets('a states controller the app disposes as it swaps it out '
        'is not written again', (tester) async {
      final first = WidgetStatesController();
      final second = WidgetStatesController();
      addTearDown(second.dispose);
      await tester.pumpWidget(picker(statesController: first));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(date));
      await tester.pump();
      expect(first.value, {WidgetState.hovered});
      first.dispose();
      await tester.pumpWidget(picker(statesController: second));
      expect(tester.takeException(), isNull);
      expect(second.value, {WidgetState.hovered});
    });

    testWidgets('a swapped states controller shows the states at once and '
        'the old one is left as it was; a swapped focus node '
        'focuses the date', (tester) async {
      final first = WidgetStatesController({WidgetState.selected});
      addTearDown(first.dispose);
      final second = WidgetStatesController();
      addTearDown(second.dispose);
      final firstFocus = FocusNode();
      addTearDown(firstFocus.dispose);
      final secondFocus = FocusNode();
      addTearDown(secondFocus.dispose);
      await tester.pumpWidget(
        picker(focusNode: firstFocus, statesController: first),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(date));
      await tester.pump();
      expect(first.value, {WidgetState.selected, WidgetState.hovered});
      await tester.pumpWidget(
        picker(focusNode: secondFocus, statesController: second),
      );
      expect(first.value, {WidgetState.selected, WidgetState.hovered});
      expect(second.value, {WidgetState.hovered});
      traditionalFocus();
      secondFocus.requestFocus();
      await tester.pump();
      expect(secondFocus.hasFocus, isTrue);
      expect(secondFocus.hasPrimaryFocus, isFalse);
      expect(firstFocus.hasFocus, isFalse);
      expect(second.value, {WidgetState.hovered, WidgetState.focused});
    });
  });

  group('a calendar whose bounds change', () {
    Widget calendar({
      required DateTime value,
      DateTime? minimum,
      DateTime? maximum,
      ValueChanged<DateTime>? onChanged,
    }) => _App(
      home: Center(
        child: GlassDatePicker(
          value: value,
          minimumDate: minimum,
          maximumDate: maximum,
          onChanged: onChanged ?? (_) {},
        ),
      ),
    );

    testWidgets('turns to the month of its value when its own is no longer '
        'offered', (tester) async {
      await tester.pumpWidget(calendar(value: DateTime(2026, 1, 20)));
      expect(find.text('January 2026'), findsOneWidget);
      final march = DateTime(2026, 3, 10);
      await tester.pumpWidget(calendar(value: march, minimum: march));
      await tester.settleMotion();
      expect(find.text('March 2026'), findsOneWidget);
      final november = DateTime(2025, 11, 5);
      await tester.pumpWidget(calendar(value: march, maximum: november));
      await tester.settleMotion();
      expect(find.text('November 2025'), findsOneWidget);
    });

    testWidgets('hands over a time inside them on the day they cut', (
      tester,
    ) async {
      final picked = <DateTime>[];
      final minimum = DateTime(2026, 1, 8, 15);
      await tester.pumpWidget(
        calendar(
          value: DateTime(2026, 1, 20, 10),
          minimum: minimum,
          onChanged: picked.add,
        ),
      );
      await tester.tap(find.text('8'));
      await tester.tap(find.text('9'));
      expect(picked, [minimum, DateTime(2026, 1, 9, 10)]);
    });
  });
}

class const _MondayFirst() extends DefaultGlassLocalizations {
  static const delegate = _MondayFirstDelegate();

  @override
  int get firstDayOfWeek => DateTime.monday;
}

class const _MondayFirstDelegate()
    extends LocalizationsDelegate<GlassLocalizations> {
  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<GlassLocalizations> load(Locale locale) =>
      SynchronousFuture(const _MondayFirst());

  @override
  bool shouldReload(_MondayFirstDelegate old) => false;
}
