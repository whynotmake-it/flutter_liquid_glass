// An app of tabs with a stack in each, driven as a user and a test of the
// app would drive it: through the kit's actions, by the tabs' ids.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/windows.dart';

class const _TabApp({
  required final List<String> order,
  required final GlassSearchController search,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    restorationScopeId: 'app',
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(child: child!),
    home: GlassTabScaffold(
      restorationId: 'tabs',
      search: GlassTabBarSearch(controller: search),
      searchBuilder: (context) => const Center(child: Text('Results')),
      tabs: [
        for (final name in order)
          GlassTab(
            id: name,
            icon: const SizedBox.square(dimension: 24),
            label: Text(name),
            builder: (context) => _Root(name),
          ),
      ],
    ),
  );
}

class const _Root(final String name) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(title: Text(name)),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (var i = 0; i < 4; i++)
            GlassListRow(
              title: Text('$name row $i'),
              onPressed: () => GlassTabStack.of(context).push(
                GlassPage(
                  child: GlassPageScaffold(
                    navigationBar: GlassNavigationBar(
                      title: Text('$name detail $i'),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

bool _shows(String text) => find.text(text).evaluate().isNotEmpty;

void main() {
  testWidgets('tabs keep their stacks through a back swipe, a reorder, the '
      'search tab and a restore by id', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    var order = ['Inbox', 'Plants', 'Settings'];
    Widget app() => Builder(
      builder: (context) => _TabApp(order: order, search: search),
    );
    await tester.pumpWidget(app());
    await tester.settleMotion();

    await tester.tap(find.text('Inbox row 1'));
    await tester.settleMotion();
    expect(_shows('Inbox detail 1'), isTrue);

    await tester.selectGlassTab('Plants');
    await tester.tap(find.text('Plants row 2'));
    await tester.settleMotion();
    expect(_shows('Plants detail 2'), isTrue);

    order = ['Settings', 'Plants', 'Inbox'];
    await tester.pumpWidget(app());
    await tester.settleMotion();
    expect(_shows('Plants detail 2'), isTrue, reason: 'a reorder keeps it');
    await tester.selectGlassTab('Inbox');
    expect(_shows('Inbox detail 1'), isTrue, reason: 'its own stack');

    await tester.swipeGlassPageBack();
    expect(_shows('Inbox detail 1'), isFalse);
    expect(_shows('Inbox row 1'), isTrue);
    await tester.tap(find.text('Inbox row 3'));
    await tester.settleMotion();
    expect(_shows('Inbox detail 3'), isTrue);
    await tester.popGlassPage();
    expect(_shows('Inbox detail 3'), isFalse);

    await tester.openGlassSearch();
    expect(search.isOpen, isTrue);
    expect(_shows('Results'), isTrue);
    await tester.enterGlassText(find.byType(GlassSearchField), 'fern');
    await tester.closeGlassSearch();
    expect(search.isOpen, isFalse);
    expect(_shows('Results'), isFalse);
    expect(_shows('Inbox row 0'), isTrue, reason: 'back on the tab it left');

    await tester.openGlassSearch();
    expect(_shows('Results'), isTrue);
    search.closeView();
    await tester.settleMotion();
    expect(_shows('Results'), isFalse, reason: 'the app closes it too');
    expect(_shows('Inbox row 0'), isTrue);

    await tester.selectGlassTab('Plants');
    order = ['Inbox', 'Settings', 'Plants'];
    await tester.restartAndRestore();
    await tester.settleMotion();
    expect(_shows('Plants row 0') || _shows('Plants detail 2'), isTrue);
    expect(_shows('Settings row 0'), isFalse, reason: 'by id, not place');
    expect(_shows('Inbox row 0'), isFalse, reason: 'restored, not the first');
  });
}
