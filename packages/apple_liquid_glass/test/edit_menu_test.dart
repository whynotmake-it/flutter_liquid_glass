import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu_modal.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Android's toolbar as the package drives it: what it shows, where, and
/// whether it is up.
final class _FakeAndroidMenu() implements SystemEditMenu {
  final List<_FakeSession> shown = [];

  @override
  bool get canShow => true;

  @override
  SystemEditMenuSession? show({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
    required VoidCallback onClosed,
  }) {
    for (final open in shown) {
      open.close();
    }
    final session = _FakeSession(
      rect,
      anchor,
      devicePixelRatio,
      items,
      onClosed,
    );
    shown.add(session);
    return session;
  }
}

final class _FakeSession(
  var Rect rect,
  var Offset anchor,
  var double devicePixelRatio,
  var List<SystemEditMenuItem> items,
  final VoidCallback onClosed,
) implements SystemEditMenuSession {
  bool closed = false;

  List<String> get labels => [for (final item in items) item.label];

  @override
  void update({
    required Rect rect,
    required Offset anchor,
    required double devicePixelRatio,
    required List<SystemEditMenuItem> items,
  }) {
    this.rect = rect;
    this.anchor = anchor;
    this.devicePixelRatio = devicePixelRatio;
    this.items = items;
  }

  @override
  void close() => closed = true;
}

/// A desktop's modal menu as the package drives it: where it opens, with
/// what, and the index its loop returns.
final class _FakeModalMenu() extends ModalEditMenu {
  final List<({Offset anchor, List<String> titles})> opened = [];
  int cancels = 0;
  int Function(List<String> titles) choose = (_) => -1;

  @override
  bool get canShow => true;

  @override
  int open(Offset anchor, double devicePixelRatio, List<String> titles) {
    opened.add((anchor: anchor, titles: titles));
    return choose(titles);
  }

  @override
  void cancel() => cancels++;
}

List<SystemEditMenuItem> _logged(List<String> log, [VoidCallback? then]) => [
  for (final label in ['Cut', 'Copy', 'Paste'])
    SystemEditMenuItem(
      type: ContextMenuButtonType.custom,
      label: label,
      onPressed: () {
        log.add(label);
        then?.call();
      },
    ),
];

SystemEditMenuSession _showAt(
  ModalEditMenu menu,
  Offset anchor,
  List<SystemEditMenuItem> items,
  List<String> log,
) => menu.show(
  rect: Rect.zero,
  anchor: anchor,
  devicePixelRatio: 2,
  items: items,
  onClosed: () => log.add('closed'),
)!;

_FakeAndroidMenu _fakeAndroidMenu() {
  final menu = _FakeAndroidMenu();
  SystemEditMenu.debugInstance = menu;
  addTearDown(() => SystemEditMenu.debugInstance = null);
  return menu;
}

Widget _app(
  TextEditingController controller, {
  List<String>? defined,
  double top = 0,
  bool readOnly = false,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(supportsShowingSystemContextMenu: true),
    child: GlassTestScope(child: child!),
  ),
  home: Center(
    child: Padding(
      padding: EdgeInsets.only(top: top),
      child: SizedBox(
        width: 300,
        child: GlassTextField(
          controller: controller,
          readOnly: readOnly,
          contextMenuBuilder: defined == null
              ? null
              : (context, editable) => GlassEditMenu.editableText(
                  editableTextState: editable,
                  buttonItems: [
                    ...editable.contextMenuButtonItems,
                    ContextMenuButtonItem(
                      label: 'Define',
                      onPressed: () => defined.add('Define'),
                    ),
                    const ContextMenuButtonItem(
                      label: 'Off',
                      onPressed: null,
                    ),
                  ],
                ),
        ),
      ),
    ),
  ),
);

Future<void> _doubleTap(WidgetTester tester) async {
  final word =
      tester.getTopLeft(find.byType(EditableText)) + const Offset(15, 11);
  await tester.tapAt(word);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(word);
  await tester.settleMotion();
}

void main() {
  testWidgets("on iOS a text field's edit menu is the system's own, the "
      "app's items with it and an item without an action left out", (
    tester,
  ) async {
    final shown = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'ContextMenu.showSystemContextMenu') {
          shown.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller, defined: []));
    await _doubleTap(tester);
    expect(find.byType(GlassEditMenu), findsOneWidget);
    expect(find.byType(SystemContextMenu), findsOneWidget);
    expect(shown, isNotEmpty);
    final items = (shown.last! as Map<Object?, Object?>)['items']! as List;
    final titles = [for (final item in items) (item! as Map)['title']];
    expect(titles, contains('Define'));
    expect(titles, isNot(contains('Off')));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets("on iOS a read-only field's edit menu is UIKit's from the "
      "package's responder, its Copy the system's, and that Copy copies the "
      'selection', (tester) async {
    final menu = _fakeAndroidMenu();
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') copied.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller, readOnly: true));
    await _doubleTap(tester);
    expect(controller.selection.textInside('Hello world'), 'Hello');
    expect(find.byType(SystemContextMenu), findsNothing);
    final session = menu.shown.where((shown) => !shown.closed).single;
    final types = [for (final item in session.items) item.type];
    expect(types, [
      ContextMenuButtonType.copy,
      ContextMenuButtonType.lookUp,
      ContextMenuButtonType.searchWeb,
      ContextMenuButtonType.share,
    ]);
    expect(types, isNot(contains(ContextMenuButtonType.cut)));
    expect(types, isNot(contains(ContextMenuButtonType.paste)));
    session.items
        .singleWhere((item) => item.type == ContextMenuButtonType.copy)
        .onPressed();
    await tester.pump();
    expect(copied, [
      {'text': 'Hello'},
    ]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('where the platform has no menu of its own the package draws '
      'none', (tester) async {
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await _doubleTap(tester);
    expect(find.byType(SystemContextMenu), findsNothing);
    expect(find.text('Copy'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets("on Android a text field's edit menu is the system's floating "
      'toolbar over the selection, its items in order', (tester) async {
    final menu = _fakeAndroidMenu();
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await _doubleTap(tester);
    expect(find.byType(SystemContextMenu), findsNothing);
    final session = menu.shown.single;
    expect(session.closed, isFalse);
    expect(
      [for (final item in session.items) item.type],
      containsAllInOrder([
        ContextMenuButtonType.cut,
        ContextMenuButtonType.copy,
        ContextMenuButtonType.selectAll,
      ]),
    );
    expect(session.labels, containsAllInOrder(['Cut', 'Copy', 'Select all']));
    final field = tester.getRect(find.byType(EditableText));
    expect(field.inflate(1).contains(session.rect.topLeft), isTrue);
    expect(field.inflate(1).contains(session.rect.bottomRight), isTrue);
    expect(session.rect.width, greaterThan(0));
    expect(
      session.devicePixelRatio,
      tester.view.devicePixelRatio,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets("on Android the app's items come with the system's, an item "
      'without an action left out, and a tap on one runs it', (tester) async {
    final menu = _fakeAndroidMenu();
    final defined = <String>[];
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller, defined: defined));
    await _doubleTap(tester);
    final session = menu.shown.single;
    expect(session.labels, contains('Define'));
    expect(session.labels, isNot(contains('Off')));
    session.items.singleWhere((item) => item.label == 'Define').onPressed();
    expect(defined, ['Define']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('on Android a new selection under the open toolbar moves it and '
      'gives it the new items in place', (tester) async {
    final menu = _fakeAndroidMenu();
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await _doubleTap(tester);
    final session = menu.shown.single;
    final word = session.rect;
    expect(
      [for (final item in session.items) item.type],
      contains(ContextMenuButtonType.selectAll),
    );
    tester
        .state<EditableTextState>(find.byType(EditableText))
        .selectAll(SelectionChangedCause.toolbar);
    await tester.settleMotion();
    expect(menu.shown.single, same(session));
    expect(session.closed, isFalse);
    expect(
      [for (final item in session.items) item.type],
      isNot(contains(ContextMenuButtonType.selectAll)),
    );
    expect(session.rect.width, greaterThan(word.width));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('on Android the toolbar follows a field that moves under it', (
    tester,
  ) async {
    final menu = _fakeAndroidMenu();
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await _doubleTap(tester);
    final before = menu.shown.last.rect;
    await tester.pumpWidget(_app(controller, top: 120));
    await tester.settleMotion();
    final open = [
      for (final session in menu.shown)
        if (!session.closed) session,
    ];
    expect(open, hasLength(1));
    expect(open.single.rect.top, moreOrLessEquals(before.top + 60, epsilon: 1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('on Android the toolbar goes when the selection does, and '
      "Flutter's menu goes when the system closes the toolbar", (
    tester,
  ) async {
    final menu = _fakeAndroidMenu();
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await _doubleTap(tester);
    final first = menu.shown.single;
    final state = tester.state<EditableTextState>(find.byType(EditableText));
    state.hideToolbar();
    await tester.settleMotion();
    expect(first.closed, isTrue);

    state.showToolbar();
    await tester.settleMotion();
    final second = menu.shown.last;
    expect(second, isNot(same(first)));
    second.onClosed();
    await tester.settleMotion();
    expect(second.closed, isTrue);
    expect(menu.shown, hasLength(2));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  group('a desktop context menu', () {
    testWidgets('opens from a timer of its own, not inside the show that '
        'asks for it, where the last update put it', (tester) async {
      final menu = _FakeModalMenu();
      final log = <String>[];
      final session = _showAt(menu, const Offset(10, 20), _logged(log), log);
      expect(menu.opened, isEmpty);
      session.update(
        rect: Rect.zero,
        anchor: const Offset(30, 40),
        devicePixelRatio: 2,
        items: _logged(log).sublist(0, 2),
      );
      await tester.pump(Duration.zero);
      expect(menu.opened.single.anchor, const Offset(30, 40));
      expect(menu.opened.single.titles, ['Cut', 'Copy']);
      expect(log, ['closed']);
    });

    testWidgets('runs the item chosen, then tells the field it closed', (
      tester,
    ) async {
      final menu = _FakeModalMenu()
        ..choose = (titles) => titles.indexOf('Copy');
      final log = <String>[];
      _showAt(menu, Offset.zero, _logged(log), log);
      await tester.pump(Duration.zero);
      expect(log, ['Copy', 'closed']);
    });

    testWidgets('an item that closes the menu itself, as the field hides its '
        'menu after a copy, is not told the menu closed', (tester) async {
      final menu = _FakeModalMenu()
        ..choose = (titles) => titles.indexOf('Copy');
      final log = <String>[];
      late final SystemEditMenuSession session;
      session = _showAt(
        menu,
        Offset.zero,
        _logged(log, () => session.close()),
        log,
      );
      await tester.pump(Duration.zero);
      expect(log, ['Copy']);
      expect(menu.cancels, 0);
    });

    testWidgets('closed before its timer, never opens and tells nothing', (
      tester,
    ) async {
      final menu = _FakeModalMenu();
      final log = <String>[];
      _showAt(menu, Offset.zero, _logged(log), log).close();
      await tester.pump(Duration.zero);
      expect(menu.opened, isEmpty);
      expect(log, isEmpty);
    });

    testWidgets('closed from a frame inside its loop, ends the loop and runs '
        'nothing after it', (tester) async {
      final menu = _FakeModalMenu();
      final log = <String>[];
      late final SystemEditMenuSession session;
      menu.choose = (titles) {
        session.update(
          rect: Rect.zero,
          anchor: const Offset(50, 50),
          devicePixelRatio: 2,
          items: const [],
        );
        session.close();
        return titles.indexOf('Copy');
      };
      session = _showAt(menu, Offset.zero, _logged(log), log);
      await tester.pump(Duration.zero);
      expect(menu.cancels, 1);
      expect(log, isEmpty);
    });

    testWidgets('a second menu closes the first before it opens', (
      tester,
    ) async {
      final menu = _FakeModalMenu();
      final log = <String>[];
      _showAt(menu, const Offset(1, 1), _logged(log), log);
      _showAt(menu, const Offset(2, 2), _logged(log), log);
      await tester.pump(Duration.zero);
      expect(
        [for (final open in menu.opened) open.anchor],
        [
          const Offset(2, 2),
        ],
      );
      expect(log, ['closed']);
    });
  });

  testWidgets("on macOS a secondary click on a text field opens the system's "
      'context menu at the click, and its Copy copies the word clicked', (
    tester,
  ) async {
    final menu = _FakeModalMenu()..choose = (titles) => titles.indexOf('Copy');
    SystemEditMenu.debugInstance = menu;
    addTearDown(() => SystemEditMenu.debugInstance = null);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final controller = TextEditingController(text: 'Hello world');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    final word =
        tester.getTopLeft(find.byType(EditableText)) + const Offset(15, 11);
    await tester.tapAt(
      word,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(Duration.zero);
    await tester.pump(Duration.zero);
    expect(menu.opened.single.anchor, word);
    expect(
      menu.opened.single.titles,
      containsAllInOrder(<String>['Cut', 'Copy', 'Paste']),
    );
    expect(copied, 'Hello');
    final editable = tester.state<EditableTextState>(find.byType(EditableText));
    expect(editable.selectionOverlay?.toolbarIsVisible ?? false, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
