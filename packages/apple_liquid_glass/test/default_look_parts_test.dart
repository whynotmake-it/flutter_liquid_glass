import 'dart:ui' show SemanticsAction;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: Center(child: child),
    ),
  ),
);

const _ink = Color(0xFF123456);

void main() {
  testWidgets("a raw button with the label part stands as a glass button's "
      'default look does', (tester) async {
    await tester.pumpWidget(
      _app(GlassButton(onPressed: () {}, child: const Text('Save'))),
    );
    final stock = tester.getSize(find.byType(RawGlassButton));
    await tester.pumpWidget(
      _app(
        RawGlassButton(
          onPressed: () {},
          builder: (context, details) => GlassSurface.live(
            frame: details.body,
            child: GlassButtonLabel(
              foregroundColor: _ink,
              child: details.label,
            ),
          ),
          child: const Text('Save'),
        ),
      ),
    );
    expect(tester.getSize(find.byType(RawGlassButton)), stock);
    expect(tester.widget<Text>(find.text('Save')).style, isNull);
    final style = DefaultTextStyle.of(tester.element(find.text('Save'))).style;
    expect(style.color, _ink);
    expect(style.fontSize, 17);
  });

  testWidgets('the fill part fills its box under its child', (tester) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 120,
          height: 34,
          child: GlassButtonFill(
            color: _ink,
            child: Text('Gray'),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(GlassButtonFill)), const Size(120, 34));
    expect(find.text('Gray'), findsOneWidget);
  });

  testWidgets("each clear button part clears on a tap, reads as a button "
      "and stands as its field's glyph", (tester) async {
    final semantics = tester.ensureSemantics();
    var cleared = 0;
    for (final (button, size) in [
      (GlassClearButton.textField(onPressed: () => cleared++), 19.67),
      (
        GlassClearButton.searchField(
          onPressed: () => cleared++,
          fill: const Color(0xFF000000),
          cross: const Color(0xFFFFFFFF),
        ),
        20.0,
      ),
    ]) {
      cleared = 0;
      await tester.pumpWidget(_app(button));
      expect(tester.getSize(find.byType(GlassClearButton)), Size.square(size));
      await tester.tap(find.byType(GlassClearButton));
      expect(cleared, 1);
      tester.semantics.tap(find.semantics.byLabel('Clear text'));
      expect(cleared, 2);
    }
    await tester.pumpWidget(
      _app(GlassClearButton.textField(onPressed: () {}, fontSize: 34)),
    );
    expect(
      tester.getSize(find.byType(GlassClearButton)).height,
      moreOrLessEquals(2 * 19.67),
    );
    await tester.pumpWidget(
      _app(
        const GlassClearButton.textField(
          onPressed: null,
          semanticLabel: 'Clear name',
        ),
      ),
    );
    final data = tester
        .getSemantics(find.bySemanticsLabel('Clear name'))
        .getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    semantics.dispose();
  });

  testWidgets("a clear button takes the app's focus node and leaves it "
      'undisposed', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      _app(GlassClearButton.textField(onPressed: () {}, focusNode: node)),
    );
    node.requestFocus();
    await tester.pump();
    expect(node.hasFocus, isTrue);
    await tester.pumpWidget(_app(const SizedBox()));
    expect(node.hasFocus, isFalse);
  });

  testWidgets('a raw page control keeps the stock dots through the '
      'indicators part', (tester) async {
    GlassPageControlDetails? seen;
    await tester.pumpWidget(
      _app(
        RawGlassPageControl(
          count: 4,
          page: 1,
          onChanged: (_) {},
          builder: (context, details) {
            seen = details;
            return GlassPageControlIndicators(
              details: details,
              pageIndicatorColor: _ink,
              platterColor: _ink,
              platterIndicatorColor: _ink,
            );
          },
        ),
      ),
    );
    final indicators = find.byType(GlassPageControlIndicators);
    expect(tester.getSize(indicators), GlassPageControl.sizeFor(4));
    expect(seen!.pose.value.indicators, hasLength(4));
  });

  testWidgets("the list row marks take the row's boxes at the text size", (
    tester,
  ) async {
    Future<Size> sizeOf(GlassListRowMark mark, {double scale = 1}) async {
      await tester.pumpWidget(
        _app(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: mark,
          ),
        ),
      );
      return tester.getSize(find.byType(GlassListRowMark));
    }

    const chevron = GlassListRowMark.chevron(color: _ink);
    const check = GlassListRowMark.checkmark(color: _ink);
    const info = GlassListRowMark.info(color: _ink);
    expect(await sizeOf(info), const Size.square(25.67));
    expect(await sizeOf(info, scale: 2), const Size.square(25.67));
    final small = await sizeOf(chevron);
    expect(
      (await sizeOf(chevron, scale: 1.5)).height,
      greaterThan(small.height),
    );
    final checkmark = await sizeOf(check);
    expect(
      (await sizeOf(check, scale: 1.5)).height,
      greaterThan(checkmark.height),
    );
  });

  testWidgets("a raw date picker keeps the stock title and arrows through "
      'their parts', (tester) async {
    const accent = Color(0xFF0088FF);
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 320,
          height: 332,
          child: RawGlassDatePicker(
            value: DateTime(2026, 10, 3),
            today: DateTime(2026, 10, 3),
            onChanged: (_) {},
            dayBuilder: (context, day) => SizedBox.fromSize(size: day.size),
            titleBuilder: (context, title) => GlassDatePickerTitleLabel(
              details: title,
              color: _ink,
              accentColor: accent,
              style: const TextStyle(fontSize: 17),
            ),
            arrowBuilder: (context, arrow) =>
                GlassDatePickerArrowChevron(details: arrow, color: _ink),
            weekdayBuilder: (context, weekday) => Text(weekday.label),
            monthYearBuilder: (context, details) => const SizedBox.expand(),
          ),
        ),
      ),
    );
    final title = find.textContaining('2026');
    expect(tester.widget<Text>(title).style!.color, _ink);
    expect(find.byType(GlassDatePickerArrowChevron), findsNWidgets(2));
    await tester.tap(title);
    await tester.pump();
    expect(tester.widget<Text>(title).style!.color, accent);
  });
}
