import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// A page body whose count a tap on it raises, so a test sees whether its
// state survived.
class const _Counter({required final String name}) extends StatefulWidget {
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState() extends State<_Counter> {
  var _count = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _count++),
    child: Text('${widget.name} count $_count'),
  );
}

Widget _body(String name) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(title: Text('$name title')),
  child: Center(child: _Counter(name: name)),
);

GlassPage<Object?> _pageOf(String name, {bool keyed = true}) =>
    GlassPage<Object?>(key: keyed ? ValueKey(name) : null, child: _body(name));

// A split whose secondary pages and mode a test changes: [pages] names the
// pages, [mode] the mode, and a popped page leaves the list.
final class _Pages(
  var List<String> pages,
  var GlassSplitViewMode mode, {
  var bool keyed = true,
}) {
  final removed = <String>[];
  final controller = GlassSplitViewController();
  late StateSetter _set;

  void update(VoidCallback change) => _set(change);

  Widget build() => StatefulBuilder(
    builder: (context, setState) {
      _set = setState;
      return GlassSplitView(
        controller: controller,
        mode: mode,
        primary: _body('P'),
        secondary: const Center(child: Text('Placeholder')),
        secondaryPages: [
          for (final name in pages) _pageOf(name, keyed: keyed),
        ],
        onDidRemoveSecondaryPage: (page) {
          final name = pages[_indexOf(page)];
          removed.add(name);
          setState(() => pages = [...pages]..remove(name));
        },
      );
    },
  );

  int _indexOf(Page<Object?> page) => switch (page.key) {
    ValueKey<String>(:final value) => pages.indexOf(value),
    _ => pages.length - 1,
  };
}

void main() {
  testWidgets('stacked, the view is one stack of the primary column and '
      'the secondary pages on it, each popped by Back, which the view '
      'tells; the first page has one back button, to the primary', (
    tester,
  ) async {
    final split = _Pages(['A', 'B'], GlassSplitViewMode.stacked);
    await tester.pumpWidget(GlassTestApp(home: split.build()));
    await tester.settleMotion();
    expect(find.text('B count 0'), findsOneWidget);
    expect(find.text('A count 0'), findsNothing);
    expect(find.text('Placeholder'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(split.removed, ['B']);
    expect(find.text('A count 0'), findsOneWidget);
    expect(find.backButton(), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(split.removed, ['B', 'A']);
    expect(find.text('P count 0'), findsOneWidget);
    expect(find.text('Placeholder'), findsNothing);
  });

  testWidgets('side by side, the primary column stands beside the top '
      'secondary page, and the secondary widget shows while there are no '
      'pages', (tester) async {
    final split = _Pages(['A', 'B'], GlassSplitViewMode.beside);
    tester.view.physicalSize = const Size(1180, 820) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GlassTestApp(home: split.build()));
    await tester.settleMotion();
    expect(find.text('P count 0'), findsOneWidget);
    expect(find.text('B count 0'), findsOneWidget);
    expect(
      tester.getCenter(find.text('B count 0')).dx,
      greaterThan(tester.getCenter(find.text('P count 0')).dx),
    );
    expect(find.text('Placeholder'), findsNothing);

    split.update(() => split.pages = []);
    await tester.settleMotion();
    expect(find.text('Placeholder'), findsOneWidget);
    expect(find.text('P count 0'), findsOneWidget);
  });

  for (final keyed in [true, false]) {
    testWidgets('the primary column and each secondary page keep their '
        'state from beside to stacked and back, '
        '${keyed ? 'keyed pages' : 'fresh keyless pages each build'}', (
      tester,
    ) async {
      final split = _Pages(
        ['A', 'B'],
        GlassSplitViewMode.beside,
        keyed: keyed,
      );
      tester.view.physicalSize = const Size(1180, 820) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(GlassTestApp(home: split.build()));
      await tester.settleMotion();
      await tester.tap(find.text('P count 0'));
      await tester.tap(find.text('B count 0'));
      await tester.pump();

      split.update(() => split.mode = GlassSplitViewMode.stacked);
      await tester.settleMotion();
      expect(find.text('B count 1'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.settleMotion();
      expect(find.text('A count 0'), findsOneWidget);
      await tester.tap(find.text('A count 0'));
      await tester.pump();

      split.update(() => split.mode = GlassSplitViewMode.beside);
      await tester.settleMotion();
      expect(find.text('P count 1'), findsOneWidget);
      expect(find.text('A count 1'), findsOneWidget);

      split.update(() => split.mode = GlassSplitViewMode.stacked);
      await tester.settleMotion();
      expect(find.text('A count 1'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.settleMotion();
      expect(find.text('P count 1'), findsOneWidget);
    });
  }

  testWidgets('stacked, the leading inset is the leading safe area of every '
      'page of the stack, as a list stacked beside a tab sidebar takes it', (
    tester,
  ) async {
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassSplitView(
          mode: GlassSplitViewMode.stacked,
          leadingInset: 200,
          primary: _body('P'),
          secondary: const SizedBox.shrink(),
          secondaryPages: [_pageOf('A')],
          onDidRemoveSecondaryPage: (_) {},
        ),
      ),
    );
    await tester.settleMotion();
    expect(
      MediaQuery.paddingOf(tester.element(find.text('A count 0'))).left,
      200,
    );
  });

  testWidgets('stacked, the controller shows the secondary column while it '
      'has pages and tells its listeners after the frame; hiding the '
      'secondary pops to the primary, telling each page top first, and '
      'showing it with no pages does nothing', (tester) async {
    final split = _Pages([], GlassSplitViewMode.stacked);
    final controller = split.controller;
    var heard = 0;
    controller.addListener(() => heard++);
    await tester.pumpWidget(GlassTestApp(home: split.build()));
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(controller.isShowing(GlassSplitViewColumn.secondary), isFalse);
    heard = 0;

    controller.show(GlassSplitViewColumn.secondary);
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.secondary), isFalse);
    expect(heard, 0);

    split.update(() => split.pages = ['A', 'B']);
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.secondary), isTrue);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    expect(heard, 1);

    controller.hide(GlassSplitViewColumn.secondary);
    await tester.settleMotion();
    expect(split.removed, ['B', 'A']);
    expect(find.text('P count 0'), findsOneWidget);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(heard, 2);
  });
}
