import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show alertApp, pageDim;

BuildContext _context(GlobalKey<NavigatorState> navigator) =>
    navigator.currentContext!;

void main() {
  testWidgets('at AX3 the text grows as UIKit grows it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 40 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Title'),
        actions: const [GlassAlertAction(child: Text('OK'))],
      ),
    );
    await tester.settleMotion();
    double drawn(String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      return paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
    }

    expect(drawn('Title'), closeTo(40, 0.01));
    expect(drawn('OK'), closeTo(40, 0.01));
  });

  testWidgets("onDismissed runs once the alert has gone, after the chosen "
      "action's onPressed, and after a Navigator.pop too", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    final log = <String>[];
    Future<void> show() async {
      unawaited(
        showGlassAlert(
          context: _context(navigator),
          title: const Text('Title'),
          onDismissed: () => log.add('dismissed'),
          actions: [
            GlassAlertAction(
              child: const Text('OK'),
              onPressed: () => log.add('OK'),
            ),
          ],
        ),
      );
      await tester.settleMotion();
    }

    await show();
    await tester.tap(find.text('OK'));
    await tester.pump();
    expect(log, isEmpty);
    await tester.settleMotion();
    expect(log, ['OK', 'dismissed']);
    await show();
    navigator.currentState!.pop();
    await tester.pump();
    expect(log, ['OK', 'dismissed']);
    await tester.settleMotion();
    expect(log, ['OK', 'dismissed', 'dismissed']);
  });

  testWidgets('a message that changes while the alert shows changes in '
      'place, as a widget that listens', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final left = ValueNotifier(3);
    addTearDown(left.dispose);
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Uploading'),
        message: ValueListenableBuilder<int>(
          valueListenable: left,
          builder: (context, count, _) => Text('$count photos left'),
        ),
        actions: const [GlassAlertAction(child: Text('Hide'))],
      ),
    );
    await tester.settleMotion();
    expect(find.text('3 photos left'), findsOneWidget);
    left.value = 1;
    await tester.pump();
    expect(find.text('1 photos left'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the message under a title is secondaryLabel, 0.8 under '
      'Increase Contrast', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Title'),
        message: const Text('Message'),
        actions: const [GlassAlertAction(child: Text('OK'))],
      ),
    );
    await tester.settleMotion();
    Color? message() => tester
        .renderObject<RenderParagraph>(find.text('Message'))
        .text
        .style!
        .color;
    expect(message(), isSameColorAs(const Color(0x993C3C43)));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    expect(message(), isSameColorAs(const Color(0xCC3C3C43)));
  });

  testWidgets(
    'a touch on the alert around its text field keeps the field focused, '
    'where a desktop drops the focus of a touch outside a field',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(alertApp(navigator));
      final name = TextEditingController();
      addTearDown(name.dispose);
      final ready = ValueNotifier(false);
      addTearDown(ready.dispose);
      unawaited(
        showGlassAlert(
          context: _context(navigator),
          title: const Text('Rename'),
          textFields: [
            GlassAlertTextField(
              controller: name,
              placeholder: 'Name',
              onChanged: (text) => ready.value = text.trim().isNotEmpty,
            ),
          ],
          actions: [
            const GlassAlertAction.cancel(child: Text('Cancel')),
            GlassAlertAction(
              isDefaultAction: true,
              enabledListenable: ready,
              child: const Text('Save'),
            ),
          ],
        ),
      );
      await tester.settleMotion();
      final field = tester.state<EditableTextState>(find.byType(EditableText));
      expect(field.widget.focusNode.hasFocus, isTrue);
      await tester.tap(find.text('Save'));
      await tester.settleMotion();
      await tester.tap(find.text('Rename'));
      await tester.settleMotion();
      expect(field.widget.focusNode.hasFocus, isTrue);
      expect(find.text('Save'), findsOneWidget);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets('text fields stand as one group under the message, 290 by 48 '
      'a row with no gap, the first focused, the buttons 20 under the last', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    final name = TextEditingController();
    addTearDown(name.dispose);
    final ready = ValueNotifier(false);
    addTearDown(ready.dispose);
    GlassAlertAction? result;
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Sign in'),
        message: const Text('Enter your name and password.'),
        textFields: [
          GlassAlertTextField(
            controller: name,
            placeholder: 'Name',
            onChanged: (text) => ready.value = text.isNotEmpty,
          ),
          const GlassAlertTextField(placeholder: 'Password', obscureText: true),
        ],
        actions: [
          const GlassAlertAction.cancel(child: Text('Cancel')),
          GlassAlertAction(
            isDefaultAction: true,
            enabledListenable: ready,
            child: const Text('OK'),
          ),
        ],
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    final fields = find.byType(RawGlassTextField);
    expect(fields, findsNWidgets(2));
    final first = tester.getRect(fields.at(0));
    final second = tester.getRect(fields.at(1));
    expect(first.size, const Size(290, 48));
    expect(second.top, first.bottom, reason: 'no gap between rows');
    final platter = tester.getRect(
      find.ancestor(of: fields.at(0), matching: find.byType(ListView)),
    );
    expect(first.left - platter.left, 15);
    final button = tester.getRect(find.text('OK'));
    expect(button.center.dy, greaterThan(second.bottom + 20));
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .focusNode
          .hasFocus,
      isTrue,
      reason: 'the first field raises the keyboard',
    );

    await tester.tap(find.text('OK'));
    await tester.settleMotion();
    expect(result, isNull, reason: 'OK waits for a name');
    await tester.enterText(find.byType(EditableText).first, 'Ann');
    await tester.pump();
    expect(ready.value, isTrue);
    await tester.tap(find.text('OK'));
    await tester.settleMotion();
    expect(result?.isDefaultAction, isTrue);
    expect(name.text, 'Ann');
  });

  testWidgets('a tap chooses an action, whose handler runs once the alert '
      'has gone', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    final ran = <String>[];
    GlassAlertAction? result;
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Delete draft?'),
        message: const Text('It cannot be undone.'),
        actions: [
          GlassAlertAction.cancel(
            child: const Text('Cancel'),
            onPressed: () => ran.add('cancel'),
          ),
          GlassAlertAction.destructive(
            isDefaultAction: true,
            onPressed: () => ran.add('delete'),
            child: const Text('Delete'),
          ),
        ],
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    expect(find.text('Delete draft?'), findsOneWidget);
    final cancel = tester.getCenter(find.text('Cancel'));
    final delete = tester.getCenter(find.text('Delete'));
    expect(cancel.dy, delete.dy, reason: 'two short labels share a row');
    expect(cancel.dx, lessThan(delete.dx), reason: 'cancel goes first');
    await tester.tap(find.text('Delete'));
    await tester.pump();
    expect(ran, isEmpty);
    await tester.settleMotion();
    expect(ran, ['delete']);
    expect(result?.isDestructive, isTrue);
    expect(find.text('Delete draft?'), findsNothing);
  });

  testWidgets('three actions stand in a column with cancel last; Escape '
      'cancels and Return chooses the default action', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    GlassAlertAction? result;
    final actions = [
      const GlassAlertAction.cancel(child: Text('Cancel')),
      const GlassAlertAction(child: Text('Keep')),
      const GlassAlertAction(isDefaultAction: true, child: Text('Save')),
    ];
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Save changes?'),
        actions: actions,
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    final keep = tester.getCenter(find.text('Keep')).dy;
    final save = tester.getCenter(find.text('Save')).dy;
    final cancel = tester.getCenter(find.text('Cancel')).dy;
    expect(keep, lessThan(save));
    expect(save, lessThan(cancel));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(result, same(actions[0]));

    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Save changes?'),
        actions: actions,
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settleMotion();
    expect(result, same(actions[2]));
  });

  testWidgets('a cancel action that is enabled later answers Escape then, and '
      'one that is disabled later stops answering it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    final enabled = ValueNotifier(false);
    addTearDown(enabled.dispose);
    final cancel = GlassAlertAction.cancel(
      enabledListenable: enabled,
      child: const Text('Cancel'),
    );
    GlassAlertAction? result;
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Wait'),
        actions: [
          cancel,
          const GlassAlertAction(child: Text('OK')),
        ],
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Wait'), findsOneWidget, reason: 'cancel is disabled');

    enabled.value = true;
    await tester.settleMotion();
    enabled.value = false;
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Wait'), findsOneWidget, reason: 'disabled again');

    enabled.value = true;
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Wait'), findsNothing);
    expect(result, same(cancel));
  });

  testWidgets('a disabled cancel action that the alert closes without runs '
      'no handler', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    var ran = 0;
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Wait'),
        actions: [
          GlassAlertAction.cancel(
            enabled: false,
            onPressed: () => ran++,
            child: const Text('Cancel'),
          ),
          const GlassAlertAction(child: Text('OK')),
        ],
      ),
    );
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(find.text('Wait'), findsNothing);
    expect(ran, 0);
  });

  testWidgets('a finger that slides across the actions, over the default '
      'one, chooses only the one it lifts on', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    const cancel = GlassAlertAction.cancel(child: Text('Cancel'));
    final results = <GlassAlertAction?>[];
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Save changes?'),
        actions: const [
          GlassAlertAction(child: Text('Keep')),
          GlassAlertAction(isDefaultAction: true, child: Text('Save')),
          cancel,
        ],
      ).then(results.add),
    );
    await tester.settleMotion();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Keep')),
    );
    await tester.pump(glassPumpStep);
    await gesture.moveTo(tester.getCenter(find.text('Save')));
    await tester.pump(glassPumpStep);
    await gesture.moveTo(tester.getCenter(find.text('Cancel')));
    await tester.pump(glassPumpStep);
    await gesture.up();
    await tester.settleMotion();
    expect(results, [cancel]);
  });

  testWidgets('a finger held on an action lifts the whole card about its '
      "center, by the press of a surface the card's size", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Delete the draft?'),
        message: const Text('It cannot be restored.'),
        actions: const [
          GlassAlertAction(child: Text('OK')),
          GlassAlertAction(child: Text('Delete')),
          GlassAlertAction.cancel(child: Text('Cancel')),
        ],
      ),
    );
    await tester.settleMotion();
    final card = find.byType(GlassSurface).last;
    final rest = tester.getRect(card);
    expect(rest.width, 320, reason: 'the card');
    final title = tester.getCenter(find.text('Delete the draft?'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('OK')),
    );
    // A held finger keeps the card lifted: the wait is counted, past the
    // lift's plateau.
    await tester.pumpMotionFrames(60);
    final lifted = GlassPressMotion(size: rest.size).liftedScale;
    expect(lifted, greaterThan(1));
    final held = tester.getRect(card);
    expect(held.center.dx, moreOrLessEquals(rest.center.dx, epsilon: 1e-3));
    expect(held.center.dy, moreOrLessEquals(rest.center.dy, epsilon: 1e-3));
    expect(held.width, moreOrLessEquals(rest.width * lifted, epsilon: 1e-3));
    expect(held.height, moreOrLessEquals(rest.height * lifted, epsilon: 1e-3));
    expect(
      tester.getCenter(find.text('Delete the draft?')).dy - held.center.dy,
      moreOrLessEquals((title.dy - rest.center.dy) * lifted, epsilon: 1e-3),
      reason: 'the title, far from the finger, lifts with the card',
    );
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a slide onto another button clicks, the touch-down does not', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final haptics = MotionHapticRecorder();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MotionHapticScope(player: haptics, child: alertApp(navigator)),
    );
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Pick'),
        actions: const [
          GlassAlertAction(child: Text('One')),
          GlassAlertAction(child: Text('Two')),
          GlassAlertAction(child: Text('Three')),
        ],
      ),
    );
    await tester.settleMotion();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('One')),
    );
    await tester.pump(glassPumpStep);
    expect(haptics.played, isEmpty);
    await gesture.moveTo(tester.getCenter(find.text('Two')));
    await tester.pump(glassPumpStep);
    expect(haptics.played, [MotionHaptic.selection]);
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a finger lifted over no button chooses nothing', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    var done = false;
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Pick'),
        actions: const [
          GlassAlertAction(child: Text('One')),
          GlassAlertAction(child: Text('Two')),
        ],
      ).then((_) => done = true),
    );
    await tester.settleMotion();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('One')),
    );
    await tester.pump(glassPumpStep);
    await gesture.moveTo(tester.getCenter(find.text('Pick')));
    await tester.pump(glassPumpStep);
    await gesture.up();
    await tester.settleMotion();
    expect(done, isFalse);
    expect(find.text('Pick'), findsOneWidget);
  });

  testWidgets('a finger put down on the title slides onto no button; one '
      'that left a button over the title chooses the button it comes back '
      'onto', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    Future<String?> slide(List<String> path) async {
      String? chosen;
      var done = false;
      unawaited(
        showGlassAlert(
          context: _context(navigator),
          title: const Text('Pick'),
          actions: const [
            GlassAlertAction(child: Text('One')),
            GlassAlertAction(child: Text('Two')),
          ],
        ).then((value) {
          chosen = (value?.child as Text?)?.data;
          done = true;
        }),
      );
      await tester.settleMotion();
      final gesture = await tester.startGesture(
        tester.getCenter(find.text(path.first)),
      );
      await tester.pump(glassPumpStep);
      for (final title in path.skip(1)) {
        await gesture.moveTo(tester.getCenter(find.text(title)));
        await tester.pump(glassPumpStep);
      }
      await gesture.up();
      await tester.settleMotion();
      if (!done) {
        Navigator.of(_context(navigator)).pop();
        await tester.settleMotion();
      }
      return chosen;
    }

    expect(await slide(['Pick', 'Two']), isNull);
    expect(await slide(['One', 'Pick', 'Two']), 'Two');
  });

  testWidgets('a finger that scrolls a long alert chooses nothing', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    var done = false;
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Pick'),
        message: Text('A long message. ' * 120),
        actions: const [
          GlassAlertAction(child: Text('One')),
          GlassAlertAction(child: Text('Two')),
        ],
      ).then((_) => done = true),
    );
    await tester.settleMotion();
    final start = tester.getCenter(find.text('Pick'));
    final gesture = await tester.startGesture(start);
    await tester.pump(glassPumpStep);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(start + Offset(0, -12.0 * i));
      await tester.pump(glassPumpStep);
    }
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.pixels, greaterThan(0));
    await gesture.moveTo(tester.getCenter(find.text('One')));
    await tester.pump(glassPumpStep);
    await gesture.up();
    await tester.settleMotion();
    expect(done, isFalse);
  });

  testWidgets('a tap outside an alert does nothing; outside an action sheet '
      'it cancels', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Stay'),
        actions: const [GlassAlertAction(child: Text('OK'))],
      ),
    );
    await tester.settleMotion();
    await tester.tapAt(const Offset(20, 60));
    await tester.settleMotion();
    expect(find.text('Stay'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.settleMotion();

    GlassAlertAction? result;
    const cancel = GlassAlertAction.cancel(child: Text('Cancel'));
    unawaited(
      showGlassActionSheet(
        context: _context(navigator),
        title: const Text('Share'),
        actions: const [
          cancel,
          GlassAlertAction(child: Text('Copy')),
          GlassAlertAction(child: Text('Mail')),
        ],
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    expect(
      tester.getCenter(find.text('Cancel')).dy,
      greaterThan(tester.getCenter(find.text('Mail')).dy),
    );
    await tester.tapAt(const Offset(20, 60));
    await tester.settleMotion();
    expect(result, same(cancel));
    expect(find.text('Share'), findsNothing);
  });

  testWidgets('the alert is 320 points wide and dims the page while shown', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Wide'),
        actions: const [GlassAlertAction(child: Text('OK'))],
      ),
    );
    await tester.settleMotion();
    final glass = tester.widget<GlassSurface>(find.byType(GlassSurface).last);
    final card = tester.getRect(find.byType(GlassSurface).last);
    expect(card.width, 320);
    expect(card.center.dx, 201);
    expect(
      glass.frame!.value.shape,
      const LiquidRoundedSuperellipse(radius: 34),
      reason: 'the platter has the alert corners, not a capsule',
    );
  });

  testWidgets('an alert too tall for the screen stops 27 points inside the '
      'safe area at both ends', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Long'),
        message: Text(List.filled(400, 'word').join(' ')),
        actions: const [GlassAlertAction(child: Text('OK'))],
      ),
    );
    await tester.settleMotion();
    final card = tester.getRect(find.byType(GlassSurface).last);
    expect(card.top, moreOrLessEquals(62 + 27, epsilon: 0.5));
    expect(card.bottom, moreOrLessEquals(874 - 34 - 27, epsilon: 0.5));
  });

  testWidgets('a preferred destructive action keeps its red, in semibold', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Delete?'),
        actions: const [
          GlassAlertAction.cancel(child: Text('Cancel')),
          GlassAlertAction.destructive(
            isDefaultAction: true,
            child: Text('Delete'),
          ),
        ],
      ),
    );
    await tester.settleMotion();
    final style = tester
        .renderObject<RenderParagraph>(find.text('Delete'))
        .text
        .style!;
    expect(style.color!.toARGB32(), 0xFFFF383C);
    expect(style.fontWeight, FontWeight.w600);
  });

  testWidgets("the page's tint turns grey under an alert and comes back as "
      'it goes; the alert keeps its own', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      GlassTestApp(
        navigatorKey: navigator,
        home: Builder(
          builder: (context) => Center(
            child: Text(
              'Tinted',
              style: TextStyle(color: GlassTheme.tintOf(context)),
            ),
          ),
        ),
      ),
    );
    Color tinted() => tester
        .renderObject<RenderParagraph>(find.text('Tinted'))
        .text
        .style!
        .color!;
    final blue = tinted();
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Grey'),
        actions: const [
          GlassAlertAction(isDefaultAction: true, child: Text('OK')),
        ],
      ),
    );
    await tester.settleMotion();
    final grey = tinted();
    expect(grey.a, moreOrLessEquals(0.8 * blue.a));
    expect(grey.r, moreOrLessEquals(grey.g));
    expect(grey.g, moreOrLessEquals(grey.b));
    expect(grey.r, moreOrLessEquals(0.53, epsilon: 0.01));
    final ok = tester.renderObject<RenderParagraph>(find.text('OK'));
    expect(ok.text.style!.color!.toARGB32(), 0xFFFFFFFF);
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(tinted(), blue);
  });

  testWidgets('an alert whose content scrolls shades its bottom 2 points '
      'while content is left below, and not at the end', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Long'),
        message: Text(List.filled(400, 'word').join(' ')),
        actions: const [GlassAlertAction(child: Text('OK'))],
      ),
    );
    await tester.settleMotion();
    final edge = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter.runtimeType.toString() == '_ScrollEdge',
    );
    expect(tester.getSize(edge).height, 2);
    expect(tester.renderObject(edge), paints..rect());
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(tester.renderObject(edge), isNot(paints..rect()));
  });

  testWidgets('the dim is black at 0.2 in light mode and 0.48 in dark', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    for (final (brightness, opacity) in [
      (Brightness.light, 0.2),
      (Brightness.dark, 0.48),
    ]) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(alertApp(navigator));
      unawaited(
        showGlassAlert(
          context: _context(navigator),
          title: const Text('Dim'),
          actions: const [GlassAlertAction(child: Text('OK'))],
        ),
      );
      await tester.settleMotion();
      expect(pageDim(tester), moreOrLessEquals(opacity, epsilon: 1e-3));
      navigator.currentState!.pop();
      await tester.settleMotion();
    }
  });

  testWidgets('a style colors the title, the actions and their capsules', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Title'),
        actions: const [
          GlassAlertAction.cancel(child: Text('Cancel')),
          GlassAlertAction(isDefaultAction: true, child: Text('OK')),
        ],
        style: const GlassAlertStyle(
          titleTextStyle: TextStyle(color: Color(0xFF00AA00)),
          actionColor: Color(0xFFAA0000),
          defaultActionFillColor: Color(0xFF0000AA),
        ),
      ),
    );
    await tester.settleMotion();
    Color? color(String text) => DefaultTextStyle.of(
      tester.element(find.text(text)),
    ).style.color;
    expect(color('Title'), const Color(0xFF00AA00));
    expect(color('Cancel'), const Color(0xFFAA0000));
    expect(
      find
          .ancestor(of: find.text('OK'), matching: find.byType(CustomPaint))
          .first,
      paints..rrect(color: const Color(0xFF0000AA)),
    );
  });

  testWidgets("an action's focus node and states controller are the app's: "
      'the node takes the focus, the states show pressed, hovered, focused '
      'and disabled', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(alertApp(navigator));
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final states = WidgetStatesController({WidgetState.error});
    addTearDown(states.dispose);
    final off = WidgetStatesController();
    addTearDown(off.dispose);
    unawaited(
      showGlassAlert(
        context: _context(navigator),
        title: const Text('Title'),
        actions: [
          GlassAlertAction(
            focusNode: focus,
            statesController: states,
            child: const Text('Keep'),
          ),
          GlassAlertAction(
            enabled: false,
            statesController: off,
            child: const Text('Off'),
          ),
          const GlassAlertAction.cancel(child: Text('Cancel')),
        ],
      ),
    );
    await tester.settleMotion();
    expect(states.value, {WidgetState.error});
    expect(off.value, {WidgetState.disabled});

    final finger = await tester.startGesture(
      tester.getCenter(find.text('Keep')),
    );
    await tester.pump();
    expect(states.value, {WidgetState.error, WidgetState.pressed});
    await finger.cancel();
    await tester.pump();
    expect(states.value, {WidgetState.error});

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Keep')));
    await tester.pump();
    expect(states.value, contains(WidgetState.hovered));
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(states.value, isNot(contains(WidgetState.hovered)));

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
    expect(states.value, {WidgetState.error, WidgetState.focused});
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(focus.hasFocus, isFalse);
    expect(states.value, {WidgetState.error});
  });

  testWidgets('an action whose app disposes the states controller it swaps '
      'out, in the same setState, goes on with the new one', (tester) async {
    var current = WidgetStatesController();
    addTearDown(() => current.dispose());
    late StateSetter swap;
    await tester.pumpWidget(
      GlassTestApp(
        home: Center(
          child: SizedBox(
            width: 270,
            child: StatefulBuilder(
              builder: (context, setState) {
                swap = setState;
                return GlassAlertActions(
                  onChosen: (_) {},
                  actions: [
                    GlassAlertAction(
                      statesController: current,
                      child: const Text('Keep'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Keep')));
    await tester.pump();
    expect(current.value, {WidgetState.hovered});

    swap(() {
      current.dispose();
      current = WidgetStatesController();
    });
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(current.value, {WidgetState.hovered});
  });

  testWidgets('an action that swaps its states controller shows its states '
      'on the new one and leaves the old one as it was; a swapped '
      'focus node takes the focus', (tester) async {
    final first = WidgetStatesController({WidgetState.selected});
    addTearDown(first.dispose);
    final second = WidgetStatesController();
    addTearDown(second.dispose);
    final firstFocus = FocusNode();
    addTearDown(firstFocus.dispose);
    final secondFocus = FocusNode();
    addTearDown(secondFocus.dispose);
    late StateSetter swap;
    var swapped = false;
    await tester.pumpWidget(
      GlassTestApp(
        home: Center(
          child: SizedBox(
            width: 270,
            child: StatefulBuilder(
              builder: (context, setState) {
                swap = setState;
                return GlassAlertActions(
                  onChosen: (_) {},
                  actions: [
                    GlassAlertAction(
                      statesController: swapped ? second : first,
                      focusNode: swapped ? secondFocus : firstFocus,
                      child: const Text('Keep'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Keep')));
    await tester.pump();
    expect(first.value, {WidgetState.selected, WidgetState.hovered});
    expect(second.value, isEmpty);

    swap(() => swapped = true);
    await tester.pump();
    expect(first.value, {WidgetState.selected, WidgetState.hovered});
    expect(second.value, {WidgetState.hovered});
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(first.value, {WidgetState.selected, WidgetState.hovered});
    expect(second.value, isEmpty);

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    secondFocus.requestFocus();
    await tester.pump();
    expect(secondFocus.hasPrimaryFocus, isTrue);
    expect(second.value, {WidgetState.focused});
    expect(firstFocus.hasFocus, isFalse);
  });

  group('the actions of an alert past the edge of its card', () {
    Future<List<String>> open(WidgetTester tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      final chosen = <String>[];
      await tester.pumpWidget(alertApp(navigator));
      unawaited(
        showGlassAlert(
          context: _context(navigator),
          title: const Text('Terms'),
          message: Text('A long message. ' * 120),
          actions: [
            for (final name in ['One', 'Two', 'Three'])
              GlassAlertAction(
                onPressed: () => chosen.add(name),
                child: Text(name),
              ),
          ],
        ),
      );
      await tester.settleMotion();
      return chosen;
    }

    double scrolled(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

    testWidgets('take the focus of the keys, which scrolls to them', (
      tester,
    ) async {
      final chosen = await open(tester);
      expect(scrolled(tester), 0);
      final card = tester.getRect(find.byType(GlassAlert));
      expect(tester.getRect(find.text('One')).top, greaterThan(card.bottom));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(tester.getRect(find.text('One')).bottom, lessThan(card.bottom));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(tester.getRect(find.text('Three')).bottom, lessThan(card.bottom));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.settleMotion();
      expect(chosen, ['Three']);
    });

    testWidgets('are read as hidden, and a screen reader that comes to one '
        'scrolls to it', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      final three = find.semantics.byLabel('Three');
      expect(three, findsOne);
      expect(three.evaluate().single.flagsCollection.isHidden, isTrue);
      tester.semantics.performAction(
        three,
        SemanticsAction.showOnScreen,
        checkForAction: false,
      );
      await tester.pump();
      final card = tester.getRect(find.byType(GlassAlert));
      expect(tester.getRect(find.text('Three')).bottom, lessThan(card.bottom));
      expect(
        find.semantics
            .byLabel('Three')
            .evaluate()
            .single
            .flagsCollection
            .isHidden,
        isFalse,
      );
      semantics.dispose();
    });
  });
}
