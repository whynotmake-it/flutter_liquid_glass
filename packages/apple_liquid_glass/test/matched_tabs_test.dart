import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/matched.dart'
    show RenderMatched;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, 874),
    devicePixelRatio: 3,
    padding: EdgeInsets.only(top: 62, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(child: child),
  ),
);

void main() {
  testWidgets('a matched identity shared by two tabs shows in the tab on '
      'screen, and a switch of tabs hands it over in place', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassTabScaffold(
          tabs: [
            for (final name in ['One', 'Two'])
              GlassTab(
                id: name,
                icon: const SizedBox.square(dimension: 24),
                label: Text(name),
                builder: (context) => Center(
                  child: Matched(
                    id: #badge,
                    child: SizedBox.square(
                      key: ValueKey(name),
                      dimension: 40,
                      child: const ColoredBox(color: Color(0xFF00AA00)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pump();
    Finder matched(String name) => find.ancestor(
      of: find.byKey(ValueKey(name)),
      matching: find.byType(Matched),
    );
    expect(matched('One'), paints..rect());
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(matched('Two'), paints..rect());
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(matched('One'), paints..rect());
  });

  group('a glass page that leaves', () {
    const home = Key('home');
    const next = Key('next');
    final navigator = GlobalKey<NavigatorState>();

    Widget badge(Key key, double size) => Matched(
      id: #badge,
      child: SizedBox.square(
        key: key,
        dimension: size,
        child: const ColoredBox(color: Color(0xFF00AA00)),
      ),
    );

    RenderMatched matched(WidgetTester tester, Key key) =>
        tester.renderObject<RenderMatched>(
          find.ancestor(
            of: find.byKey(key, skipOffstage: false),
            matching: find.byType(Matched, skipOffstage: false),
          ),
        );

    Future<void> pushed(WidgetTester tester) async {
      iPhoneWithoutSafeArea.apply(tester);
      await tester.pumpWidget(
        GlassTestApp(
          navigatorKey: navigator,
          home: Align(alignment: Alignment.topLeft, child: badge(home, 40)),
        ),
      );
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Center(child: badge(next, 120)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(matched(tester, home), paintsNothing);
    }

    void flyingHome(WidgetTester tester) {
      expect(matched(tester, home), paints..rect());
      final flight = matched(tester, home).debugPresented;
      expect(flight, isNotNull, reason: 'it flies from the leaving page');
      expect(flight!.rect.width, greaterThan(40));
    }

    testWidgets('a pop shows the badge it uncovers in its first frame, '
        'flying from the leaving page', (tester) async {
      await pushed(tester);
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(glassPumpStep);
      flyingHome(tester);
      await tester.pumpAndSettle();
      expect(matched(tester, home).debugPresented, isNull);
    });

    testWidgets('a back swipe that pops hands the badge back with a flight', (
      tester,
    ) async {
      await pushed(tester);
      final gesture = await tester.createGesture();
      await gesture.down(const Offset(10, 400));
      for (var i = 0; i < 10; i++) {
        await tester.pump(glassPumpStep);
        await gesture.moveBy(const Offset(15, 0));
      }
      await tester.pump(glassPumpStep);
      expect(
        matched(tester, home),
        paintsNothing,
        reason: 'the page is still there while the finger holds it',
      );
      await gesture.up();
      await tester.pump();
      await tester.pump(glassPumpStep);
      flyingHome(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(next), findsNothing);
      expect(matched(tester, home).debugPresented, isNull);
    });
  });
}
