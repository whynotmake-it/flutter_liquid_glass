// The system keyboard and text input on a device's own engine: focusing a
// GlassTextField raises the keyboard on iOS and Android, the keyboard the
// scope reports comes to rest where the view insets stand, and text the
// platform types lands in the field.
//
// flutter test integration_test/keyboard_device_test.dart -d <device>
//   --enable-impeller --enable-flutter-gpu --dart-define=GLASS_TYPED=glass
//
// With GLASS_TYPED the test prints GLASS_TYPE_NOW once the field has focus
// and waits for the run's script to type that text through the platform
// (adb shell input text on Android, SendKeys on Windows, ydotool on Linux).
import 'dart:io' show Platform;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart' show TextCapitalization;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _typed = String.fromEnvironment('GLASS_TYPED');

bool get _onDevice => !Platform.environment.containsKey('FLUTTER_TEST');

bool get _softKeyboard => Platform.isIOS || Platform.isAndroid;

final class _Field() {
  final controller = TextEditingController();
  final focus = FocusNode();
  late BuildContext context;

  double get inset => MediaQuery.viewInsetsOf(context).bottom;

  GlassKeyboard get keyboard => GlassKeyboard.of(context);

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}

Future<_Field> _pumpField(WidgetTester tester) async {
  final field = _Field();
  addTearDown(field.dispose);
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, page) => GlassScope(child: page!),
      home: Builder(
        builder: (context) {
          field.context = context;
          return Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 80, 16, 0),
              child: GlassTextField(
                controller: field.controller,
                focusNode: field.focus,
                placeholder: 'Type here',
                textCapitalization: TextCapitalization.none,
                autocorrect: false,
              ),
            ),
          );
        },
      ),
    ),
  );
  // Android drops the keyboard a window asks for while it starts: shown three
  // seconds later, never within thirty right after the first frame.
  await tester.pump(const Duration(seconds: 3));
  return field;
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  required Duration within,
  required String what,
}) async {
  final clock = Stopwatch()..start();
  while (!done()) {
    if (clock.elapsed > within) fail('$what not within $within');
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'focusing a field raises the keyboard, which rests where the insets stand',
    (tester) async {
      final field = await _pumpField(tester);
      final phases = <GlassKeyboardPhase>{};
      var settled = 0;
      var last = -1.0;
      await tester.tap(find.byType(EditableText));
      debugPrint('GLASS_KEYBOARD_WAIT');
      await _pumpUntil(
        tester,
        () {
          phases.add(field.keyboard.phase);
          settled = field.inset > 0 && field.inset == last ? settled + 1 : 0;
          last = field.inset;
          return settled >= 10;
        },
        within: const Duration(seconds: 30),
        what: 'the keyboard at rest',
      );
      expect(field.inset, greaterThan(100));
      expect(field.keyboard.phase, GlassKeyboardPhase.shown);
      expect(field.keyboard.restHeight, closeTo(field.inset, 1));
      if (Platform.isIOS) {
        // Only UIKit's notifications, which the scope reads on iOS, report
        // the keyboard on its way: where nothing reports it, the keyboard is
        // shown as soon as the insets are not zero.
        expect(phases, contains(GlassKeyboardPhase.showing));
      }

      field.focus.unfocus();
      await _pumpUntil(
        tester,
        () => field.inset == 0 && !field.keyboard.isVisible,
        within: const Duration(seconds: 10),
        what: 'the keyboard gone',
      );
    },
    skip: !(_onDevice && _softKeyboard),
  );

  testWidgets(
    'text the platform types lands in the field',
    (tester) async {
      final field = await _pumpField(tester);
      await tester.tap(find.byType(EditableText));
      await tester.pump(const Duration(seconds: 1));
      if (_softKeyboard) {
        await _pumpUntil(
          tester,
          () => field.inset > 0,
          within: const Duration(seconds: 30),
          what: 'the keyboard',
        );
      }
      debugPrint('GLASS_TYPE_NOW');
      await _pumpUntil(
        tester,
        () => field.controller.text == _typed,
        within: const Duration(minutes: 2),
        what: '"$_typed" typed',
      );
      expect(field.focus.hasFocus, isTrue);
    },
    skip: !_onDevice || _typed.isEmpty,
  );
}
