import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/surfaces/flat.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'glass_shown.dart';
import 'motion/fixtures/work_meter.dart';
import 'support/tap_extension.dart';

Widget _app(
  Widget child, {
  GlassRenderer renderer = const FlatGlassRenderer(),
  GlassThemeData theme = const GlassThemeData(),
  TextDirection direction = TextDirection.ltr,
}) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: direction,
    child: GlassScope(
      renderer: renderer,
      theme: theme,
      child: Center(child: child),
    ),
  ),
);

class const _Controlled({final ValueChanged<bool>? onChanged})
    extends StatefulWidget {
  @override
  State<_Controlled> createState() => _ControlledState();
}

class _ControlledState() extends State<_Controlled> {
  bool value = false;

  @override
  Widget build(BuildContext context) => GlassSwitch(
    value: value,
    onChanged: (next) {
      widget.onChanged?.call(next);
      setState(() => value = next);
    },
  );
}

class _Probe() {
  int builds = 0;
  ValueListenable<GlassFrame>? thumb;
  ValueListenable<double>? progress;
  Set<WidgetState> states = {};

  Widget build(BuildContext context, GlassSwitchDetails details) {
    builds++;
    thumb = details.thumb;
    progress = details.progress;
    states = details.states;
    return const SizedBox.expand();
  }
}

Widget _keyApp(Widget child, {Map<ShortcutActivator, Intent>? shortcuts}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      shortcuts: shortcuts,
      builder: (context, _) => Center(child: child),
    );

void main() {
  testWidgets('On/Off Labels marks the state: a bar when on, a ring when off', (
    tester,
  ) async {
    Widget labelled({required bool value}) => MediaQuery(
      data: const MediaQueryData(onOffSwitchLabels: true),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Center(
            child: GlassSwitch(value: value, onChanged: (_) {}),
          ),
        ),
      ),
    );
    final labels = find.byType(GlassSwitchLabels);
    await tester.pumpWidget(labelled(value: false));
    final off = tester.getRect(labels);
    expect(
      tester.renderObject(labels),
      paints..circle(
        x: off.width - 15,
        y: off.height / 2,
        radius: 4.5,
        color: const Color.fromRGBO(255, 255, 255, 0.7),
        style: PaintingStyle.stroke,
      ),
    );
    await tester.pumpWidget(labelled(value: true));
    await tester.pumpAndSettle();
    expect(
      tester.renderObject(labels),
      paints..rect(
        rect: Rect.fromCenter(
          center: Offset(15, off.height / 2),
          width: 1,
          height: 10,
        ),
        color: const Color(0xFFFFFFFF),
      ),
    );
    await tester.pumpWidget(_app(GlassSwitch(value: true, onChanged: (_) {})));
    expect(tester.renderObject(labels), paintsNothing);
  });

  testWidgets("On/Off Labels draws a black bar on a track the app colors, "
      "through the switch's style or the theme's", (tester) async {
    const red = WidgetStatePropertyAll<Color?>(Color(0xFFFF0000));
    Widget labelled({GlassSwitchStyle? own, GlassSwitchStyle? theme}) =>
        MediaQuery(
          data: const MediaQueryData(onOffSwitchLabels: true),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: GlassTheme(
                data: GlassThemeData(styles: [?theme]),
                child: Center(
                  child: GlassSwitch(
                    value: true,
                    onChanged: (_) {},
                    style: own,
                  ),
                ),
              ),
            ),
          ),
        );
    final labels = find.byType(GlassSwitchLabels);
    for (final app in [
      labelled(own: const GlassSwitchStyle(activeTrackColor: red)),
      labelled(theme: const GlassSwitchStyle(activeTrackColor: red)),
    ]) {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(
        tester.renderObject(labels),
        paints..rect(color: const Color(0xFF000000)),
      );
    }
    await tester.pumpWidget(
      labelled(theme: const GlassSwitchStyle(thumbColor: red)),
    );
    await tester.pumpAndSettle();
    expect(
      tester.renderObject(labels),
      paints..rect(color: const Color(0xFFFFFFFF)),
    );
  });

  testWidgets('a tap toggles on release, and the track turns on', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(_app(_Controlled(onChanged: changes.add)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSwitch)),
    );
    await tester.pump(glassPumpStep);
    expect(changes, isEmpty);
    await gesture.up();
    await tester.pump(glassPumpStep);
    expect(changes, [true]);
    await tester.settleMotion();
    final track = tester
        .widgetList<GlassSurface>(find.byType(GlassSurface))
        .first
        .frame!
        .value
        .tint!;
    expect(track, isSameColorAs(const Color(0xFF34C759)));
  });

  testWidgets('a switch whose value does not follow returns to it', (
    tester,
  ) async {
    final probe = _Probe();
    var value = false;
    await tester.pumpWidget(
      _app(
        RawGlassSwitch(
          value: value,
          onChanged: (next) => value = next,
          builder: probe.build,
        ),
      ),
    );
    await tester.tap(find.byType(RawGlassSwitch));
    await tester.settleMotion();
    expect(value, isTrue);
    expect(probe.progress!.value, 0);
    expect(probe.thumb!.value.rect!.center.dx, lessThan(31.5));
  });

  testWidgets('a value the parent sets under the finger shows once the '
      'finger leaves', (tester) async {
    final probe = _Probe();
    Widget toggle(bool value) => _app(
      RawGlassSwitch(value: value, onChanged: (_) {}, builder: probe.build),
    );
    await tester.pumpWidget(toggle(false));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RawGlassSwitch)),
    );
    await tester.pump(glassPumpStep);
    await tester.pumpWidget(toggle(true));
    // The finger stays down: 1.92 s in which the new value must not show.
    await tester.pumpMotionFrames(120);
    expect(probe.progress!.value, 0);
    await gesture.cancel();
    await tester.settleMotion();
    expect(probe.progress!.value, 1);
  });

  testWidgets('a drag toward on flips it and the release keeps it', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(_app(_Controlled(onChanged: changes.add)));
    final start =
        tester.getTopLeft(find.byType(GlassSwitch)) + const Offset(20, 14);
    final gesture = await tester.startGesture(start);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(start + Offset(4.0 * i, 0));
      await tester.pump(glassPumpStep);
    }
    await gesture.up();
    await tester.pump(glassPumpStep);
    expect(changes, [true]);
    await tester.settleMotion();
  });

  testWidgets('without onChanged it is dim', (tester) async {
    await tester.pumpWidget(
      _app(const GlassSwitch(value: false, onChanged: null)),
    );
    expect(
      tester.widget<Opacity>(find.byType(Opacity)).opacity,
      0.5,
    );
  });

  testWidgets('keys and the accessibility tap toggle; it reads as a '
      'toggle', (tester) async {
    final semantics = tester.ensureSemantics();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final changes = <bool>[];
    await tester.pumpWidget(
      _app(
        Shortcuts(
          shortcuts: WidgetsApp.defaultShortcuts,
          child: GlassSwitch(
            value: false,
            onChanged: changes.add,
            focusNode: focus,
            semanticLabel: 'Wi-Fi',
          ),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Wi-Fi')),
      matchesSemantics(
        label: 'Wi-Fi',
        hasToggledState: true,
        hasTapAction: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    tester.semantics.tap(find.semantics.byLabel('Wi-Fi'));
    expect(changes, [true, true]);
    semantics.dispose();
  });

  testWidgets('the builder runs on state edges only while the thumb lifts '
      'and travels', (tester) async {
    final probe = _Probe();
    var value = false;
    late StateSetter set;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return RawGlassSwitch(
              value: value,
              onChanged: (next) => set(() => value = next),
              builder: probe.build,
            );
          },
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RawGlassSwitch)),
    );
    final lifts = <double>[];
    for (var i = 0; i < 10; i++) {
      await tester.pump(glassPumpStep);
      lifts.add(probe.thumb!.value.lift);
    }
    final pressed = probe.builds;
    expect(lifts.last, greaterThan(0.9));
    await gesture.up();
    final xs = <double>[];
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      xs.add(probe.thumb!.value.rect!.center.dx);
    }
    expect(xs.last, greaterThan(xs.first));
    expect(probe.states, contains(WidgetState.selected));
    expect(probe.builds - pressed, lessThanOrEqualTo(2));
    await tester.settleMotion();
  });

  testWidgets('right to left, on is to the left', (tester) async {
    final probe = _Probe();
    await tester.pumpWidget(
      _app(
        RawGlassSwitch(value: true, onChanged: (_) {}, builder: probe.build),
        direction: TextDirection.rtl,
      ),
    );
    await tester.pump(glassPumpStep);
    expect(probe.thumb!.value.rect!.center.dx, lessThan(31.5));
  });

  testWidgets('on liquid glass the thumb gets a glass layer only while '
      'lifted', (tester) async {
    await tester.pumpWidget(
      _app(const _Controlled(), renderer: const LiquidGlassRenderer()),
    );
    expect(findShown(LiquidGlassLayer), findsNothing);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSwitch)),
    );
    await tester.pumpMotionFrames(6);
    expect(findShown(LiquidGlassLayer), findsOneWidget);
    await gesture.up();
    await tester.settleMotion();
    expect(findShown(LiquidGlassLayer), findsNothing);
  });

  testWidgets('disabling a switch under a finger ends the press quietly', (
    tester,
  ) async {
    Widget sw(ValueChanged<bool>? onChanged) =>
        _app(GlassSwitch(value: false, onChanged: onChanged));
    await tester.pumpWidget(sw((_) {}));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSwitch)),
    );
    await tester.pump(glassPumpStep);
    await tester.pumpWidget(sw(null));
    expect(tester.takeException(), isNull);
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('on liquid glass the lifted thumb covers its platter instead '
      'of fading it', (tester) async {
    await tester.pumpWidget(
      _app(const _Controlled(), renderer: const LiquidGlassRenderer()),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSwitch)),
    );
    await tester.pumpMotionFrames(6);
    final flat = find.byElementPredicate(
      (element) =>
          element is RenderObjectElement &&
          element.renderObject is RenderFlatGlass,
    );
    expect(flat, findsNWidgets(2));
    expect(
      find.descendant(of: find.byType(LiquidGlass), matching: flat),
      findsNothing,
    );
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a held thumb on fake glass does not rebuild its layer every '
      'frame', (tester) async {
    await tester.pumpWidget(
      _app(const _Controlled(), renderer: const FakeGlassRenderer()),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSwitch)),
    );
    await tester.pumpMotionFrames(4);
    final meter = await WorkMeter.watch(() => tester.pumpMotionFrames(30));
    expect(
      [
        for (final element in meter.built)
          if (element.widget is LiquidGlassLayer) element,
      ],
      isEmpty,
    );
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a switch in a larger box keeps its size and its thumb', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 120,
          height: 50,
          child: GlassSwitch(value: false, onChanged: null),
        ),
      ),
    );
    expect(tester.getSize(find.byType(RawGlassSwitch)), const Size(120, 50));
    final thumb = find.byType(GlassSurface).last;
    expect(tester.getSize(thumb), GlassSwitchMetrics.ios.trackSize);
    expect(
      tester.getCenter(thumb),
      tester.getCenter(find.byType(RawGlassSwitch)),
    );
  });

  testWidgets('the track takes the switch style, then the theme style, then '
      'its default', (tester) async {
    Color track() => tester
        .widgetList<GlassSurface>(find.byType(GlassSurface))
        .first
        .frame!
        .value
        .tint!;
    final themed = GlassThemeData(
      styles: [
        GlassSwitch.styleFrom(activeTrackColor: const Color(0xFF123456)),
      ],
    );
    await tester.pumpWidget(
      _app(const GlassSwitch(value: true, onChanged: null)),
    );
    await tester.settleMotion();
    expect(
      track(),
      isSameColorAs(GlassColors.systemGreen.resolvedWith(const GlassTraits())),
    );

    await tester.pumpWidget(
      _app(const GlassSwitch(value: true, onChanged: null), theme: themed),
    );
    await tester.settleMotion();
    expect(track(), isSameColorAs(const Color(0xFF123456)));

    await tester.pumpWidget(
      _app(
        GlassSwitch(
          value: true,
          onChanged: null,
          style: GlassSwitch.styleFrom(
            activeTrackColor: const Color(0xFF654321),
          ),
        ),
        theme: themed,
      ),
    );
    await tester.settleMotion();
    expect(track(), isSameColorAs(const Color(0xFF654321)));
  });

  testWidgets('under a WidgetsApp an app that stops Space keeps it off, '
      'and a key it binds to activate toggles it', (tester) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      _keyApp(
        GlassSwitch(value: false, onChanged: changes.add, autofocus: true),
        shortcuts: {
          ...WidgetsApp.defaultShortcuts,
          const SingleActivator(LogicalKeyboardKey.space):
              const DoNothingAndStopPropagationIntent(),
          const SingleActivator(LogicalKeyboardKey.keyT):
              const ActivateIntent(),
        },
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(changes, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
    expect(changes, [true]);
  });

  testWidgets('it reads as one toggle over its 44 point target, below the '
      'region', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        GlassSwitch(value: true, onChanged: (_) {}, semanticLabel: 'Wi-Fi'),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Wi-Fi')),
      matchesSemantics(
        label: 'Wi-Fi',
        rect: const Rect.fromLTWH(0, -8, 63, 44),
        textDirection: TextDirection.ltr,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('a tap in the 44 point extension toggles it; one beyond does '
      'not', (tester) async {
    final changes = <bool>[];
    await tester.pumpWidget(_app(_Controlled(onChanged: changes.add)));
    expect(
      tester.getSize(find.byType(GlassSwitch)),
      GlassSwitchMetrics.ios.trackSize,
    );
    await expectTapExtension(
      tester,
      find.byType(GlassSwitch),
      () => changes.length,
    );
    expect(changes, [true]);
  });

  testWidgets('a touch that toggles plays a light impact; a key, the '
      'accessibility tap and a haptic scope play none', (tester) async {
    final semantics = tester.ensureSemantics();
    final haptics = MotionHapticRecorder();
    Widget sw({bool hapticsOn = true}) => _keyApp(
      MotionHapticScope(
        player: haptics,
        enabled: hapticsOn,
        child: GlassSwitch(
          value: false,
          onChanged: (_) {},
          autofocus: true,
          semanticLabel: 'Wi-Fi',
        ),
      ),
    );
    await tester.pumpWidget(sw());
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    tester.semantics.tap(find.semantics.byLabel('Wi-Fi'));
    await tester.settleMotion();
    expect(haptics.played, isEmpty);
    await tester.tap(find.byType(GlassSwitch));
    await tester.settleMotion();
    expect(haptics.played, [MotionHaptic.lightImpact]);
    await tester.pumpWidget(sw(hapticsOn: false));
    await tester.tap(find.byType(GlassSwitch));
    await tester.settleMotion();
    expect(haptics.played, [MotionHaptic.lightImpact]);
    semantics.dispose();
  });

  testWidgets('Reduce Motion from MotionTraitsOverride keeps the thumb '
      'down', (tester) async {
    final probe = _Probe();
    await tester.pumpWidget(
      _app(
        MotionTraitsOverride(
          reduceMotion: true,
          child: RawGlassSwitch(
            value: false,
            onChanged: (_) {},
            builder: probe.build,
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RawGlassSwitch)),
    );
    await tester.pumpMotionFrames(10);
    expect(probe.thumb!.value.lift, 0);
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('an app that passes the value back late sees the switch '
      'return, then follow', (tester) async {
    final probe = _Probe();
    var value = false;
    late StateSetter set;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return RawGlassSwitch(
              value: value,
              onChanged: (_) {},
              builder: probe.build,
            );
          },
        ),
      ),
    );
    await tester.tap(find.byType(RawGlassSwitch));
    await tester.settleMotion();
    expect(probe.progress!.value, 0);
    set(() => value = true);
    await tester.settleMotion();
    expect(probe.progress!.value, 1);
    expect(probe.thumb!.value.rect!.center.dx, greaterThan(31.5));
  });

  testWidgets('a change raised while the framework builds does not throw '
      'and reaches the app in the next frame', (tester) async {
    final probe = _Probe();
    var value = false;
    var raise = false;
    late StateSetter rebuild;
    late SwitchMotion motion;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return LayoutBuilder(
              builder: (context, constraints) {
                if (raise) {
                  raise = false;
                  motion.pointerUp(motion.clock.now, 10);
                }
                return RawGlassSwitch(
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                  builder: probe.build,
                );
              },
            );
          },
        ),
      ),
    );
    motion =
        tester
                .widget<MotionScope>(
                  find.descendant(
                    of: find.byType(RawGlassSwitch),
                    matching: find.byType(MotionScope),
                  ),
                )
                .motion
            as SwitchMotion;
    motion.pointerDown(motion.clock.now, 10);
    rebuild(() => raise = true);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(value, isFalse);
    await tester.pump(glassPumpStep);
    expect(value, isTrue);
    await tester.settleMotion();
    expect(probe.progress!.value, 1);
  });

  testWidgets('the track tint selection survives a rebuild of the body', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const _Controlled()));
    Object? track() =>
        tester.widgetList<GlassSurface>(find.byType(GlassSurface)).first.frame;
    final before = track();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSwitch)),
    );
    await tester.pump(glassPumpStep);
    await gesture.up();
    await tester.pump(glassPumpStep);
    await tester.settleMotion();
    expect(track(), same(before));
  });

  testWidgets("a raw switch's own look keeps the glass thumb and draws its "
      'own track, and the thumb follows a tap as in the default look', (
    tester,
  ) async {
    var on = false;
    late StateSetter set;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return RawGlassSwitch(
                  value: on,
                  onChanged: (value) => set(() => on = value),
                  builder: (context, details) => Stack(
                    children: [
                      Positioned.fill(
                        child: ValueListenableBuilder(
                          valueListenable: details.progress,
                          builder: (context, progress, _) => ColoredBox(
                            color: Color.lerp(
                              const Color(0xFF888888),
                              const Color(0xFF3366FF),
                              progress,
                            )!,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: GlassSwitchThumb(details: details),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    GlassFrame thumb() => tester
        .widget<GlassSwitchThumb>(find.byType(GlassSwitchThumb))
        .details
        .thumb
        .value;
    final before = thumb().rect!.center.dx;
    await tester.tap(find.byType(RawGlassSwitch));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    expect(
      thumb().rect!.center.dx - before,
      moreOrLessEquals(GlassSwitchMetrics.ios.travel, epsilon: 0.5),
    );
  });

  testWidgets("a raw switch's own look keeps the On/Off Labels marks between "
      'its track and its thumb, and they draw nothing without the setting', (
    tester,
  ) async {
    var on = false;
    late StateSetter set;
    Widget raw({required bool labels}) => MediaQuery(
      data: MediaQueryData(onOffSwitchLabels: labels),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return RawGlassSwitch(
                  value: on,
                  onChanged: (value) => set(() => on = value),
                  builder: (context, details) => Stack(
                    children: [
                      Positioned.fill(
                        child: GlassSwitchTrack(
                          details: details,
                          activeColor: const Color(0xFF3366FF),
                          inactiveColor: const Color(0xFF888888),
                        ),
                      ),
                      Positioned.fill(
                        child: GlassSwitchLabels(details: details),
                      ),
                      Positioned.fill(
                        child: GlassSwitchThumb(details: details),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    final labels = find.byType(GlassSwitchLabels);
    await tester.pumpWidget(raw(labels: true));
    final box = tester.getRect(labels);
    expect(box.size, GlassSwitchMetrics.ios.trackSize);
    expect(
      tester.renderObject(labels),
      paints..circle(
        x: box.width - 15,
        y: box.height / 2,
        radius: 4.5,
        color: const Color.fromRGBO(255, 255, 255, 0.7),
        style: PaintingStyle.stroke,
      ),
    );
    await tester.tap(find.byType(RawGlassSwitch));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    expect(
      tester.renderObject(labels),
      paints..rect(
        rect: Rect.fromCenter(
          center: Offset(15, box.height / 2),
          width: 1,
          height: 10,
        ),
        color: const Color(0xFFFFFFFF),
      ),
    );
    await tester.pumpWidget(raw(labels: false));
    expect(tester.renderObject(labels), paintsNothing);
  });

  testWidgets('a live switch takes new metrics at once, its thumb at the end '
      'of its state', (tester) async {
    const big = GlassSwitchMetrics(
      trackSize: Size(126, 56),
      inset: 4,
      thumbSize: Size(74, 48),
      liftedThumbSize: Size(116, 76.66),
    );
    var metrics = GlassSwitchMetrics.ios;
    late StateSetter rebuild;
    MotionSelection<GlassFrame>? thumb;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return RawGlassSwitch(
              value: true,
              metrics: metrics,
              onChanged: (_) {},
              builder: (context, details) {
                thumb = details.thumb;
                return const SizedBox.expand();
              },
            );
          },
        ),
      ),
    );
    expect(thumb!.value.rect, const Rect.fromLTWH(24, 2, 37, 24));
    rebuild(() => metrics = big);
    await tester.pump();
    expect(tester.getSize(find.byType(RawGlassSwitch)), const Size(126, 56));
    expect(thumb!.value.rect, const Rect.fromLTWH(48, 4, 74, 48));
  });
}
