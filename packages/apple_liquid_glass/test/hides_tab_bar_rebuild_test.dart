import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

GlassTabBar _tabBar() => GlassTabBar(
  destinations: const [
    GlassTabDestination(
      icon: SizedBox.square(dimension: 24),
      label: Text('One'),
    ),
    GlassTabDestination(
      icon: SizedBox.square(dimension: 24),
      label: Text('Two'),
    ),
  ],
  selectedIndex: 0,
  onDestinationSelected: (_) {},
);

// Reads the padding under its page and counts its builds.
class const _Reader(final String name, final Map<String, List<double>> seen)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    (seen[name] ??= []).add(MediaQuery.paddingOf(context).bottom);
    return Center(child: Text(name));
  }
}

void main() {
  testWidgets('a page that hides the tab bar is laid out without it from '
      'its first frame, and the page under it keeps the bar inset: no '
      'padding reader rebuilds while the bar fades', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final seen = <String, List<double>>{};
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassFloatingTabBar(
          tabBar: _tabBar(),
          child: Navigator(
            key: navigator,
            onGenerateRoute: (settings) => GlassPageRoute<void>(
              builder: (context) => GlassPageScaffold(
                navigationBar: const GlassNavigationBar(title: Text('A')),
                child: _Reader('A', seen),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    seen.clear();
    navigator.currentState!
        .push(
          GlassPageRoute<void>(
            builder: (context) => GlassPageScaffold(
              hidesTabBar: true,
              navigationBar: const GlassNavigationBar(title: Text('B')),
              child: _Reader('B', seen),
            ),
          ),
        )
        .ignore();
    await tester.pumpMotionFrames(60);
    expect(seen['A'] ?? const <double>[], isEmpty);
    expect(seen['B']!.toSet(), {34});
    seen.clear();
    navigator.currentState!.pop();
    await tester.pumpMotionFrames(60);
    expect(seen['A'] ?? const <double>[], isEmpty);
    expect((seen['B'] ?? const <double>[]).toSet(), anyOf(isEmpty, {34}));
  });

  testWidgets('a page that hides the tab bar inside another that hides it '
      'gives back nothing more: its content keeps the home indicator inset, '
      'and a page in a page that keeps the bar gives it back once', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final seen = <String, List<double>>{};
    Widget page({required bool hides, required Widget child}) =>
        GlassPageScaffold(hidesTabBar: hides, child: child);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, child) => GlassTestScope(
          child: GlassFloatingTabBar(
            tabBar: _tabBar(),
            child: Row(
              children: [
                Expanded(
                  child: page(
                    hides: true,
                    child: page(hides: true, child: _Reader('both', seen)),
                  ),
                ),
                Expanded(
                  child: page(
                    hides: false,
                    child: page(hides: true, child: _Reader('inner', seen)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(seen['both']!.last, 34);
    expect(seen['inner']!.last, 34);
  });
}
