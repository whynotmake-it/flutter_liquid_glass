import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_scope.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../motion_laws/support/trace.dart';

/// The folder of the menu family's device recordings and their fits.
const menuApiFixtures = 'test/fixtures/ios27-device/menu_api';

/// The rows of the recording [name] of the menu family on the device.
List<TraceRow> menuRecording(String name) =>
    Trace.load('$menuApiFixtures/$name.jsonl').rows;

/// The menu of the submenu recordings: Copy, Share, More (Sub one, Sub two
/// and Deeper, of Deep one and Deep two) and Delete. [onPressed] hears the
/// title of each sub row run.
List<GlassMenuEntry> submenuEntries({ValueChanged<String>? onPressed}) => [
  const GlassMenuItem(title: 'Copy', icon: Icon(IconData(1))),
  const GlassMenuItem(title: 'Share', icon: Icon(IconData(2))),
  GlassSubmenu(
    title: 'More',
    icon: const Icon(IconData(3)),
    children: [
      GlassMenuItem(
        title: 'Sub one',
        icon: const Icon(IconData(11)),
        onPressed: () => onPressed?.call('Sub one'),
      ),
      GlassMenuItem(
        title: 'Sub two',
        icon: const Icon(IconData(12)),
        onPressed: () => onPressed?.call('Sub two'),
      ),
      const GlassSubmenu(
        title: 'Deeper',
        icon: Icon(IconData(13)),
        children: [
          GlassMenuItem(title: 'Deep one'),
          GlassMenuItem(title: 'Deep two'),
        ],
      ),
    ],
  ),
  const GlassMenuItem(
    title: 'Delete',
    icon: Icon(IconData(4)),
    destructive: true,
  ),
];

/// The rect in [layout] of the row, submenu or section titled [title].
Rect elementRect(MenuLayout layout, String title) {
  for (final element in layout.elements) {
    final name = switch (element.entry) {
      GlassMenuItem(:final title) => title,
      GlassSubmenu(:final title) => title,
      _ => element.title,
    };
    if (name == title) return element.rect;
  }
  throw StateError('no $title');
}

final _menuLayer = find.byElementPredicate(
  (element) => element is StatefulElement && element.state is MenuLayerScope,
  skipOffstage: false,
);

/// The motion of the menu open in [tester]'s tree, or null once it has
/// gone: what a test reads of the menu that no widget reports.
MenuMotion? menuLayerMotion(WidgetTester tester) =>
    _menuLayer.evaluate().isEmpty
    ? null
    : (tester.state(_menuLayer) as MenuLayerScope).motion;

/// The frames of the panel glass in [tester]'s tree, in tree order: an
/// open menu's cards, and a source fading on its own glass first.
List<GlassFrame> menuPanels(WidgetTester tester) => [
  for (final surface in tester.widgetList<GlassSurface>(
    find.byType(GlassSurface),
  ))
    if (surface.role == GlassRole.panel && surface.frame != null)
      surface.frame!.value,
];

/// A phone (an iPhone 16 Pro unless told otherwise) whose motions all run on
/// one manual clock: a test steps the clock and puts touches down at their
/// stamps, as a device recording has them, and reads what the user sees:
/// the menu open or not, the rows shown, the actions run and the haptics
/// played, each with its time.
class MenuStage(final WidgetTester tester) {
  /// Puts every motion of [tester]'s tree on [clock].
  this {
    MotionClock.instance = clock;
  }

  /// The clock every motion runs on.
  final clock = ManualMotionClock();

  /// The menu's controller, for a source given it.
  final controller = GlassMenuController();

  /// The titles of the rows chosen, in order.
  final chosen = <String>[];

  /// The time each of [chosen] ran.
  final chosenAt = <double>[];

  /// The haptics played, with their times on [clock].
  late final haptics = MotionHapticRecorder(clock: clock);

  /// The longest frame [runTo] steps.
  double step = 1 / 120;

  /// Runs after each frame [runTo] draws, to read what the frame shows.
  VoidCallback? onFrame;

  /// A row titled [title] whose action [chosen] records.
  GlassMenuItem item(String title, {Widget? icon, bool destructive = false}) =>
      GlassMenuItem(
        title: title,
        icon: icon,
        destructive: destructive,
        onPressed: () {
          chosen.add(title);
          chosenAt.add(clock.now);
        },
      );

  /// Shows [home] in a glass app in [window], recording the haptics.
  Future<void> show(
    Widget home, {
    GlassTestWindow window = GlassTestWindows.iPhone,
  }) async {
    window.apply(tester);
    await tester.pumpWidget(
      WidgetsApp(
        key: ObjectKey(this),
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => MotionHapticScope(
          player: haptics,
          child: GlassTestScope(child: child!),
        ),
        home: home,
      ),
    );
  }

  /// Steps the clock to [t], [step] at a time, building and drawing a frame
  /// at each.
  Future<void> runTo(double t) async {
    while (clock.now + step < t) {
      await _frame(clock.now + step);
    }
    if (t > clock.now) await _frame(t);
  }

  Future<void> _frame(double t) async {
    final dt = t - clock.now;
    clock.advanceTo(t);
    await tester.pump(Duration(microseconds: (dt * 1e6).round()));
    onFrame?.call();
  }

  /// Puts a finger down at [at] at [t].
  Future<TestGesture> down(double t, Offset at) async {
    await runTo(t);
    return tester.startGesture(at);
  }

  /// Moves [finger] to [at] at [t].
  Future<void> move(TestGesture finger, double t, Offset at) async {
    await runTo(t);
    await finger.moveTo(at);
  }

  /// Lifts [finger] at [t], where it is.
  Future<void> up(TestGesture finger, double t) async {
    await runTo(t);
    await finger.up();
  }

  /// A finger down at [at] at [t] and lifted there [hold] later.
  Future<void> tap(double t, Offset at, {double hold = 0.05}) async {
    final finger = await down(t, at);
    await up(finger, t + hold);
  }

  /// Replays the touches of [recording] from [from] (in its seconds) on,
  /// shifted by [shift], the first at [start] on the clock.
  Future<void> replay(
    List<TraceRow> recording, {
    required double start,
    double from = double.negativeInfinity,
    Offset shift = Offset.zero,
  }) async {
    final touches = [
      for (final row in recording)
        if (row.kind == 'touch' && row.t >= from) row,
    ];
    if (touches.isEmpty) return;
    final t0 = touches.first.t;
    TestGesture? finger;
    for (final row in touches) {
      final t = start + row.t - t0;
      final at = Offset(row.d('x'), row.d('y')) + shift;
      switch (row['phase']) {
        case 0:
          finger = await down(t, at);
        case 1:
          await move(finger!, t, at);
        case 3:
          await move(finger!, t, at);
          await finger.up();
      }
    }
  }

  /// Whether the menu shows or is on its way to showing.
  bool get isOpen => controller.isOpen;

  /// Whether a row titled [title] is in the tree.
  bool shows(String title) => find.text(title).evaluate().isNotEmpty;

  /// The centre of the row titled [title].
  Offset centerOf(String title) => tester.getCenter(find.text(title));

  // The open menu's motion, for where a test puts a finger and for the
  // highlight, which no widget reports.
  MenuMotion get _motion => menuLayerMotion(tester)!;

  /// The open menu's root card where it rests.
  Rect get menuRect => _motion.menuRect;

  /// Card [card] of the open menu where it rests.
  Rect cardRect(int card) =>
      _motion.cards[card].rect.shift(_motion.menuRect.topLeft);

  /// The root card's glass, which a submenu card leaves showing below it.
  Rect get rootRect => _motion.rootBlob.rect;

  /// The lifted preview of an open context menu.
  Rect get previewRect =>
      _motion.attachment!.preview.shift(_motion.previewShift);

  /// The row of the top card under [position], or null for none.
  int? rowAt(Offset position) => _motion.rowAt(position);

  /// The row of card [card] the highlight shows on, or null for none.
  int? highlightOn(int card) {
    final motion = menuLayerMotion(tester);
    if (motion == null) return null;
    return motion.highlightedCard == card ? motion.highlighted : null;
  }
}
