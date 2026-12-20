import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class const _Counter(final String name) extends StatefulWidget {
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState() extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => taps++),
    child: Text('${widget.name} $taps'),
  );
}

Widget _page(String name) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(title: Text('$name bar')),
  child: Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Counter(name),
        Builder(
          builder: (context) => GestureDetector(
            onTap: () => Navigator.of(context).push(
              GlassPageRoute<void>(
                builder: (context) => _page('$name.routed'),
              ),
            ),
            child: Text('route $name'),
          ),
        ),
      ],
    ),
  ),
);

class const _List({final bool scrolls = false}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = [
      const _Counter('List'),
      for (final name in ['A', 'B'])
        GestureDetector(
          onTap: () =>
              GlassTabStack.of(context).push(GlassPage(child: _Opener(name))),
          child: Text('open $name'),
        ),
      GestureDetector(
        onTap: () => Navigator.of(context).push(
          GlassPageRoute<void>(builder: (context) => _page('List.routed')),
        ),
        child: const Text('route List'),
      ),
    ];
    return GlassPageScaffold(
      navigationBar: const GlassNavigationBar(title: Text('List bar')),
      child: scrolls
          ? ListView(children: rows)
          : Column(mainAxisAlignment: MainAxisAlignment.center, children: rows),
    );
  }
}

class const _Opener(final String name) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(title: Text('$name bar')),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Counter(name),
        GestureDetector(
          onTap: () =>
              GlassTabStack.of(context)
                  .push(GlassPage(child: _page('$name.next'))),
          child: Text('deeper $name'),
        ),
      ],
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  GlassTabController controller,
  Size size, {
  bool scrolls = false,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFFFFFFFF),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: GlassTestScope(
        child: GlassTabScaffold(
          controller: controller,
          tabs: [
            GlassTab(
              id: 'mail',
              icon: const SizedBox.square(dimension: 24),
              label: const Text('Mail'),
              builder: (context) => _List(scrolls: scrolls),
              detailPlaceholderBuilder: (context) => const Text('Nothing open'),
            ),
            GlassTab(
              id: 'plain',
              icon: const SizedBox.square(dimension: 24),
              label: const Text('Plain'),
              builder: (context) => _page('Plain'),
            ),
          ],
        ),
      ),
    ),
  );
}

// A scaffold whose mail tab shows the app's own pages, one [_Opener] for
// each of [names], made afresh on every build; a removal the scaffold
// reports is added to [removed] and taken out of [names].
Future<void> _pumpOwned(
  WidgetTester tester,
  ValueNotifier<List<String>> names,
  List<String> removed,
  Size size, {
  bool keyed = false,
  GlassTabController? controller,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFFFFFFFF),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: GlassTestScope(
        child: ValueListenableBuilder(
          valueListenable: names,
          builder: (context, shown, _) {
            final pages = [
              for (final name in shown)
                GlassPage<Object?>(
                  key: keyed ? ValueKey(name) : null,
                  child: _Opener(name),
                ),
            ];
            return GlassTabScaffold(
              controller: controller,
              tabs: [
                GlassTab(
                  id: 'mail',
                  icon: const SizedBox.square(dimension: 24),
                  label: const Text('Mail'),
                  builder: (context) => const _List(),
                  detailPlaceholderBuilder: (context) =>
                      const Text('Nothing open'),
                  pages: pages,
                  onDidRemovePage: (page) {
                    final at = pages.indexOf(page);
                    removed.add(shown[at]);
                    names.value = [...names.value]..removeAt(at);
                  },
                ),
                GlassTab(
                  id: 'plain',
                  icon: const SizedBox.square(dimension: 24),
                  label: const Text('Plain'),
                  builder: (context) => _page('Plain'),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

// In logical points.
Rect _globalRect(SemanticsNode node) {
  var rect = node.rect;
  for (SemanticsNode? at = node; at != null; at = at.parent) {
    final transform = at.transform;
    if (transform != null) rect = MatrixUtils.transformRect(transform, rect);
  }
  final ratio = TestWidgetsFlutterBinding
      .instance
      .platformDispatcher
      .implicitView!
      .devicePixelRatio;
  return MatrixUtils.transformRect(
    Matrix4.diagonal3Values(1 / ratio, 1 / ratio, 1),
    rect,
  );
}

// The split view's sidebar button: an iPad in portrait keeps the tab bar
// at the bottom, so no tab sidebar's button reads the same.
FinderBase<SemanticsNode> _splitSidebar(String label) =>
    find.semantics.byLabel(label);

int _taps(WidgetTester tester, String name) => tester
    .state<_CounterState>(
      find.ancestor(
        of: find.textContaining(RegExp('^$name [0-9]+\$')),
        matching: find.byType(_Counter),
      ),
    )
    .taps;

// The back buttons on screen, named as the bar names them: after the page
// below.
Iterable<String> _backs(WidgetTester tester) => find.semantics
    .byPredicate(
      (node) =>
          node.flagsCollection.isButton &&
          node.label.endsWith(' bar') &&
          !node.label.startsWith('open'),
    )
    .evaluate()
    .map((node) => node.label);

const _phone = Size(402, 874);
const _iPadPro11 = Size(834, 1210);

void main() {
  group('GlassTabController', () {
    test('pushes, pops and sets the pages of each tab apart', () {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      var heard = 0;
      controller.addListener(() => heard++);
      const a = GlassPage<void>(key: ValueKey('a'), child: SizedBox());
      const b = GlassPage<void>(key: ValueKey('b'), child: SizedBox());
      controller
        ..push('mail', a)
        ..push('mail', b)
        ..push('plain', const GlassPage(child: SizedBox()));
      expect(controller.pagesOf('mail'), [a, b]);
      expect(controller.pagesOf('plain'), hasLength(1));
      controller.pop('mail');
      expect(controller.pagesOf('mail'), [a]);
      controller.popToRoot('plain');
      expect(controller.pagesOf('plain'), isEmpty);
      controller
        ..setPages('mail', [b])
        ..selectedTab = 'plain';
      expect(controller.pagesOf('mail'), [b]);
      expect(controller.selectedTab, 'plain');
      expect(heard, 7);
      controller
        ..pop('plain')
        ..selectedTab = 'plain'
        ..setPages('mail', [b]);
      expect(heard, 7, reason: 'nothing changed');
    });
  });

  testWidgets('on a phone a push covers the list and a back pops it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    expect(find.text('List bar'), findsOneWidget);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), hasLength(1));
    expect(find.text('A 0'), findsOneWidget);
    expect(find.text('List 0'), findsNothing);
    expect(_backs(tester), ['List bar']);
    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), isEmpty);
    expect(find.text('List 0'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('on an iPad a list tab shows its root beside the placeholder, '
      'a push from the list replaces the detail and a push from the detail '
      'goes on top', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11);
    expect(find.text('List bar'), findsOneWidget);
    expect(find.text('Nothing open'), findsOneWidget);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    expect(find.text('Nothing open'), findsNothing);
    expect(find.text('A 0'), findsOneWidget);
    expect(find.text('List 0'), findsOneWidget);
    expect(
      _backs(tester),
      isEmpty,
      reason: 'the first page of the detail column has no back button',
    );
    await tester.tap(find.text('open B'));
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), hasLength(1));
    expect(find.text('B 0'), findsOneWidget);
    expect(find.text('A 0'), findsNothing);
    await tester.tap(find.text('deeper B'));
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), hasLength(2));
    expect(find.text('B.next 0'), findsOneWidget);
    expect(find.text('List 0'), findsOneWidget);
    expect(_backs(tester), ['B bar']);
    semantics.dispose();
  });

  testWidgets('an iPad window too narrow for the list beside its pages keeps '
      'the bottom bar and hides the list until its button shows it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, const Size(700, 834));
    expect(find.byType(GlassFloatingTabBar), findsOneWidget);
    expect(find.semantics.byLabel('List bar'), findsNothing);
    tester.semantics.tap(_splitSidebar('Show Sidebar'));
    await tester.settleMotion();
    expect(find.semantics.byLabel('List bar'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('on an iPad the sidebar button hides the list column, which '
      'stays hidden across a flip of the width and a change of tab', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11);
    tester.semantics.tap(_splitSidebar('Hide Sidebar'));
    await tester.settleMotion();
    expect(_splitSidebar('Show Sidebar'), findsOneWidget);
    expect(find.semantics.byLabel('List bar'), findsNothing);

    await _pump(tester, controller, _phone);
    await tester.settleMotion();
    expect(find.semantics.byLabel('List bar'), findsOneWidget);
    await _pump(tester, controller, _iPadPro11);
    await tester.settleMotion();
    expect(_splitSidebar('Show Sidebar'), findsOneWidget);

    await tester.tap(find.text('Plain').last);
    await tester.settleMotion();
    await tester.tap(find.text('Mail').last);
    await tester.settleMotion();
    expect(_splitSidebar('Show Sidebar'), findsOneWidget);
    tester.semantics.tap(_splitSidebar('Show Sidebar'));
    await tester.settleMotion();
    expect(find.semantics.byLabel('List bar'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('on an iPad a route the list pushes with its navigator stays '
      'in the list column and goes back with the system back', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11);
    final column = tester.getCenter(find.text('List 0')).dx;
    await tester.tap(find.text('route List'));
    await tester.settleMotion();
    expect(find.text('Nothing open'), findsOneWidget);
    expect(
      tester.getCenter(find.text('List.routed 0')).dx,
      moreOrLessEquals(column, epsilon: 1),
      reason: 'the route covers the column alone',
    );
    expect(controller.pagesOf('mail'), isEmpty);
    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    await tester.settleMotion();
    expect(find.text('List.routed 0'), findsNothing);
    expect(find.text('List 0'), findsOneWidget);
  });

  testWidgets('a page set again with the same key keeps its state, and a '
      'page reads the arguments it was pushed with', (tester) async {
    final controller = GlassTabController(initialTab: 'plain');
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    GlassPage<Object?> thread(int id) => GlassPage(
      key: ValueKey('thread $id'),
      arguments: id,
      child: Builder(
        builder: (context) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _Counter('Thread'),
            Text('arguments ${GlassTabStack.of(context).page?.arguments}'),
          ],
        ),
      ),
    );
    controller.setPages('plain', [thread(7)]);
    await tester.settleMotion();
    expect(find.text('arguments 7'), findsOneWidget);
    await tester.tap(find.text('Thread 0'));
    await tester.pump();
    controller.setPages('plain', [thread(7)]);
    await tester.settleMotion();
    expect(find.text('Thread 1'), findsOneWidget);
    expect(controller.pagesOf('plain').single.key, const ValueKey('thread 7'));
    controller.setPages('plain', [thread(8)]);
    await tester.settleMotion();
    expect(find.text('Thread 0'), findsOneWidget);
    expect(find.text('arguments 8'), findsOneWidget);
  });

  testWidgets('on an iPad a row that opens another page in the detail '
      'column opens a page of its own, not the one open there', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    await tester.tap(find.text('A 0'));
    await tester.pump();
    expect(find.text('A 1'), findsOneWidget);
    await tester.tap(find.text('open B'));
    await tester.settleMotion();
    expect(find.text('B 0'), findsOneWidget);
    expect(controller.pagesOf('mail'), hasLength(1));
  });

  testWidgets('a page keeps its state when the width flips under it', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    await tester.tap(find.text('List 0'));
    await tester.pump();
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    await tester.tap(find.text('A 0'));
    await tester.pump();
    await tester.tap(find.text('A 1'));
    await tester.pump();
    final page = tester.state<_CounterState>(
      find.ancestor(of: find.text('A 2'), matching: find.byType(_Counter)),
    );

    await _pump(tester, controller, _iPadPro11);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('A 2'), findsOneWidget);
    expect(find.text('List 1'), findsOneWidget);
    expect(
      tester.state<_CounterState>(
        find.ancestor(of: find.text('A 2'), matching: find.byType(_Counter)),
      ),
      same(page),
    );

    await _pump(tester, controller, _phone);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('A 2'), findsOneWidget);
    expect(_taps(tester, 'A'), 2);
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), isEmpty);
    expect(find.text('List 1'), findsOneWidget);
  });

  testWidgets('a list that scrolls goes under its page as the width '
      'narrows, with semantics on', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11, scrolls: true);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    for (final size in [_phone, _iPadPro11, _phone]) {
      await _pump(tester, controller, size, scrolls: true);
      await tester.settleMotion();
      expect(tester.takeException(), isNull);
      expect(
        find.text('List 0'),
        size == _iPadPro11 ? findsOneWidget : findsNothing,
        reason: 'the list beside its page only where regular',
      );
    }
    expect(find.text('A 0'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(tester.takeException(), isNull);
    expect(find.text('List 0'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a flip in the middle of a push lands the page at rest', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    await tester.tap(find.text('open A'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await _pump(tester, controller, _iPadPro11);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('A 0'), findsOneWidget);
    await _pump(tester, controller, _phone);
    await tester.settleMotion();
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.text('A bar')).dx,
      lessThan(_phone.width / 2),
      reason: 'the page stands at rest over the list',
    );
  });

  testWidgets('the system back pops the shown tab alone', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    await tester.tap(find.text('Plain'));
    await tester.settleMotion();
    expect(find.text('Plain 0'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(
      controller.pagesOf('mail'),
      hasLength(1),
      reason: 'the tab left keeps its page',
    );
  });

  testWidgets('the system back leaves the pages of a tab left alone while '
      'it pops the shown one', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    await tester.tap(find.text('Plain').last);
    await tester.settleMotion();
    await tester.tap(find.text('route Plain'));
    await tester.settleMotion();
    expect(find.text('Plain.routed 0'), findsOneWidget);
    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    await tester.settleMotion();
    expect(find.text('Plain 0'), findsOneWidget);
    expect(controller.pagesOf('mail'), hasLength(1));
  });

  testWidgets('on an iPad one system back pops one page, the detail '
      'column first', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11);
    await tester.tap(find.text('route List'));
    await tester.settleMotion();
    controller.push('mail', GlassPage(child: _page('Pushed')));
    await tester.settleMotion();
    await tester.tap(find.text('route Pushed'));
    await tester.settleMotion();
    expect(find.text('Pushed.routed 0'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(find.text('Pushed.routed 0'), findsNothing);
    expect(find.text('Pushed 0'), findsOneWidget);
    expect(find.text('List.routed 0'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(find.text('List.routed 0'), findsOneWidget);
    expect(
      controller.pagesOf('mail'),
      hasLength(1),
      reason:
          'the first page '
          'of the detail column stays',
    );
  });

  testWidgets('a route a page pushes on its tab goes back with the system '
      'back, under the tab bar', (tester) async {
    final controller = GlassTabController(initialTab: 'plain');
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    await tester.tap(find.text('route Plain'));
    await tester.settleMotion();
    expect(find.text('Plain.routed 0'), findsOneWidget);
    expect(find.text('Mail'), findsWidgets, reason: 'the tab bar stays');
    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    await tester.settleMotion();
    expect(find.text('Plain.routed 0'), findsNothing);
    expect(find.text('Plain 0'), findsOneWidget);
  });

  testWidgets('selecting the selected tab again pops it to its root', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    await tester.tap(find.text('deeper A'));
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), hasLength(2));
    await tester.tap(find.text('Mail').last);
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), isEmpty);
    expect(
      controller.selectedTab,
      isNull,
      reason:
          'the first tab shown for a controller that selects none is the '
          'selected tab, and a tap on it writes nothing',
    );
    expect(find.text('List 0'), findsOneWidget);
  });

  testWidgets('on an iPad in portrait with the list hidden, a page '
      'deep in the detail keeps the list button before its back button, and '
      'selecting the selected tab again pops it to its root', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    await tester.tap(find.text('deeper A'));
    await tester.settleMotion();
    tester.semantics.tap(_splitSidebar('Hide Sidebar'));
    await tester.settleMotion();
    expect(find.semantics.byLabel('List bar'), findsNothing);
    expect(find.text('A.next 0'), findsOneWidget);
    expect(_backs(tester), ['A bar']);
    final list = _globalRect(_splitSidebar('Show Sidebar').evaluate().single);
    final back = _globalRect(find.semantics.byLabel('A bar').evaluate().single);
    expect(list.top, back.top);
    expect(back.left - list.right, greaterThanOrEqualTo(12));

    await tester.tap(find.text('Mail').last);
    await tester.settleMotion();
    expect(controller.pagesOf('mail'), isEmpty);
    expect(find.text('Nothing open'), findsOneWidget);
    expect(_splitSidebar('Show Sidebar'), findsOneWidget);
    tester.semantics.tap(_splitSidebar('Show Sidebar'));
    await tester.settleMotion();
    expect(find.semantics.byLabel('List bar'), findsOneWidget);
    semantics.dispose();
  });

  for (final (device, size) in const [
    ('a phone', _phone),
    ('an iPad', _iPadPro11),
  ]) {
    testWidgets('on $device pages set in place of two pages replace both '
        'at once', (tester) async {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      await _pump(tester, controller, size);
      await tester.tap(find.text('open A'));
      await tester.settleMotion();
      await tester.tap(find.text('deeper A'));
      await tester.settleMotion();
      expect(controller.pagesOf('mail'), hasLength(2));
      controller.setPages('mail', [const GlassPage(child: _Opener('B'))]);
      await tester.settleMotion();
      await tester.pump();
      expect(find.text('B bar'), findsWidgets);
      expect(find.text('A.next bar', skipOffstage: false), findsNothing);
      expect(find.text('A bar', skipOffstage: false), findsNothing);
    });
  }

  testWidgets('a page leaving keeps its state until it is gone', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    await tester.tap(find.text('open A'));
    await tester.settleMotion();
    await tester.tap(find.text('A 0'));
    await tester.pump();
    controller.popToRoot('mail');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('A 1'), findsOneWidget);
    expect(find.text('A 0'), findsNothing);
    await tester.settleMotion();
    expect(find.text('A 1'), findsNothing);
  });

  testWidgets('a page pushed carries its arguments to its route, and its '
      'stack answers with the page', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    final page = GlassPage<Object?>(
      arguments: 7,
      child: Builder(
        builder: (context) => Text(
          'arguments ${ModalRoute.settingsOf(context)!.arguments}',
        ),
      ),
    );
    GlassTabStack.of(tester.element(find.text('open A'))).push(page);
    await tester.settleMotion();
    expect(find.text('arguments 7'), findsOneWidget);
    expect(
      GlassTabStack.of(tester.element(find.text('arguments 7'))).page,
      same(page),
    );
  });

  testWidgets('one const page pushed twice is two pages', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    const page = GlassPage<Object?>(child: _Opener('Twice'));
    controller
      ..push('mail', page)
      ..push('mail', page);
    await tester.settleMotion();
    expect(tester.takeException(), isNull);
    expect(_backs(tester), ['Twice bar']);
    await tester.tap(find.text('Twice 0'));
    await tester.pump();
    controller.pop('mail');
    await tester.settleMotion();
    expect(find.text('Twice 0'), findsOneWidget);
    expect(_backs(tester), ['List bar']);
  });

  testWidgets('one const page pushed again while it goes back is a page of '
      'its own', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    const page = GlassPage<Object?>(child: _Opener('Again'));
    controller.push('mail', page);
    await tester.settleMotion();
    await tester.tap(find.text('Again 0'));
    await tester.pump();
    controller.pop('mail');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    controller.push('mail', page);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(tester.takeException(), isNull);
    expect(find.text('Again 1'), findsOneWidget);
    expect(find.text('Again 0'), findsOneWidget);
    await tester.settleMotion();
    expect(find.text('Again 0'), findsOneWidget);
    expect(find.text('Again 1'), findsNothing);
  });

  testWidgets('a page with a source zooms out of it', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final link = MotionSource();
    await _pump(tester, controller, _phone);
    GlassTabStack.of(tester.element(find.text('open A'))).push(
      GlassPage(
        child: GlassPageScaffold(
          child: Center(
            child: GlassZoomSource(
              source: link,
              borderRadius: BorderRadius.circular(16),
              child: const SizedBox(
                width: 160,
                height: 100,
                child: ColoredBox(color: Color(0xFF3478F6)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final source = tester.getRect(find.byType(GlassZoomSource));
    GlassTabStack.of(tester.element(find.byType(GlassZoomSource))).push(
      GlassPage(source: link, child: _page('Zoomed')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final page = find.ancestor(
      of: find.text('Zoomed bar'),
      matching: find.byType(GlassPageScaffold),
    );
    final mid = tester.getRect(page);
    expect(mid.width, inExclusiveRange(source.width, _phone.width));
    expect(mid.height, inExclusiveRange(source.height, _phone.height));
    expect(mid.center.dx, moreOrLessEquals(source.center.dx, epsilon: 1));
    await tester.settleMotion();
    expect(find.text('Zoomed 0'), findsOneWidget);
    expect(tester.getRect(page), Offset.zero & _phone);
  });

  group("an app's own pages", () {
    late ValueNotifier<List<String>> names;
    late List<String> removed;
    setUp(() {
      names = ValueNotifier([]);
      removed = [];
    });
    tearDown(() => names.dispose());

    testWidgets('are the stack: a back swipe reports its page once', (
      tester,
    ) async {
      names.value = ['A'];
      await _pumpOwned(tester, names, removed, _phone);
      await tester.settleMotion();
      expect(find.text('A 0'), findsOneWidget);
      await tester.timedDragFrom(
        const Offset(2, 437),
        const Offset(360, 0),
        const Duration(milliseconds: 300),
      );
      await tester.settleMotion();
      expect(removed, ['A']);
      expect(names.value, isEmpty);
      expect(find.text('List 0'), findsOneWidget);
    });

    testWidgets('a selection of the selected tab reports each page, top '
        'first', (tester) async {
      names.value = ['A', 'B'];
      await _pumpOwned(tester, names, removed, _phone);
      await tester.settleMotion();
      expect(find.text('B 0'), findsOneWidget);
      await tester.tap(find.text('Mail').last);
      await tester.settleMotion();
      expect(removed, ['B', 'A']);
      expect(find.text('List 0'), findsOneWidget);
    });

    testWidgets('a navigator that pops two pages in one call reports each '
        'once, top first', (tester) async {
      names.value = ['A', 'B'];
      await _pumpOwned(tester, names, removed, _phone);
      await tester.settleMotion();
      Navigator.of(
        tester.element(find.text('B 0')),
      ).popUntil((route) => route.isFirst);
      await tester.settleMotion();
      expect(removed, ['B', 'A']);
      expect(find.text('List 0'), findsOneWidget);
    });

    testWidgets('a cached page pushed again while it goes back is a page of '
        'its own', (tester) async {
      const page = GlassPage<Object?>(
        key: ValueKey('cached'),
        child: _Opener('Cached'),
      );
      final pages = ValueNotifier<List<GlassPage<Object?>>>([page]);
      addTearDown(pages.dispose);
      tester.view.physicalSize = _phone * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFFFFFFFF),
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: GlassTestScope(
            child: ValueListenableBuilder(
              valueListenable: pages,
              builder: (context, shown, _) => GlassTabScaffold(
                tabs: [
                  GlassTab(
                    id: 'mail',
                    icon: const SizedBox.square(dimension: 24),
                    label: const Text('Mail'),
                    builder: (context) => const _List(),
                    pages: shown,
                    onDidRemovePage: (_) => pages.value = const [],
                  ),
                  GlassTab(
                    id: 'plain',
                    icon: const SizedBox.square(dimension: 24),
                    label: const Text('Plain'),
                    builder: (context) => _page('Plain'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      await tester.tap(find.text('Cached 0'));
      await tester.pump();
      pages.value = const [];
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      pages.value = const [page];
      await tester.pump();
      await tester.pump(glassPumpStep);
      expect(tester.takeException(), isNull);
      await tester.settleMotion();
      expect(find.text('Cached 0'), findsOneWidget);
    });

    testWidgets('a list that holds one page twice asserts', (tester) async {
      const page = GlassPage<Object?>(child: SizedBox());
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFFFFFFFF),
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: GlassTestScope(
            child: GlassTabScaffold(
              tabs: [
                GlassTab(
                  id: 'mail',
                  icon: const SizedBox.square(dimension: 24),
                  label: const Text('Mail'),
                  builder: (context) => const _List(),
                  pages: const [page, page],
                  onDidRemovePage: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.takeException(),
        isA<AssertionError>().having(
          (error) => '${error.message}',
          'message',
          contains('one page twice'),
        ),
      );
    });

    testWidgets('its stack pops through the app', (tester) async {
      names.value = ['A', 'B'];
      await _pumpOwned(tester, names, removed, _phone);
      await tester.settleMotion();
      GlassTabStack.of(tester.element(find.text('B 0'))).pop();
      await tester.settleMotion();
      expect(removed, ['B']);
      expect(find.text('A 0'), findsOneWidget);
    });

    testWidgets("a push on their tab asserts, naming them, through the "
        "tab's stack and through the controller", (tester) async {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      await _pumpOwned(
        tester,
        names,
        removed,
        _phone,
        controller: controller,
      );
      expect(
        () => controller.push('mail', const GlassPage(child: SizedBox())),
        throwsA(
          isA<AssertionError>().having(
            (error) => '${error.message}',
            'message',
            contains('GlassTab.pages'),
          ),
        ),
      );
      controller.popToRoot('mail');
      expect(
        () => GlassTabStack.of(
          tester.element(find.text('open A')),
        ).push(const GlassPage(child: SizedBox())),
        throwsA(
          isA<AssertionError>().having(
            (error) => '${error.message}',
            'message',
            contains('GlassTab.pages'),
          ),
        ),
      );
    });

    for (final keyed in [false, true]) {
      testWidgets('a ${keyed ? 'keyed' : 'keyless'} page made afresh on '
          'every build keeps its state as the width flips', (tester) async {
        names.value = ['A'];
        await _pumpOwned(tester, names, removed, _iPadPro11, keyed: keyed);
        await tester.settleMotion();
        await tester.tap(find.text('A 0'));
        await tester.pump();
        await _pumpOwned(tester, names, removed, _phone, keyed: keyed);
        await tester.settleMotion();
        expect(tester.takeException(), isNull);
        expect(find.text('A 1'), findsOneWidget);
        names.value = [...names.value];
        await tester.settleMotion();
        expect(find.text('A 1'), findsOneWidget);
        await _pumpOwned(tester, names, removed, _iPadPro11, keyed: keyed);
        await tester.settleMotion();
        expect(find.text('A 1'), findsOneWidget);
        expect(removed, isEmpty);
      });
    }

    // Navigator matches pages without keys by their place: once A goes from
    // under B, the route that showed A shows B, with the state A had, and
    // B's own route leaves with its state. Keys keep each page its own.
    for (final keyed in [false, true]) {
      testWidgets('a ${keyed ? 'keyed' : 'keyless'} page whose page below '
          'goes ${keyed ? 'keeps its state' : 'takes the state of the page '
                    'it replaces'}', (tester) async {
        names.value = ['A', 'B'];
        await _pumpOwned(tester, names, removed, _phone, keyed: keyed);
        await tester.settleMotion();
        await tester.tap(find.text('B 0'));
        await tester.pump();
        await tester.tap(find.text('B 1'));
        await tester.pump();
        names.value = ['B'];
        await tester.settleMotion();
        expect(find.text(keyed ? 'B 2' : 'B 0'), findsOneWidget);
        expect(removed, isEmpty);
      });
    }
  });
}
