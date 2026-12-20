import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The test font is wider than San Francisco: at 411 points a date-and-time
// picker wants more than the whole row, as a device's does at large text.
Widget _host(Widget row, {GlassAccessibilitySetting? setting}) {
  final Widget box = Align(
    alignment: Alignment.topCenter,
    child: SizedBox(
      width: 411,
      child: GlassListSection(children: [row]),
    ),
  );
  return MediaQuery(
    data: const MediaQueryData(devicePixelRatio: 2.625),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: GlassTestScope(child: setting?.wrap(box) ?? box),
    ),
  );
}

GlassListRow _dinner({Widget? leading}) => GlassListRow(
  leading: leading,
  title: const Text('Dinner'),
  accessories: [
    GlassListAccessory.custom(
      GlassCompactDatePicker(
        value: DateTime(2026, 12, 15, 19, 30),
        mode: GlassDatePickerMode.dateAndTime,
        onChanged: (_) {},
      ),
    ),
  ],
);

void _expectInside(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final row = tester.getRect(find.byType(GlassListRow));
  final picker = tester.getRect(find.byType(GlassCompactDatePicker));
  expect(picker.left, greaterThanOrEqualTo(row.left));
  expect(picker.right, lessThanOrEqualTo(row.right));
  final title = tester.getRect(find.text('Dinner'));
  expect(title.left, greaterThanOrEqualTo(row.left));
  expect(title.right, lessThanOrEqualTo(picker.left));
}

void main() {
  testWidgets('an accessory wider than the row narrows to the room the '
      'title leaves it, and the title keeps its line', (tester) async {
    await tester.pumpWidget(
      _host(const GlassListRow(title: Text('Dinner'))),
    );
    final line = tester.getSize(find.text('Dinner'));

    for (final leading in [
      null,
      const SizedBox.square(dimension: 10),
      const SizedBox.square(dimension: 29),
    ]) {
      await tester.pumpWidget(_host(_dinner(leading: leading)));
      _expectInside(tester);
      expect(tester.getSize(find.text('Dinner')), line);
    }
  });

  testWidgets('at AX5 with Bold Text, right to left, the stacked picker '
      'stays inside the row', (tester) async {
    final setting = GlassAccessibilitySettings.all.last;
    expect(
      setting.textScale,
      GlassAccessibilitySettings.textSizes.last.textScale,
    );
    await tester.pumpWidget(_host(_dinner(), setting: setting));
    expect(tester.takeException(), isNull);
    final context = tester.element(find.byType(GlassCompactDatePicker));
    expect(
      MediaQuery.textScalerOf(context),
      TextScaler.linear(setting.textScale),
    );
    expect(Directionality.of(context), TextDirection.rtl);
    final row = tester.getRect(find.byType(GlassListRow));
    final picker = tester.getRect(find.byType(GlassCompactDatePicker));
    final title = tester.getRect(find.text('Dinner'));
    expect(picker.left, greaterThanOrEqualTo(row.left));
    expect(title.right, lessThanOrEqualTo(row.right));
    expect(title.left, greaterThanOrEqualTo(picker.right));
  });
}
