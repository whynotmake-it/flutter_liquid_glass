import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget page) => Directionality(
  textDirection: TextDirection.ltr,
  child: GlassTestScope(
    child: WidgetsApp(
      color: const Color(0xFFFFFFFF),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: page,
    ),
  ),
);

void main() {
  testWidgets('a pop-up button shows the chosen title and its chevrons 4 '
      'after it, and a row chosen from its menu is reported', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final chosen = <String>[];
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassPopUpButton<String>(
            value: 'one',
            menuChildren: const [
              GlassPopUpItem(value: 'one', title: 'One'),
              GlassPopUpItem(value: 'two', title: 'Two'),
            ],
            onChanged: chosen.add,
          ),
        ),
      ),
    );
    await tester.pump();
    final title = tester.getRect(find.text('One'));
    final chevrons = tester.getRect(
      find
          .descendant(
            of: find.byType(GlassPopUpButton<String>),
            matching: find.byType(CustomPaint),
          )
          .last,
    );
    expect(chevrons.width, moreOrLessEquals(12.33, epsilon: 0.01));
    expect(chevrons.height, moreOrLessEquals(14.67, epsilon: 0.01));
    expect(chevrons.left - title.right, moreOrLessEquals(4, epsilon: 0.01));
    await tester.tap(find.text('One'));
    await tester.settleMotion();
    expect(find.text('Two'), findsOneWidget);
    await tester.tap(find.text('Two'));
    await tester.settleMotion();
    expect(chosen, ['two']);
  });

  testWidgets("a title menu's circle stands 6 after the title, the two "
      'centered as one block, and a tap on the title opens the menu', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        const GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: Text('Inbox'),
            titleMenu: [GlassMenuItem(title: 'Rename')],
          ),
          child: SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    final title = tester.getRect(find.text('Inbox'));
    final block = tester.getRect(find.byType(RawGlassButton));
    expect(block.width, moreOrLessEquals(title.width + 6 + 20, epsilon: 0.01));
    expect(block.center.dx, moreOrLessEquals(201, epsilon: 0.5));
    await tester.tap(find.text('Inbox'));
    await tester.settleMotion();
    expect(find.text('Rename'), findsOneWidget);
  });

  testWidgets('a title menu opens on a page of a glass navigator, whose '
      'bar the navigator shares', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Inbox'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(dimension: 22),
                semanticLabel: 'Filter',
                onPressed: () {},
              ),
            ],
            titleMenu: const [GlassMenuItem(title: 'Rename')],
          ),
          child: ListView(
            children: [
              for (var i = 0; i < 30; i++)
                SizedBox(height: 44, child: Text('Row $i')),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    await tester.tap(find.text('Inbox'));
    await tester.settleMotion();
    expect(find.text('Rename'), findsOneWidget);
  });

  testWidgets('under a large title at rest the hidden inline title opens no '
      'menu; once the large title scrolls away it does', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const GlassNavigationBar(
            largeTitle: Text('Inbox'),
            titleMenu: [GlassMenuItem(title: 'Rename')],
          ),
          child: GlassContentScroll(
            child: ListView(
              controller: scroll,
              children: [
                for (var i = 0; i < 40; i++)
                  SizedBox(height: 44, child: Text('Row $i')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    await tester.tapAt(const Offset(201, 62 + 22));
    await tester.settleMotion();
    expect(find.text('Rename'), findsNothing);
    scroll.jumpTo(300);
    await tester.settleMotion();
    await tester.tapAt(const Offset(201, 62 + 22));
    await tester.settleMotion();
    expect(find.text('Rename'), findsOneWidget);
  });
}
