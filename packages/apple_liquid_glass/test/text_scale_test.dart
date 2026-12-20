import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

Widget _app(
  Widget home, {
  GlobalKey<NavigatorState>? navigator,
  GlassThemeData theme = const GlassThemeData(),
}) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassTestScope(
    theme: theme,
    child: child!,
  ),
  home: home,
);

void _phone(WidgetTester tester, {double textScale = 3}) {
  iPhoneWithoutSafeArea.apply(tester);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Set<String> _expectOpticalSizesDrawn(WidgetTester tester) {
  final checked = <String>{};
  void spans(InlineSpan root, TextScaler scaler) {
    void visit(InlineSpan span, TextStyle inherited) {
      if (span is! TextSpan) return;
      final style = inherited.merge(span.style);
      final text = span.text;
      final opsz = style.fontVariations?.where((v) => v.axis == 'opsz');
      if (text != null && text.trim().isNotEmpty && opsz != null) {
        final drawn = scaler.scale(style.fontSize ?? kDefaultFontSize);
        expect(
          opsz.single.value,
          closeTo(drawn, 0.01),
          reason: '"$text" draws at $drawn',
        );
        checked.add(text);
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }

    visit(root, const TextStyle());
  }

  void walk(RenderObject object) {
    if (object is RenderParagraph) spans(object.text, object.textScaler);
    if (object is RenderEditable) {
      final text = object.text;
      if (text != null) spans(text, object.textScaler);
    }
    object.visitChildren(walk);
  }

  tester.binding.renderViews.forEach(walk);
  return checked;
}

Widget _footnotes({GlassListStyle? listStyle}) => Column(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    GlassListSection(
      style: listStyle,
      footer: const Text('Footer'),
      children: const [GlassListRow(title: Text('Row'))],
    ),
    SizedBox(
      width: 360,
      child: GlassSegmentedControl<String>(
        segments: const [
          GlassSegment(value: 'a', label: Text('One')),
          GlassSegment(value: 'b', label: Text('Two')),
        ],
        groupValue: 'a',
        onChanged: (_) {},
      ),
    ),
    GlassMenuAnchor(
      menuChildren: [
        GlassMenuItem(
          title: 'Share',
          subtitle: 'With a note',
          onPressed: () {},
        ),
      ],
      builder: (context, controller, child) =>
          GlassButton(onPressed: controller.open, child: child!),
      child: const Text('Menu'),
    ),
  ],
);

const _notes = GlassThemeData(
  textTheme: GlassTextTheme(
    footnote: TextStyle(fontFamily: 'Notes', fontSize: 15),
  ),
);

TextStyle _styleOf(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text).first).text.style!;

double _drawnSize(WidgetTester tester, String text) => tester
    .renderObject<RenderParagraph>(find.text(text).first)
    .textScaler
    .scale(_styleOf(tester, text).fontSize!);

void main() {
  for (final (setting, textScale, footnote) in [
    ('AX5', 53 / 17, 44),
    ('XS', 14 / 17, 12),
  ]) {
    testWidgets("a list footer and a menu row's subtitle draw at the footnote "
        "role's $footnote points at $setting, and a segmented label at its "
        'fixed 13', (tester) async {
      _phone(tester, textScale: textScale);
      await tester.pumpWidget(_app(_footnotes()));
      await tester.tap(find.text('Menu'));
      await tester.settleMotion();
      expect(_drawnSize(tester, 'Footer'), closeTo(footnote, 0.01));
      expect(_drawnSize(tester, 'With a note'), closeTo(footnote, 0.01));
      expect(_drawnSize(tester, 'One'), 13);
    });
  }

  testWidgets("an app's footnote style reaches a list footer and a menu "
      "row's subtitle on the role's curve, and leaves a segmented label in "
      "UIKit's own font", (tester) async {
    _phone(tester, textScale: 53 / 17);
    await tester.pumpWidget(_app(_footnotes(), theme: _notes));
    await tester.tap(find.text('Menu'));
    await tester.settleMotion();
    for (final text in ['Footer', 'With a note']) {
      expect(_styleOf(tester, text).fontFamily, 'Notes', reason: text);
    }
    expect(_styleOf(tester, 'One').fontFamily, isNot('Notes'));
    expect(_drawnSize(tester, 'Footer'), closeTo(15 * 44 / 13, 0.01));
    expect(_drawnSize(tester, 'With a note'), closeTo(15 * 44 / 13, 0.01));
    expect(_drawnSize(tester, 'One'), 13);
  });

  testWidgets("a small button's text grows as a subheadline and a medium "
      "one's as body text, 36 and 40 points at AX3", (tester) async {
    _phone(tester, textScale: 40 / 17);
    await tester.pumpWidget(
      _app(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (size, label) in [
              (GlassControlSize.small, 'Small'),
              (GlassControlSize.medium, 'Medium'),
            ])
              GlassButton.gray(
                onPressed: () {},
                style: GlassButton.styleFrom(controlSize: size),
                child: Text(label),
              ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    expect(_drawnSize(tester, 'Small'), closeTo(36, 0.01));
    expect(_drawnSize(tester, 'Medium'), closeTo(40, 0.01));
  });

  testWidgets("a list's footer style wins over the app's footnote style, "
      'whose font still reaches the footer', (tester) async {
    _phone(tester, textScale: 53 / 17);
    await tester.pumpWidget(
      _app(
        _footnotes(
          listStyle: const GlassListStyle(
            footerTextStyle: TextStyle(fontSize: 16),
          ),
        ),
        theme: _notes,
      ),
    );
    await tester.settleMotion();
    final footer = _styleOf(tester, 'Footer');
    expect(footer.fontSize, 16);
    expect(footer.fontFamily, 'Notes');
    expect(_drawnSize(tester, 'Footer'), closeTo(16 * 44 / 13, 0.01));
  });

  testWidgets('an alert resolves and measures its text at its cap, so two '
      'labels that fit side by side at the cap share a row', (tester) async {
    _phone(tester, textScale: 3.5);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(const SizedBox.expand(), navigator: navigator),
    );
    unawaited(
      showGlassAlert(
        context: navigator.currentContext!,
        title: const Text('Title'),
        message: const Text('Message'),
        actions: [
          GlassAlertAction(onPressed: () {}, child: const Text('Ok')),
          GlassAlertAction(onPressed: () {}, child: const Text('No')),
        ],
      ),
    );
    await tester.settleMotion();
    expect(
      tester.getCenter(find.text('Ok')).dy,
      tester.getCenter(find.text('No')).dy,
    );
    expect(
      _expectOpticalSizesDrawn(tester),
      containsAll(['Title', 'Message', 'Ok', 'No']),
    );
  }, variant: _ios);

  testWidgets('a date picker at an accessibility size resolves its title, '
      'its one-letter weekdays and its days at its cap', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassDatePicker(
            value: DateTime(2026, 11, 17),
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(
      _expectOpticalSizesDrawn(tester),
      containsAll(['November 2026', 'S', '17']),
    );
  }, variant: _ios);

  testWidgets('a time picker resolves its rows unscaled', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassTimePicker(
            value: DateTime(2026, 11, 17, 9, 41),
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(_expectOpticalSizesDrawn(tester), containsAll(['41']));
  }, variant: _ios);

  testWidgets('a compact date picker resolves its label and its overlay at '
      'their caps', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassCompactDatePicker(
            value: DateTime(2026, 11, 17),
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final label = _expectOpticalSizesDrawn(tester);
    expect(label, isNotEmpty);
    await tester.tap(find.byType(GlassCompactDatePicker));
    await tester.settleMotion();
    expect(_expectOpticalSizesDrawn(tester), containsAll(['17']));
  }, variant: _ios);

  testWidgets('a search field resolves its placeholder and its text at its '
      'cap', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        const Center(child: SizedBox(width: 360, child: GlassSearchField())),
      ),
    );
    await tester.settleMotion();
    expect(_expectOpticalSizesDrawn(tester), contains('Search'));
    await tester.enterText(find.byType(EditableText), 'glass');
    await tester.settleMotion();
    expect(_expectOpticalSizesDrawn(tester), contains('glass'));
  }, variant: _ios);

  testWidgets('a segmented control, a tab bar with a badge and a navigation '
      'bar resolve their labels at their caps', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const GlassNavigationBar(
            title: Text('Inline'),
            largeTitle: Text('Large'),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 360,
                child: GlassSegmentedControl<String>(
                  segments: const [
                    GlassSegment(value: 'a', label: Text('One')),
                    GlassSegment(value: 'b', label: Text('Two')),
                  ],
                  groupValue: 'a',
                  onChanged: (_) {},
                ),
              ),
              GlassTabBar(
                destinations: const [
                  GlassTabDestination(
                    icon: SizedBox.square(dimension: 24),
                    label: Text('Home'),
                    badge: GlassBadge.count(3),
                  ),
                  GlassTabDestination(
                    icon: SizedBox.square(dimension: 24),
                    label: Text('More'),
                  ),
                ],
                selectedIndex: 0,
                onDestinationSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(
      _expectOpticalSizesDrawn(tester),
      containsAll(['Inline', 'Large', 'One', 'Two', 'Home', 'More', '3']),
    );
  }, variant: _ios);

  testWidgets('an open menu measures and draws its rows at one scale, in rows '
      'that hold them', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuItem(title: 'Copy', onPressed: () {}),
              GlassMenuItem(
                title: 'Share',
                subtitle: 'With a note',
                icon: const SizedBox.square(dimension: 20),
                onPressed: () {},
              ),
              GlassMenuSection(
                title: 'More',
                children: [GlassMenuItem(title: 'Move', onPressed: () {})],
              ),
            ],
            builder: (context, controller, child) =>
                GlassButton(onPressed: controller.open, child: child!),
            child: const Text('Menu'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Menu'));
    await tester.settleMotion();
    expect(
      _expectOpticalSizesDrawn(tester),
      containsAll(['Menu', 'Copy', 'Share', 'With a note', 'More', 'Move']),
    );

    final screen = Offset.zero & tester.view.physicalSize / 3;
    Rect? above;
    for (final title in ['Copy', 'Share', 'With a note', 'More', 'Move']) {
      final text = tester.getRect(find.text(title));
      // The nearest one spans its row from the top to the bottom.
      final row = tester.getRect(
        find
            .ancestor(of: find.text(title), matching: find.byType(Positioned))
            .first,
      );
      expect(
        row.top <= text.top && text.bottom <= row.bottom,
        isTrue,
        reason: '"$title" at $text lies in its row at $row',
      );
      expect(
        screen.left <= row.left && row.right <= screen.right,
        isTrue,
        reason: 'the row of "$title" at $row lies on the screen',
      );
      if (above != null && title != 'With a note') {
        expect(text.top, greaterThanOrEqualTo(above.bottom));
      }
      above = text;
    }
  }, variant: _ios);

  group('weights set below a default style', () {
    TextStyle drawn(WidgetTester tester, String text) =>
        tester.renderObject<RenderParagraph>(find.text(text)).text.style!;
    double? axis(TextStyle style, String name) => style.fontVariations
        ?.where((variation) => variation.axis == name)
        .firstOrNull
        ?.value;

    testWidgets('app text that sets its own weight under the scope draws it: '
        'the place lays the body size and no weight axis', (tester) async {
      await tester.pumpWidget(
        _app(
          const Center(
            child: Text('Bold', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      );
      final style = drawn(tester, 'Bold');
      expect(style.fontSize, 17);
      expect(style.fontWeight, FontWeight.w700);
      expect(axis(style, 'wght'), isNull);
    }, variant: _ios);

    testWidgets('a default text style draws the weight given as its style, '
        'on its weight axis', (tester) async {
      await tester.pumpWidget(
        _app(
          const Center(
            child: GlassDefaultTextStyle(
              role: GlassTextRole.title2,
              style: TextStyle(fontWeight: FontWeight.w700),
              child: Text('Title'),
            ),
          ),
        ),
      );
      final style = drawn(tester, 'Title');
      expect(style.fontSize, 22);
      expect(axis(style, 'wght'), 700);
      expect(axis(style, 'opsz'), 22);
    }, variant: _ios);
  });
}
