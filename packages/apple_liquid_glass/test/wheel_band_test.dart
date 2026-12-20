import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child,
  Brightness brightness, {
  List<GlassStyle<Object>> styles = const [],
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassTestScope(
    theme: GlassThemeData(styles: styles),
    traits: GlassTraitsOverrideData(brightness: brightness),
    child: child!,
  ),
  home: Center(child: child),
);

// The colour of the band of the one wheel frame under [of].
Color _band(WidgetTester tester, Finder of) {
  final frame = find.descendant(
    of: of,
    matching: find.byType(GlassWheelFrame),
  );
  expect(frame, findsOneWidget);
  return GlassDynamicColor.resolve(
    tester.widget<GlassWheelFrame>(frame).bandColor,
    tester.element(frame),
  );
}

// The colour of the text of the first row titled [title].
Color? _row(WidgetTester tester, String title) =>
    tester.widget<Text>(find.text(title).first).style?.color;

// The colour of the one capsule a compact picker's label draws.
Color _capsule(WidgetTester tester, Finder of) {
  final colors = [
    for (final box in tester.widgetList<DecoratedBox>(
      find.descendant(of: of, matching: find.byType(DecoratedBox)),
    ))
      if (box.decoration case ShapeDecoration(
        shape: StadiumBorder(),
        :final color?,
      ))
        color,
  ];
  expect(colors, hasLength(1));
  return colors.single;
}

final _wheels = <String, Widget>{
  'GlassPicker': GlassPicker(
    columns: [
      GlassPickerColumn(
        titles: const ['A', 'B', 'C'],
        value: 1,
        onChanged: (_) {},
      ),
    ],
  ),
  'GlassTimePicker': GlassTimePicker(
    value: DateTime(2026, 10, 3, 9, 41),
    onChanged: (_) {},
  ),
  'GlassCountDownPicker': GlassCountDownPicker(
    value: const Duration(hours: 1, minutes: 30),
    onChanged: (_) {},
  ),
  'GlassMonthYearPicker': GlassMonthYearPicker(
    value: DateTime(2026, 10),
    onChanged: (_) {},
  ),
};

void main() {
  // Picker passport, "Wheel geometry", and date picker passport, "Spec - month
  // and year wheels": the band is quaternary system fill, 0x14747480 light and
  // 0x2E767680 dark.
  for (final MapEntry(key: name, value: picker) in _wheels.entries) {
    for (final (brightness, band) in [
      (Brightness.light, const Color(0x14747480)),
      (Brightness.dark, const Color(0x2E767680)),
    ]) {
      testWidgets('$name draws its band in quaternary system fill, '
          '${brightness.name}', (tester) async {
        await tester.pumpWidget(_app(picker, brightness));
        expect(_band(tester, find.byWidget(picker)), isSameColorAs(band));
      });
    }
  }

  // Date picker passport, "Spec - compact labels": the label's capsule is
  // tertiary system fill.
  for (final (brightness, fill) in [
    (Brightness.light, const Color(0x1F767680)),
    (Brightness.dark, const Color(0x3D767680)),
  ]) {
    testWidgets('a compact date picker draws its label in tertiary system '
        'fill, ${brightness.name}', (tester) async {
      await tester.pumpWidget(
        _app(
          GlassCompactDatePicker(
            value: DateTime(2026, 10, 3, 9, 41),
            onChanged: (_) {},
          ),
          brightness,
        ),
      );
      expect(
        _capsule(tester, find.byType(GlassCompactDatePicker)),
        isSameColorAs(fill),
      );
    });
  }

  const themed = Color(0xFF00AA00);
  const own = Color(0xFFAA0000);
  final dateWheels = <String, (Widget Function(GlassDatePickerStyle?), String)>{
    'GlassTimePicker': (
      (style) => GlassTimePicker(
        value: DateTime(2026, 10, 3, 9, 41),
        use24HourFormat: true,
        style: style,
        onChanged: (_) {},
      ),
      '41',
    ),
    'GlassCountDownPicker': (
      (style) => GlassCountDownPicker(
        value: const Duration(hours: 1, minutes: 30),
        style: style,
        onChanged: (_) {},
      ),
      '30',
    ),
    'GlassMonthYearPicker': (
      (style) => GlassMonthYearPicker(
        value: DateTime(2026, 10),
        style: style,
        onChanged: (_) {},
      ),
      '2026',
    ),
  };

  for (final MapEntry(key: name, value: (build, title)) in dateWheels.entries) {
    testWidgets("the theme's GlassPickerStyle reaches $name's wheels", (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          build(null),
          Brightness.light,
          styles: const [
            GlassPickerStyle(
              bandColor: themed,
              textStyle: TextStyle(color: themed),
            ),
          ],
        ),
      );
      expect(_band(tester, find.byType(WidgetsApp)), isSameColorAs(themed));
      expect(_row(tester, title), isSameColorAs(themed));
    });

    testWidgets("$name's own wheels merge over the theme's date picker "
        "wheels, over the theme's picker style", (tester) async {
      const style = GlassDatePickerStyle(
        wheels: GlassPickerStyle(bandColor: own),
      );
      await tester.pumpWidget(
        _app(
          build(style),
          Brightness.light,
          styles: const [
            GlassPickerStyle(
              bandColor: themed,
              textStyle: TextStyle(color: themed),
            ),
            GlassDatePickerStyle(
              wheels: GlassPickerStyle(
                bandColor: Color(0xFF0000AA),
                textStyle: TextStyle(color: Color(0xFF0000AA)),
              ),
            ),
          ],
        ),
      );
      expect(_band(tester, find.byType(WidgetsApp)), isSameColorAs(own));
      expect(_row(tester, title), isSameColorAs(const Color(0xFF0000AA)));
    });

    testWidgets("$name's labelColor does not reach its wheels' rows", (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          build(const GlassDatePickerStyle(labelColor: own)),
          Brightness.light,
        ),
      );
      expect(_row(tester, title), isSameColorAs(const Color(0xFF000000)));
    });
  }

  test("a date picker style's wheels lerp as a style, and a null end jumps "
      'at the middle', () {
    const a = GlassDatePickerStyle(
      wheels: GlassPickerStyle(bandColor: Color(0xFF000000)),
    );
    const b = GlassDatePickerStyle(
      wheels: GlassPickerStyle(bandColor: Color(0xFF0000FF)),
    );
    expect(
      a.lerp(b, 0.5).wheels?.bandColor,
      isSameColorAs(const Color(0xFF000080)),
    );
    const none = GlassDatePickerStyle();
    expect(a.lerp(none, 0.4).wheels, a.wheels);
    expect(a.lerp(none, 0.6).wheels, isNull);
  });
}
