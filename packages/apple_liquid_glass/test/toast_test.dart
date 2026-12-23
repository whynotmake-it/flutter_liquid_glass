import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show motionOnTestClock, toastWindow;

const _page = Key('page');
const _metrics = GlassToastMetrics();

Widget _app({Widget? home, List<String>? log, int? maxShown}) => GlassTestApp(
  builder: (context, child) => maxShown == null
      ? GlassToaster(child: child!)
      : GlassToaster(maxShown: maxShown, child: child!),
  home:
      home ??
      GestureDetector(
        key: _page,
        behavior: HitTestBehavior.opaque,
        onTap: () => log?.add('page'),
        child: const SizedBox.expand(),
      ),
);

GlassToastEntry _toast(
  BuildContext context,
  String title, {
  Duration? duration = GlassToaster.duration,
  Widget Function(GlassToastEntry toast)? action,
}) => showGlassToast(
  context: context,
  duration: duration,
  builder: (context, toast) =>
      GlassToast(title: Text(title), action: action?.call(toast)),
);

BuildContext _context(WidgetTester tester) => tester.element(find.byKey(_page));

Rect _rect(WidgetTester tester, String title) => tester.getRect(
  find.ancestor(of: find.text(title), matching: find.byType(GlassToast)),
);

// Pumps 90 frames, 1.44 s: the toasts' springs rest while their stays run
// on. A stay is a timer, which a settle would not wait out, so the tests'
// times count from these frames.
Future<void> _pumpRest(WidgetTester tester) => tester.pumpMotionFrames(90);

void main() {
  testWidgets('a toast stands at the top center under the safe area and '
      'leaves after its duration', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final toast = _toast(_context(tester), 'Copied');
    await _pumpRest(tester);
    final rect = _rect(tester, 'Copied');
    expect(rect.top, 50 + _metrics.margin);
    expect(rect.center.dx, 200);
    expect(rect.height, _metrics.radius * 2);
    await tester.pump(GlassToaster.duration);
    expect(toast.isShown, isFalse);
    await _pumpRest(tester);
    expect(find.text('Copied'), findsNothing);
  });

  testWidgets('a toast with no duration stays until it is dismissed, and '
      'a second dismissal does nothing', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final toast = _toast(_context(tester), 'Offline', duration: null);
    await _pumpRest(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(toast.isShown, isTrue);
    expect(find.text('Offline'), findsOneWidget);
    toast
      ..dismiss()
      ..dismiss();
    expect(toast.isShown, isFalse);
    await _pumpRest(tester);
    expect(find.text('Offline'), findsNothing);
  });

  testWidgets('a toast dismissed from a dispose or a dependency change '
      'leaves after the frame instead of throwing', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final toasts = [
      _toast(_context(tester), 'One', duration: null),
      _toast(_context(tester), 'Two', duration: null),
    ];
    await _pumpRest(tester);
    await tester.pumpWidget(
      _app(
        home: _Dismisser(
          key: _page,
          onDependencies: toasts.first.dismiss,
          onDispose: toasts.last.dismiss,
        ),
      ),
    );
    await tester.pumpWidget(_app());
    expect(tester.takeException(), isNull);
    expect(toasts.every((toast) => !toast.isShown), isTrue);
    await _pumpRest(tester);
    expect(find.text('One'), findsNothing);
    expect(find.text('Two'), findsNothing);
  });

  testWidgets('toasts stack down from the top, newest first, and a fourth '
      'dismisses the oldest', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final context = _context(tester);
    final first = _toast(context, 'One');
    final second = _toast(context, 'Two');
    final third = _toast(context, 'Three');
    await _pumpRest(tester);
    expect(_rect(tester, 'Three').top, 50 + _metrics.margin);
    expect(
      _rect(tester, 'Two').top,
      _rect(tester, 'Three').bottom + _metrics.gap,
    );
    expect(
      _rect(tester, 'One').top,
      _rect(tester, 'Two').bottom + _metrics.gap,
    );
    _toast(context, 'Four');
    expect(first.isShown, isFalse);
    expect([second.isShown, third.isShown], [isTrue, isTrue]);
    await _pumpRest(tester);
    expect(find.text('One'), findsNothing);
    expect(_rect(tester, 'Four').top, 50 + _metrics.margin);
    expect(
      _rect(tester, 'Two').top,
      _rect(tester, 'Three').bottom + _metrics.gap,
    );
  });

  testWidgets('a toast shown from a build shows after the frame, and a '
      'fourth shown there dismisses the oldest', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final context = _context(tester);
    final first = _toast(context, 'One');
    _toast(context, 'Two');
    _toast(context, 'Three');
    await _pumpRest(tester);
    GlassToastEntry? shown;
    await tester.pumpWidget(
      _app(
        home: _ShowsInBuild(
          key: _page,
          show: (context) => shown = _toast(context, 'Four'),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(shown?.isShown, isTrue);
    expect(first.isShown, isFalse);
    await _pumpRest(tester);
    expect(find.text('Four'), findsOneWidget);
    expect(find.text('One'), findsNothing);
    expect(_rect(tester, 'Four').top, 50 + _metrics.margin);
  });

  testWidgets("a toast shown from the app's first build, outside a frame, "
      'shows', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    GlassToastEntry? shown;
    final binding = tester.binding;
    binding.attachRootWidget(
      binding.wrapWithDefaultView(
        _app(
          home: _ShowsInBuild(
            key: _page,
            show: (context) => shown = _toast(context, 'Welcome'),
          ),
        ),
      ),
    );
    expect(binding.schedulerPhase, SchedulerPhase.idle);
    binding.buildOwner!.buildScope(binding.rootElement!);
    expect(tester.takeException(), isNull);
    expect(shown?.isShown, isTrue);
    await _pumpRest(tester);
    expect(_rect(tester, 'Welcome').top, 50 + _metrics.margin);
  });

  testWidgets('a toaster of two shows two, and a third dismisses the '
      'oldest', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app(maxShown: 2));
    final context = _context(tester);
    final first = _toast(context, 'One');
    final second = _toast(context, 'Two');
    _toast(context, 'Three');
    expect([first.isShown, second.isShown], [isFalse, isTrue]);
    await _pumpRest(tester);
    expect(find.text('One'), findsNothing);
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('Three'), findsOneWidget);
  });

  testWidgets('a newer toast dismisses the oldest timed one before one '
      'that stays', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final context = _context(tester);
    final retry = _toast(context, 'Retry', duration: null);
    final first = _toast(context, 'One');
    final second = _toast(context, 'Two');
    _toast(context, 'Three');
    expect(retry.isShown, isTrue);
    expect(first.isShown, isFalse);
    expect(second.isShown, isTrue);
  });

  testWidgets('an action runs and dismisses its toast', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    final log = <String>[];
    await tester.pumpWidget(_app());
    final toast = _toast(
      _context(tester),
      'Moved to Archive',
      action: (toast) => GlassButton.plain(
        onPressed: () {
          toast.dismiss();
          log.add('undo');
        },
        child: const Text('Undo'),
      ),
    );
    await _pumpRest(tester);
    expect(_rect(tester, 'Moved to Archive').height, _metrics.radius * 2);
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(log, ['undo']);
    expect(toast.isShown, isFalse);
  });

  testWidgets('a toast shown from a page outlives the page, and the '
      "navigator's context shows one too", (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      GlassTestApp(
        navigatorKey: navigator,
        builder: (context, child) => GlassToaster(child: child!),
        home: const SizedBox.expand(),
      ),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (context) => const SizedBox.expand(key: _page),
        ),
      ),
    );
    await _pumpRest(tester);
    _toast(_context(tester), 'Sent');
    navigator.currentState!.pop();
    await _pumpRest(tester);
    expect(find.byKey(_page), findsNothing);
    expect(find.text('Sent'), findsOneWidget);
    _toast(navigator.currentContext!, 'Saved');
    await _pumpRest(tester);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('a mouse on a toast holds it, and it leaves its duration '
      'after the mouse does', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final toast = _toast(_context(tester), 'Copied');
    await _pumpRest(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(200, 600));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(_rect(tester, 'Copied').center);
    await tester.pump(const Duration(seconds: 8));
    expect(toast.isShown, isTrue);
    await mouse.moveTo(const Offset(200, 600));
    await tester.pump(GlassToaster.duration - const Duration(seconds: 1));
    expect(toast.isShown, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(toast.isShown, isFalse);
  });

  testWidgets('a toast leaves from where it stood and the toasts that stay '
      'stay put, however wide the toast that leaves', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final context = _context(tester);
    const long = 'Moved to the archive folder';
    final narrow = _toast(context, 'Copied', duration: null);
    final wide = _toast(context, long, duration: null);
    await _pumpRest(tester);
    final stood = _rect(tester, 'Copied').center.dx;
    final wideStood = _rect(tester, long).center.dx;
    expect(
      _rect(tester, long).width,
      greaterThan(_rect(tester, 'Copied').width + 40),
    );

    wide.dismiss();
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      expect(_rect(tester, 'Copied').center.dx, moreOrLessEquals(stood));
      if (find.text(long).evaluate().isNotEmpty) {
        expect(_rect(tester, long).center.dx, moreOrLessEquals(wideStood));
      }
    }
    await _pumpRest(tester);
    expect(find.text(long), findsNothing);

    narrow.dismiss();
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      expect(_rect(tester, 'Copied').center.dx, moreOrLessEquals(stood));
    }
    await _pumpRest(tester);
    expect(find.text('Copied'), findsNothing);
  });

  testWidgets('touches beside a toast reach the app, and the toast takes '
      'no focus', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final focused = FocusManager.instance.primaryFocus;
    _toast(_context(tester), 'Copied');
    await _pumpRest(tester);
    expect(FocusManager.instance.primaryFocus, focused);
    await tester.tapAt(const Offset(20, 400));
    await tester.tapAt(Offset(10, _rect(tester, 'Copied').center.dy));
    expect(log, ['page', 'page']);
  });

  testWidgets("Tab moves between the page's controls and a toast's "
      'action', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(
      _app(
        home: Center(
          child: GlassButton.plain(onPressed: () {}, child: const Text('Page')),
        ),
      ),
    );
    final page = tester.element(find.text('Page'));
    Focus.of(page).requestFocus();
    await tester.pump();
    _toast(
      page,
      'Moved to Archive',
      duration: null,
      action: (toast) =>
          GlassButton.plain(onPressed: () {}, child: const Text('Undo')),
    );
    await _pumpRest(tester);
    bool focused(String label) =>
        Focus.of(tester.element(find.text(label))).hasPrimaryFocus;
    expect(focused('Page'), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focused('Undo'), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focused('Page'), isTrue);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await tester.pump();
    expect(focused('Undo'), isTrue);
  });

  testWidgets('a swipe up dismisses a toast, and a short drag puts it '
      'back', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    final toast = _toast(_context(tester), 'Copied');
    await _pumpRest(tester);
    final rest = _rect(tester, 'Copied');
    await tester.timedDragFrom(
      rest.center,
      const Offset(0, -20),
      const Duration(seconds: 1),
    );
    await _pumpRest(tester);
    expect(toast.isShown, isTrue);
    expect(_rect(tester, 'Copied'), rest);
    await tester.flingFrom(rest.center, const Offset(0, -60), 800);
    await tester.pump();
    expect(toast.isShown, isFalse);
  });

  testWidgets('a toast with an action stays while a screen reader '
      'navigates; one without leaves', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_app());
    final context = _context(tester);
    final undo = _toast(
      context,
      'Moved to Archive',
      action: (toast) =>
          GlassButton.plain(onPressed: () {}, child: const Text('Undo')),
    );
    final notice = _toast(context, 'Copied');
    await _pumpRest(tester);
    await tester.pump(GlassToaster.duration * 2);
    expect(undo.isShown, isTrue);
    expect(notice.isShown, isFalse);
  });

  testWidgets("an app's own toast body with a marked action stays while a "
      'screen reader navigates; one without leaves', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_app());
    final context = _context(tester);
    Widget body(String title, Widget? action) => GlassSurface(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text(title), ?action],
      ),
    );
    final undo = showGlassToast(
      context: context,
      builder: (context, toast) => body(
        'Moved to Archive',
        GlassToastAction(
          child: GlassButton.plain(
            onPressed: toast.dismiss,
            child: const Text('Undo'),
          ),
        ),
      ),
    );
    final notice = showGlassToast(
      context: context,
      builder: (context, toast) => body('Copied', null),
    );
    await _pumpRest(tester);
    expect([undo.hasAction, notice.hasAction], [isTrue, isFalse]);
    await tester.pump(GlassToaster.duration * 2);
    expect(undo.isShown, isTrue);
    expect(notice.isShown, isFalse);
  });

  testWidgets('a toast whose action goes before it times out leaves under a '
      'screen reader', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_app());
    final undoable = ValueNotifier(true);
    addTearDown(undoable.dispose);
    final toast = showGlassToast(
      context: _context(tester),
      builder: (context, toast) => ValueListenableBuilder(
        valueListenable: undoable,
        builder: (context, undoable, _) => undoable
            ? GlassToast(
                title: const Text('Moved'),
                action: GlassButton.plain(
                  onPressed: () {},
                  child: const Text('Undo'),
                ),
              )
            : const Text('Moved'),
      ),
    );
    await _pumpRest(tester);
    undoable.value = false;
    await tester.pump();
    await tester.pump(GlassToaster.duration * 2);
    expect(toast.isShown, isFalse);
  });

  testWidgets('screen readers hear a toast as it shows and can dismiss it', (
    tester,
  ) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    final toast = _toast(_context(tester), 'Copied');
    await _pumpRest(tester);
    final node = find.semantics.byPredicate(
      (node) =>
          node.label == 'Copied' &&
          node.flagsCollection.isLiveRegion &&
          node.getSemanticsData().hasAction(SemanticsAction.dismiss),
    );
    expect(node, findsOne);
    tester.semantics.performAction(node, SemanticsAction.dismiss);
    expect(toast.isShown, isFalse);
    semantics.dispose();
  });

  testWidgets('showGlassToast without a toaster throws', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox.expand(key: _page),
      ),
    );
    expect(
      () => _toast(_context(tester), 'Copied'),
      throwsA(isA<FlutterError>()),
    );
  });

  testWidgets('a toaster at the bottom shows its toasts above the keyboard', (
    tester,
  ) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(
      GlassTestApp(
        builder: (context, child) => GlassToaster(
          alignment: Alignment.bottomCenter,
          child: child!,
        ),
        home: const SizedBox.expand(key: _page),
      ),
    );
    final window = tester.view.physicalSize / tester.view.devicePixelRatio;
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    _toast(_context(tester), 'Sent');
    await _pumpRest(tester);
    expect(
      _rect(tester, 'Sent').bottom,
      inInclusiveRange(window.height - 330, window.height - 300),
    );
  });
}

class const _ShowsInBuild({
  required final void Function(BuildContext context) show,
  super.key,
}) extends StatefulWidget {
  @override
  State<_ShowsInBuild> createState() => _ShowsInBuildState();
}

class _ShowsInBuildState() extends State<_ShowsInBuild> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    if (!_shown) {
      _shown = true;
      widget.show(context);
    }
    return const SizedBox.expand();
  }
}

class const _Dismisser({
  required final VoidCallback onDependencies,
  required final VoidCallback onDispose,
  super.key,
}) extends StatefulWidget {
  @override
  State<_Dismisser> createState() => _DismisserState();
}

class _DismisserState() extends State<_Dismisser> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.onDependencies();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
