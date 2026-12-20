import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/foundation/keyboard.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Seen() {
  double height = -1;
  GlassKeyboard keyboard = GlassKeyboard.hidden;
  int builds = 0;

  Widget widget() => Builder(
    builder: (context) {
      builds++;
      height = GlassKeyboard.heightOf(context);
      keyboard = GlassKeyboard.of(context);
      return const SizedBox.expand();
    },
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double inset = 336,
  GlassKeyboardReader? keyboard,
}) {
  tester.setGlassKeyboardInset(inset);
  return tester.pumpWidget(
    MediaQuery.fromView(
      view: tester.view,
      child: GlassPlatformScopeInternal.configured(
        keyboardReader: keyboard,
        child: child,
      ),
    ),
  );
}

const _open = GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 336);

// A drag moves the keyboard only from a region, which starts the tracking.
Widget _region(Widget child) => GlassKeyboardDismissRegion(child: child);

final class _CountingKeyboard()
    extends ChangeNotifier
    implements GlassKeyboardReader {
  int tracks = 0;
  int frames = 0;
  int reads = 0;

  @override
  GlassKeyboard? read() {
    reads++;
    return _open;
  }

  @override
  bool track(VoidCallback moved) {
    tracks++;
    return true;
  }

  @override
  GlassKeyboardReading readFrame() {
    frames++;
    return const GlassKeyboardReading(height: 336);
  }

  @override
  void setDismissPoints(List<Offset> points) {}
}

void main() {
  group('the height a frame ahead', () {
    test('is where the keyboard stands once it rests', () {
      expect(
        GlassKeyboardTracking.heightAhead(
          const GlassKeyboardReading(height: 336),
          null,
        ),
        336,
      );
    });

    test('runs ahead at its speed, never past where it heads', () {
      const showing = GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
      );
      expect(
        GlassKeyboardTracking.heightAhead(
          const GlassKeyboardReading(height: 100, velocity: 1200, moving: true),
          showing,
        ),
        closeTo(120, 1e-9),
      );
      expect(
        GlassKeyboardTracking.heightAhead(
          const GlassKeyboardReading(height: 330, velocity: 1200, moving: true),
          showing,
        ),
        336,
      );
      const hiding = GlassKeyboard(phase: GlassKeyboardPhase.hiding);
      expect(
        GlassKeyboardTracking.heightAhead(
          const GlassKeyboardReading(height: 10, velocity: -1200, moving: true),
          hiding,
        ),
        0,
      );
    });

    test('follows a finger anywhere below the open height', () {
      const open = GlassKeyboard(
        phase: GlassKeyboardPhase.shown,
        restHeight: 336,
      );
      expect(
        GlassKeyboardTracking.heightAhead(
          const GlassKeyboardReading(
            height: 200,
            velocity: -600,
            moving: true,
            interactive: true,
          ),
          open,
        ),
        closeTo(190, 1e-9),
      );
      expect(
        GlassKeyboardTracking.heightAhead(
          const GlassKeyboardReading(
            height: 330,
            velocity: 600,
            moving: true,
            interactive: true,
          ),
          open,
        ),
        336,
      );
    });

    test('stays where it stands when nothing says where it heads', () {
      expect(
        GlassKeyboardTracking.heightAhead(
          const GlassKeyboardReading(height: 100, velocity: 1200, moving: true),
          null,
        ),
        100,
      );
    });
  });

  testWidgets('a box under keyboard insets reads where the keyboard comes '
      'to rest in its own terms, as it reads where it stands; where nothing '
      'reports the keyboard, both are the inset', (tester) async {
    final seen = _Seen();
    Widget described() => GlassKeyboardInsets(
      height: 50,
      restHeight: 120,
      child: seen.widget(),
    );
    await _pump(tester, described(), inset: 100);
    expect(seen.height, 50);
    expect(
      seen.keyboard,
      const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 50),
    );

    final reader = GlassTestKeyboard(
      keyboard: const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
        duration: Duration(milliseconds: 250),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, described(), inset: 100, keyboard: reader);
    expect(seen.height, 50);
    expect(
      seen.keyboard,
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 120,
        duration: Duration(milliseconds: 250),
      ),
    );
  });

  testWidgets("keyboard insets given the site's media keep its padding and "
      'write only the inset', (tester) async {
    late MediaQueryData read;
    await _pump(
      tester,
      GlassKeyboardInsets(
        data: const MediaQueryData(
          padding: EdgeInsets.only(bottom: 34),
          viewInsets: EdgeInsets.only(bottom: 300),
        ),
        height: 80,
        restHeight: 80,
        child: Builder(
          builder: (context) {
            read = MediaQuery.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
      inset: 0,
    );
    expect(read.padding.bottom, 34);
    expect(read.viewPadding.bottom, 0);
    expect(read.viewInsets.bottom, 80);
  });

  testWidgets('keyboard insets left to the enclosing media take the inset '
      'out of the padding it keeps with no keyboard, as Flutter does', (
    tester,
  ) async {
    late MediaQueryData read;
    Future<void> insets(MediaQueryData around, double height) => _pump(
      tester,
      MediaQuery(
        data: around,
        child: GlassKeyboardInsets(
          height: height,
          restHeight: height,
          child: Builder(
            builder: (context) {
              read = MediaQuery.of(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
      inset: 0,
    );

    await insets(
      const MediaQueryData(
        padding: EdgeInsets.only(bottom: 34),
        viewPadding: EdgeInsets.only(bottom: 34),
      ),
      20,
    );
    expect(read.padding.bottom, 14);
    expect(read.viewInsets.bottom, 20);

    await insets(
      const MediaQueryData(
        viewPadding: EdgeInsets.only(bottom: 34),
        viewInsets: EdgeInsets.only(bottom: 300),
      ),
      0,
    );
    expect(read.padding.bottom, 34, reason: 'the keyboard no longer covers it');
    expect(read.viewInsets.bottom, 0);

    await insets(
      const MediaQueryData(viewInsets: EdgeInsets.only(bottom: 300)),
      0,
    );
    expect(
      read.padding.bottom,
      0,
      reason: 'padding an ancestor removed stays removed',
    );
  });

  testWidgets('a guide heads where the keyboard comes to rest while UIKit '
      'moves it, on the keyboard spring, and is the inset in each frame '
      'otherwise', (tester) async {
    final reader = GlassTestKeyboard();
    late GlassKeyboardGuide guide;
    await _pump(
      tester,
      _Guided(onGuide: (g) => guide = g),
      inset: 0,
      keyboard: reader,
    );
    expect(guide.value, 0);

    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
        duration: Duration(milliseconds: 250),
      ),
    );
    await tester.pump();
    expect(guide.target, 336);
    await tester.pump(glassPumpStep);
    expect(guide.value, inExclusiveRange(0, 336));
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(guide.value, 336);

    reader.announce(_open);
    tester.setGlassKeyboardInset(200);
    await tester.pump();
    expect(guide.target, 200, reason: 'at rest it is the inset');
    expect(guide.value, 200);
  });

  testWidgets("an app's panel under keyboard insets rides the keyboard to "
      "the panel's own rest height, not the screen's", (tester) async {
    final reader = GlassTestKeyboard();
    late GlassKeyboardGuide guide;
    await _pump(
      tester,
      Builder(
        builder: (context) => GlassKeyboardInsets(
          height: math.max(0, GlassKeyboard.heightOf(context) - 100),
          restHeight: math.max(
            0,
            GlassKeyboard.of(context).restHeight - 100,
          ),
          child: _Guided(onGuide: (g) => guide = g),
        ),
      ),
      inset: 0,
      keyboard: reader,
    );
    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
        duration: Duration(milliseconds: 250),
      ),
    );
    await tester.pump();
    expect(guide.target, 236);
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(guide.value, 236);
  });

  testWidgets('a move UIKit announces is the view inset, whatever the probe '
      'reads', (tester) async {
    final reader = GlassTestKeyboard(keyboard: _open);
    final seen = _Seen();
    await _pump(tester, _region(seen.widget()), inset: 0, keyboard: reader);
    reader.move([
      const GlassKeyboardReading(height: 40, velocity: 2400, moving: true),
      const GlassKeyboardReading(height: 120, velocity: 4800, moving: true),
    ]);
    tester.setGlassKeyboardInset(160);
    await tester.pump();
    expect(seen.height, 160);
    tester.setGlassKeyboardInset(250);
    await tester.pump(glassPumpStep);
    expect(seen.height, 250);
    expect(seen.keyboard.phase, GlassKeyboardPhase.shown);
    expect(reader.reads, isNotEmpty, reason: 'the probe was read');
  });

  testWidgets('a drag is the probe frame by frame, a frame ahead, while the '
      'view inset stays at the open height', (tester) async {
    final reader = GlassTestKeyboard(keyboard: _open);
    final seen = _Seen();
    reader.move([const GlassKeyboardReading(height: 336)]);
    await _pump(tester, _region(seen.widget()), keyboard: reader);
    expect(seen.height, 336);

    reader.move([
      const GlassKeyboardReading(
        height: 300,
        velocity: -1200,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(
        height: 260,
        velocity: -2400,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 260, interactive: true),
    ]);
    await tester.pump();
    expect(seen.keyboard.phase, GlassKeyboardPhase.interactive);
    expect(seen.height, closeTo(280, 1e-9));
    await tester.pump(glassPumpStep);
    expect(seen.height, closeTo(220, 1e-9));
    await tester.pump(glassPumpStep);
    expect(seen.height, 260);
    final reads = reader.reads.length;
    await tester.pump(glassPumpStep);
    expect(
      reader.reads.length,
      reads,
      reason: 'a finger held still is not read',
    );
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
  });

  testWidgets("a drag moves the view insets below the scope, and Flutter's "
      'bottom padding with them', (tester) async {
    final reader = GlassTestKeyboard(keyboard: _open);
    late MediaQueryData media;
    const GlassTestWindow(
      '800 x 600 over a home indicator',
      size: Size(800, 600),
      padding: EdgeInsets.only(bottom: 34),
    ).apply(tester);
    await _pump(
      tester,
      _region(
        Builder(
          builder: (context) {
            media = MediaQuery.of(context);
            return const SizedBox();
          },
        ),
      ),
      keyboard: reader,
    );
    expect(media.viewInsets.bottom, 336);
    expect(media.padding.bottom, 0);
    reader.move([
      const GlassKeyboardReading(
        height: 20,
        velocity: -600,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 20, interactive: true),
    ]);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(media.viewInsets.bottom, 20);
    expect(media.padding.bottom, 14);
    expect(media.viewPadding.bottom, 34);
  });

  testWidgets('let go, the keyboard hides at once and the height does not '
      'jump back up while the view inset eases down', (tester) async {
    final reader = GlassTestKeyboard(keyboard: _open);
    final seen = _Seen();
    await _pump(tester, _region(seen.widget()), keyboard: reader);
    reader.move([
      const GlassKeyboardReading(
        height: 26,
        velocity: -300,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 26, interactive: true),
    ]);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(seen.height, 26);
    expect(seen.keyboard.phase, GlassKeyboardPhase.interactive);

    reader.move([
      const GlassKeyboardReading(height: 0, velocity: -1560, moving: true),
      const GlassKeyboardReading(height: 0),
    ], keyboard: GlassKeyboard.hidden);
    await tester.pump();
    expect(seen.height, 0);
    expect(
      seen.keyboard.phase,
      GlassKeyboardPhase.hidden,
      reason: 'the finger let go in the frame the probe says so',
    );
    for (final inset in [250.0, 94.0, 12.0]) {
      tester.setGlassKeyboardInset(inset);
      await tester.pump(glassPumpStep);
      expect(seen.height, 0, reason: 'the inset at $inset');
    }
    tester.setGlassKeyboardInset(0);
    await tester.pump(glassPumpStep);
    expect(seen.height, 0);
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

    reader.announce(_open);
    tester.setGlassKeyboardInset(200);
    await tester.pump(glassPumpStep);
    expect(seen.height, 200, reason: 'the next show is the inset again');
  });

  testWidgets('a keyboard that comes back up to the open height hands the '
      'height back to the view inset', (tester) async {
    final reader = GlassTestKeyboard(keyboard: _open);
    final seen = _Seen();
    await _pump(tester, _region(seen.widget()), keyboard: reader);
    reader.move([
      const GlassKeyboardReading(
        height: 200,
        velocity: -600,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 200, interactive: true),
    ]);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(seen.height, 200);

    reader.move([
      const GlassKeyboardReading(height: 300, velocity: 3000, moving: true),
      const GlassKeyboardReading(height: 336, velocity: 600, moving: true),
      const GlassKeyboardReading(height: 336),
    ]);
    await tester.pump();
    expect(seen.height, 336, reason: 'never past the open height');
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(seen.height, 336);
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

    reader.move([
      const GlassKeyboardReading(height: 336, velocity: -9000, moving: true),
    ]);
    tester.setGlassKeyboardInset(180);
    await tester.pump(glassPumpStep);
    expect(seen.height, 180, reason: 'a hide UIKit announces is the inset');
  });

  testWidgets('the height rebuilds only what reads it', (tester) async {
    final reader = GlassTestKeyboard(keyboard: _open);
    final seen = _Seen();
    var outer = 0;
    await _pump(
      tester,
      _region(
        Builder(
          builder: (context) {
            outer++;
            return seen.widget();
          },
        ),
      ),
      keyboard: reader,
    );
    final builds = seen.builds;
    reader.move([
      const GlassKeyboardReading(
        height: 300,
        velocity: -600,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 280, interactive: true),
    ]);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(seen.height, 280);
    expect(seen.builds, greaterThan(builds));
    expect(outer, 1, reason: 'the scope does not rebuild for the height');
  });

  testWidgets('where a widget above keeps clear of the keyboard the height '
      'is zero', (tester) async {
    final reader = GlassTestKeyboard(keyboard: _open);
    final seen = _Seen();
    await _pump(
      tester,
      _region(
        Builder(
          builder: (context) => MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: seen.widget(),
          ),
        ),
      ),
      keyboard: reader,
    );
    reader.move([
      const GlassKeyboardReading(
        height: 200,
        velocity: -600,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 200, interactive: true),
    ]);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(seen.height, 0);
    expect(reader.reads, isNotEmpty, reason: 'the probe was read');
  });

  testWidgets('without tracking the height is the bottom view inset', (
    tester,
  ) async {
    final reader = GlassTestKeyboard(tracks: false);
    final seen = _Seen();
    await _pump(tester, seen.widget(), inset: 291, keyboard: reader);
    expect(seen.height, 291);
    await _pump(tester, seen.widget(), inset: 0, keyboard: reader);
    expect(seen.height, 0);
  });

  testWidgets('outside a scope the height is the bottom view inset', (
    tester,
  ) async {
    final seen = _Seen();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(viewInsets: EdgeInsets.only(bottom: 120)),
        child: seen.widget(),
      ),
    );
    expect(seen.height, 120);
  });

  group('the tracking starts with the first dismiss region', () {
    Widget regions(int count) => Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            const Expanded(
              child: GlassKeyboardDismissRegion(child: SizedBox.expand()),
            ),
        ],
      ),
    );

    testWidgets('and not before: a scope with no region reads no frame', (
      tester,
    ) async {
      final reader = _CountingKeyboard();
      await _pump(tester, regions(0), keyboard: reader);
      tester.setGlassKeyboardInset(200);
      await tester.pump();
      expect(reader.tracks, 0);
      expect(reader.frames, 0);
      expect(reader.reads, isPositive, reason: 'the notifications start');
    });

    testWidgets('once for two regions, and once for the app', (tester) async {
      final reader = _CountingKeyboard();
      await _pump(tester, regions(2), keyboard: reader);
      expect(reader.tracks, 1);
      await _pump(tester, regions(0), keyboard: reader);
      await _pump(tester, regions(1), keyboard: reader);
      expect(reader.tracks, 1);
    });

    testWidgets('a reader that cannot track leaves the region inert and '
        'what lies below the scope mounted', (tester) async {
      final reader = GlassTestKeyboard(tracks: false);
      final dismisses = <bool>[];
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, _) {
            dismisses.add(GlassKeyboardScope.dismissesOf(context));
            return regions(1);
          },
        ),
        keyboard: reader,
      );
      final below = tester.state(find.byType(StatefulBuilder));
      await tester.pump();
      expect(dismisses, [true, false]);
      expect(tester.state(find.byType(StatefulBuilder)), same(below));
      final gesture = await tester.startGesture(const Offset(50, 60));
      await gesture.up();
      expect(reader.armed, isEmpty);
    });

    testWidgets('outside a scope a region dismisses nothing', (tester) async {
      late bool dismisses;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            dismisses = GlassKeyboardScope.dismissesOf(context);
            return regions(1);
          },
        ),
      );
      expect(dismisses, isFalse);
    });
  });

  group('a dismiss region', () {
    Widget region({Widget? over}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            top: 0,
            width: 200,
            height: 400,
            child: GlassKeyboardDismissRegion(child: SizedBox.expand()),
          ),
          ?over,
        ],
      ),
    );

    testWidgets('tells the platform where a touch on it landed, until it '
        'lifts', (tester) async {
      final reader = GlassTestKeyboard();
      await _pump(tester, region(), keyboard: reader);
      final gesture = await tester.startGesture(const Offset(50, 60));
      expect(reader.armed.last, [const Offset(50, 60)]);
      await gesture.moveBy(const Offset(0, 100));
      expect(reader.armed, hasLength(1), reason: 'only a landing arms it');
      await gesture.up();
      expect(reader.armed.last, isEmpty);
    });

    testWidgets('leaves a mouse, a touch elsewhere and a touch on what lies '
        'over it', (tester) async {
      final reader = GlassTestKeyboard();
      await _pump(
        tester,
        region(
          over: const Positioned(
            left: 0,
            top: 300,
            width: 200,
            height: 100,
            child: ColoredBox(color: Color(0xFF000000)),
          ),
        ),
        keyboard: reader,
      );
      final mouse = await tester.startGesture(
        const Offset(50, 60),
        kind: PointerDeviceKind.mouse,
      );
      await mouse.up();
      final outside = await tester.startGesture(const Offset(300, 60));
      await outside.up();
      final covered = await tester.startGesture(const Offset(50, 350));
      await covered.up();
      expect(reader.armed, isEmpty);
    });
  });

  group('a content scroll', () {
    Widget page(
      GlassKeyboardDismissBehavior behavior,
      FocusNode focus,
      GlassTestKeyboard keyboard,
    ) => GlassTestApp(
      keyboardReader: keyboard,
      home: GlassContentScroll(
        keyboardDismissBehavior: behavior,
        child: ListView(
          children: [
            GlassTextField(focusNode: focus, placeholder: 'Type'),
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('Row $i')),
          ],
        ),
      ),
    );

    for (final behavior in GlassKeyboardDismissBehavior.values) {
      testWidgets('lets the keyboard go ${behavior.name}', (tester) async {
        final reader = GlassTestKeyboard();
        tester.setGlassKeyboardInset(0);
        final focus = FocusNode();
        addTearDown(focus.dispose);
        await tester.pumpWidget(page(behavior, focus, reader));
        focus.requestFocus();
        await tester.pump();
        await tester.drag(find.text('Row 10'), const Offset(0, -200));
        await tester.pumpAndSettle();
        expect(
          focus.hasFocus,
          behavior != GlassKeyboardDismissBehavior.onDrag,
          reason: 'a drag that scrolls hides it only onDrag',
        );
        expect(
          reader.armed.isNotEmpty,
          behavior == GlassKeyboardDismissBehavior.interactive,
          reason: "only interactive arms the platform's pan",
        );
      });
    }
  });
}

class const _Guided({required final ValueChanged<GlassKeyboardGuide> onGuide})
    extends StatefulWidget {
  @override
  State<_Guided> createState() => _GuidedState();
}

class _GuidedState() extends State<_Guided> {
  late final _guide = GlassKeyboardGuide(clock: MotionClockScope.of(context));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _guide.read(context);
    widget.onGuide(_guide);
  }

  @override
  void dispose() {
    _guide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
