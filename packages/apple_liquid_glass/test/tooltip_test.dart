import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show macWindow;

const _button = Key('button');
const _under = Key('under');

Widget _app({
  required List<String> log,
  Alignment at = const Alignment(0, -0.5),
  bool tooltip = true,
}) {
  Widget button = GestureDetector(
    key: _button,
    onTap: () => log.add('button'),
    child: const SizedBox(
      width: 44,
      height: 44,
      child: ColoredBox(color: Color(0xFF3478F6)),
    ),
  );
  if (tooltip) {
    button = GlassTooltip(
      message: 'New letter',
      shortcut: const Text('N'),
      child: button,
    );
  }
  return WidgetsApp(
    color: const Color(0xFF000000),
    builder: (context, _) => GlassTestScope(
      child: Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (context) => Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    key: _under,
                    behavior: HitTestBehavior.opaque,
                    onTap: () => log.add('under'),
                  ),
                ),
                Align(alignment: at, child: button),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

// Past GlassTooltip.waitDuration: a hint that was to show has shown.
final _pastTheWait =
    GlassTooltip.waitDuration + const Duration(milliseconds: 100);

// Pumps frames for [span] with the mouse where it is: the tooltip's wait is
// a timer, which a settle would not wait out.
Future<void> _pumpFor(WidgetTester tester, Duration span) =>
    tester.pumpMotionFrames(
      (span.inMicroseconds / glassPumpStep.inMicroseconds).ceil(),
    );

Future<TestGesture> _mouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  return mouse;
}

Finder get _tip => find.text('New letter');

const _bar = Key('bar');

Widget _regions() => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassTestScope(
    child: Overlay(
      initialEntries: [
        OverlayEntry(
          builder: (context) => Align(
            alignment: const Alignment(0, -0.5),
            child: GlassTooltip(
              message: 'Format',
              configurationAt: (position) => position.dx < 100
                  ? const GlassTooltipConfiguration(
                      'Bold',
                      rect: Rect.fromLTWH(0, 0, 100, 44),
                    )
                  : const GlassTooltipConfiguration(
                      'Italic',
                      rect: Rect.fromLTWH(100, 0, 100, 44),
                    ),
              child: const SizedBox(
                key: _bar,
                width: 200,
                height: 44,
                child: ColoredBox(color: Color(0xFF3478F6)),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

Rect _panelOf(WidgetTester tester, String message) => tester.getRect(
  find.ancestor(of: find.text(message), matching: find.byType(GlassSurface)),
);

void main() {
  testWidgets('a mouse resting half a second shows the hint 6 below the '
      'child, centered, with its shortcut after the message', (tester) async {
    macWindow.apply(tester);
    await tester.pumpWidget(_app(log: []));
    final mouse = await _mouse(tester);
    await mouse.moveTo(tester.getCenter(find.byKey(_button)));
    await _pumpFor(tester, const Duration(milliseconds: 400));
    expect(_tip, findsNothing);
    await _pumpFor(tester, const Duration(milliseconds: 200));
    expect(_tip, findsOneWidget);
    final button = tester.getRect(find.byKey(_button));
    final panel = tester.getRect(
      find.ancestor(of: _tip, matching: find.byType(GlassSurface)),
    );
    expect(panel.top, button.bottom + 6);
    expect(panel.center.dx, closeTo(button.center.dx, 1e-9));
    expect(
      tester.getTopLeft(find.text('N')).dx,
      greaterThan(tester.getTopRight(_tip).dx),
    );
  });

  testWidgets('the hint leaves when the mouse leaves or presses, and a click '
      'reaches what lies under it', (tester) async {
    macWindow.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final mouse = await tester.showGlassTooltip(find.byKey(_button));
    final center = tester.getCenter(find.byKey(_button));
    final panel = tester.getRect(
      find.ancestor(of: _tip, matching: find.byType(GlassSurface)),
    );
    await mouse.moveTo(panel.center);
    await tester.pump();
    expect(_tip, findsNothing);
    await mouse.down(panel.center);
    await mouse.up();
    await tester.pump();
    expect(log, ['under']);

    await tester.showGlassTooltip(find.byKey(_button));
    expect(_tip, findsOneWidget);
    await mouse.down(center);
    await mouse.up();
    await tester.pump();
    expect(_tip, findsNothing);
    expect(log, ['under', 'button']);
    await _pumpFor(tester, _pastTheWait);
    expect(_tip, findsNothing, reason: 'a press waits for the mouse to leave');
  });

  testWidgets('a touch shows nothing', (tester) async {
    macWindow.apply(tester);
    await tester.pumpWidget(_app(log: []));
    final touch = await tester.startGesture(
      tester.getCenter(find.byKey(_button)),
    );
    await _pumpFor(tester, _pastTheWait);
    expect(_tip, findsNothing);
    await touch.up();
  });

  testWidgets('a child near the bottom gets its hint above it', (
    tester,
  ) async {
    macWindow.apply(tester);
    await tester.pumpWidget(_app(log: [], at: Alignment.bottomCenter));
    await tester.showGlassTooltip(find.byKey(_button));
    final button = tester.getRect(find.byKey(_button));
    final panel = tester.getRect(
      find.ancestor(of: _tip, matching: find.byType(GlassSurface)),
    );
    expect(panel.bottom, button.top - 6);
  });

  testWidgets('a new message shows in the open hint at once', (tester) async {
    macWindow.apply(tester);
    final message = ValueNotifier('New letter');
    addTearDown(message.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => Center(
                  child: ValueListenableBuilder(
                    valueListenable: message,
                    builder: (context, message, _) => GlassTooltip(
                      message: message,
                      child: const SizedBox(
                        key: _button,
                        width: 44,
                        height: 44,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.showGlassTooltip(find.byKey(_button));
    expect(_tip, findsOneWidget);
    message.value = 'New mail';
    await tester.pump();
    expect(find.text('New mail'), findsOneWidget);
    expect(_tip, findsNothing);
  });

  testWidgets('two regions of one child show their own messages by their '
      'rects; moving into the other hides the first and waits again', (
    tester,
  ) async {
    macWindow.apply(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_regions());
    final bar = tester.getRect(find.byKey(_bar));
    final mouse = await tester.showGlassTooltip(
      find.byKey(_bar),
      at: Offset(30, bar.height / 2),
    );
    expect(find.text('Bold'), findsOneWidget);
    expect(find.text('Italic'), findsNothing);
    final bold = _panelOf(tester, 'Bold');
    expect(bold.top, bar.bottom + 6);
    expect(bold.center.dx, closeTo(bar.left + 50, 1e-9));

    await mouse.moveTo(Offset(bar.left + 70, bar.center.dy));
    await tester.pump();
    expect(find.text('Bold'), findsOneWidget, reason: 'the same region');

    await mouse.moveTo(Offset(bar.left + 130, bar.center.dy));
    await tester.pump();
    expect(find.text('Bold'), findsNothing);
    expect(find.text('Italic'), findsNothing);
    await _pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.text('Italic'), findsNothing);
    await _pumpFor(tester, const Duration(milliseconds: 200));
    expect(find.text('Italic'), findsOneWidget);
    final italic = _panelOf(tester, 'Italic');
    expect(italic.top, bar.bottom + 6);
    expect(italic.center.dx, closeTo(bar.left + 150, 1e-9));

    expect(
      find.semantics.byPredicate((node) => node.tooltip == 'Format'),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets('a rebuild asks the region under a resting mouse again: the '
      'shown or waiting hint takes its new message and rect, none hides it', (
    tester,
  ) async {
    macWindow.apply(tester);
    // Null: no function; negative: no region; otherwise a region whose
    // message and place follow the value.
    final sales = ValueNotifier<int?>(40);
    addTearDown(sales.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => Align(
                  alignment: const Alignment(0, -0.5),
                  child: ValueListenableBuilder(
                    valueListenable: sales,
                    builder: (context, value, _) => GlassTooltip(
                      message: 'Chart',
                      configurationAt: value == null
                          ? null
                          : (position) => value < 0
                                ? null
                                : GlassTooltipConfiguration(
                                    'Sales $value',
                                    rect: Rect.fromLTWH(value / 2, 0, 100, 44),
                                  ),
                      child: const SizedBox(key: _bar, width: 200, height: 44),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final bar = tester.getRect(find.byKey(_bar));
    final mouse = await tester.showGlassTooltip(
      find.byKey(_bar),
      at: Offset(30, bar.height / 2),
    );
    expect(_panelOf(tester, 'Sales 40').center.dx, bar.left + 70);

    sales.value = 55;
    await tester.pump();
    expect(find.text('Sales 40'), findsNothing);
    expect(_panelOf(tester, 'Sales 55').center.dx, bar.left + 77.5);

    sales.value = -1;
    await tester.pump();
    expect(find.textContaining('Sales'), findsNothing);
    await _pumpFor(tester, _pastTheWait);
    expect(find.textContaining('Sales'), findsNothing);

    sales.value = 40;
    await tester.pump();
    await mouse.moveTo(Offset(bar.left + 31, bar.center.dy));
    await _pumpFor(tester, const Duration(milliseconds: 200));
    expect(find.textContaining('Sales'), findsNothing, reason: 'waiting');
    sales.value = 55;
    await tester.pump();
    await _pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.text('Sales 40'), findsNothing);
    expect(_panelOf(tester, 'Sales 55').center.dx, bar.left + 77.5);

    sales.value = null;
    await tester.pump();
    expect(_panelOf(tester, 'Chart').center.dx, bar.center.dx);
    sales.value = 40;
    await tester.pump();
    expect(find.text('Chart'), findsNothing);
    expect(_panelOf(tester, 'Sales 40').center.dx, bar.left + 70);
  });

  testWidgets('screen readers read the message as the tooltip of the child '
      'and do not read the hint', (tester) async {
    macWindow.apply(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(log: []));
    expect(
      find.semantics.byPredicate((node) => node.tooltip == 'New letter'),
      findsOne,
    );
    await tester.showGlassTooltip(find.byKey(_button));
    expect(find.semantics.byLabel('New letter'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a glass button under a tooltip reads as one button named by '
      'the message', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => Center(
                  child: GlassTooltip(
                    message: 'New letter',
                    child: GlassButton(
                      onPressed: () {},
                      child: const SizedBox.square(dimension: 24),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final node = find.semantics.byPredicate(
      (node) => node.tooltip == 'New letter',
    );
    expect(node, findsOne);
    expect(
      node.evaluate().single.flagsCollection.isButton,
      isTrue,
      reason: 'the tooltip names the button, not a node around it',
    );
    semantics.dispose();
  });

  testWidgets('a closed tooltip puts no layer around its child', (
    tester,
  ) async {
    macWindow.apply(tester);
    List<Type> layers() => [
      for (final layer in tester.layers) layer.runtimeType,
    ];
    await tester.pumpWidget(_app(log: [], tooltip: false));
    final plain = layers();
    await tester.pumpWidget(_app(log: []));
    expect(layers(), plain);
  });

  testWidgets('a tooltip adds no Tab stop and takes no focus from a click', (
    tester,
  ) async {
    macWindow.apply(tester);
    Widget page({required bool tooltip}) {
      Widget button(String name) => GlassButton(
        key: Key(name),
        onPressed: () {},
        child: Text(name),
      );
      return WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => GlassTestScope(child: child!),
        home: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tooltip)
                GlassTooltip(message: 'First', child: button('a'))
              else
                button('a'),
              button('b'),
            ],
          ),
        ),
      );
    }

    Key? focused() => FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<GlassButton>()
        ?.key;

    Future<List<Key?>> walk() async {
      final stops = <Key?>[];
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        stops.add(focused());
      }
      return stops;
    }

    await tester.pumpWidget(page(tooltip: false));
    final plain = await walk();
    expect(plain, contains(const Key('a')));
    await tester.tap(find.byKey(const Key('a')));
    await tester.pump();
    final plainClick = focused();

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(page(tooltip: true));
    expect(await walk(), plain);
    await tester.tap(find.byKey(const Key('a')));
    await tester.pump();
    expect(focused(), plainClick);
  });
}
