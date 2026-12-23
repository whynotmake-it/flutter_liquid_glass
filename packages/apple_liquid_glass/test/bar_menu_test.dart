import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_tuning.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _barMenuOpens = Duration(
  microseconds:
      ((MenuTuning.standard.tapOpenDelay + MenuTuning.barItemTapLag) * 1e6)
          .round(),
);

Widget _app(
  Widget page, {
  TextScaler textScaler = TextScaler.noScaling,
}) => MediaQuery(
  data: MediaQueryData(
    size: GlassTestWindows.iPhone.size,
    devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
    padding: GlassTestWindows.iPhone.padding,
    textScaler: textScaler,
  ),
  child: Directionality(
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
  ),
);

var _paintsInBar = 0;

class const _Probe() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => _paintsInBar++;

  @override
  bool shouldRepaint(_Probe oldDelegate) => false;
}

class const _Page() extends StatefulWidget {
  @override
  State<_Page> createState() => _PageState();
}

class _PageState() extends State<_Page> {
  var _on = false;
  var _menu = true;

  void dropMenu() => setState(() => _menu = false);

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Page'),
      trailing: [
        if (_menu)
          GlassBarItem(
            icon: const SizedBox.square(key: Key('menu'), dimension: 22),
            semanticLabel: 'Look',
            menuChildren: [
              GlassMenuItem(
                title: _on ? 'On' : 'Off',
                keepsMenuOpen: true,
                onPressed: () => setState(() => _on = !_on),
              ),
              const GlassMenuItem(title: 'Other'),
            ],
          ),
        GlassBarItem(
          icon: Builder(
            builder: (context) => SizedBox.square(
              key: const Key('plain'),
              dimension: 22,
              child: _inMenu(context as Element)
                  ? null
                  : const CustomPaint(painter: _Probe()),
            ),
          ),
          onPressed: () {},
        ),
      ],
    ),
    child: const SizedBox.expand(),
  );
}

// The menu's overlay stays below its source in the element tree.
bool _inMenu(Element element) =>
    element.findAncestorWidgetOfExactType<GlassMenuAnchor>() != null;

// The opacity of each capsule body the bars draw, leaving ones included.
List<double> _capsules(WidgetTester tester) => [
  for (final probe in tester.probeGlassContainers(
    find.descendant(
      of: find.byType(GlassBarView),
      matching: find.byType(GlassContainer),
    ),
  ))
    for (final body in [...probe.unions, ...probe.leaving])
      if (body.frame.rect != Rect.zero) body.opacity,
];

void main() {
  Future<void> phone(WidgetTester tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(const _Page()));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a selected bar item draws a capsule of the tint 7 past its '
      'glyph and 35.33 tall, its glyph white; a badge centers 2.83 past the '
      "glyph's end and 2.5 above its top", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Bar'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(key: Key('heart'), dimension: 27),
                semanticLabel: 'Like',
                selected: true,
                onPressed: () {},
              ),
              const GlassBarSpacer(),
              GlassBarItem(
                icon: const SizedBox.square(key: Key('bell'), dimension: 25),
                semanticLabel: 'Alerts',
                badge: const SizedBox.square(key: Key('badge'), dimension: 18),
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final heart = tester.getRect(find.byKey(const Key('heart')));
    final capsule = tester.getRect(
      find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is ShapeDecoration &&
            (widget.decoration as ShapeDecoration).shape is StadiumBorder,
      ),
    );
    expect(capsule.width, moreOrLessEquals(heart.width + 14, epsilon: 0.01));
    expect(capsule.height, moreOrLessEquals(35.33, epsilon: 0.01));
    expect(capsule.center.dx, moreOrLessEquals(heart.center.dx, epsilon: 0.01));
    final bell = tester.getRect(find.byKey(const Key('bell')));
    final badge = tester.getRect(find.byKey(const Key('badge')));
    expect(badge.center.dx, moreOrLessEquals(bell.right + 2.83, epsilon: 0.01));
    expect(badge.center.dy, moreOrLessEquals(bell.top - 2.5, epsilon: 0.01));
  });

  testWidgets('a tinted bar item draws its glyph in its tint, and a '
      'selected one its capsule', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const red = Color(0xFFFF3B30);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Bar'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(key: Key('trash'), dimension: 22),
                semanticLabel: 'Delete',
                tint: red,
                onPressed: () {},
              ),
              const GlassBarSpacer(),
              GlassBarItem(
                icon: const SizedBox.square(key: Key('heart'), dimension: 22),
                semanticLabel: 'Like',
                tint: red,
                selected: true,
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final trash = IconTheme.of(tester.element(find.byKey(const Key('trash'))));
    expect(trash.color?.toARGB32(), red.toARGB32());
    final capsule = tester.widget<DecoratedBox>(
      find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is ShapeDecoration &&
            (widget.decoration as ShapeDecoration).shape is StadiumBorder,
      ),
    );
    expect(
      (capsule.decoration as ShapeDecoration).color?.toARGB32(),
      red.toARGB32(),
    );
  });

  testWidgets("a toolbar item's menu opens upward with its first entry "
      'next to the item, or in its order with menuOrder fixed', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<double> firstOverSecond(GlassMenuOrder order) async {
      await tester.pumpWidget(
        _app(
          GlassPageScaffold(
            key: ValueKey(order),
            toolbar: GlassToolbar(
              items: [
                GlassBarItem(
                  icon: const SizedBox.square(key: Key('more'), dimension: 22),
                  semanticLabel: 'More',
                  menuOrder: order,
                  menuChildren: const [
                    GlassMenuItem(title: 'First'),
                    GlassMenuItem(title: 'Second'),
                  ],
                ),
              ],
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('more')));
      await tester.settleMotion();
      return tester.getCenter(find.text('Second')).dy -
          tester.getCenter(find.text('First')).dy;
    }

    expect(await firstOverSecond(GlassMenuOrder.automatic), lessThan(0));
    expect(await firstOverSecond(GlassMenuOrder.fixed), greaterThan(0));
  });

  testWidgets('a bar item with a menu shares a capsule with its neighbours', (
    tester,
  ) async {
    await phone(tester);
    expect(_capsules(tester), [1]);
    final menu = tester.getCenter(find.byKey(const Key('menu')));
    final plain = tester.getCenter(find.byKey(const Key('plain')));
    expect(plain.dx - menu.dx, lessThan(60));
  });

  testWidgets('the menu takes the whole capsule, glyphs included, until it has '
      'closed', (tester) async {
    await phone(tester);
    final bar = find.byType(GlassBarView);
    final plain = tester.getCenter(find.byKey(const Key('plain')));
    final probe = tester.renderObject<RenderCustomPaint>(
      find.descendant(of: bar, matching: find.byType(CustomPaint)).first,
    );

    await tester.tapAt(tester.getCenter(find.byKey(const Key('menu'))));
    await tester.pump();
    await tester.pump(_barMenuOpens);
    await tester.pump(glassPumpStep);
    final copy = find.byKey(const Key('plain')).evaluate().where(_inMenu);
    expect(copy, hasLength(1));
    final near = (copy.single.renderObject! as RenderBox).localToGlobal(
      const Offset(11, 11),
    );
    expect((near - plain).distance, lessThan(12));

    await tester.settleMotion();
    expect(find.text('Off'), findsOneWidget);
    expect(_capsules(tester), isEmpty);
    _paintsInBar = 0;
    probe.markNeedsPaint();
    await tester.pump();
    expect(_paintsInBar, 0);

    await tester.tapAt(const Offset(40, 700));
    await tester.settleMotion();
    expect(find.text('Off'), findsNothing);
    expect(_capsules(tester), [1]);
    expect(find.byKey(const Key('plain')), findsOneWidget);
    probe.markNeedsPaint();
    await tester.pump();
    expect(_paintsInBar, greaterThan(0));
  });

  testWidgets("under Reduce Motion a bar item's menu fades in on its "
      "capsule's edges while the capsule, glyphs included, fades out where it "
      'stands', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: true,
        child: _app(const _Page()),
      ),
    );
    await tester.pump();
    await tester.pump();
    final plain = tester.getCenter(find.byKey(const Key('plain')));
    await tester.tapAt(tester.getCenter(find.byKey(const Key('menu'))));
    await tester.pump();
    await tester.pump(_barMenuOpens);
    Rect? capsule;
    Rect? menu;
    var opacity = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final panels = [
        for (final element in find.byType(GlassSurface).evaluate())
          if (_inMenu(element) &&
              (element.widget as GlassSurface).role == GlassRole.panel)
            (element.widget as GlassSurface).frame!.value,
      ];
      expect(panels, hasLength(2));
      final (source, open) = (panels.first, panels.last);
      capsule ??= source.rect;
      menu ??= open.rect;
      expect(source.rect, capsule);
      expect(open.rect, menu);
      expect(source.opacity, closeTo(1 - open.opacity, 1e-9));
      expect(open.opacity, greaterThanOrEqualTo(opacity));
      opacity = open.opacity;
      final copy = find.byKey(const Key('plain')).evaluate().where(_inMenu);
      final at = (copy.single.renderObject! as RenderBox).localToGlobal(
        const Offset(11, 11),
      );
      expect((at - plain).distance, lessThan(0.01));
    }
    expect(menu!.right, closeTo(capsule!.right, 1e-6));
    expect(menu.top, closeTo(capsule.top, 1e-6));
    expect(opacity, closeTo(1, 0.01));
    expect(_capsules(tester), isEmpty);
  });

  testWidgets("the capsule's glyphs ride the growing blob unstretched", (
    tester,
  ) async {
    await phone(tester);
    await tester.tapAt(tester.getCenter(find.byKey(const Key('menu'))));
    await tester.pump();
    await tester.pump(_barMenuOpens);
    await tester.pumpMotionFrames(4);
    final copy = find.byKey(const Key('plain')).evaluate().where(_inMenu);
    final box = copy.single.renderObject! as RenderBox;
    final origin = box.localToGlobal(Offset.zero);
    final across = box.localToGlobal(const Offset(10, 0)) - origin;
    final down = box.localToGlobal(const Offset(0, 10)) - origin;
    expect(across.distance, moreOrLessEquals(down.distance, epsilon: 1e-6));
  });

  testWidgets('the plain neighbour still takes its own tap', (tester) async {
    var taps = 0;
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Page'),
            trailing: [
              const GlassBarItem(
                icon: SizedBox.square(key: Key('menu'), dimension: 22),
                semanticLabel: 'Look',
                menuChildren: [GlassMenuItem(title: 'Other')],
              ),
              GlassBarItem(
                icon: const SizedBox.square(key: Key('plain'), dimension: 22),
                onPressed: () => taps++,
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tapAt(tester.getCenter(find.byKey(const Key('plain'))));
    await tester.settleMotion();
    expect(taps, 1);
    expect(find.text('Other'), findsNothing);
  });

  group('when the item goes while its menu shows', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tapAt(tester.getCenter(find.byKey(const Key('menu'))));
      await tester.pump();
      await tester.pump(_barMenuOpens);
      await tester.settleMotion();
      expect(find.text('Off'), findsOneWidget);
      expect(_capsules(tester), isEmpty);
    }

    testWidgets('as the page drops it, the capsule of its neighbour shows', (
      tester,
    ) async {
      await phone(tester);
      await open(tester);
      tester.state<_PageState>(find.byType(_Page)).dropMenu();
      await tester.settleMotion();
      expect(find.byKey(const Key('menu')), findsNothing);
      expect(find.text('Off'), findsNothing);
      expect(_capsules(tester), [1]);
    });

    testWidgets('as its page is popped, the menu goes with it', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(_app(const SizedBox.expand()));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          PageRouteBuilder<void>(pageBuilder: (context, _, _) => const _Page()),
        ),
      );
      await tester.settleMotion();
      await open(tester);
      navigator.pop();
      await tester.settleMotion();
      expect(find.byType(_Page), findsNothing);
      expect(find.text('Off'), findsNothing);
    });
  });

  group('while the menu closes', () {
    var plain = 0;
    var below = 0;

    Future<void> closing(WidgetTester tester) async {
      plain = 0;
      below = 0;
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Page'),
              trailing: [
                const GlassBarItem(
                  icon: SizedBox.square(key: Key('menu'), dimension: 22),
                  semanticLabel: 'Look',
                  menuChildren: [GlassMenuItem(title: 'Other')],
                ),
                GlassBarItem(
                  icon: const SizedBox.square(key: Key('plain'), dimension: 22),
                  onPressed: () => plain++,
                ),
              ],
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => below++,
                child: const SizedBox(
                  key: Key('below'),
                  width: 200,
                  height: 60,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.tapAt(tester.getCenter(find.byKey(const Key('menu'))));
      await tester.settleMotion();
      await tester.tapAt(const Offset(40, 500));
      await tester.pumpMotionFrames(20);
      expect(find.text('Other'), findsOneWidget);
    }

    testWidgets('a neighbour in the capsule takes its tap, and the menu goes '
        'on closing', (tester) async {
      await closing(tester);
      final at = tester.getCenter(find.byKey(const Key('plain')).first);
      await tester.tapAt(at);
      await tester.settleMotion();
      expect(plain, 1);
      expect(find.text('Other'), findsNothing);
    });

    testWidgets('what is below the menu takes its tap', (tester) async {
      await closing(tester);
      await tester.tapAt(tester.getCenter(find.byKey(const Key('below'))));
      await tester.settleMotion();
      expect(below, 1);
      expect(find.text('Other'), findsNothing);
    });

    testWidgets('the capsule is back before the springs stop ringing', (
      tester,
    ) async {
      await closing(tester);
      await tester.pumpMotionFrames(25);
      expect(find.text('Other'), findsNothing);
      expect(_capsules(tester), [1]);
    });

    testWidgets('a tap on the item that opened it opens it again', (
      tester,
    ) async {
      await closing(tester);
      await tester.tapAt(tester.getCenter(find.byKey(const Key('menu')).first));
      await tester.settleMotion();
      expect(find.text('Other'), findsOneWidget);
      expect(plain, 0);
    });
  });

  testWidgets('the open menu follows the entries the page declares', (
    tester,
  ) async {
    await phone(tester);
    await tester.tapAt(tester.getCenter(find.byKey(const Key('menu'))));
    await tester.pump();
    await tester.settleMotion();
    await tester.tap(find.text('Off'));
    await tester.settleMotion();
    expect(find.text('On'), findsOneWidget);
    expect(find.text('Off'), findsNothing);
  });

  testWidgets('a navigation bar with no room for its trailing items keeps '
      'those nearest its leading side and an overflow button whose menu '
      'holds the rest, and gives up its title', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final pressed = <int>[];
    Widget page(int count) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Title'),
        trailing: [
          for (var i = 0; i < count; i++)
            GlassBarItem(
              icon: SizedBox.square(key: Key('i$i'), dimension: 22),
              semanticLabel: 'Item $i',
              onPressed: () => pressed.add(i),
            ),
        ],
      ),
      child: const SizedBox.expand(),
    );
    await tester.pumpWidget(_app(page(6)));
    await tester.pump();
    await tester.pump();
    expect(find.bySemanticsLabel('More'), findsNothing);
    expect(find.bySemanticsLabel('Item 5'), findsOneWidget);

    await tester.pumpWidget(_app(page(8)));
    await tester.settleMotion();
    for (var i = 0; i < 6; i++) {
      expect(find.bySemanticsLabel('Item $i'), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Item 6'), findsNothing);
    expect(find.bySemanticsLabel('Item 7'), findsNothing);
    final more = tester.getRect(find.bySemanticsLabel('More'));
    expect(
      more.right,
      greaterThan(tester.getRect(find.byKey(const Key('i5'))).right),
    );
    // The 38 point button ends 4 inside the capsule, 16 from the edge.
    expect(more.center.dx, moreOrLessEquals(402 - 16 - 4 - 19, epsilon: 0.5));

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump(_barMenuOpens);
    await tester.settleMotion();
    final six = tester.getRect(find.text('Item 6'));
    final seven = tester.getRect(find.text('Item 7'));
    expect(six.top, lessThan(seven.top));
    await tester.tap(find.text('Item 7'));
    await tester.settleMotion();
    expect(pressed, [7]);
  });

  testWidgets("an item that shows its icon takes its label's text as its "
      'title, in its overflow row and for screen readers; an item with a '
      'menu representation shows that row, a custom item too', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final pressed = <String>[];
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Title'),
            trailing: [
              for (var i = 0; i < 6; i++)
                GlassBarItem(
                  icon: const SizedBox.square(dimension: 22),
                  label: Text('Item $i'),
                  onPressed: () => pressed.add('$i'),
                ),
              GlassBarItem(
                icon: const SizedBox.square(dimension: 22),
                label: const Text('Plain'),
                onPressed: () {},
                menuRepresentation: GlassMenuItem(
                  title: 'Represented',
                  onPressed: () => pressed.add('represented'),
                ),
              ),
              GlassBarItem.custom(
                child: const SizedBox.square(dimension: 22),
                menuRepresentation: GlassMenuItem(
                  title: 'Custom',
                  onPressed: () => pressed.add('custom'),
                ),
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Item 0'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump(_barMenuOpens);
    await tester.settleMotion();
    expect(find.text('Represented'), findsOneWidget);
    expect(find.text('Plain'), findsNothing);
    expect(find.text('Custom'), findsOneWidget);
    await tester.tap(find.text('Custom'));
    await tester.settleMotion();
    expect(pressed, ['custom']);
  });

  testWidgets('leading items with no room beside the overflow button alone '
      'all go into its menu, before the trailing ones', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final pressed = <String>[];
    GlassBarItem item(String name) => GlassBarItem(
      icon: const SizedBox.square(dimension: 22),
      semanticLabel: name,
      onPressed: () => pressed.add(name),
    );
    Widget page(int leading) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Title'),
        leading: [for (var i = 0; i < leading; i++) item('Lead $i')],
        trailing: [item('Trail')],
      ),
      child: const SizedBox.expand(),
    );
    // An item that went into the menu keeps an empty node.
    bool shows(String label) {
      final found = find.bySemanticsLabel(label);
      return found.evaluate().isNotEmpty && !tester.getRect(found).isEmpty;
    }

    await tester.pumpWidget(_app(page(6)));
    await tester.settleMotion();
    expect(shows('More'), isFalse);
    expect(shows('Lead 5'), isTrue);
    expect(shows('Trail'), isTrue);

    await tester.pumpWidget(_app(page(7)));
    await tester.settleMotion();
    for (var i = 0; i < 7; i++) {
      expect(shows('Lead $i'), isFalse);
    }
    expect(shows('Trail'), isFalse);
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump(_barMenuOpens);
    await tester.settleMotion();
    final rows = [
      for (var i = 0; i < 7; i++) 'Lead $i',
      'Trail',
    ].map((name) => tester.getRect(find.text(name)).top).toList();
    for (var i = 1; i < rows.length; i++) {
      expect(rows[i], greaterThan(rows[i - 1]));
    }
    await tester.tap(find.text('Lead 2'));
    await tester.settleMotion();
    expect(pressed, ['Lead 2']);
  });

  group('a title with a menu', () {
    // An item that went into the menu keeps an empty node.
    bool shows(WidgetTester tester, String label) {
      final found = find.bySemanticsLabel(label);
      return found.evaluate().isNotEmpty && !tester.getRect(found).isEmpty;
    }

    GlassBarItem item(String name, [List<String>? pressed]) => GlassBarItem(
      icon: const SizedBox.square(dimension: 22),
      semanticLabel: name,
      onPressed: () => pressed?.add(name),
    );

    Widget page({
      required int leading,
      required int trailing,
      String title = 'Ti',
      bool menu = true,
      bool rich = false,
      List<String>? pressed,
    }) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: rich ? Text.rich(TextSpan(text: title)) : Text(title),
        titleMenu: menu
            ? [
                GlassMenuItem(
                  title: 'Rename',
                  onPressed: () => pressed?.add('Rename'),
                ),
              ]
            : null,
        leading: [for (var i = 0; i < leading; i++) item('Lead $i', pressed)],
        trailing: [
          for (var i = 0; i < trailing; i++) item('Item $i', pressed),
        ],
      ),
      child: const SizedBox.expand(),
    );

    testWidgets("opens a menu that grows with the text size past the title's "
        'cap', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          page(leading: 0, trailing: 0),
          textScaler: const TextScaler.linear(2),
        ),
      );
      await tester.settleMotion();
      await tester.tap(find.text('Ti'));
      await tester.settleMotion();
      final row = tester.renderObject<RenderParagraph>(
        find.text('Rename').last,
      );
      expect(row.textScaler.scale(17), greaterThan(17 * 1.25 + 1));
    });

    testWidgets('keeps its room while the trailing items overflow, where a '
        'plain title gives it up first', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(_app(page(leading: 3, trailing: 6)));
      await tester.pump();
      expect(shows(tester, 'Item 0'), isTrue);
      expect(shows(tester, 'Item 1'), isFalse);
      expect(shows(tester, 'More'), isTrue);
      expect(shows(tester, 'Lead 2'), isTrue);
      expect(find.text('Ti'), paints..paragraph());

      await tester.pumpWidget(_app(page(leading: 3, trailing: 6, title: 'T')));
      await tester.settleMotion();
      expect(shows(tester, 'Item 1'), isTrue);
      expect(shows(tester, 'Item 2'), isFalse);

      await tester.pumpWidget(
        _app(page(leading: 3, trailing: 6, menu: false)),
      );
      await tester.settleMotion();
      expect(shows(tester, 'Item 2'), isTrue);
      expect(shows(tester, 'Item 3'), isFalse);
    });

    testWidgets('a rich title that grows sends the trailing items into the '
        'overflow as a plain one does', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(page(leading: 3, trailing: 6, title: 'T', rich: true)),
      );
      await tester.settleMotion();
      expect(shows(tester, 'Item 1'), isTrue);

      await tester.pumpWidget(
        _app(page(leading: 3, trailing: 6, rich: true)),
      );
      await tester.settleMotion();
      expect(shows(tester, 'Item 0'), isTrue);
      expect(shows(tester, 'Item 1'), isFalse);
    });

    testWidgets('squeezed narrower than its circle stays inside its room', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Ti'),
              titleMenu: [GlassMenuItem(title: 'Rename', onPressed: () {})],
              trailing: const [
                GlassBarItem.custom(
                  child: SizedBox(key: Key('wide'), width: 340),
                ),
              ],
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.settleMotion();
      expect(tester.takeException(), isNull);
      // The title's room ends 12 points before the custom item's capsule,
      // whose content stands 4 points in.
      final end = tester.getRect(find.byKey(const Key('wide'))).left - 4 - 12;
      final button = tester.getRect(
        find
            .ancestor(
              of: find.text('Ti'),
              matching: find.byType(RawGlassButton),
            )
            .first,
      );
      expect(button.left, 16);
      expect(end - button.left, closeTo(10, 0.01));
      expect(button.right, lessThanOrEqualTo(end + 0.01));
      expect(shows(tester, 'More'), isFalse);
    });

    testWidgets('with no room left heads the overflow menu with its own, '
        'before the leading and trailing items', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final pressed = <String>[];
      await tester.pumpWidget(
        _app(page(leading: 7, trailing: 2, pressed: pressed)),
      );
      await tester.settleMotion();
      expect(shows(tester, 'More'), isTrue);
      expect(shows(tester, 'Lead 0'), isFalse);
      expect(shows(tester, 'Item 0'), isFalse);
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pump(_barMenuOpens);
      await tester.settleMotion();
      final rows = [
        'Rename',
        for (var i = 0; i < 7; i++) 'Lead $i',
        'Item 0',
        'Item 1',
      ].map((name) => tester.getRect(find.text(name).last).top).toList();
      for (var i = 1; i < rows.length; i++) {
        expect(rows[i], greaterThan(rows[i - 1]));
      }
      await tester.tap(find.text('Rename').last);
      await tester.settleMotion();
      expect(pressed, ['Rename']);
    });
  });

  testWidgets('Tab reaches the kept items and the overflow button, never a '
      'hidden one', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget page(int count) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Title'),
        trailing: [
          for (var i = 0; i < count; i++)
            GlassBarItem(
              icon: SizedBox.square(key: Key('i$i'), dimension: 22),
              semanticLabel: 'Item $i',
              onPressed: () {},
            ),
        ],
      ),
      child: const SizedBox.expand(),
    );
    String? focused() {
      String? found;
      bool visit(SemanticsNode node) {
        final data = node.getSemanticsData();
        if (data.flagsCollection.isFocused == Tristate.isTrue) {
          found = data.label;
          return false;
        }
        node.visitChildren(visit);
        return found == null;
      }

      final root = tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode;
      if (root != null) visit(root);
      return found;
    }

    final handle = tester.ensureSemantics();
    for (final (count, expected) in [
      (6, ['Item 0', 'Item 1', 'Item 2', 'Item 3', 'Item 4', 'Item 5']),
      (
        8,
        ['Item 0', 'Item 1', 'Item 2', 'Item 3', 'Item 4', 'Item 5', 'More'],
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(page(count)));
      await tester.settleMotion();
      final seen = <String>[];
      for (var i = 0; i < count + 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final label = focused();
        if (label != null && !seen.contains(label)) seen.add(label);
      }
      expect(seen, expected, reason: '$count items');
    }
    handle.dispose();
  });
}
