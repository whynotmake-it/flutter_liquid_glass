import 'dart:io';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/raw/text_loupe.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/text_caret.dart';

Widget _app(Widget child) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(child: child!),
  ),
  home: Center(child: SizedBox(width: 300, child: child)),
);

final _lens = find.byWidgetPredicate(
  (widget) => widget is GlassSurface && widget.role == GlassRole.lens,
);

GlassFrame _loupe(WidgetTester tester) =>
    tester.widget<GlassSurface>(_lens).frame!.value;

List<RenderBackdropFilter> _magnifiers(WidgetTester tester) {
  final found = <RenderBackdropFilter>[];
  void visit(RenderObject node) {
    if (node is RenderBackdropFilter) found.add(node);
    node.visitChildren(visit);
  }

  tester.binding.renderViews.forEach(visit);
  return found;
}

// A press away from the caret, which iOS raises the loupe for after 0.5
// seconds, the caret under the finger.
Future<TestGesture> _press(WidgetTester tester, Offset at) async {
  final text = tester.getRect(find.byType(EditableText));
  await tester.tapAt(Offset(text.right - 2, at.dy));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 1));
  final gesture = await tester.startGesture(at);
  // The frame the touch wakes the motion clock for, so later pumps count
  // from the touch.
  await tester.pump();
  return gesture;
}

void main() {
  testWidgets(
    "a long press raises iOS 27's loupe 75 above the caret's line, 115 x "
    '85, it follows the finger, and the release shrinks it back into the '
    'caret and takes it away',
    (tester) async {
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(GlassTextField(controller: controller)));
      final text = tester.getRect(find.byType(EditableText));
      final finger = text.centerLeft + const Offset(30, 0);
      final gesture = await _press(tester, finger);
      await tester.pump(const Duration(milliseconds: 300));
      expect(_lens, findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));
      final caret = caretRect(tester);
      var body = _loupe(tester).rect!;
      expect(body.width, closeTo(115, 0.01));
      expect(body.height, closeTo(85, 0.01));
      expect(body.center.dx, closeTo(caret.center.dx, 0.5));
      expect(body.center.dy, closeTo(caret.center.dy - 75, 0.5));
      expect(_loupe(tester).opacity, closeTo(1, 0.01));
      expect(_magnifiers(tester), hasLength(1));

      await gesture.moveBy(const Offset(57, 0));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(caretRect(tester).center.dx, greaterThan(caret.center.dx + 40));
      body = _loupe(tester).rect!;
      expect(body.center.dx, closeTo(finger.dx + 57, 0.5));
      expect(body.center.dy, closeTo(caret.center.dy - 75, 0.5));

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      body = _loupe(tester).rect!;
      expect(body.width, inExclusiveRange(2, 115));
      expect(_loupe(tester).opacity, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);
      expect(_magnifiers(tester), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'the loupe rises in a field whose look moves its text, as the clear '
    'button comes with the focus and an error under the field comes',
    (tester) async {
      final controller = TextEditingController(text: 'Hello wide world');
      final error = ValueNotifier<String?>(null);
      addTearDown(controller.dispose);
      addTearDown(error.dispose);
      await tester.pumpWidget(
        _app(
          ListenableBuilder(
            listenable: error,
            builder: (context, _) => GlassTextField(
              controller: controller,
              clearButtonMode: GlassClearButtonMode.whileEditing,
              errorText: error.value,
            ),
          ),
        ),
      );
      Future<void> raise() async {
        final text = tester.getRect(find.byType(EditableText));
        final gesture = await _press(
          tester,
          text.centerLeft + const Offset(30, 0),
        );
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(seconds: 1));
        expect(_lens, findsOneWidget);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(_lens, findsNothing);
      }

      final text = tester.getRect(find.byType(EditableText));
      final gesture = await tester.startGesture(
        text.centerLeft + const Offset(30, 0),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 1));
      final raised = _loupe(tester).rect!;
      expect(find.byType(GlassClearButton), findsOneWidget);
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_loupe(tester).rect!.center.dx, greaterThan(raised.center.dx));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);

      await raise();
      error.value = 'Not a name';
      await tester.pumpAndSettle();
      await raise();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a finger that drags 33.15 below where it pressed drops the loupe, and '
    'the loupe stays down for the rest of the press',
    (tester) async {
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(GlassTextField(controller: controller)));
      final text = tester.getRect(find.byType(EditableText));
      final gesture = await _press(
        tester,
        text.centerLeft + const Offset(30, 0),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 1));
      await gesture.moveBy(const Offset(0, 33));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_loupe(tester).opacity, closeTo(1, 0.01));
      await gesture.moveBy(const Offset(0, 0.5));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_lens, findsNothing);
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_lens, findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'dragging a selection handle raises the loupe, and letting go takes it '
    'away',
    (tester) async {
      final lollipops = find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            '${widget.painter.runtimeType}' == '_Lollipop',
      );
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(GlassTextField(controller: controller)));
      final word =
          tester.getTopLeft(find.byType(EditableText)) + const Offset(15, 11);
      await tester.tapAt(word);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(word);
      await tester.pumpAndSettle();
      expect(lollipops, findsNWidgets(2));
      expect(_lens, findsNothing);
      final end = tester.getCenter(lollipops.last);
      final gesture = await tester.startGesture(end);
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(10, 0));
        await tester.pump(glassPumpStep);
      }
      await tester.pump(const Duration(seconds: 1));
      final body = _loupe(tester).rect!;
      expect(body.width, closeTo(115, 0.01));
      expect(body.height, closeTo(85, 0.01));
      expect(body.center.dy, closeTo(caretRect(tester).center.dy - 75, 0.5));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a long press in a search field raises the loupe too',
    (tester) async {
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(GlassSearchField(controller: controller)),
      );
      final text = tester.getRect(find.byType(EditableText));
      final gesture = await _press(
        tester,
        text.centerLeft + const Offset(30, 0),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 1));
      final caret = caretRect(tester);
      final body = _loupe(tester).rect!;
      expect(body.width, closeTo(115, 0.01));
      expect(body.height, closeTo(85, 0.01));
      expect(body.center.dy, closeTo(caret.center.dy - 75, 0.5));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    "a long press in an alert's text field raises the loupe",
    (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        WidgetsApp(
          navigatorKey: navigator,
          color: const Color(0xFF000000),
          pageRouteBuilder: <T>(settings, builder) =>
              GlassPageRoute<T>(builder: builder, settings: settings),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: child!,
            ),
          ),
          home: const SizedBox.expand(),
        ),
      );
      showGlassAlert(
        context: navigator.currentContext!,
        title: const Text('Rename'),
        textFields: [GlassAlertTextField(controller: controller)],
        actions: const [GlassAlertAction.cancel(child: Text('Cancel'))],
      ).ignore();
      await tester.pumpAndSettle();
      final text = tester.getRect(find.byType(EditableText));
      final gesture = await _press(
        tester,
        text.centerLeft + const Offset(30, 0),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 1));
      final caret = caretRect(tester);
      final body = _loupe(tester).rect!;
      expect(body.width, closeTo(115, 0.01));
      expect(body.height, closeTo(85, 0.01));
      expect(body.center.dy, closeTo(caret.center.dy - 75, 0.5));
      expect(find.byType(GlassTextLoupe), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  for (final (name, field)
      in <(String, Widget Function(TextEditingController))>[
        ('text field', (text) => GlassTextField(controller: text)),
        ('search field', (text) => GlassSearchField(controller: text)),
        (
          'text view',
          (text) =>
              SizedBox(height: 100, child: GlassTextView(controller: text)),
        ),
      ]) {
    testWidgets(
      "a $name raises iOS 27's loupe, GlassTextLoupe",
      (tester) async {
        final controller = TextEditingController(text: 'Hello wide world');
        addTearDown(controller.dispose);
        await tester.pumpWidget(_app(field(controller)));
        final text = tester.getRect(find.byType(EditableText));
        final gesture = await _press(
          tester,
          text.topLeft + const Offset(30, 11),
        );
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(seconds: 1));
        final loupe = find.byType(GlassTextLoupe);
        expect(loupe, findsOneWidget);
        expect(find.descendant(of: loupe, matching: _lens), findsOneWidget);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(loupe, findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  test('each glass field raises its loupe through GlassTextLoupe.builder, '
      'a tear-off that is the same function at every build, where a '
      'closure would be a new one', () {
    final argument = RegExp(r'^\s*loupeBuilder:\s*(.+?),?$');
    final passed = <String, List<String>>{};
    for (final file in Directory('lib/src/widgets').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final line in file.readAsLinesSync()) {
        if (line.trimLeft().startsWith('//')) continue;
        final value = argument.firstMatch(line)?.group(1);
        if (value == null) continue;
        (passed[file.uri.pathSegments.last] ??= []).add(value);
      }
    }
    expect(passed.keys, {
      'text_field.dart',
      'search_field.dart',
      'text_view.dart',
      'alert_view.dart',
    });
    expect(
      passed.values.expand((values) => values),
      everyElement('GlassTextLoupe.builder'),
    );
  });

  testWidgets("iOS 27's loupe lays the caret's line, magnified, under a "
      'lens of clear glass, both on the frames its field gives it, over '
      'the whole overlay', (tester) async {
    final frame = MotionSelection(
      () => const GlassFrame(rect: Rect.fromLTWH(40, 40, 115, 85), lift: 1),
    );
    final lens = MotionSelection(() => Matrix4.diagonal3Values(1.25, 1.25, 1));
    await tester.pumpWidget(
      _app(
        SizedBox(
          height: 200,
          child: GlassTextLoupe(
            details: GlassTextLoupeDetailsInternal.create(
              frame: frame,
              lens: lens,
              origin: const Offset(12, 30),
            ),
          ),
        ),
      ),
    );
    final loupe = find.byType(GlassTextLoupe);
    final magnifier = find.descendant(
      of: loupe,
      matching: find.byType(GlassMagnifier),
    );
    final glass = find.descendant(of: loupe, matching: _lens);
    expect(tester.widget<GlassMagnifier>(magnifier).frame, same(frame));
    expect(tester.widget<GlassMagnifier>(magnifier).lens, same(lens));
    expect(
      tester.widget<GlassMagnifier>(magnifier).origin,
      const Offset(12, 30),
    );
    expect(tester.widget<GlassSurface>(glass).frame, same(frame));
    expect(tester.widget<GlassSurface>(glass).glass, const Glass.clear());
    expect(tester.getSize(magnifier), const Size(300, 200));
    expect(tester.getSize(glass), const Size(300, 200));
    final painted = <RenderObject>[];
    void visit(RenderObject node) {
      painted.add(node);
      node.visitChildren(visit);
    }

    visit(tester.renderObject(loupe));
    expect(
      painted.indexOf(tester.renderObject(magnifier)),
      lessThan(painted.indexOf(tester.renderObject(glass))),
    );
  });

  testWidgets(
    'a raw field whose look gives the loupe no look raises none',
    (tester) async {
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          RawGlassTextField(
            controller: controller,
            builder: (context, details) => details.text(
              style: const TextStyle(fontSize: 17),
              cursorColor: const Color(0xFF0000FF),
              selectionColor: const Color(0x330000FF),
              scale: GlassTextScale.of(context),
            ),
          ),
        ),
      );
      final text = tester.getRect(find.byType(EditableText));
      final gesture = await _press(
        tester,
        text.centerLeft + const Offset(30, 0),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 1));
      expect(_magnifiers(tester), isEmpty);
      await gesture.up();
      await tester.pumpAndSettle();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  for (final origin in const [Offset.zero, Offset(80, 120)]) {
    for (final scale in const [1.0, 1.2, 0.8]) {
      test(
        "a magnifier's reach is the distance from its body as drawn to where "
        'its lens takes the body from, both in the view, and a little for '
        'the sampling, in an overlay at $origin, its body scaled by $scale',
        () {
          const rect = Rect.fromLTWH(100, 60, 115, 85);
          final shown = rect.center + origin;
          final focus = shown + const Offset(0, 75);
          final details = GlassMagnifierDetails(
            frame: MotionSelection(
              () =>
                  GlassFrame(rect: rect, scaleX: scale, scaleY: scale, lift: 1),
            ),
            lens: MotionSelection(
              () => Matrix4.translationValues(shown.dx, shown.dy, 0)
                ..scaleByDouble(1.25, 1.25, 1, 1)
                ..translateByDouble(-focus.dx, -focus.dy, 0, 1),
            ),
            origin: origin,
          );
          final body = Rect.fromCenter(
            center: shown,
            width: rect.width * scale,
            height: rect.height * scale,
          );
          final source = Rect.fromCenter(
            center: focus,
            width: body.width / 1.25,
            height: body.height / 1.25,
          );
          final needed = [
            body.left - source.left,
            source.right - body.right,
            body.top - source.top,
            source.bottom - body.bottom,
          ].reduce((a, b) => a > b ? a : b);
          expect(details.reach, inInclusiveRange(needed + 1, needed + 2.5));
        },
      );
    }
  }
}
