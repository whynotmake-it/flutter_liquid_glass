import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'conformance/harness.dart' show globalRect;

Widget _app(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MediaQuery(
      data: MediaQueryData(
        size: GlassTestWindows.iPhone.size,
        devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
        padding: GlassTestWindows.iPhone.padding,
      ),
      child: Directionality(
        textDirection: direction,
        child: GlassTestScope(child: child),
      ),
    );

Widget _page({
  Widget? title,
  Widget? largeTitle,
  Widget? leading,
  Widget? trailing,
  ScrollController? controller,
}) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    title: title,
    largeTitle: largeTitle,
    leading: [if (leading != null) GlassBarItem.custom(child: leading)],
    trailing: [if (trailing != null) GlassBarItem.custom(child: trailing)],
  ),
  child: GlassContentScroll(
    child: ListView(
      controller: controller,
      children: [
        for (var i = 0; i < 40; i++)
          SizedBox(height: 50, child: Text('Row $i')),
      ],
    ),
  ),
);

MotionPose _titleLook(WidgetTester tester) => tester
    .widgetList<MotionTransition>(find.byType(MotionTransition))
    .firstWhere((transition) => transition.pose != null)
    .pose!
    .value;

double _titleOpacity(WidgetTester tester) => _titleLook(tester).opacity;

void main() {
  testWidgets("a bar's background fills the page from its top, under the "
      'status bar, down to the end of the bar (bars-api passport)', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    const orange = Color(0xFFFF8D28);
    const style = GlassNavigationBarStyle(backgroundColor: orange);
    Finder fill() => find
        .ancestor(
          of: find.text('A'),
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        )
        .first;
    await tester.pumpWidget(
      _app(
        const GlassPageScaffold(
          navigationBar: GlassNavigationBar(title: Text('A'), style: style),
          child: SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    expect(
      fill(),
      paints..rect(
        rect: const Rect.fromLTRB(0, -62, 402, 54),
        color: orange,
      ),
    );

    await tester.pumpWidget(
      _app(
        const Align(
          alignment: Alignment.topCenter,
          child: GlassNavigationBar(title: Text('A'), style: style),
        ),
      ),
    );
    await tester.pump();
    expect(
      fill(),
      paints..rect(rect: const Rect.fromLTRB(0, 0, 402, 54), color: orange),
    );
  });

  testWidgets('a title of text lets a hit through to what lies under the '
      'bar, and a title that takes input keeps it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page(title: const Text('Notes'))));
    await tester.pump();
    final paragraph = tester.renderObject(find.text('Notes'));
    final hit = tester.hitTestOnBinding(tester.getCenter(find.text('Notes')));
    final targets = hit.path.map((entry) => entry.target);
    expect(targets, isNot(contains(paragraph)));
    expect(
      targets,
      contains(tester.renderObject(find.byType(Scrollable))),
      reason: 'the hit reaches the content under the bar',
    );

    var taps = 0;
    await tester.pumpWidget(
      _app(
        _page(
          title: GestureDetector(
            onTap: () => taps++,
            child: const Text('Notes'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Notes'));
    expect(taps, 1);

    await tester.pumpWidget(
      _app(
        _page(
          title: GlassButton(
            onPressed: () => taps++,
            child: const Text('Notes'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Notes'));
    await tester.pump(const Duration(seconds: 1));
    expect(taps, 2, reason: 'a glass button for a title is pressed');
  });

  testWidgets('the title is a heading node of its own, read after the '
      'leading side and before the page', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        _page(
          title: const Text('Settings'),
          leading: const Text('Back'),
        ),
      ),
    );
    await tester.pump();
    final title = tester.getSemantics(find.text('Settings'));
    expect(title.label, 'Settings');
    expect(title.flagsCollection.isHeader, isTrue);
    expect(title.childrenCount, 0);

    final order = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    expect(order.indexOf('Back'), lessThan(order.indexOf('Settings')));
    expect(order.indexOf('Settings'), lessThan(order.indexOf('Row 0')));
    semantics.dispose();
  });

  testWidgets('a pushed page reads its back button and title before its '
      'rows', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      GlassTestApp(
        navigatorKey: navigator,
        home: _page(title: const Text('Library')),
      ),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (context) => _page(title: const Text('Settings')),
        ),
      ),
    );
    await tester.settleMotion();
    final order = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    final back = order.indexWhere((label) => label.contains('Library'));
    expect(back, isNonNegative, reason: '$order');
    expect(back, lessThan(order.indexOf('Settings')));
    expect(order.indexOf('Settings'), lessThan(order.indexOf('Row 0')));
    final node = tester.semantics.simulatedAccessibilityTraversal().firstWhere(
      (node) => node.label.contains('Library'),
    );
    expect(
      (Offset.zero & const Size(402, 874)).contains(
        globalRect(tester, node).center,
      ),
      isTrue,
      reason: 'the page slid in, and so did its nodes',
    );
    semantics.dispose();
  });

  testWidgets("the item padding is where the bar's outer items stand, "
      'after the window buttons on the same gap', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late EdgeInsets padding;
    const lead = Key('lead');
    const trail = Key('trail');
    await tester.pumpWidget(
      _app(
        GlassEnvironmentOverride(
          windowControls: const GlassWindowControls(
            left: 80,
            lineCenter: 62 + 54 / 2,
          ),
          child: Builder(
            builder: (context) {
              padding = GlassNavigationBar.itemPaddingOf(context);
              return _page(
                title: const Text('Notes'),
                leading: const SizedBox(key: lead, width: 36, height: 36),
                trailing: const SizedBox(key: trail, width: 36, height: 36),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
    expect(padding, const EdgeInsets.only(left: 80 + 16, right: 16));
    final leading = tester.getRect(find.byKey(lead));
    final trailing = tester.getRect(find.byKey(trail));
    // A custom item stands 4 inside its capsule.
    expect(leading.left, padding.left + 4);
    expect(402 - trailing.right, padding.right + 4);
  });

  testWidgets('a pushed page reads its toolbar after its rows', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      GlassTestApp(
        navigatorKey: navigator,
        home: _page(title: const Text('Library')),
      ),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (context) => GlassPageScaffold(
            navigationBar: const GlassNavigationBar(title: Text('Notes')),
            toolbar: GlassToolbar(
              items: [
                GlassBarItem(
                  label: const Text('Share'),
                  semanticLabel: 'Share',
                  onPressed: () {},
                ),
              ],
            ),
            child: ListView(
              children: [
                for (var i = 0; i < 4; i++)
                  SizedBox(height: 50, child: Text('Row $i')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final order = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    final back = order.indexWhere((label) => label.contains('Library'));
    expect(back, lessThan(order.indexOf('Row 0')), reason: '$order');
    expect(order.indexOf('Row 3'), lessThan(order.indexOf('Share')));
    semantics.dispose();
  });

  testWidgets('a subtitle turns the title 15 semibold over 12 regular, the '
      'lines touching, centered where the title alone stands', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        const GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: Text('Inbox'),
            subtitle: Text('Updated just now'),
          ),
          child: SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    final title = tester.getRect(find.text('Inbox'));
    final subtitle = tester.getRect(find.text('Updated just now'));
    expect(title.top, moreOrLessEquals(62 + 5.67, epsilon: 0.5));
    expect(subtitle.top, moreOrLessEquals(62 + 23.67, epsilon: 0.5));
    expect(subtitle.top, moreOrLessEquals(title.bottom, epsilon: 0.5));
    expect(title.center.dx, moreOrLessEquals(201, epsilon: 0.5));
    expect(subtitle.center.dx, moreOrLessEquals(201, epsilon: 0.5));
    TextStyle styleOf(String text) => tester
        .widget<RichText>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .text
        .style!;
    expect(styleOf('Inbox').fontSize, 15);
    expect(styleOf('Inbox').fontWeight, FontWeight.w600);
    expect(styleOf('Updated just now').fontSize, 12);
  });

  testWidgets('the title and its subtitle take none of the ambient text '
      'style', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<void> pumpUnder(GlassNavigationBar bar) => tester.pumpWidget(
      _app(
        DefaultTextStyle(
          style: const TextStyle(
            height: 3,
            decoration: TextDecoration.underline,
          ),
          textAlign: TextAlign.right,
          child: GlassPageScaffold(
            navigationBar: bar,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    void expectOwn(String text) {
      final paragraph = tester.widget<RichText>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      );
      expect(paragraph.text.style!.height, isNot(3), reason: text);
      expect(paragraph.text.style!.decoration, isNull, reason: text);
      expect(paragraph.textAlign, TextAlign.start, reason: text);
    }

    await pumpUnder(const GlassNavigationBar(title: Text('Inbox')));
    await tester.pump();
    expectOwn('Inbox');
    await pumpUnder(
      const GlassNavigationBar(
        title: Text('Inbox'),
        subtitle: Text('Updated just now'),
      ),
    );
    await tester.pump();
    expectOwn('Inbox');
    expectOwn('Updated just now');
  });

  testWidgets('on a 440 point phone the large title and the outer items '
      'stand 20 points in', (tester) async {
    tester.view.physicalSize = const Size(440 * 3, 956 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(440, 956),
          devicePixelRatio: 3,
          padding: EdgeInsets.only(top: 62, bottom: 34),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassEnvironmentOverride(
            formFactor: GlassFormFactor.phone,
            child: GlassTestScope(
              child: GlassPageScaffold(
                navigationBar: GlassNavigationBar(
                  largeTitle: const Text('Library'),
                  trailing: [
                    GlassBarItem(
                      icon: const SizedBox.square(
                        key: Key('add'),
                        dimension: 22,
                      ),
                      semanticLabel: 'Add',
                      onPressed: () {},
                    ),
                  ],
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    Rect rectOf(Element element) {
      final box = element.renderObject! as RenderBox;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    final large = [
      for (final element in find.text('Library').evaluate()) rectOf(element),
    ].reduce((a, b) => a.height > b.height ? a : b);
    expect(large.left, moreOrLessEquals(20, epsilon: 0.01));
    expect(
      tester.getCenter(find.byKey(const Key('add'))).dx,
      moreOrLessEquals(440 - 20 - 22, epsilon: 0.01),
    );
  });

  testWidgets('a large title in the bar stands in the row at 34 points bold '
      'from the leading side, 11.67 down, with no area under the row', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            largeTitle: const Text('Library'),
            largeTitleInBar: true,
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(dimension: 22),
                semanticLabel: 'Add',
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    final bar = tester.widget<GlassNavigationBar>(
      find.byType(GlassNavigationBar),
    );
    expect(bar.preferredSize.height, 54);
    expect(find.text('Library'), findsOneWidget);
    final title = tester.getRect(find.text('Library'));
    expect(title.left, moreOrLessEquals(16, epsilon: 0.01));
    expect(title.top, moreOrLessEquals(62 + 11.67, epsilon: 0.01));
    final style = tester
        .widget<RichText>(
          find.descendant(
            of: find.text('Library'),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style!;
    expect(style.fontSize, 34);
    expect(style.fontWeight, FontWeight.w700);
  });

  testWidgets('a large subtitle stands 38.33 under the large title in 11 '
      'point medium, and the bar grows to 125.33', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        const GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            largeTitle: Text('Inbox'),
            largeSubtitle: Text('3 unread'),
          ),
          child: SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    final bar = tester.widget<GlassNavigationBar>(
      find.byType(GlassNavigationBar),
    );
    expect(bar.preferredSize.height, moreOrLessEquals(125.33, epsilon: 0.01));
    final title = tester.getRect(find.text('Inbox').last);
    final subtitle = tester.getRect(find.text('3 unread'));
    expect(subtitle.top - title.top, moreOrLessEquals(38.33, epsilon: 0.01));
    final style = tester
        .widget<RichText>(
          find.descendant(
            of: find.text('3 unread'),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style!;
    expect(style.fontSize, 11);
    expect(style.fontWeight, FontWeight.w500);
  });

  testWidgets('the inline title sits on the center when it fits, else from '
      'the leading side, level with the capsules', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const side = SizedBox(width: 36, height: 36);
    await tester.pumpWidget(
      _app(_page(title: const Text('Title'), leading: side, trailing: side)),
    );
    await tester.pump();
    expect(tester.getCenter(find.text('Title')).dx, 201);
    expect(tester.getCenter(find.text('Title')).dy, 62 + 22);
    await tester.pumpWidget(
      _app(
        _page(
          title: const Text('A title much too long to stand centered'),
          leading: const SizedBox(width: 120, height: 36),
          trailing: side,
        ),
      ),
    );
    await tester.pump();
    final title = tester.getRect(
      find.text('A title much too long to stand centered'),
    );
    expect(title.left, 16 + 128 + 12);
    expect(title.right, lessThanOrEqualTo(402 - 16 - 44 - 12));
  });

  testWidgets('an inline title wider than 75 points goes once its room is '
      'narrower, and a narrower one truncates down to nothing', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    Future<bool> shown(String text, {required double room}) async {
      await tester.pumpWidget(
        _app(
          _page(
            title: Text(text),
            trailing: SizedBox(width: 350 - room, height: 36),
          ),
        ),
      );
      await tester.pump();
      final read = find.bySemanticsLabel(text).evaluate().isNotEmpty;
      final layout = find.ancestor(
        of: find.text(text),
        matching: find.byType(CustomSingleChildLayout),
      );
      final painted = paints..paragraph();
      expect(layout, read ? painted : isNot(painted));
      return read;
    }

    // The test font draws 17 points a letter.
    expect(await shown('Hi', room: 50), isTrue);
    expect(await shown('Abcd', room: 20), isTrue);
    expect(await shown('Abcd', room: 0), isFalse);
    expect(await shown('A long title', room: 50), isFalse);
    expect(await shown('A long title', room: 70), isFalse);
    expect(await shown('A long title', room: 75), isTrue);
    expect(await shown('A long title', room: 80), isTrue);
    semantics.dispose();
  });

  testWidgets('a finger on a bar button lifts its capsule at once, and the '
      'tap presses the button', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var pressed = 0;
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Title'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(dimension: 22),
                semanticLabel: 'Edit',
                onPressed: () => pressed++,
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    double widest() => tester
        .widgetList<GlassSurface>(find.byType(GlassSurface))
        .map((surface) => surface.frame?.value.scaleX ?? 1)
        .fold(1, (a, b) => a > b ? a : b);
    expect(widest(), 1);
    final gesture = await tester.startGesture(
      globalRect(
        tester,
        tester.getSemantics(find.bySemanticsLabel('Edit')),
      ).center,
    );
    await tester.pumpMotionFrames(5);
    expect(widest(), greaterThan(1.05));
    await gesture.up();
    await tester.settleMotion();
    expect(pressed, 1);
    expect(widest(), 1);
  });

  testWidgets('right to left, the leading capsule stands at the right', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        _page(
          title: const Text('Title'),
          leading: const SizedBox(key: Key('leading'), width: 36, height: 36),
        ),
        direction: TextDirection.rtl,
      ),
    );
    await tester.pump();
    expect(
      tester.getTopRight(find.byKey(const Key('leading'))).dx,
      402 - 16 - 4,
    );
  });

  testWidgets('a large title scrolls away with the content, then the '
      'inline title rises in', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(_page(largeTitle: const Text('Notes'), controller: controller)),
    );
    await tester.pump();
    expect(tester.getTopLeft(find.text('Row 0')).dy, 62 + 54 + 52);
    final large = find.text('Notes').last;
    final rest = tester.getTopLeft(large).dy;
    expect(_titleOpacity(tester), 0);
    controller.jumpTo(20);
    await tester.pump();
    expect(tester.getTopLeft(large).dy, rest - 20);
    await tester.settleMotion();
    expect(controller.offset, 20);
    expect(_titleOpacity(tester), 0);
    controller.jumpTo(60);
    await tester.pump(glassPumpStep);
    expect(_titleOpacity(tester), 1);
    controller.jumpTo(0);
    await tester.pump(glassPumpStep);
    await tester.timedDrag(
      find.byType(ListView),
      const Offset(0, -120),
      const Duration(milliseconds: 600),
    );
    await tester.pump(glassPumpStep);
    expect(_titleOpacity(tester), inExclusiveRange(0, 1));
    await tester.settleMotion();
    expect(_titleOpacity(tester), 1);
  });

  testWidgets('under Reduce Motion from the tree the inline title switches '
      'in the frame the content passes it, without a rise', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: true,
        child: _app(_page(largeTitle: const Text('Notes'))),
      ),
    );
    await tester.pump();
    expect(_titleOpacity(tester), 0);
    await tester.timedDrag(
      find.byType(ListView),
      const Offset(0, -120),
      const Duration(milliseconds: 600),
    );
    await tester.pump(glassPumpStep);
    expect(_titleLook(tester), MotionPose.identity);
  });

  testWidgets('a scroll left with the large title partly away springs to '
      'the nearer end', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(_page(largeTitle: const Text('Notes'), controller: controller)),
    );
    await tester.pump();
    await tester.timedDrag(
      find.byType(ListView),
      const Offset(0, -20),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    await tester.timedDrag(
      find.byType(ListView),
      const Offset(0, -36),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(52, 0.5));
  });

  testWidgets('the edge under a large title bar is hard and covers only the '
      'row, once the title has gone', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(_page(largeTitle: const Text('Notes'), controller: controller)),
    );
    await tester.pump();
    final top = tester
        .widgetList<ScrollEdgeBand>(find.byType(ScrollEdgeBand))
        .map((edge) => edge.details)
        .firstWhere((details) => details.edge == AxisDirection.up);
    expect(top.hard, isTrue);
    expect(top.extent, 62 + 54);
    expect(top.systemExtent, 62, reason: 'the status bar, not the bar');
    controller.jumpTo(40);
    await tester.settleMotion();
    expect(top.presence.value, 0);
    controller.jumpTo(100);
    await tester.settleMotion();
    expect(top.presence.value, 1);
  });

  testWidgets('the theme colors the titles', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassTheme(
          data: const GlassThemeData(
            styles: [
              GlassNavigationBarStyle(
                foregroundColor: Color(0xFF123456),
              ),
            ],
          ),
          child: _page(title: const Text('Title')),
        ),
      ),
    );
    final style = DefaultTextStyle.of(tester.element(find.text('Title'))).style;
    expect(style.color, isSameColorAs(const Color(0xFF123456)));
    expect(style.fontSize, 17);
  });

  testWidgets('a tab scaffold that rebuilds leaves the page its scroll view: '
      'the large title stays away', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late StateSetter rebuild;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return GlassTabScaffold(
              tabs: [
                for (final name in ['One', 'Two'])
                  GlassTab(
                    id: name,
                    icon: const SizedBox(),
                    label: Text(name),
                    builder: (context) => _page(largeTitle: const Text('Big')),
                  ),
              ],
            );
          },
        ),
      ),
    );
    await tester.settleMotion();
    final context = tester.element(find.byType(GlassContentScroll));
    final chrome = context.getInheritedWidgetOfExactType<GlassChrome>()!;
    final scroll = chrome.active.value;
    expect(scroll, isNotNull);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.settleMotion();
    final followed = <MotionScroll?>[];
    chrome.active.addListener(() => followed.add(chrome.active.value));

    rebuild(() {});
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);

    expect(followed, isEmpty);
    expect(chrome.active.value, same(scroll));
  });

  testWidgets('the title takes the bar style, then the theme style, then '
      'label', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Color? title() =>
        DefaultTextStyle.of(tester.element(find.text('Title'))).style.color;
    Widget page({GlassNavigationBarStyle? style}) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Title'),
        style: style,
      ),
      child: const SizedBox.expand(),
    );
    const themed = GlassThemeData(
      styles: [GlassNavigationBarStyle(foregroundColor: Color(0xFF123456))],
    );
    await tester.pumpWidget(_app(page()));
    expect(
      title(),
      isSameColorAs(GlassColors.label.resolvedWith(const GlassTraits())),
    );

    await tester.pumpWidget(_app(GlassTheme(data: themed, child: page())));
    expect(title(), isSameColorAs(const Color(0xFF123456)));

    await tester.pumpWidget(
      _app(
        GlassTheme(
          data: themed,
          child: page(
            style: const GlassNavigationBarStyle(
              foregroundColor: Color(0xFF654321),
            ),
          ),
        ),
      ),
    );
    expect(title(), isSameColorAs(const Color(0xFF654321)));
  });
}
