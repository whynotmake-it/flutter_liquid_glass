// A floating tab bar turns into the islands of a page that hides it, and back,
// as the islands of one container turn into others.

import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/motion/widgets/matched.dart'
    show RenderMatched;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _icon = SizedBox.square(dimension: 24);
const _line = Key('line');

GlassTabBar _bar({
  GlassTabBarTrailing? trailing,
  GlassTabBarStyle? style,
  GlassTabBarMinimizeBehavior minimizes = GlassTabBarMinimizeBehavior.automatic,
  Widget? accessory,
}) => GlassTabBar(
  destinations: const [
    GlassTabDestination(icon: _icon, label: Text('One')),
    GlassTabDestination(icon: _icon, label: Text('Two')),
  ],
  selectedIndex: 0,
  onDestinationSelected: (_) {},
  trailing: trailing,
  style: style,
  minimizeBehavior: minimizes,
  bottomAccessory: accessory,
);

final _action = GlassTabBarAction(
  icon: _icon,
  semanticLabel: 'Compose',
  onPressed: () {},
);

/// The bottom line of a page: a field and a button, in the place of the bar.
class const _Line() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassContainer(
    key: _line,
    slot: GlassTabBar.maybeSlotOf(context),
    spacing: 8,
    child: const Row(
      children: [
        Expanded(
          child: GlassIsland(id: #field, child: SizedBox(height: 50)),
        ),
        SizedBox(width: 8),
        GlassIsland(id: #send, child: SizedBox.square(dimension: 50)),
      ],
    ),
  );
}

class const _Page({
  final bool hidesBar = true,
  final bool hasLine = true,

  /// How far above the bottom of the window the line stands.
  final double foot = 40,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    hidesTabBar: hidesBar,
    child: Stack(
      children: [
        if (hasLine)
          Positioned(left: 16, right: 16, bottom: foot, child: const _Line()),
      ],
    ),
  );
}

const _plain = _Page(hidesBar: false, hasLine: false);

typedef _Body = ({bool byBar, Object? id, Rect rect, double opacity});

void main() {
  late GlobalKey<NavigatorState> navigator;

  Future<void> pumpBar(
    WidgetTester tester,
    GlassTabBar bar, {
    TextDirection textDirection = TextDirection.ltr,
    Widget home = _plain,
    GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  }) async {
    GlassTestWindows.iPhone.apply(tester);
    navigator = GlobalKey();
    await tester.pumpWidget(
      GlassTestApp(
        textDirection: textDirection,
        home: GlassTraitsOverride(
          data: traits,
          child: GlassFloatingTabBar(
            tabBar: bar,
            child: Navigator(
              key: navigator,
              onGenerateRoute: (settings) =>
                  GlassPageRoute<void>(builder: (context) => home),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
  }

  void push([Widget page = const _Page()]) => navigator.currentState!
      .push(GlassPageRoute<void>(builder: (context) => page))
      .ignore();

  void pop() => navigator.currentState!.pop();

  double fadeOver(Element element) {
    var fade = 1.0;
    element.visitAncestorElements((ancestor) {
      if (ancestor.widget case MotionTransition(:final opacity?)) {
        fade *= opacity.value;
      }
      if (ancestor case RenderObjectElement(
        renderObject: RenderMatched(absent: true),
      )) {
        fade = 0;
      }
      return true;
    });
    return fade;
  }

  /// Every glass body that shows, of the bar and of the lines.
  List<_Body> bodies(WidgetTester tester) {
    final containers = [
      ...find
          .descendant(
            of: find.byType(GlassTabBar),
            matching: find.byType(GlassContainer),
          )
          .evaluate(),
      ...find.byKey(_line).evaluate(),
    ];
    return [
      for (final container in containers)
        for (final body
            in tester
                .probeGlassContainer(find.byWidget(container.widget))
                .bodies)
          if (body.opacity * fadeOver(container) case final opacity
              when opacity > 0.001)
            (
              byBar: container.widget.key != _line,
              id: body.id,
              rect: body.scaledRect,
              opacity: opacity,
            ),
    ];
  }

  List<_Body> byBar(WidgetTester tester) => [
    for (final body in bodies(tester))
      if (body.byBar) body,
  ];

  double tabsShow(WidgetTester tester) => fadeOver(
    find
        .descendant(
          of: find.byType(GlassTabBar),
          matching: find.byType(RichText),
        )
        .evaluate()
        .first,
  );

  String describe(List<_Body> all) => all.join('\n');

  /// Pumps [frames], in each of which every body that shows goes on from one
  /// of the frame before, and the place of the bar is never empty.
  Future<void> flows(WidgetTester tester, {int frames = 90}) async {
    var last = bodies(tester);
    for (var i = 0; i < frames; i++) {
      await tester.pump(glassPumpStep);
      final now = bodies(tester);
      expect(now, isNotEmpty, reason: 'frame $i');
      for (final was in last) {
        if (was.opacity < 0.25) continue;
        expect(
          now.any(
            (body) =>
                (body.rect.center - was.rect.center).distance < 48 &&
                (body.rect.width - was.rect.width).abs() < 80 &&
                (body.opacity - was.opacity).abs() < 0.25,
          ),
          isTrue,
          reason: '$was is lost in frame $i:\n${describe(now)}',
        );
      }
      last = now;
    }
  }

  /// Pumps [frames], in each of which the glass of the bar and of a line is
  /// two whole bodies: none fades, comes or goes, or is smaller than an island
  /// that springs from one end to the other. Gives how high they swelled.
  Future<double> goesOn(WidgetTester tester, {int frames = 90}) async {
    var last = bodies(tester);
    var peak = 0.0;
    for (var i = 0; i < frames; i++) {
      await tester.pump(glassPumpStep);
      final now = bodies(tester);
      final reason = 'frame $i:\n${describe(now)}';
      expect(now, hasLength(2), reason: reason);
      for (final (j, body) in now.indexed) {
        expect(body.opacity, 1, reason: reason);
        expect(body.rect.height, inInclusiveRange(46, 82), reason: reason);
        peak = math.max(peak, body.rect.height);
        expect(
          (body.rect.center - last[j].rect.center).distance,
          lessThan(8),
          reason: reason,
        );
      }
      last = now;
    }
    return peak;
  }

  void expectSame(List<_Body> now, List<_Body> then, {String? reason}) {
    expect(now, hasLength(then.length), reason: '$reason\n${describe(now)}');
    for (final (i, body) in now.indexed) {
      final was = then[i];
      expect(
        body.rect,
        rectMoreOrLessEquals(was.rect, epsilon: 0.05),
        reason: '$reason, $i',
      );
      expect(
        body.opacity,
        moreOrLessEquals(was.opacity, epsilon: 0.002),
        reason: '$reason, $i',
      );
    }
  }

  /// What shows in each of the frames of a push of a page with a line and of
  /// its pop, the page shown by the route [route] makes.
  Future<List<List<_Body>>> runWith(
    WidgetTester tester,
    Route<void> Function(Widget page) route,
  ) async {
    await tester.pumpWidget(const SizedBox());
    MotionClock.debugReset();
    await pumpBar(tester, _bar(trailing: _action));
    final frames = <List<_Body>>[];
    navigator.currentState!.push(route(const _Page())).ignore();
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      frames.add(bodies(tester));
    }
    await tester.settleMotion();
    pop();
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      frames.add(bodies(tester));
    }
    return frames;
  }

  testWidgets('the tabs turn into the field and the circle into the button, '
      'and back', (tester) async {
    await pumpBar(tester, _bar(trailing: _action));
    final rest = bodies(tester);
    expect(rest.map((body) => body.byBar), [true, true]);

    push();
    await tester.pump();
    final going = bodies(tester);
    expect(going.map((body) => body.id), [#field, #send]);
    expectSame(going, rest, reason: 'the line is the glass of the bar');
    expect(await goesOn(tester), greaterThan(65), reason: 'it swells');
    await tester.settleMotion();
    final line = tester.getRect(find.byKey(_line));
    final shown = bodies(tester);
    expect(shown.map((body) => body.id), [#field, #send]);
    expect(shown.first.rect.left, line.left);
    expect(shown.last.rect.right, line.right);
    expect(tabsShow(tester), 0);

    pop();
    await tester.pump();
    final coming = bodies(tester);
    expect(coming.map((body) => body.byBar), [true, true]);
    expectSame(coming, shown, reason: 'the bar is the glass of the line');
    expect(await goesOn(tester), greaterThan(65), reason: 'it swells');
    await tester.settleMotion();
    expect(bodies(tester), rest);
    expect(tabsShow(tester), 1);
  });

  testWidgets('the line stands still while its page slides, whatever route '
      'moves the page', (tester) async {
    final still = await runWith(
      tester,
      (page) => PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, _, _) => page,
      ),
    );
    final slid = await runWith(
      tester,
      (page) => GlassPageRoute<void>(builder: (context) => page),
    );
    final foreign = await runWith(
      tester,
      (page) => PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, _, _) => page,
        transitionsBuilder: (context, animation, _, child) => SlideTransition(
          position: animation.drive(
            Tween(begin: const Offset(1, 0), end: Offset.zero),
          ),
          child: child,
        ),
      ),
    );
    for (var i = 0; i < still.length; i++) {
      expectSame(slid[i], still[i], reason: 'a glass page, frame $i');
      expectSame(foreign[i], still[i], reason: 'another page, frame $i');
    }
  });

  testWidgets('a finger that swipes the page back moves the page under its '
      'line, which stands until the finger lets the page go', (tester) async {
    await pumpBar(tester, _bar(trailing: _action));
    final rest = bodies(tester);
    push();
    await tester.settleMotion();
    final line = bodies(tester);
    final title = tester.getTopLeft(find.byType(GlassPageScaffold).last);

    final back = await tester.startGlassPageBackSwipe(0.5);
    expect(
      tester.getTopLeft(find.byType(GlassPageScaffold).last).dx,
      greaterThan(title.dx + 100),
    );
    expect(bodies(tester), line);
    await back.moveBy(const Offset(-150, 0));
    await tester.pump(glassPumpStep);
    expect(bodies(tester), line);
    await back.up();
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      expect(bodies(tester), line, reason: 'the page comes back, frame $i');
    }
    await tester.settleMotion();
    expect(bodies(tester), line);

    final gone = await tester.startGlassPageBackSwipe(0.8);
    expect(bodies(tester), line);
    await gone.up();
    await goesOn(tester);
    await tester.settleMotion();
    expect(bodies(tester), rest);
  });

  testWidgets('a page popped and opened again on the way turns the glass '
      'around where it is', (tester) async {
    await pumpBar(tester, _bar(trailing: _action));
    final rest = bodies(tester);
    push();
    await goesOn(tester, frames: 9);
    pop();
    await goesOn(tester, frames: 7);
    push();
    await goesOn(tester, frames: 5);
    pop();
    await goesOn(tester);
    await tester.settleMotion();
    expect(bodies(tester), rest);

    push();
    await tester.pump();
    pop();
    await tester.settleMotion();
    expect(bodies(tester), rest);
  });

  testWidgets('a page gone in one frame still gives the glass back, from '
      'where its line stood', (tester) async {
    await pumpBar(tester, _bar(trailing: _action));
    final rest = bodies(tester);
    navigator.currentState!
        .push(
          PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (context, _, _) => const _Page(),
          ),
        )
        .ignore();
    await tester.pump();
    await tester.settleMotion();
    final line = bodies(tester);
    expect(line.map((body) => body.byBar), [false, false]);

    pop();
    await tester.pump();
    expect(find.byKey(_line), findsNothing);
    expectSame(bodies(tester), line, reason: 'the bar where the line stood');
    await goesOn(tester);
    await tester.settleMotion();
    expect(bodies(tester), rest);
  });

  testWidgets('a page over the page: the glass goes on into its line, back '
      'into the bar it shows, or fades with the bar it has none for', (
    tester,
  ) async {
    await pumpBar(tester, _bar(trailing: _action));
    final rest = bodies(tester);
    push();
    await tester.settleMotion();
    final line = bodies(tester);

    push(const _Page(foot: 60));
    await flows(tester);
    await tester.settleMotion();
    expect(byBar(tester), isEmpty);
    pop();
    await flows(tester);
    await tester.settleMotion();
    expect(bodies(tester), line);

    push(const _Page(foot: 60));
    await tester.settleMotion();
    pop();
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      final field = bodies(tester).singleWhere((body) => body.id == #field);
      expect(
        field.rect.center.dx,
        moreOrLessEquals(line.first.rect.center.dx, epsilon: 1),
        reason:
            'the line stands as its page comes back from under the other, '
            'frame $i',
      );
    }
    await tester.settleMotion();

    push(_plain);
    await flows(tester);
    await tester.settleMotion();
    expect(byBar(tester), rest);
    pop();
    await flows(tester);
    await tester.settleMotion();
    expect(byBar(tester), isEmpty);
    expect(bodies(tester), line);

    push(const _Page(hasLine: false));
    for (var i = 0; i < 90; i++) {
      await tester.pump(glassPumpStep);
      expect(byBar(tester), isEmpty);
      if (i == 20) {
        expect(
          bodies(tester).first.rect.left,
          lessThan(line.first.rect.left),
          reason: 'the line goes under the page with its own page',
        );
      }
    }
    pop();
    for (var i = 0; i < 90; i++) {
      await tester.pump(glassPumpStep);
      expect(byBar(tester), isEmpty);
    }
    await tester.settleMotion();
    expect(bodies(tester), line);

    pop();
    await tester.settleMotion();
    expect(bodies(tester), rest);
  });

  testWidgets('a page that comes over a line still in flight covers it', (
    tester,
  ) async {
    await pumpBar(tester, _bar(trailing: _action));
    push();
    final route = ModalRoute.of(
      tester.element(find.byType(GlassPageScaffold).last),
    );
    await tester.pump();
    final page = ModalRoute.of(
      tester.element(find.byType(GlassPageScaffold).last),
    )!;
    expect(page, isNot(route));
    while (!page.animation!.isCompleted) {
      await tester.pump(glassPumpStep);
    }
    final line = bodies(tester).first.rect;
    push(const _Page(hasLine: false));
    await tester.pumpMotionFrames(20);
    expect(bodies(tester).first.rect.left, lessThan(line.left - 50));
    await tester.settleMotion();
  });

  testWidgets('a bar whose place no page takes fades whole, before and after '
      'one took it', (tester) async {
    await pumpBar(tester, _bar(trailing: _action));
    final rest = bodies(tester);
    for (final before in [true, false]) {
      push(const _Page(hasLine: false));
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        final shows = tabsShow(tester);
        for (final (at, body) in bodies(tester).indexed) {
          expect(body.rect, rest[at].rect);
          expect(body.opacity, moreOrLessEquals(shows, epsilon: 0.001));
        }
      }
      await tester.settleMotion();
      expect(bodies(tester), isEmpty);
      pop();
      await tester.settleMotion();
      expect(bodies(tester), rest);
      if (!before) break;
      push();
      await tester.settleMotion();
      pop();
      await tester.settleMotion();
    }
  });

  testWidgets('a line that comes after the bar has gone stands where its page '
      'has it', (tester) async {
    await pumpBar(tester, _bar(trailing: _action));
    push(const _Page(hasLine: false));
    await tester.settleMotion();
    push();
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      final now = bodies(tester);
      expect(now.map((body) => body.byBar), everyElement(isFalse));
      if (now.isEmpty) continue;
      expect(now.map((body) => body.id), [#field, #send]);
      expect(
        now.first.rect.left,
        moreOrLessEquals(tester.getRect(find.byKey(_line)).left, epsilon: 0.01),
      );
    }
    await tester.settleMotion();
    expect(bodies(tester), hasLength(2));
  });

  testWidgets('a window that opens on the page gives its line the place, and '
      'the bar gets it as it shows', (tester) async {
    await pumpBar(tester, _bar(trailing: _action), home: const _Page());
    final line = bodies(tester);
    expect(line.map((body) => body.byBar), [false, false]);
    push(_plain);
    await flows(tester);
    await tester.settleMotion();
    expect(bodies(tester).map((body) => body.byBar), [true, true]);
    pop();
    await flows(tester);
    await tester.settleMotion();
    expect(bodies(tester), line);
  });

  testWidgets('tabs with a look of their own, and a trailing of the app, fade '
      'while what is glass of the bar turns', (tester) async {
    final own = GlassTabBarStyle(
      builder: (context, details) => details.items(),
    );
    for (final (bar, islands) in [
      (_bar(trailing: _action, style: own), 1),
      (_bar(style: own), 0),
      (
        _bar(
          trailing: GlassTabBarCustomTrailing(
            (context, details) => const Text('mine'),
          ),
        ),
        1,
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpBar(tester, bar);
      final rest = bodies(tester);
      expect(rest, hasLength(islands));
      push();
      await tester.settleMotion();
      expect(bodies(tester).map((body) => body.byBar), [false, false]);
      expect(tabsShow(tester), 0);
      if (find.text('mine').evaluate().firstOrNull case final trailing?) {
        expect(fadeOver(trailing), 0);
      }
      pop();
      await tester.settleMotion();
      expect(tabsShow(tester), 1);
      if (find.text('mine').evaluate().firstOrNull case final trailing?) {
        expect(fadeOver(trailing), 1);
      }
      expect(bodies(tester), rest);
    }
  });

  testWidgets('a bar alone, one that minimizes and one with an accessory turn '
      'as well', (tester) async {
    for (final bar in [
      _bar(),
      _bar(
        trailing: _action,
        minimizes: GlassTabBarMinimizeBehavior.onScrollDown,
      ),
      _bar(trailing: _action, accessory: const Text('playing')),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpBar(tester, bar);
      final rest = bodies(tester);
      push();
      await flows(tester);
      await tester.settleMotion();
      expect(byBar(tester), isEmpty);
      if (find.text('playing').evaluate().firstOrNull case final accessory?) {
        expect(fadeOver(accessory), 0);
      }
      pop();
      await flows(tester);
      await tester.settleMotion();
      expect(bodies(tester), rest);
    }
  });

  testWidgets('a search tab turns as well, and an open search fades whole', (
    tester,
  ) async {
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await pumpBar(
      tester,
      _bar(
        trailing: GlassTabBarSearch(controller: search),
        accessory: const Text('playing'),
      ),
    );
    final rest = bodies(tester);
    expect(rest, hasLength(2));
    push();
    await tester.pump();
    expect(bodies(tester).map((body) => body.id), [#field, #send]);
    expectSame(bodies(tester), rest);
    await goesOn(tester);
    await tester.settleMotion();
    expect(byBar(tester), isEmpty);
    expect(fadeOver(find.text('playing').evaluate().single), 0);
    pop();
    await goesOn(tester);
    await tester.settleMotion();
    expect(bodies(tester), rest);

    search.openView();
    await tester.settleMotion();
    push();
    await tester.settleMotion();
    expect(tabsShow(tester), 0);
    expect(bodies(tester).map((body) => body.id), [#field, #send]);
    pop();
    await tester.settleMotion();
    expect(find.byType(GlassSearchField), findsOneWidget);
    expect(tabsShow(tester), 1);
    search.closeView();
    await tester.settleMotion();
    expect(bodies(tester), rest);
  });

  testWidgets('right to left the circle is at the left and turns into the '
      'button there', (tester) async {
    await pumpBar(
      tester,
      _bar(trailing: _action),
      textDirection: TextDirection.rtl,
    );
    final rest = bodies(tester);
    expect(rest.last.rect.right, lessThan(rest.first.rect.left));
    push();
    await tester.pump();
    expect(bodies(tester).map((body) => body.id), [#field, #send]);
    expectSame(bodies(tester), rest);
    await goesOn(tester);
    pop();
    await goesOn(tester);
    await tester.settleMotion();
    expect(bodies(tester), rest);
  });

  testWidgets('under Reduce Motion and under Prefer Cross-Fade the place '
      'still changes hands', (tester) async {
    for (final crossFades in [false, true]) {
      await tester.pumpWidget(const SizedBox());
      await pumpBar(
        tester,
        _bar(trailing: _action),
        traits: GlassTraitsOverrideData(
          reduceMotion: true,
          prefersCrossFade: crossFades,
        ),
      );
      final rest = bodies(tester);
      push();
      if (crossFades) {
        await flows(tester, frames: 60);
      } else {
        await goesOn(tester, frames: 60);
      }
      await tester.settleMotion();
      expect(bodies(tester).map((body) => body.id), [#field, #send]);
      pop();
      await tester.settleMotion();
      expect(bodies(tester), rest);
    }
  });

  testWidgets('another tab has its bar at once, and the page of the first tab '
      'its line again', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTabScaffold(
          controller: controller,
          tabs: [
            for (final id in ['one', 'two'])
              GlassTab(
                id: id,
                icon: _icon,
                label: Text(id),
                builder: (context) => _plain,
              ),
          ],
          action: _action,
        ),
      ),
    );
    await tester.settleMotion();
    final rest = bodies(tester);
    controller.push(
      'one',
      const GlassPage<void>(key: ValueKey('line'), child: _Page()),
    );
    await tester.settleMotion();
    final line = bodies(tester);
    expect(line.map((body) => body.byBar), [false, false]);

    controller.selectedTab = 'two';
    await tester.settleMotion();
    expect(byBar(tester), rest);

    controller.selectedTab = 'one';
    await tester.settleMotion();
    expect(bodies(tester), line);
  });

  testWidgets("an app's own bar turns too, its container in the bar's place", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    navigator = GlobalKey();
    const mine = Key('mine');
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassFloatingTabBar.custom(
          height: 60,
          bar: Builder(
            builder: (context) => GlassContainer(
              key: mine,
              slot: GlassTabBar.maybeSlotOf(context),
              spacing: 8,
              child: const GlassIsland(
                id: #mine,
                child: SizedBox(width: 300, height: 60),
              ),
            ),
          ),
          child: Navigator(
            key: navigator,
            onGenerateRoute: (settings) =>
                GlassPageRoute<void>(builder: (context) => _plain),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    List<GlassContainerBody> shownBy(Key key) => [
      for (final body in tester.probeGlassContainer(find.byKey(key)).bodies)
        if (body.opacity > 0.001) body,
    ];
    final rest = shownBy(mine).single;
    push();
    await tester.pumpMotionFrames(2);
    expect(shownBy(mine), isEmpty);
    expect(shownBy(_line).first.opacity, 1);
    expect(
      shownBy(_line).first.rect.center.dx,
      moreOrLessEquals(rest.rect.center.dx, epsilon: 4),
      reason: "the field is the bar's glass",
    );
    await tester.settleMotion();
    expect(shownBy(_line), hasLength(2));
    pop();
    await tester.pumpMotionFrames(2);
    expect(shownBy(_line), isEmpty);
    expect(
      shownBy(mine),
      hasLength(2),
      reason: 'the button goes into the bar, the field is the bar',
    );
    expect(shownBy(mine).first.opacity, 1);
    await tester.settleMotion();
    expect(shownBy(mine).single, rest);
  });

  testWidgets('where no bar floats the page has no place to take', (
    tester,
  ) async {
    await tester.pumpWidget(const GlassTestApp(home: _Line()));
    expect(
      GlassTabBar.maybeSlotOf(tester.element(find.byType(_Line))),
      isNull,
    );
    expect(tester.probeGlassContainer(find.byKey(_line)).islands, hasLength(2));
  });

  double barShown(WidgetTester tester) => tester
      .widget<MotionTransition>(
        find
            .ancestor(
              of: find.byType(GlassTabBar),
              matching: find.byType(MotionTransition),
            )
            .first,
      )
      .opacity!
      .value;

  int lineShown(WidgetTester tester) => tester
      .probeGlassContainer(find.byKey(_line))
      .bodies
      .where((body) => body.opacity > 0.001)
      .length;

  testWidgets('a dialog over a page that hides the bar leaves the bar '
      'hidden, and a page over it brings the bar back', (tester) async {
    await pumpBar(tester, _bar(), home: const _Page());
    final hidden = barShown(tester);
    expect(lineShown(tester), 2);
    unawaited(
      navigator.currentState!.push(
        RawDialogRoute<void>(
          pageBuilder: (_, _, _) => const Center(child: Text('Alert')),
        ),
      ),
    );
    await tester.pumpMotionFrames(4);
    await tester.settleMotion();
    expect(find.text('Alert'), findsOneWidget);
    expect((barShown(tester), lineShown(tester)), (hidden, 2));
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect((barShown(tester), lineShown(tester)), (hidden, 2));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _plain),
      ),
    );
    await tester.settleMotion();
    expect(barShown(tester), 1);
  });

  for (final stays in [false, true]) {
    testWidgets('a page pushed '
        '${stays ? 'over a dialog' : 'as a menu goes'} over a page that hides '
        'the bar brings the bar back with its push', (tester) async {
      await pumpBar(tester, _bar(), home: const _Page());
      unawaited(
        navigator.currentState!.push(
          RawDialogRoute<void>(
            pageBuilder: (_, _, _) => const Center(child: Text('Alert')),
          ),
        ),
      );
      await tester.pumpMotionFrames(4);
      await tester.settleMotion();
      expect(lineShown(tester), 2);
      if (!stays) navigator.currentState!.pop();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(builder: (_) => _plain),
        ),
      );
      await tester.pumpMotionFrames(10);
      expect(barShown(tester), greaterThan(0.5));
      await tester.settleMotion();
      expect(barShown(tester), 1);
    });
  }

  testWidgets('a page that hides the bar it stands beside keeps it hidden '
      'under a page over them both', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassFloatingTabBar(tabBar: _bar(), child: const _Page()),
      ),
    );
    await tester.settleMotion();
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(GlassPageRoute<void>(builder: (_) => _plain)),
    );
    await tester.pumpMotionFrames(6);
    expect(lineShown(tester), 2);
  });

  testWidgets("a page's line stands as it is where the window grows wide "
      'and the bar gives way to a sidebar, and back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTabScaffold(
          tabs: [
            for (final name in ['One', 'Two'])
              GlassTab(
                id: name,
                icon: _icon,
                label: Text(name),
                builder: (context) => name == 'One' ? const _Page() : _plain,
              ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    void stands(String reason) {
      final bodies = tester.probeGlassContainer(find.byKey(_line)).bodies;
      expect(
        [
          for (final body in bodies)
            if (body.opacity > 0.001) (body.opacity, body.rect.height),
        ],
        [(1, 50), (1, 50)],
        reason: reason,
      );
    }

    stands('at rest');
    for (final (size, reason) in [
      (const Size(1180, 820), 'wide'),
      (const Size(402, 874), 'narrow again'),
    ]) {
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      await tester.pump(glassPumpStep);
      for (var i = 0; i < 6; i++) {
        stands('$reason, frame $i');
        await tester.pump(glassPumpStep);
      }
      await tester.settleMotion();
      stands('$reason, at rest');
    }
  });
}
