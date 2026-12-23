import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  Brightness brightness = Brightness.light,
  TextDirection direction = TextDirection.ltr,
}) => MediaQuery(
  data: const MediaQueryData(textScaler: TextScaler.linear(2)),
  child: Directionality(
    textDirection: direction,
    child: GlassTraitsOverride(
      data: GlassTraitsOverrideData(brightness: brightness),
      child: Center(child: child),
    ),
  ),
);

// Arabic for new.
const _arabic = '\u062C\u062F\u064A\u062F';

void main() {
  testWidgets('a count is a red capsule with white text that ignores the '
      'text size, at least as wide as it is tall', (tester) async {
    await tester.pumpWidget(_app(const GlassBadge.count(6)));
    final size = tester.getSize(find.byType(GlassBadge));
    final text = tester.getSize(find.text('6'));
    expect(text.height, lessThan(24));
    expect(size.height, text.height + 4);
    expect(size.width, math.max(size.height, text.width + 8));
    expect(
      find.byType(GlassBadge),
      paints..rrect(color: const Color(0xFFFF383C)),
    );
    expect(
      tester.widget<Text>(find.text('6')).style!.color,
      const Color(0xFFFFFFFF),
    );
    expect(find.bySemanticsLabel('6'), findsOneWidget);
  });

  testWidgets('a count reads in the locale: grouped in English, in the '
      "app's own digits through its localizations", (tester) async {
    await tester.pumpWidget(_app(const GlassBadge.count(1234)));
    expect(find.text('1,234'), findsOneWidget);
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('ar'),
        delegates: const [
          DefaultWidgetsLocalizations.delegate,
          _ArabicDigits.delegate,
        ],
        child: _app(const GlassBadge.count(12)),
      ),
    );
    expect(find.text('١٢'), findsOneWidget);
  });

  testWidgets('a badge reads its count in the locale or its text, and '
      'nothing for a dot or a badge that shows nothing', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (built) {
            context = built;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(const GlassBadge.count(1234).semanticsValue(context), '1,234');
    expect(const GlassBadge.text('New').semanticsValue(context), 'New');
    expect(const GlassBadge.indicator().semanticsValue(context), isNull);
    expect(const GlassBadge.count(0).semanticsValue(context), isNull);
    expect(const GlassBadge.text('').semanticsValue(context), isNull);
  });

  testWidgets('a long text grows up to 64 points; zero and an empty text '
      'show nothing; the dot is an 18 point circle', (tester) async {
    await tester.pumpWidget(
      _app(const GlassBadge.text('New messages waiting for you')),
    );
    expect(tester.getSize(find.byType(GlassBadge)).width, 64);

    await tester.pumpWidget(_app(const GlassBadge.count(0)));
    expect(tester.getSize(find.byType(GlassBadge)), Size.zero);
    await tester.pumpWidget(_app(const GlassBadge.text('')));
    expect(tester.getSize(find.byType(GlassBadge)), Size.zero);

    await tester.pumpWidget(
      _app(const GlassBadge.indicator(), brightness: Brightness.dark),
    );
    expect(tester.getSize(find.byType(GlassBadge)), const Size.square(18));
    expect(
      find.byType(GlassBadge),
      paints..rrect(color: const Color(0xFFFF4245)),
    );
  });

  testWidgets('the theme colors badges and a badge style overrides it', (
    tester,
  ) async {
    Color fill() =>
        (tester.widget<Container>(find.byType(Container)).decoration!
                as ShapeDecoration)
            .color!;
    Widget themed(Widget badge) => MediaQuery(
      data: const MediaQueryData(),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTheme(
          data: const GlassThemeData(
            styles: [GlassBadgeStyle(backgroundColor: Color(0xFF00AA00))],
          ),
          child: Center(child: badge),
        ),
      ),
    );
    await tester.pumpWidget(themed(const GlassBadge.count(3)));
    expect(fill(), const Color(0xFF00AA00));
    final small = tester.getSize(find.byType(GlassBadge)).height;

    await tester.pumpWidget(
      themed(
        const GlassBadge.count(
          3,
          style: GlassBadgeStyle(
            backgroundColor: Color(0xFF0000AA),
            textStyle: TextStyle(fontSize: 20),
          ),
        ),
      ),
    );
    expect(fill(), const Color(0xFF0000AA));
    expect(tester.getSize(find.byType(GlassBadge)).height, greaterThan(small));
  });

  testWidgets("a theme's indicatorOnly draws a count or a text as the dot of "
      'its indicatorSize, which screen readers still read as the count or '
      'the text; a bare dot reads nothing', (tester) async {
    final semantics = tester.ensureSemantics();
    Widget themed(GlassBadgeStyle style, Widget badge) => _app(
      GlassTheme(
        data: GlassThemeData(styles: [style]),
        child: badge,
      ),
    );
    const dots = GlassBadgeStyle(indicatorSize: 10, indicatorOnly: true);
    final badge = find.byType(GlassBadge);
    final read = find.semantics.byPredicate((node) => node.label.isNotEmpty);

    await tester.pumpWidget(themed(dots, const GlassBadge.count(12)));
    expect(tester.getSize(badge), const Size.square(10));
    expect(find.text('12'), findsNothing);
    expect(badge, paints..rrect(color: const Color(0xFFFF383C)));
    expect(find.bySemanticsLabel('12'), findsOneWidget);

    await tester.pumpWidget(themed(dots, const GlassBadge.text('New')));
    expect(tester.getSize(badge), const Size.square(10));
    expect(find.bySemanticsLabel('New'), findsOneWidget);

    await tester.pumpWidget(themed(dots, const GlassBadge.indicator()));
    expect(tester.getSize(badge), const Size.square(10));
    expect(read, findsNothing);

    await tester.pumpWidget(
      themed(
        const GlassBadgeStyle(indicatorSize: 12),
        const GlassBadge.count(12),
      ),
    );
    expect(find.text('12'), findsOneWidget, reason: 'a count stays a count');
    semantics.dispose();
  });

  testWidgets("a count on a tab sidebar's rail is the 10 point dot an app's "
      'theme with the same style draws', (tester) async {
    Future<void> pump(Widget child) => tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) => GlassTestScope(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Align(alignment: Alignment.topLeft, child: child),
          ),
        ),
      ),
    );
    final badge = find.byType(GlassBadge);
    Color fill() =>
        (tester
                    .widget<Container>(
                      find.descendant(
                        of: badge,
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as ShapeDecoration)
            .color!;

    await pump(
      SizedBox(
        width: GlassTabLayout.defaultRailWidth,
        height: 400,
        child: GlassTabSidebar(
          destinations: const [
            GlassTabDestination(
              icon: SizedBox.square(dimension: 24),
              label: Text('Inbox'),
              badge: GlassBadge.count(12),
            ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (index) {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.getSize(badge), const Size.square(10));
    expect(find.text('12'), findsNothing);
    final rail = fill();

    await pump(
      const GlassTheme(
        data: GlassThemeData(
          styles: [GlassBadgeStyle(indicatorSize: 10, indicatorOnly: true)],
        ),
        child: GlassBadge.count(12),
      ),
    );
    expect(tester.getSize(badge), const Size.square(10));
    expect(find.text('12'), findsNothing);
    expect(fill(), rail);
  });

  testWidgets("an app theme's badge style still colors the rail's dot", (
    tester,
  ) async {
    const green = Color(0xFF00AA00);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) => GlassTestScope(
          theme: const GlassThemeData(
            styles: [GlassBadgeStyle(backgroundColor: green)],
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: GlassTabLayout.defaultRailWidth,
                height: 400,
                child: GlassTabSidebar(
                  destinations: const [
                    GlassTabDestination(
                      icon: SizedBox.square(dimension: 24),
                      label: Text('Inbox'),
                      badge: GlassBadge.count(12),
                    ),
                  ],
                  selectedIndex: 0,
                  onDestinationSelected: (index) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final badge = find.byType(GlassBadge);
    expect(tester.getSize(badge), const Size.square(10));
    expect(badge, paints..rrect(color: green));
  });

  testWidgets('right to left, a text badge runs in that direction and fits '
      'its text', (tester) async {
    await tester.pumpWidget(
      _app(const GlassBadge.text(_arabic), direction: TextDirection.rtl),
    );
    final size = tester.getSize(find.byType(GlassBadge));
    final text = tester.getSize(find.text(_arabic));
    expect(size.width, math.max(size.height, text.width + 8));
    final paragraph = tester.renderObject<RenderParagraph>(find.text(_arabic));
    expect(paragraph.textDirection, TextDirection.rtl);
    expect(paragraph.didExceedMaxLines, isFalse);
  });
}

class const _ArabicDigits() extends DefaultGlassLocalizations {
  static const delegate = _ArabicDigitsDelegate();

  @override
  String formatDecimal(int number) => number
      .toString()
      .split('')
      .map((digit) => String.fromCharCode(0x0660 + int.parse(digit)))
      .join();
}

class const _ArabicDigitsDelegate()
    extends LocalizationsDelegate<GlassLocalizations> {
  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<GlassLocalizations> load(Locale locale) =>
      SynchronousFuture(const _ArabicDigits());

  @override
  bool shouldReload(_ArabicDigitsDelegate old) => false;
}
