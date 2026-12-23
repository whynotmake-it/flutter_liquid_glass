import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: const MediaQueryData(),
    child: GlassTestScope(
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 370, child: child),
      ),
    ),
  ),
);

const _sizes = [
  'Zero',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
  'Eleven',
];

void main() {
  testWidgets('a 370 point picker is 216 tall, its band 352 x 34 at 9, 91, '
      'and its rows sit on the cylinder around it', (tester) async {
    await tester.pumpWidget(
      _app(
        GlassPicker(
          columns: [
            GlassPickerColumn(titles: _sizes, value: 4, onChanged: (_) {}),
          ],
        ),
      ),
    );
    expect(tester.getSize(find.byType(GlassPicker)), const Size(370, 216));
    expect(
      find.byType(GlassWheelFrame),
      paints..something((method, arguments) {
        if (method != #drawRSuperellipse) return false;
        final band = arguments[0] as RSuperellipse;
        return band.outerRect == const Rect.fromLTWH(9, 91, 352, 34) &&
            band.tlRadiusX >= 17;
      }),
    );
    final middle = tester.getCenter(find.text('Four')).dy;
    expect(middle, moreOrLessEquals(108, epsilon: 0.5));
    // Picker passport: the rows next to the band centered 31.3 and 58.2
    // points from its middle, the next 77.6 and 87.1 (the month wheel's),
    // in UIKit's perspective.
    for (final (title, offset) in [
      ('Five', 31.3),
      ('Three', -31.3),
      ('Six', 58.2),
      ('Two', -58.2),
      ('Seven', 77.6),
      ('Eight', 87.1),
    ]) {
      expect(
        tester.getCenter(find.text(title)).dy - middle,
        moreOrLessEquals(offset, epsilon: 0.35),
        reason: title,
      );
    }
    final wheel = tester.widget<ListWheelScrollView>(
      find.byType(ListWheelScrollView),
    );
    expect(wheel.perspective, GlassPickerCylinder.perspective);
    final text = tester.widget<Text>(find.text('Four'));
    expect(text.style!.fontSize, 21);
  });

  testWidgets('three wheels are 114 wide, 5 apart, inside 9 from each side', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        GlassPicker(
          columns: [
            for (var i = 0; i < 3; i++)
              GlassPickerColumn(titles: _sizes, value: 4, onChanged: (_) {}),
          ],
        ),
      ),
    );
    expect(find.byType(RawGlassWheel), findsNWidgets(3));
    final rects = [
      for (final element in find.byType(RawGlassWheel).evaluate())
        tester.getRect(find.byWidget(element.widget)),
    ];
    expect(rects.map((r) => r.left), [9, 128, 247]);
    expect(rects.map((r) => r.width), everyElement(114));
  });

  testWidgets('a finger turns a wheel to a row and it reports it; a column '
      'without onChanged stays', (tester) async {
    var value = 4;
    final picked = <int>[];
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => GlassPicker(
            columns: [
              GlassPickerColumn(
                titles: _sizes,
                value: value,
                onChanged: (next) {
                  picked.add(next);
                  setState(() => value = next);
                },
              ),
            ],
          ),
        ),
      ),
    );
    await tester.drag(find.text('Four'), const Offset(0, -64));
    await tester.pumpAndSettle();
    expect(picked, hasLength(1));
    expect(value, greaterThan(4));

    await tester.pumpWidget(
      _app(
        const GlassPicker(
          columns: [GlassPickerColumn(titles: _sizes, value: 4)],
        ),
      ),
    );
    final before = tester.getCenter(find.text('Four'));
    await tester.drag(find.text('Four'), const Offset(0, -64));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Four')), before);
  });

  testWidgets("a column's width is its own; the others share what is left", (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const GlassPicker(
          columns: [
            GlassPickerColumn(titles: _sizes, value: 1, width: 100),
            GlassPickerColumn(titles: _sizes, value: 2),
            GlassPickerColumn(titles: _sizes, value: 3),
          ],
        ),
      ),
    );
    final wheels = find.byType(RawGlassWheel);
    expect(
      [
        for (var i = 0; i < 3; i++) tester.getRect(wheels.at(i)).left,
      ],
      [9, 114, 240],
    );
    expect(
      [
        for (var i = 0; i < 3; i++) tester.getSize(wheels.at(i)).width,
      ],
      [100, 121, 121],
    );
  });

  testWidgets('a built row keeps its own size in the band', (tester) async {
    await tester.pumpWidget(
      _app(
        GlassPicker(
          columns: [
            GlassPickerColumn.builder(
              count: 12,
              value: 4,
              onChanged: (_) {},
              rowLabel: (row) => 'Swatch $row',
              itemBuilder: (context, row) => SizedBox(
                key: ValueKey(row),
                width: 200,
                height: 30,
              ),
            ),
          ],
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey(4))), const Size(200, 30));
  });
}
