import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _page(String name) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(title: Text(name)),
  child: ListView(children: [Text('$name page')]),
);

GlassTab _tab(String id, String title) => GlassTab(
  id: id,
  icon: const SizedBox.square(dimension: 24),
  label: Text(title),
  builder: (context) => _page(title),
);

Future<void> _pumpBar(WidgetTester tester, GlassSearchController search) async {
  GlassTestWindows.iPhone.apply(tester);
  await tester.pumpWidget(
    GlassTestApp(
      home: GlassTabScaffold(
        tabs: [
          _tab('inbox', 'Inbox'),
          _tab('drafts', 'Drafts'),
          _tab('sent', 'Sent'),
        ],
        search: GlassTabBarSearch(controller: search),
        searchBuilder: (context) => _page('Search'),
      ),
    ),
  );
  await tester.settleMotion();
}

List<SemanticsNode> _tabNodes() => find.semantics
    .byPredicate((node) => node.getSemanticsData().role == SemanticsRole.tab)
    .evaluate()
    .toList();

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

Finder get _selector => find
    .descendant(
      of: find.byType(GlassTabBar),
      matching: find.byType(RawGlassSelector),
    )
    .first;

GlassSelectorCollapse _collapse(WidgetTester tester) =>
    tester.widget<RawGlassSelector>(_selector).collapse!;

// The circle the bar's selector draws, in the window.
Rect _circle(WidgetTester tester) {
  final box = tester.renderObject<RenderBox>(_selector);
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    _collapse(tester).circleIn(box.size),
  );
}

Offset _titleCenter(WidgetTester tester, String title) => tester.getCenter(
  find
      .descendant(of: find.byType(GlassTabBar), matching: find.text(title))
      .first,
);

void _expectNear(Rect actual, Rect expected) {
  expect(actual.left, moreOrLessEquals(expected.left, epsilon: 0.5));
  expect(actual.top, moreOrLessEquals(expected.top, epsilon: 0.5));
  expect(actual.right, moreOrLessEquals(expected.right, epsilon: 0.5));
  expect(actual.bottom, moreOrLessEquals(expected.bottom, epsilon: 0.5));
}

void _expectTabsAtTitles(WidgetTester tester) {
  final nodes = _tabNodes();
  expect([for (final node in nodes) node.label], ['Inbox', 'Drafts', 'Sent']);
  for (final node in nodes) {
    expect(
      _globalRect(node).contains(_titleCenter(tester, node.label)),
      isTrue,
      reason: '${node.label} stands at its title',
    );
  }
}

void main() {
  late GlassSearchController search;

  setUp(() => search = GlassSearchController());
  tearDown(() => search.dispose());

  testWidgets('the expanded bar reads a tab node at each tab', (tester) async {
    await _pumpBar(tester, search);
    _expectTabsAtTitles(tester);
  });

  testWidgets('beside the search, once the typing ends, the bar reads one '
      'tab node at its circle: the selected tab, whose tap leaves the '
      'search onto it', (tester) async {
    await _pumpBar(tester, search);
    await tester.selectGlassTab('drafts');
    await tester.openGlassSearch();
    expect(search.isOpen, isTrue);
    expect(_collapse(tester).takesFinger, isFalse);
    expect(_tabNodes(), isEmpty, reason: 'the circle fades out while typing');

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.settleMotion();
    expect(search.isOpen, isTrue);
    expect(_collapse(tester).takesFinger, isTrue);

    final nodes = _tabNodes();
    expect(nodes, hasLength(1));
    final circle = nodes.single;
    expect(circle.label, 'Drafts');
    expect(circle.flagsCollection.isSelected, Tristate.isTrue);
    _expectNear(_globalRect(circle), _circle(tester));
    _expectNear(_globalRect(circle), const Rect.fromLTWH(28, 798, 48, 48));

    tester.semantics.tap(
      find.semantics.byPredicate(
        (node) => node.getSemanticsData().role == SemanticsRole.tab,
      ),
    );
    await tester.settleMotion();
    expect(search.isOpen, isFalse);
    expect(find.text('Drafts page'), findsOneWidget);
    _expectTabsAtTitles(tester);
  });

  testWidgets('while the bar fades over the typing field, no tab reads or '
      'takes a finger', (tester) async {
    await _pumpBar(tester, search);
    final selector = tester.renderObject<RenderBox>(_selector);
    bool hitsBar(Offset at) =>
        tester.hitTestOnBinding(at).path.any((e) => e.target == selector);

    Future<int> stepUntilRest() async {
      var fading = 0;
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(glassPumpStep);
        if (!search.isOpen || _collapse(tester).takesFinger) continue;
        fading++;
        expect(_tabNodes(), isEmpty, reason: 'frame $frame');
        expect(hitsBar(_circle(tester).center), isFalse, reason: '$frame');
      }
      return fading;
    }

    search.openView();
    expect(await stepUntilRest(), greaterThan(0));
    await tester.tap(find.bySemanticsLabel('Close'));
    expect(await stepUntilRest(), greaterThan(0));
    expect(_tabNodes(), hasLength(1), reason: 'the circle takes taps again');
  });
}
