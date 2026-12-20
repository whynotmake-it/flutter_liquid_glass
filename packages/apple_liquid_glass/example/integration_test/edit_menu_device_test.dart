// The edit menu a GlassTextField asks for, on a device's own engine: UIKit's
// through SystemContextMenu on iOS, Android's floating text toolbar through
// jni, and the context menu of macOS, Windows and Linux through FFI.
//
// flutter test integration_test/edit_menu_device_test.dart -d <device>
//   --enable-impeller --enable-flutter-gpu --dart-define=GLASS_MENU=tap
//
// With GLASS_MENU the test prints GLASS_MENU_UP once the menu is up, for the
// run's script to read the menu's items off a screenshot of the device
// (Android's floating toolbar is a popup window uiautomator does not see).
// GLASS_MENU=look holds the menu up five seconds for it; GLASS_MENU=tap waits
// for the script to tap the menu's Copy, and the copied word then proves the
// platform's item ran the field's action. On a phone the word is selected as
// a person selects it, by a double tap, which shows the toolbar. On the iOS
// simulator UIKit's menu of an editable field (Flutter's SystemContextMenu)
// does not come up after the test's taps, though it does after a person's;
// a read-only field's, the package's own, does.
//
// On a desktop the word is double-clicked and the menu asked for by a
// secondary click. AppKit's and Win32's menus run their own loop inside the
// call that opens them, and Dart's frames (on Windows its timers too) run
// nested in it, so with no script the first callback that finds that call
// on its stack closes the menu; GLASS_MENU=keys prints GLASS_MENU_UP just
// before the menu opens and waits for the script's keys (down twice, return)
// to choose its Copy. A run with a script needs a timeout of its own: on
// macOS Dart's timers wait for the loop.
import 'dart:async';
import 'dart:io' show Platform;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _script = String.fromEnvironment('GLASS_MENU');

const _text = 'Liquid glass';

const _word = 'Liquid';

bool get _onDevice => !Platform.environment.containsKey('FLUTTER_TEST');

bool get _touchMenu => Platform.isIOS || Platform.isAndroid;

bool get _desktopMenu =>
    Platform.isMacOS || Platform.isWindows || Platform.isLinux;

Future<EditableTextState> _selectWord(
  WidgetTester tester, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
  bool readOnly = false,
}) async {
  final controller = TextEditingController(text: _text);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, page) => GlassScope(child: page!),
      home: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 120, 16, 0),
          child: GlassTextField(controller: controller, readOnly: readOnly),
        ),
      ),
    ),
  );
  await tester.tap(find.byType(EditableText));
  await tester.pump(const Duration(seconds: 1));
  final editable = tester.state<EditableTextState>(find.byType(EditableText));
  final word = _wordOf(editable);
  await tester.tapAt(word, kind: kind);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(word, kind: kind);
  await tester.pump(const Duration(milliseconds: 500));
  expect(controller.selection.textInside(_text), _word);
  return editable;
}

Offset _wordOf(EditableTextState editable) =>
    editable.renderEditable.localToGlobal(
      editable.renderEditable
          .getLocalRectForCaret(const TextPosition(offset: 2))
          .center,
    );

Future<void> _pumpUntil(
  WidgetTester tester,
  Future<bool> Function() done, {
  required Duration within,
  required String what,
}) async {
  final clock = Stopwatch()..start();
  while (!await done()) {
    if (clock.elapsed > within) fail('$what not within $within');
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _scripted(WidgetTester tester, EditableTextState editable) async {
  if (_script == 'look') {
    debugPrint('GLASS_MENU_UP');
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(GlassEditMenu), findsOneWidget);
  }
  if (_script == 'tap') {
    await Clipboard.setData(const ClipboardData(text: '-'));
    debugPrint('GLASS_MENU_UP');
    await _pumpUntil(
      tester,
      () async => (await Clipboard.getData('text/plain'))?.text == _word,
      within: const Duration(minutes: 2),
      what: "the menu's Copy",
    );
  }
  editable.hideToolbar();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    "a selection's toolbar shows the platform's own menu",
    (tester) async {
      final editable = await _selectWord(tester);
      expect(GlassEditMenu.isShownFor(editable), isTrue);
      expect(find.byType(GlassEditMenu), findsOneWidget);
      expect(
        find.byType(SystemContextMenu),
        Platform.isIOS ? findsOneWidget : findsNothing,
      );
      await _scripted(tester, editable);
    },
    skip: !(_onDevice && _touchMenu),
  );

  testWidgets(
    "a read-only field's selection shows UIKit's menu from the package's "
    'responder',
    (tester) async {
      final editable = await _selectWord(tester, readOnly: true);
      expect(GlassEditMenu.isShownFor(editable), isTrue);
      expect(find.byType(GlassEditMenu), findsOneWidget);
      expect(find.byType(SystemContextMenu), findsNothing);
      await _scripted(tester, editable);
    },
    skip: !(_onDevice && Platform.isIOS),
  );

  testWidgets(
    "a secondary click on a selection shows the desktop's own context menu",
    (tester) async {
      final editable = await _selectWord(tester, kind: PointerDeviceKind.mouse);
      expect(GlassEditMenu.isShownFor(editable), isTrue);
      expect(editable.selectionOverlay?.toolbarIsVisible ?? false, isFalse);
      await Clipboard.setData(const ClipboardData(text: '-'));
      await tester.pump(const Duration(milliseconds: 300));

      // Frames draw on their own, as the app's do, so that they run inside
      // the menu's loop.
      final policy = binding.framePolicy;
      binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
      var inMenu = false;
      void look() {
        if (inMenu) return;
        if (!StackTrace.current.toString().contains('_ModalSession._run')) {
          return;
        }
        inMenu = true;
        if (_script.isEmpty) editable.hideToolbar();
      }

      final timer = Timer.periodic(
        const Duration(milliseconds: 5),
        (_) => look(),
      );
      final ticker = Ticker((_) => look())..start();
      addTearDown(() {
        binding.framePolicy = policy;
        ticker.dispose();
        timer.cancel();
      });

      await tester.tapAt(
        _wordOf(editable),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      if (_script == 'keys') debugPrint('GLASS_MENU_UP');
      await tester.pump(const Duration(seconds: 2));
      if (_script == 'keys') {
        await _pumpUntil(
          tester,
          () async => (await Clipboard.getData('text/plain'))?.text == _word,
          within: const Duration(minutes: 2),
          what: "the menu's Copy",
        );
      } else {
        expect(inMenu, !Platform.isLinux);
      }
      editable.hideToolbar();
      await tester.pump(const Duration(milliseconds: 300));
      expect(editable.selectionOverlay?.toolbarIsVisible ?? false, isFalse);
    },
    skip: !(_onDevice && _desktopMenu),
  );
}
