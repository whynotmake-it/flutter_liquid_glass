import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _iPadPro11Landscape = Size(1210, 834);
const _iPadPro13Portrait = Size(1032, 1376);
const _phone = Size(402, 874);

class const _Page(final String name) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(title: Text('$name bar')),
    child: ListView(
      children: [
        GestureDetector(
          onTap: () =>
              GlassTabStack.of(context)
                  .push(GlassPage(child: _Page('$name.next'))),
          child: Text('$name page'),
        ),
      ],
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  GlassTabController controller,
  Size size, {
  bool list = false,
  bool disabledThird = false,
  Map<ShortcutActivator, Intent>? shortcuts,
  VoidCallback? onReselected,
  GlassSearchController? search,
  Map<Type, Action<Intent>> above = const {},
  GlassTabLayoutPolicy layout = const GlassTabLayoutPolicy.automatic(),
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
        child: InputCommands(
          actions: above,
          child: GlassTabScaffold(
            controller: controller,
            layout: layout,
            shortcuts: shortcuts,
            search: search == null
                ? null
                : GlassTabBarSearch(controller: search),
            searchBuilder: search == null
                ? null
                : (context) => const _Page('Search'),
            tabs: [
              GlassTab(
                id: 'one',
                icon: const SizedBox.square(dimension: 24),
                label: const Text('One'),
                builder: (context) => const _Page('One'),
                onReselected: onReselected,
                detailPlaceholderBuilder: list
                    ? (context) => const Text('Nothing open')
                    : null,
              ),
              GlassTab(
                id: 'two',
                icon: const SizedBox.square(dimension: 24),
                label: const Text('Two'),
                builder: (context) => const _Page('Two'),
              ),
              GlassTab(
                id: 'three',
                icon: const SizedBox.square(dimension: 24),
                label: const Text('Three'),
                builder: (context) => const _Page('Three'),
                enabled: !disabledThird,
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.settleMotion();
}

Future<void> _press(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool control = false,
}) => _chord(tester, key, meta: true, control: control);

Future<void> _chord(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool meta = false,
  bool control = false,
}) async {
  if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  if (meta) await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  await tester.sendKeyEvent(key);
  if (meta) await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.settleMotion();
}

Future<void> _toggle(WidgetTester tester) =>
    _press(tester, LogicalKeyboardKey.keyS, control: true);

// Whether the primary focus encloses what [finder] finds.
bool _focusEncloses(Finder finder) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null) return false;
  var encloses = false;
  finder.evaluate().single.visitAncestorElements((element) {
    encloses = identical(element, focused);
    return !encloses;
  });
  return encloses;
}

// The keys the scaffold and the split view bind by default are the Mac's
// and the iPhone's: the tests that press them run as macOS.
final _macOS = TargetPlatformVariant.only(TargetPlatform.macOS);

void main() {
  testWidgets('control-command-S hides and shows the tab sidebar, with '
      'nothing focused by the test', (tester) async {
    final controller = GlassTabController(initialTab: 'two');
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape);
    expect(find.byType(GlassTabSidebar), findsOneWidget);
    await _toggle(tester);
    expect(controller.sidebarShown, isFalse);
    expect(find.byType(GlassTabSidebar), findsNothing);
    await _toggle(tester);
    expect(controller.sidebarShown, isTrue);
    expect(find.byType(GlassTabSidebar), findsOneWidget);
  }, variant: _macOS);

  testWidgets('the key shows the sidebar over the content too, and hides '
      'it', (tester) async {
    final controller = GlassTabController(initialTab: 'two');
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: GlassTabLayoutPolicy.custom(
        (environment, size) => const GlassTabLayout.sidebar(),
      ),
    );
    expect(find.byType(GlassTabSidebar), findsNothing);
    await _toggle(tester);
    expect(controller.sidebarShown, isTrue);
    await _toggle(tester);
    expect(controller.sidebarShown, isFalse);
  }, variant: _macOS);

  testWidgets('on a list tab the key hides and shows its list column, and '
      'leaves the tab sidebar alone', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape, list: true);
    final split = controller.splitOf('one');
    expect(split.isShowing(GlassSplitViewColumn.primary), isTrue);
    await _toggle(tester);
    expect(split.isShowing(GlassSplitViewColumn.primary), isFalse);
    expect(controller.sidebarShown, isNull);
    await _toggle(tester);
    expect(split.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(controller.sidebarShown, isNull);
  }, variant: _macOS);

  testWidgets('an alert over the scaffold keeps the key from it', (
    tester,
  ) async {
    final controller = GlassTabController(initialTab: 'two');
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape);
    unawaited(
      showGlassAlert(
        context: tester.element(find.text('Two page')),
        title: const Text('Alert'),
        actions: const [GlassAlertAction.cancel(child: Text('Cancel'))],
      ),
    );
    await tester.settleMotion();
    expect(find.text('Alert'), findsOneWidget);
    await _toggle(tester);
    expect(controller.sidebarShown, isNull);
    expect(find.byType(GlassTabSidebar), findsOneWidget);
  }, variant: _macOS);

  testWidgets('where nothing can be toggled the key goes on to the '
      'commands above', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    var heard = 0;
    await _pump(
      tester,
      controller,
      _phone,
      above: {
        GlassToggleSidebarIntent: CallbackAction<GlassToggleSidebarIntent>(
          onInvoke: (_) => heard++,
        ),
      },
    );
    await _toggle(tester);
    expect(heard, 1);
  }, variant: _macOS);

  testWidgets('a scaffold given no shortcuts binds no keys', (tester) async {
    final controller = GlassTabController(initialTab: 'two');
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape, shortcuts: const {});
    await _toggle(tester);
    expect(controller.sidebarShown, isNull);
    expect(find.byType(GlassTabSidebar), findsOneWidget);
  });

  testWidgets(
    'with no shortcuts given the scaffold binds the keys of the platform: '
    'control-command-S toggles the sidebar on macOS and iOS, nothing on '
    'Windows, Linux and Android',
    (tester) async {
      final controller = GlassTabController(initialTab: 'two');
      addTearDown(controller.dispose);
      await _pump(tester, controller, _iPadPro11Landscape);
      await _toggle(tester);
      final binds = switch (defaultTargetPlatform) {
        TargetPlatform.macOS || TargetPlatform.iOS => true,
        _ => false,
      };
      expect(controller.sidebarShown, binds ? isFalse : isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.iOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.android,
    }),
  );

  testWidgets('the number shortcuts select a tab, but not a disabled one', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      disabledThird: true,
      shortcuts: {
        ...GlassToggleSidebarIntent.defaultShortcutsFor(TargetPlatform.macOS),
        ...GlassSelectTabIntent.numberShortcutsFor(TargetPlatform.macOS),
      },
    );
    await _press(tester, LogicalKeyboardKey.digit2);
    expect(controller.selectedTab, 'two');
    await _press(tester, LogicalKeyboardKey.digit3);
    expect(controller.selectedTab, 'two');
    await _press(tester, LogicalKeyboardKey.digit9);
    expect(controller.selectedTab, 'two');
    await _press(tester, LogicalKeyboardKey.digit1);
    expect(controller.selectedTab, 'one');
  });

  testWidgets('the number keys follow the platform: control-digit on Windows '
      'and Linux, as browsers bind their tabs, command-digit on macOS and '
      'iOS', (tester) async {
    for (final (platform, command) in [
      (TargetPlatform.windows, false),
      (TargetPlatform.linux, false),
      (TargetPlatform.macOS, true),
      (TargetPlatform.iOS, true),
    ]) {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller,
        _iPadPro11Landscape,
        shortcuts: GlassSelectTabIntent.numberShortcutsFor(platform),
      );
      await _chord(
        tester,
        LogicalKeyboardKey.digit2,
        meta: !command,
        control: command,
      );
      expect(controller.selectedTab, isNot('two'), reason: '$platform');
      await _chord(
        tester,
        LogicalKeyboardKey.digit2,
        meta: command,
        control: !command,
      );
      expect(controller.selectedTab, 'two', reason: '$platform');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a shortcut selects a tab by its id wherever the tab stands, '
      'and a tab the scaffold lacks selects nothing', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.keyT, meta: true):
            GlassSelectTabIntent('three'),
        SingleActivator(LogicalKeyboardKey.keyX, meta: true):
            GlassSelectTabIntent('x'),
        SingleActivator(LogicalKeyboardKey.keyS, meta: true):
            GlassSelectTabIntent.at(1),
      },
    );
    await _press(tester, LogicalKeyboardKey.keyT);
    expect(controller.selectedTab, 'three');
    await _press(tester, LogicalKeyboardKey.keyX);
    expect(controller.selectedTab, 'three');
    await _press(tester, LogicalKeyboardKey.keyS);
    expect(controller.selectedTab, 'two');
  });

  testWidgets('the focus left in a tab goes to the tab shown', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    controller.selectedTab = 'two';
    await tester.settleMotion();
    await tester.tap(find.text('Two page'));
    await tester.settleMotion();
    expect(_focusEncloses(find.text('Two.next page')), isTrue);
    controller.selectedTab = 'one';
    await tester.settleMotion();
    expect(_focusEncloses(find.text('One page')), isTrue);
    controller.selectedTab = 'two';
    await tester.settleMotion();
    expect(
      _focusEncloses(find.text('Two.next page')),
      isTrue,
      reason: 'a tab shown again gets back the focus it had',
    );
  });

  testWidgets('Tab enters the sidebar at the selected row, and an arrow '
      'selects the next tab and keeps the focus in the sidebar', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape, disabledThird: true);
    bool inSidebar() {
      final focused = FocusManager.instance.primaryFocus?.context;
      return focused != null &&
          focused.findAncestorWidgetOfExactType<GlassTabSidebar>() != null;
    }

    for (var i = 0; i < 10 && !inSidebar(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.settleMotion();
    }
    expect(inSidebar(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.settleMotion();
    expect(controller.selectedTab, 'two');
    expect(inSidebar(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.settleMotion();
    expect(
      controller.selectedTab,
      'two',
      reason: 'the disabled tab is skipped',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.settleMotion();
    expect(controller.selectedTab, 'one');
    expect(inSidebar(), isTrue);
  });

  testWidgets('an arrow on the tab bar selects a tab not built yet and keeps '
      'the focus on the bar', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _phone);
    bool onBar() {
      final focused = FocusManager.instance.primaryFocus?.context;
      return focused != null &&
          focused.findAncestorWidgetOfExactType<GlassTabBar>() != null;
    }

    for (var i = 0; i < 10 && !onBar(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.settleMotion();
    }
    expect(onBar(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(controller.selectedTab, 'two');
    expect(onBar(), isTrue);
  });

  testWidgets('a tap on the selected tab calls its onReselected instead of '
      'popping its pages', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    var reselected = 0;
    await _pump(tester, controller, _phone, onReselected: () => reselected++);
    await tester.tap(find.text('One page'));
    await tester.settleMotion();
    expect(controller.pagesOf('one'), hasLength(1));
    await tester.tap(find.text('One').last);
    await tester.settleMotion();
    expect(reselected, 1);
    expect(controller.pagesOf('one'), hasLength(1));
  });

  testWidgets('a row of the sidebar calls onReselected too, but a row that '
      'closes the search over its tab does not', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    var reselected = 0;
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      search: search,
      onReselected: () => reselected++,
    );
    Finder row(String title) => find.descendant(
      of: find.byType(GlassTabSidebar),
      matching: find.text(title),
    );
    await tester.tap(row('One'));
    await tester.settleMotion();
    expect(reselected, 1);
    search.openView();
    await tester.settleMotion();
    await tester.tap(row('One'));
    await tester.settleMotion();
    expect(search.isOpen, isFalse);
    expect(controller.selectedTab, 'one');
    expect(reselected, 1);
  });

  testWidgets('a split view toggles its primary column with the key, and '
      'collapsed leaves the key to the commands above', (tester) async {
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    var heard = 0;
    Future<void> pump(Size size) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, _) => GlassTestScope(
            child: InputCommands(
              actions: {
                GlassToggleSidebarIntent:
                    CallbackAction<GlassToggleSidebarIntent>(
                      onInvoke: (_) => heard++,
                    ),
              },
              child: GlassSplitView(
                controller: controller,
                primary: const Focus(autofocus: true, child: Text('primary')),
                secondary: const Text('secondary'),
              ),
            ),
          ),
        ),
      );
      await tester.settleMotion();
    }

    await pump(_iPadPro11Landscape);
    await _toggle(tester);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    expect(heard, 0);
    await _toggle(tester);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    await pump(_phone);
    expect(controller.mode, GlassSplitViewMode.stacked);
    await _toggle(tester);
    expect(heard, 1);
  }, variant: _macOS);
}
