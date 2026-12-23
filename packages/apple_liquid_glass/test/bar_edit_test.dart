import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'conformance/harness.dart' show globalRect;

const _red = Color(0xFFFF3B30);

Widget _app(Widget page) => MediaQuery(
  data: MediaQueryData(
    size: GlassTestWindows.iPhone.size,
    devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
    padding: GlassTestWindows.iPhone.padding,
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: WidgetsApp(
        color: const Color(0xFFFFFFFF),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        home: page,
      ),
    ),
  ),
);

// What the page declares for its one trailing item, which a test edits
// while nothing but the page builds again.
final class const _Look({
  final Widget? badge,
  final bool selected = false,
  final Color? tint,
  final VoidCallback? onPressed,
  final Color? custom,
  final bool added = false,
}) {
  this;
}

class const _Page(final ValueListenable<_Look> look) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<_Look>(
    valueListenable: look,
    builder: (context, look, _) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Bar'),
        trailing: [
          if (look.custom case final color?)
            GlassBarItem.custom(
              child: Semantics(
                label: 'Custom',
                container: true,
                child: SizedBox.square(
                  key: const Key('custom'),
                  dimension: 30,
                  child: ColoredBox(color: color),
                ),
              ),
            )
          else
            GlassBarItem(
              icon: const SizedBox.square(key: Key('item'), dimension: 22),
              semanticLabel: 'Item',
              badge: look.badge,
              selected: look.selected,
              tint: look.tint,
              onPressed: look.onPressed,
            ),
          if (look.added)
            GlassBarItem(
              icon: const SizedBox.square(dimension: 22),
              semanticLabel: 'Added',
              onPressed: () {},
            ),
        ],
      ),
      child: const SizedBox.expand(),
    ),
  );
}

Finder get _capsule => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is ShapeDecoration &&
      (widget.decoration as ShapeDecoration).shape is StadiumBorder,
);

Future<ValueNotifier<_Look>> _show(WidgetTester tester, _Look first) async {
  GlassTestWindows.iPhone.apply(tester);
  final look = ValueNotifier(first);
  addTearDown(look.dispose);
  await tester.pumpWidget(_app(_Page(look)));
  for (var i = 0; i < 60; i++) {
    await tester.pump(glassPumpStep);
  }
  return look;
}

void main() {
  testWidgets("a shown item's new badge is drawn in the next frame, with "
      'nothing but the page building again', (tester) async {
    final look = await _show(tester, _Look(onPressed: () {}));
    expect(find.byKey(const Key('badge')), findsNothing);
    look.value = _Look(
      badge: const SizedBox.square(key: Key('badge'), dimension: 18),
      onPressed: look.value.onPressed,
    );
    await tester.pump(glassPumpStep);
    expect(find.byKey(const Key('badge')), findsOneWidget);
  });

  testWidgets("a shown item's selection and tint are drawn in the next frame", (
    tester,
  ) async {
    final look = await _show(tester, _Look(onPressed: () {}));
    expect(_capsule, findsNothing);
    look.value = _Look(selected: true, tint: _red, onPressed: () {});
    await tester.pump(glassPumpStep);
    final capsule = tester.widget<DecoratedBox>(_capsule);
    expect(
      (capsule.decoration as ShapeDecoration).color?.toARGB32(),
      _red.toARGB32(),
    );
    look.value = _Look(tint: _red, onPressed: () {});
    await tester.pump(glassPumpStep);
    expect(_capsule, findsNothing);
    final glyph = IconTheme.of(tester.element(find.byKey(const Key('item'))));
    expect(glyph.color?.toARGB32(), _red.toARGB32());
  });

  testWidgets("a shown item's new action is the one a tap runs next", (
    tester,
  ) async {
    final log = <String>[];
    final look = await _show(tester, _Look(onPressed: () => log.add('old')));
    look.value = _Look(onPressed: () => log.add('new'));
    await tester.pump(glassPumpStep);
    await tester.tap(find.byKey(const Key('item')));
    await tester.settleMotion();
    expect(log, ['new']);
  });

  testWidgets('a custom item whose child is built anew draws the new child '
      'in the next frame', (tester) async {
    final look = await _show(tester, const _Look(custom: Color(0xFF34C759)));
    final before = tester.getRect(find.byKey(const Key('custom')));
    look.value = const _Look(custom: _red);
    await tester.pump(glassPumpStep);
    final box = find.descendant(
      of: find.byKey(const Key('custom')),
      matching: find.byType(ColoredBox),
    );
    expect(tester.widget<ColoredBox>(box).color, _red);
    expect(find.byKey(const Key('custom')), findsOneWidget);
    expect(tester.getRect(find.byKey(const Key('custom'))), before);
  });

  testWidgets('a page that builds its custom item anew in every frame of its '
      'push moves its bar as one that builds it once', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<List<Rect>> push({required bool anew}) async {
      await tester.pumpWidget(
        _app(
          const GlassPageScaffold(
            navigationBar: GlassNavigationBar(title: Text('First')),
            child: SizedBox.expand(),
          ),
        ),
      );
      await tester.pump(glassPumpStep);
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              GlassPageRoute<void>(
                builder: (_) => _EveryFrame(anew: anew, side: 30),
              ),
            ),
      );
      final rects = <Rect>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        rects.add(tester.getRect(find.text('Second').first));
      }
      await tester.pumpWidget(const SizedBox());
      return rects;
    }

    final once = await push(anew: false);
    final anew = await push(anew: true);
    expect(once.first, isNot(once.last), reason: 'the title moves');
    for (var i = 0; i < once.length; i++) {
      for (final (a, b) in [
        (anew[i].left, once[i].left),
        (anew[i].top, once[i].top),
        (anew[i].right, once[i].right),
      ]) {
        expect(a, moreOrLessEquals(b, epsilon: 0.01), reason: 'frame $i');
      }
    }
  });

  testWidgets("a custom item's semantics rect follows it through a flight", (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const green = Color(0xFF34C759);
    final look = await _show(tester, const _Look(custom: green));
    look.value = const _Look(custom: green, added: true);
    final flown = <double>[];
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      final painted = tester.getRect(find.byKey(const Key('custom'))).center;
      final read = globalRect(
        tester,
        tester.getSemantics(find.bySemanticsLabel('Custom')),
      ).center;
      flown.add(painted.dx);
      expect(
        read.dx,
        moreOrLessEquals(painted.dx, epsilon: 0.5),
        reason: 'frame $i',
      );
    }
    expect(flown.first, isNot(moreOrLessEquals(flown.last, epsilon: 1)));
    semantics.dispose();
  });
}

// A page that builds again in every frame, its custom item's child anew or
// the same const one.
class const _EveryFrame({
  required final bool anew,
  required final double side,
}) extends StatefulWidget {
  @override
  State<_EveryFrame> createState() => _EveryFrameState();
}

class _EveryFrameState()
    extends State<_EveryFrame>
    with SingleTickerProviderStateMixin {
  late final _ticks = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _ticks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ticks,
    builder: (context, _) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Second'),
        trailing: [
          GlassBarItem.custom(
            child: widget.anew
                ? SizedBox.square(dimension: widget.side)
                : const SizedBox.square(dimension: 30),
          ),
        ],
      ),
      child: const SizedBox.expand(),
    ),
  );
}
