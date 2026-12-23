import 'dart:ui' show CheckedState, SemanticsRole, Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../presentations/support.dart' show isFocusedLabel, pressKey;

Widget _app(
  Widget home, {
  TextDirection direction = TextDirection.ltr,
  Map<ShortcutActivator, Intent>? shortcuts,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  shortcuts: shortcuts,
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => Directionality(
    textDirection: direction,
    child: GlassTestScope(child: child!),
  ),
  home: Align(alignment: const Alignment(0, -0.6), child: home),
);

List<GlassMenuEntry> _entries(List<String> log) => [
  GlassMenuItem(title: 'Copy', onPressed: () => log.add('Copy')),
  GlassMenuItem(
    title: 'Pin',
    state: GlassMenuItemState.on,
    onPressed: () => log.add('Pin'),
  ),
  GlassSubmenu(
    title: 'Sort By',
    children: [
      GlassMenuItem(title: 'Name', onPressed: () => log.add('Name')),
      GlassMenuItem(title: 'Date', onPressed: () => log.add('Date')),
    ],
  ),
];

Widget _menu(List<String> log) => GlassMenuAnchor(
  key: const Key('source'),
  semanticLabel: 'More',
  menuChildren: _entries(log),
  builder: (context, controller, child) => RawGlassButton(
    onPressed: controller.open,
    semanticLabel: 'More',
    builder: (context, details) => details.label,
    child: child!,
  ),
  child: const SizedBox(width: 120, height: 44, child: Text('More')),
);

SemanticsData _row(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();

Future<void> _openByKeys(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.space);
  await tester.settleMotion();
}

void main() {
  testWidgets('the keys reopening a leaving menu bring the focus back to '
      'the row it left', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(_menu([])));
    await _openByKeys(tester);
    final opener = FocusManager.instance.primaryFocus;
    await pressKey(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocusedLabel(tester, 'Pin'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.escape);
    expect(FocusManager.instance.primaryFocus, isNot(opener));
    await pressKey(tester, LogicalKeyboardKey.space);
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
    expect(isFocusedLabel(tester, 'Pin'), isTrue);
    handle.dispose();
  });

  testWidgets('the keys open the menu on its first row, move, open a '
      'submenu, choose in it and give the focus back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    await _openByKeys(tester);
    final opener = FocusManager.instance.primaryFocus;
    expect(find.text('Copy'), findsOneWidget);
    expect(isFocusedLabel(tester, 'Copy'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocusedLabel(tester, 'Pin'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.end);
    expect(isFocusedLabel(tester, 'Sort By'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.home);
    expect(isFocusedLabel(tester, 'Copy'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.arrowUp);
    expect(
      isFocusedLabel(tester, 'Copy'),
      isTrue,
      reason: 'the first row stays',
    );
    await pressKey(tester, LogicalKeyboardKey.end);
    await pressKey(tester, LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(find.text('Name'), findsOneWidget);
    expect(isFocusedLabel(tester, 'Name'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.arrowLeft);
    await tester.settleMotion();
    expect(find.text('Name'), findsNothing);
    expect(
      isFocusedLabel(tester, 'Sort By'),
      isTrue,
      reason: 'back on its row',
    );
    await pressKey(tester, LogicalKeyboardKey.enter);
    await tester.settleMotion();
    expect(isFocusedLabel(tester, 'Name'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocusedLabel(tester, 'Date'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.space);
    await tester.settleMotion();
    expect(log, ['Date']);
    expect(find.text('Copy'), findsNothing);
    expect(
      FocusManager.instance.primaryFocus,
      isNot(opener),
      reason: 'the focus left the menu',
    );
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('More'))
          .getSemanticsData()
          .flagsCollection
          .isFocused,
      Tristate.isTrue,
      reason: 'the opener has it back',
    );
    handle.dispose();
  });

  testWidgets('Escape goes back from a submenu, then closes the menu', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    await _openByKeys(tester);
    await pressKey(tester, LogicalKeyboardKey.end);
    await pressKey(tester, LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(find.text('Name'), findsOneWidget);
    await pressKey(tester, LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Name'), findsNothing);
    expect(find.text('Copy'), findsOneWidget);
    await pressKey(tester, LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);
    expect(log, isEmpty);
    handle.dispose();
  });

  testWidgets('a menu opened again under a mouse that rests where a submenu '
      'row was opens on its root list', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    await _openByKeys(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Sort By')));
    await tester.settleMotion();
    await pressKey(tester, LogicalKeyboardKey.escape);
    await tester.settleMotion();
    await pressKey(tester, LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing, reason: 'the menu closed');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget, reason: 'the menu is open');
    expect(find.text('Name'), findsNothing, reason: 'on its root list');
    expect(log, isEmpty);
  });

  testWidgets('right to left mirrors the arrows into and out of a submenu', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(
      _app(_menu(log), direction: TextDirection.rtl),
    );
    await _openByKeys(tester);
    await pressKey(tester, LogicalKeyboardKey.end);
    await pressKey(tester, LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(find.text('Name'), findsNothing, reason: 'right leads out');
    await pressKey(tester, LogicalKeyboardKey.arrowLeft);
    await tester.settleMotion();
    expect(find.text('Name'), findsOneWidget);
    await pressKey(tester, LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(find.text('Name'), findsNothing);
    handle.dispose();
  });

  testWidgets('keys an app maps to the intents drive the menu', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        _menu(log),
        shortcuts: {
          ...WidgetsApp.defaultShortcuts,
          const SingleActivator(LogicalKeyboardKey.keyJ):
              const DirectionalFocusIntent(TraversalDirection.down),
          const SingleActivator(LogicalKeyboardKey.keyL):
              const DirectionalFocusIntent(TraversalDirection.right),
          const SingleActivator(LogicalKeyboardKey.keyO):
              const ActivateIntent(),
        },
      ),
    );
    await _openByKeys(tester);
    await pressKey(tester, LogicalKeyboardKey.keyJ);
    expect(isFocusedLabel(tester, 'Pin'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.keyJ);
    await pressKey(tester, LogicalKeyboardKey.keyL);
    await tester.settleMotion();
    expect(isFocusedLabel(tester, 'Name'), isTrue);
    await pressKey(tester, LogicalKeyboardKey.keyO);
    await tester.settleMotion();
    expect(log, ['Name']);
    handle.dispose();
  });

  testWidgets('the rows are menu items with their roles and states, read '
      'after the source', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(_menu(<String>[])));
    await tester.tap(find.byKey(const Key('source')));
    await tester.settleMotion();
    final copy = _row(tester, 'Copy');
    expect(copy.role, SemanticsRole.menuItem);
    expect(copy.flagsCollection.isButton, isTrue);
    expect(copy.hasAction(SemanticsAction.tap), isTrue);
    final pin = _row(tester, 'Pin');
    expect(pin.role, SemanticsRole.menuItemCheckbox);
    expect(pin.flagsCollection.isChecked, CheckedState.isTrue);
    final sort = _row(tester, 'Sort By');
    expect(sort.role, SemanticsRole.menuItem);
    expect(sort.flagsCollection.isExpanded, Tristate.isFalse);
    final menu = tester.getSemantics(find.bySemanticsLabel('More').last);
    expect(menu.getSemanticsData().role, SemanticsRole.menu);
    expect(menu.flagsCollection.scopesRoute, isTrue);
    expect(tester.getRect(find.bySemanticsLabel('Copy')).height, 44);
    final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
    owner.performAction(
      tester.getSemantics(find.bySemanticsLabel('Sort By')).id,
      SemanticsAction.tap,
    );
    await tester.settleMotion();
    final header = _row(tester, 'Sort By');
    expect(header.flagsCollection.isExpanded, Tristate.isTrue);
    expect(find.bySemanticsLabel('Name'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the mouse highlights the row it rests on, opens a submenu '
      'with a click and not by resting on it, and closes it when it leaves '
      'the card', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    await tester.tap(find.byKey(const Key('source')));
    await tester.settleMotion();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Pin')));
    await tester.pump();
    expect(isFocusedLabel(tester, 'Pin'), isTrue);
    await mouse.moveTo(tester.getCenter(find.text('Copy')));
    await tester.pump();
    expect(isFocusedLabel(tester, 'Copy'), isTrue);
    await mouse.moveTo(tester.getCenter(find.text('Sort By')));
    await tester.settleMotion();
    expect(isFocusedLabel(tester, 'Sort By'), isTrue);
    expect(find.text('Name'), findsNothing, reason: 'resting opens nothing');
    await mouse.down(tester.getCenter(find.text('Sort By')));
    await mouse.up();
    await tester.settleMotion();
    expect(find.text('Name'), findsOneWidget, reason: 'the click opened it');
    await mouse.moveTo(tester.getCenter(find.text('Name')));
    await tester.pump();
    final card = tester.getRect(find.text('Name'));
    await mouse.moveTo(Offset(card.center.dx, card.top - 120));
    await tester.settleMotion();
    expect(find.text('Name'), findsNothing, reason: 'it left for the menu');
    expect(find.text('Copy'), findsOneWidget);
    await mouse.moveTo(tester.getCenter(find.text('Copy')));
    await tester.pump();
    await mouse.down(tester.getCenter(find.text('Copy')));
    await mouse.up();
    await tester.settleMotion();
    expect(log, ['Copy']);
    handle.dispose();
  });

  testWidgets('a moving highlight rebuilds no menu layer', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    await _openByKeys(tester);
    var builds = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget.runtimeType.toString() == '_MenuLayer') builds++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    for (final key in [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.home,
    ]) {
      await pressKey(tester, key);
      await tester.settleMotion();
    }
    expect(builds, 0);
  });

  testWidgets('a finger sliding from the hold highlights the rows it '
      'crosses and chooses where it lifts', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('source'))),
    );
    await tester.pumpMotionFrames(30);
    expect(find.text('Copy'), findsOneWidget);
    for (final title in ['Copy', 'Pin', 'Copy']) {
      await gesture.moveTo(tester.getCenter(find.text(title)));
      await tester.pump(glassPumpStep);
    }
    await gesture.up();
    await tester.settleMotion();
    expect(log, ['Copy']);
  });

  testWidgets('a secondary click opens a context menu, whose rows the mouse '
      'then chooses', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        GlassContextMenu(
          menuChildren: _entries(log),
          child: const SizedBox(
            key: Key('held'),
            width: 160,
            height: 100,
            child: Text('Photo'),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.addPointer(location: Offset.zero);
    await mouse.down(tester.getCenter(find.byKey(const Key('held'))));
    await mouse.up();
    await mouse.removePointer();
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
    final click = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await click.addPointer(location: tester.getCenter(find.text('Copy')));
    addTearDown(click.removePointer);
    await tester.pump();
    await click.down(tester.getCenter(find.text('Copy')));
    await click.up();
    await tester.settleMotion();
    expect(log, ['Copy']);
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('leaving a menu with the mouse clears the row hover highlight '
      'while keeping Escape working', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(_app(_menu(log)));
    await tester.tap(find.byKey(const Key('source')));
    await tester.settleMotion();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    await mouse.moveTo(tester.getCenter(find.text('Pin')));
    await tester.pump();
    expect(isFocusedLabel(tester, 'Pin'), isTrue);

    // Moving the pointer outside the menu clears the row focus/highlight.
    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    expect(isFocusedLabel(tester, 'Pin'), isFalse);

    // Escape still closes the menu because focus returned to the menu node.
    await pressKey(tester, LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Pin'), findsNothing);
    handle.dispose();
  });

  testWidgets('reopening a menu while it is closing after an item selection '
      'clears the previous selection highlight', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          controller: controller,
          menuChildren: _entries(log),
          builder: (context, ctrl, _) => GlassButton(
            key: const Key('source'),
            onPressed: ctrl.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('source')));
    await tester.settleMotion();

    // Select an item: highlight sticks while closing begins.
    await tester.tap(find.text('Pin'));
    // Advance past dismissDelay (~0.14s) so the menu enters closing, but
    // before it settles to idle.
    await tester.pumpMotionFrames(12);
    expect(log, ['Pin']);

    // Reopen mid-close: the previous chosen row must not remain highlighted.
    controller.open();
    await tester.settleMotion();
    expect(find.text('Pin'), findsOneWidget);
    final motion = tester
        .widgetList<MotionScope>(find.byType(MotionScope))
        .map((scope) => scope.motion)
        .whereType<MenuMotion>()
        .single;
    expect(motion.highlighted, isNull);
  });

  testWidgets('reopening a menu while it closes after a choice in a submenu '
      'clears the highlight of the row chosen there', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          controller: controller,
          menuChildren: _entries(log),
          builder: (context, ctrl, _) => GlassButton(
            key: const Key('source'),
            onPressed: ctrl.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('source')));
    await tester.settleMotion();
    await tester.tap(find.text('Sort By'));
    await tester.settleMotion();
    await tester.tap(find.text('Date'));
    await tester.pumpMotionFrames(12);
    expect(log, ['Date']);

    controller.open();
    await tester.settleMotion();
    final motion = tester
        .widgetList<MotionScope>(find.byType(MotionScope))
        .map((scope) => scope.motion)
        .whereType<MenuMotion>()
        .single;
    expect(motion.highlighted, isNull);
    expect(motion.isSettled, isTrue);
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('a menu closed by a tap beside it with a submenu open and '
      'opened again on its way out opens on its root list', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: _entries(<String>[]),
          builder: (context, ctrl, _) => GlassButton(
            key: const Key('source'),
            onPressed: ctrl.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('source')));
    await tester.settleMotion();
    await tester.tap(find.text('Sort By'));
    await tester.settleMotion();
    expect(find.text('Date'), findsOneWidget);
    await tester.tapAt(const Offset(200, 830));
    await tester.pumpMotionFrames(6);
    await tester.tap(find.byKey(const Key('source')), warnIfMissed: false);
    await tester.settleMotion();
    final motion = tester
        .widgetList<MotionScope>(find.byType(MotionScope))
        .map((scope) => scope.motion)
        .whereType<MenuMotion>()
        .single;
    expect(motion.isOpen, isTrue);
    expect(motion.cards, hasLength(1));
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Date'), findsNothing);
  });

  testWidgets('a row hears the highlight leave once the menu closes under '
      'it, after a release that chooses it or a key that closes the menu', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final heard = <bool>[];
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: [
            GlassMenuItem(
              title: 'Copy',
              onPressed: () {},
              onHighlightChanged: heard.add,
            ),
          ],
          builder: (context, controller, child) => RawGlassButton(
            onPressed: controller.open,
            semanticLabel: 'More',
            builder: (context, details) => details.label,
            child: child!,
          ),
          child: const SizedBox(width: 120, height: 44, child: Text('More')),
        ),
      ),
    );
    await tester.tap(find.text('More'));
    await tester.settleMotion();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Copy')),
    );
    await tester.pumpMotionFrames(10);
    expect(heard, [true]);
    await gesture.up();
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);
    // The chosen row flashes highlighted again as the menu closes.
    expect(heard.last, isFalse, reason: '$heard');

    heard.clear();
    await _openByKeys(tester);
    expect(heard, [true]);
    await pressKey(tester, LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);
    expect(heard.last, isFalse, reason: '$heard');
  });
}
