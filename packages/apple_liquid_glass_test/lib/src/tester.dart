import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/src/finders.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The step of every pump [GlassTester] makes, [GlassTester.settleMotion]'s
/// by default: 16 ms of the binding's test time, about a frame of a 60 Hz
/// display.
const Duration glassPumpStep = Duration(milliseconds: 16);

/// What the widgets of `apple_liquid_glass` take from a test, as a user
/// gives it.
///
/// Its actions end in [settleMotion], so they wait on the motion of the
/// binding's clock ([MotionClock.instance], which the pumps run); a tree
/// on a `ManualMotionClock` moves only as `MotionClockTester.runMotionClock`
/// runs it. On a screen that moves forever, such as one with an activity
/// indicator, nothing rests, and they fail.
extension GlassTester on WidgetTester {
  /// Pumps frames of [step] until nothing has asked for a frame and every
  /// motion value on the binding's clock has rested
  /// ([MotionClock.isSettled]) for [quiet], and returns how many frames the
  /// motion asked for: the quiet stretch at the end does not count, so a
  /// test that holds "rests within n frames" compares this with n.
  ///
  /// The widgets' springs come to rest by their own rule, not after a
  /// number of frames, so this waits for that rest rather than for a fixed
  /// count. A value that waits out a delay without asking for frames, such
  /// as a spring given one, is waited for too. The quiet stretch lets the
  /// short waits of an input run out, which the clock schedules and does
  /// not count as motion: a tap on a sheet's top that waits
  /// `SheetTuning.dragHandleTapDelay` before it changes the detent, or a tap
  /// that waits up to `kDoubleTapTimeout` to tell itself from a double tap.
  /// A longer stay, such as a toast's, is not waited out.
  ///
  /// It fails past [timeout], as a motion that never rests is a bug; a
  /// screen that moves forever on purpose, as an activity indicator does,
  /// is stepped through with [pumpMotionFrames] instead. It also fails when
  /// motion that has not rested runs on a `ManualMotionClock`, which its
  /// pumps never move: after the first frame for [MotionClock.instance],
  /// after the quiet stretch for the clock of a `MotionClockScope`. Unlike
  /// `pumpAndSettle`, whose 100 ms steps a spring crosses in large jumps, it
  /// steps by real frames.
  Future<int> settleMotion({
    Duration step = glassPumpStep,
    Duration quiet = const Duration(milliseconds: 400),
    Duration timeout = const Duration(seconds: 10),
  }) async {
    var elapsed = Duration.zero;
    var still = Duration.zero;
    var frames = 0;
    var asked = 0;
    while (still < quiet) {
      if (elapsed > timeout) {
        throw FlutterError(
          'The motion did not settle within $timeout: a spring or loop keeps '
          'asking for frames, or a future the widget waits on, such as a '
          "refresh's, does not complete.",
        );
      }
      final wasBusy =
          binding.hasScheduledFrame || !MotionClock.instance.isSettled;
      await pump(step);
      elapsed += step;
      frames++;
      if (wasBusy) asked = frames;
      if (MotionClock.instance case final ManualMotionClock clock
          when !clock.isSettled) {
        throw _onManualClock('MotionClock.instance is a ManualMotionClock');
      }
      final busy = binding.hasScheduledFrame || !MotionClock.instance.isSettled;
      still = busy ? Duration.zero : still + step;
    }
    final scopes = widgetList<MotionClockScope>(find.byType(MotionClockScope));
    if (scopes.any(
      (scope) => scope.clock is ManualMotionClock && !scope.clock.isSettled,
    )) {
      throw _onManualClock(
        'the tree moves on the ManualMotionClock of a MotionClockScope',
      );
    }
    return asked;
  }

  /// Pumps [count] frames of [step] and returns, whether or not anything
  /// still moves: how a test samples motion mid-flight, such as six frames
  /// into a sheet's rise.
  ///
  /// To wait until the motion rests, use [settleMotion]. A tree on the
  /// `ManualMotionClock` of a `MotionClockScope` moves only as
  /// `MotionClockTester.runMotionClock` runs it. flutter_test's `pumpFrames`
  /// is another thing: it attaches a widget as the root anew and pumps for a
  /// duration.
  Future<void> pumpMotionFrames(
    int count, {
    Duration step = glassPumpStep,
  }) async {
    assert(count >= 0, 'pumps a count of frames, $count is none');
    for (var i = 0; i < count; i++) {
      await pump(step);
    }
  }

  /// Compares what the view shows of the widget [finder] finds with the
  /// golden file [key], as `matchesGoldenFile(key)` does, once the glass on
  /// screen is ready.
  ///
  /// It waits in three steps. First for the glass's shaders
  /// (`precacheGlass`): liquid glass draws as fake glass until they load,
  /// which takes real time, not test time. Then for 200 ms of real time,
  /// for what glass loads off the frame once it is first painted. Then for
  /// the motion to rest ([settleMotion]): a spring still moving would put a
  /// control between two states.
  ///
  /// It captures the scene of the whole view, then cuts out the rectangle
  /// of [finder]'s widget, rounded out to whole device pixels. A capture of
  /// the widget alone, which `matchesGoldenFile` makes from the nearest
  /// repaint boundary, shows glass over nothing: glass draws what lies
  /// under it, outside the widget's own layers.
  ///
  /// The capture does not depend on the machine's settings: under
  /// `flutter test` a `GlassScope` reads none of the platform's, so its
  /// traits are those its `traits` give, with the defaults of a fresh
  /// phone. Shadows draw as flutter_test draws them, sharp unless the test
  /// turns `debugDisableShadows` off before it pumps the screen.
  ///
  /// The load is the process's, and a load started in a test's fake time
  /// completes only in that test: where a test before this one pumped liquid
  /// glass and this call came after it, this fails after 10 s. Such a file
  /// awaits `precacheGlass()` in `setUpAll`, outside any test.
  ///
  /// ```dart
  /// testWidgets('the alarms page', (tester) async {
  ///   GlassTestWindows.iPhone.apply(tester);
  ///   await tester.pumpWidget(const GlassTestApp(home: AlarmPage()));
  ///   await tester.expectGlassGolden(
  ///     find.byType(AlarmPage),
  ///     'goldens/alarms.png',
  ///   );
  /// });
  /// ```
  Future<void> expectGlassGolden(Finder finder, Object key) async {
    await _loadGlass(this);
    await runAsync(() => Future<void>.delayed(_glassLoadWait));
    await settleMotion();
    final image = await _captureView(this, finder);
    try {
      await expectLater(image, matchesGoldenFile(key));
    } finally {
      image.dispose();
    }
  }

  /// Taps the switch [glassSwitch] finds and waits for its knob to rest.
  Future<void> toggleGlassSwitch(Finder glassSwitch) async {
    await tap(glassSwitch);
    await settleMotion();
  }

  /// Taps the segment of [value] in the segmented control [control] finds
  /// and waits for the lens to rest on it.
  ///
  /// The segment is found by its place among the control's segments, as a
  /// screen reader reads them, so segments that show one label, such as two
  /// of one icon, are told apart, and a segment of an icon alone is found
  /// as one of text, in either reading direction.
  Future<void> selectGlassSegment(Finder control, Object? value) async {
    final found = _inside<GlassSegmentedControl<Object?>>(control);
    final segments = widget<GlassSegmentedControl<Object?>>(found).segments;
    final index = segments.indexWhere((segment) => segment.value == value);
    if (index < 0) {
      throw FlutterError(
        'The segmented control has no segment of $value among '
        '${segments.map((segment) => segment.value)}.',
      );
    }
    await _tapSelectorItem(found, index);
    await settleMotion();
  }

  /// Taps item [index] of the `RawGlassSelector` [selector] finds, or the
  /// one inside it, and waits for the selector to rest.
  ///
  /// The item is found by its place among the selector's items, as a screen
  /// reader reads them, whatever it shows and in either reading direction;
  /// a tab bar collapsed into its circle offers only the selected one, there,
  /// so no item of it can be told by its place.
  Future<void> selectGlassSelectorItem(Finder selector, int index) async {
    final raw = _inside<RawGlassSelector>(selector);
    final count = widget<RawGlassSelector>(raw).itemCount;
    if (index < 0 || index >= count) {
      throw FlutterError('The selector has no item $index of $count.');
    }
    await _tapSelectorItem(raw, index);
    await settleMotion();
  }

  /// Taps the tab [GlassFinders.glassTab] finds for [tab] and waits.
  ///
  /// Where the tabs stand in a sidebar hidden behind its button, as a
  /// `GlassTabScaffold` keeps them in a narrow window, it taps the button
  /// first and picks the tab from the sidebar that shows. Where the tab's
  /// bar shows its search, it leaves the search as a finger does, as
  /// [closeGlassSearch] does: it ends the typing by the close button and
  /// taps the circle the tabs turned into, which shows the selected tab; any
  /// other tab it then taps in the bar turned back.
  Future<void> selectGlassTab(Object tab) async {
    final semantics = ensureSemantics();
    try {
      final searching = find.ancestor(
        of: find.glassTab(tab),
        matching: _searchingTabBars,
      );
      if (searching.evaluate().isNotEmpty) {
        final bar = widget<GlassTabBar>(searching.first);
        final label = bar.destinations[bar.selectedIndex].label;
        final selected = find
            .glassTab(tab)
            .evaluate()
            .any((element) => identical(element.widget, label));
        await _leaveTabBarSearch(searching.first);
        if (selected) return;
      }
      if (find.glassTab(tab).evaluate().isEmpty) {
        final strings = _strings();
        final button = find
            .bySemanticsLabel(strings.showSidebarLabel)
            .evaluate()
            .where((button) => _shellOf(button)?.widget is! GlassSplitView)
            .firstOrNull;
        if (button != null) {
          await _tapAtCenter(button);
          await settleMotion();
        }
      }
      final target = find.glassTab(tab);
      if (target.evaluate().isEmpty) {
        throw FlutterError('No tab of $tab shows on screen.');
      }
      await tapAt(getCenter(target.first));
      await settleMotion();
    } finally {
      semantics.dispose();
    }
  }

  /// Taps the button that shows or hides a sidebar and waits: the tab
  /// sidebar's of a `GlassTabScaffold` or a `GlassTabSidebar`, or the list
  /// column's of a `GlassSplitView`.
  ///
  /// The buttons are found by what a screen reader reads for them, Show
  /// Sidebar or Hide Sidebar in the app's `GlassLocalizations`. Where
  /// several shells show one, as a scaffold whose tab is a split view does,
  /// [shell] says whose to tap: a finder of the scaffold, the sidebar or
  /// the split view.
  Future<void> toggleGlassSidebar([Finder? shell]) async {
    final semantics = ensureSemantics();
    try {
      final owner = shell == null
          ? null
          : element(
              find
                  .descendant(
                    of: shell,
                    matching: find.byWidgetPredicate(_isShell),
                    matchRoot: true,
                  )
                  .first,
            );
      final buttons = find.glassSidebarButton().evaluate().where(
        (button) => owner == null || _shellOf(button) == owner,
      );
      if (buttons.isEmpty) {
        throw FlutterError('No sidebar button shows on screen.');
      }
      if (buttons.map(_shellOf).toSet().length > 1) {
        throw FlutterError(
          'Several shells show a sidebar button: pass the one to toggle.',
        );
      }
      await _tapAtCenter(buttons.first);
      await settleMotion();
    } finally {
      semantics.dispose();
    }
  }

  /// Taps [anchor] to open its menu, picks the entry titled [title] and
  /// waits for the menu to close; [submenus] are the titles of the
  /// submenus to open on the way, outermost first.
  ///
  /// The entries are found with [GlassSemanticsFinders.glassMenuItem], so
  /// an entry titled as the anchor's own text is told apart from it.
  Future<void> pickGlassMenuItem(
    Finder anchor,
    String title, {
    List<String> submenus = const [],
  }) async {
    await tap(anchor);
    await settleMotion();
    await _pickInMenu(title, submenus);
  }

  /// Presses [target], the child of a `GlassContextMenu` or a
  /// `GlassListRow` under a `GlassListContextMenu`, and holds it until its
  /// menu shows, then lifts the finger, which leaves the menu open, and
  /// waits.
  ///
  /// It holds until a menu's entries show rather than for a set time, so
  /// it follows the hold the menu asks for, and fails when none shows
  /// within 3 s.
  Future<void> openGlassContextMenu(Finder target) async {
    final semantics = ensureSemantics();
    try {
      final gesture = await startGesture(getCenter(target));
      final entries = find.semantics.byPredicate(isGlassMenuItem);
      var held = Duration.zero;
      while (entries.evaluate().isEmpty) {
        if (held > const Duration(seconds: 3)) {
          await gesture.up();
          throw FlutterError('No menu showed after a hold of $held.');
        }
        await pump(glassPumpStep);
        held += glassPumpStep;
      }
      await gesture.up();
      await settleMotion();
    } finally {
      semantics.dispose();
    }
  }

  /// Opens the context menu of [target] as [openGlassContextMenu] does,
  /// picks the entry titled [title] and waits for the menu to close;
  /// [submenus] are the titles of the submenus to open on the way,
  /// outermost first.
  Future<void> pickGlassContextMenuItem(
    Finder target,
    String title, {
    List<String> submenus = const [],
  }) async {
    await openGlassContextMenu(target);
    await _pickInMenu(title, submenus);
  }

  /// Presses [anchor], a menu button or another `GlassMenuAnchor`'s child,
  /// holds it until its menu shows, slides the finger onto the entry
  /// titled [title] and lifts it there, as a finger picks from a menu
  /// without letting go, and waits for the menu to close; [submenus] are
  /// the titles of the submenus on the way, outermost first, whose rows
  /// the finger rests on until their cards open.
  ///
  /// The finger slides off the `GlassMenuAnchor` around [anchor] first (or
  /// off [anchor] where none is), past the edge nearer the entry: a finger
  /// that held a menu open chooses nothing until it has left what it held,
  /// as on the platform.
  ///
  /// It holds until the menu's entries show rather than for a set time,
  /// and fails when none shows within 3 s, or a submenu's card does not
  /// open within 3 s of the finger resting on its row.
  Future<void> holdAndSlideGlassMenu(
    Finder anchor,
    String title, {
    List<String> submenus = const [],
  }) async {
    final semantics = ensureSemantics();
    try {
      final menuAnchor = find.ancestor(
        of: anchor,
        matching: find.byType(GlassMenuAnchor),
        matchRoot: true,
      );
      final source = getRect(
        menuAnchor.evaluate().isEmpty ? anchor : menuAnchor.first,
      );
      var at = getCenter(anchor);
      final gesture = await startGesture(at);
      await _holdUntil(
        gesture,
        find.semantics.byPredicate(isGlassMenuItem),
        'No menu showed',
      );
      await settleMotion();
      final path = [...submenus, title];
      for (final (index, entry) in path.indexed) {
        final found = find.semantics.glassMenuItem(entry).evaluate();
        if (found.isEmpty) {
          await gesture.up();
          throw FlutterError('The menu shows no entry $entry.');
        }
        final to = _onScreen(found.last).center;
        if (index == 0) {
          final off = Offset(
            at.dx,
            to.dy >= at.dy ? source.bottom + 2 : source.top - 2,
          );
          await _slide(gesture, at, off - at);
          at = off;
        }
        await _slide(gesture, at, to - at);
        at = to;
        if (index < submenus.length) {
          await _holdUntil(
            gesture,
            find.semantics.glassMenuItem(path[index + 1]),
            'The submenu $entry opened no card',
          );
          await settleMotion();
        }
      }
      await gesture.up();
      await settleMotion();
    } finally {
      semantics.dispose();
    }
  }

  /// Taps the action titled [title] of the alert or the action sheet on
  /// screen and waits for it to close.
  ///
  /// The action is found by what a screen reader reads for it, its title,
  /// among the buttons of the topmost dialog. An action sheet shown as a
  /// popover draws no cancel action; [dismissGlassPresentation] chooses it.
  Future<void> pickGlassAlertAction(String title) async {
    final semantics = ensureSemantics();
    try {
      final dialogs = find.semantics.byPredicate(
        (node) =>
            node.role == SemanticsRole.alertDialog ||
            node.role == SemanticsRole.dialog,
      );
      final action = find.semantics.descendant(
        of: dialogs,
        matching: find.semantics.byPredicate(
          (node) =>
              node.label == title &&
              node.getSemanticsData().flagsCollection.isButton,
        ),
      );
      final found = action.evaluate();
      if (found.isEmpty) {
        throw FlutterError('No alert or action sheet shows an action $title.');
      }
      await tapAt(_onScreen(found.last).center);
      await settleMotion();
    } finally {
      semantics.dispose();
    }
  }

  /// Dismisses the topmost presentation a tap outside dismisses, a popover,
  /// an action sheet (with its cancel action), a menu, a compact date
  /// picker's calendar or a sheet over dimming, and waits for it to close.
  ///
  /// It acts on the dimming around the presentation as a screen reader
  /// does, through the dismissal the dimming offers under its label (Dismiss
  /// popover, Dismiss menu and so on, or an app's presentation's own
  /// `barrierLabel`), the same dismissal a finger's tap outside makes.
  Future<void> dismissGlassPresentation() async {
    final semantics = ensureSemantics();
    try {
      final labels = {
        for (final barrier in find.byType(ModalBarrier).evaluate())
          if (barrier.widget case ModalBarrier(
            barrierSemanticsDismissible: true,
            :final semanticsLabel?,
          ))
            semanticsLabel,
      };
      final dimmings = find.semantics
          .byPredicate((node) => labels.contains(node.label))
          .evaluate();
      if (dimmings.isEmpty) {
        throw FlutterError(
          'No presentation that a tap outside dismisses shows on screen.',
        );
      }
      final dimming = dimmings.last;
      final data = dimming.getSemanticsData();
      dimming.owner!.performAction(
        dimming.id,
        data.hasAction(SemanticsAction.tap)
            ? SemanticsAction.tap
            : SemanticsAction.dismiss,
      );
      await settleMotion();
    } finally {
      semantics.dispose();
    }
  }

  /// Sends Back to the app, as Android's back button does, which closes the
  /// full screen on top (`showGlassFullScreen`), and waits.
  ///
  /// A full screen has no dimming for [dismissGlassPresentation] to act on:
  /// Back is the dismissal a user has, which its route takes even where
  /// `isDismissible` is false. A `PopScope` in it that vetoes Back keeps
  /// it up and calls its `onDismissAttempt`. Back reaches the topmost route
  /// of the app's navigator, which is where a full screen goes unless its
  /// `level` says otherwise. It fails when the app takes no Back.
  Future<void> closeGlassFullScreen() async {
    const navigation = SystemChannels.navigation;
    Object? took;
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      navigation.name,
      navigation.codec.encodeMethodCall(const MethodCall('popRoute')),
      (reply) =>
          took = reply == null ? null : navigation.codec.decodeEnvelope(reply),
    );
    if (took != true) {
      throw FlutterError('The app took no Back: nothing it shows closes.');
    }
    await settleMotion();
  }

  /// Swipes the toast [toast] finds up, as a finger sends a toast away, and
  /// waits for it to leave.
  Future<void> dismissGlassToast(Finder toast) async {
    final from = getCenter(toast);
    final gesture = await startGesture(from);
    await _slide(gesture, from, const Offset(0, -60));
    await gesture.up();
    await settleMotion();
  }

  /// Rests a mouse on what [child] finds until the `GlassTooltip` at or
  /// around it shows its hint, and waits; returns the mouse, still resting.
  ///
  /// The mouse rests on [at], a point in the box of what [child] finds from
  /// its top left, as `GlassTooltip.configurationAt` reads a point in the
  /// tooltip's child, or on the box's center. A child that names several
  /// regions shows the hint of the region under [at].
  ///
  /// It waits the tooltip's `GlassTooltipStyle.waitDuration`
  /// (`GlassTooltip.waitDuration` by default) and a frame. Move the mouse
  /// (`TestGesture.moveTo`) to take the hint away. A test has one mouse, as
  /// flutter_test gives every mouse one device: a later call moves it, and
  /// the test's end removes it, so a test that adds a mouse of its own
  /// removes that one first.
  Future<TestGesture> showGlassTooltip(Finder child, {Offset? at}) async {
    final tooltip = find
        .ancestor(
          of: child,
          matching: find.byType(GlassTooltip),
          matchRoot: true,
        )
        .evaluate()
        .firstOrNull;
    if (tooltip == null) {
      throw FlutterError(
        'The finder finds no GlassTooltip and none around it.',
      );
    }
    final box = renderObject<RenderBox>(child);
    final point = box.localToGlobal(at ?? box.size.center(Offset.zero));
    final style = (tooltip.widget as GlassTooltip).style;
    final wait =
        GlassTheme.givenStyle(tooltip, style)?.waitDuration ??
        GlassTooltip.waitDuration;
    var mouse = _mice[this];
    if (mouse == null) {
      final added = await createGesture(kind: PointerDeviceKind.mouse);
      _mice[this] = mouse = added;
      await added.addPointer(location: point);
      addTearDown(() async {
        _mice[this] = null;
        await added.removePointer();
      });
    }
    await mouse.moveTo(point);
    for (var waited = Duration.zero; waited <= wait; waited += glassPumpStep) {
      await pump(glassPumpStep);
    }
    await settleMotion();
    return mouse;
  }

  /// Swipes the row [row] finds, inside a `GlassSwipeActions` or a raw one,
  /// open on the actions of [side], and waits for it to rest open: a quick
  /// swipe, which opens a row however wide its actions, 20 points short of
  /// where a full swipe performs the first action
  /// (`SwipeActionsMotion.commitShare` of the row). The swipe runs toward
  /// the other side's edge, which in right to left is the other way, as
  /// the row's own drag reads it.
  Future<void> swipeGlassRow(
    Finder row, {
    GlassSwipeSide side = GlassSwipeSide.trailing,
  }) async {
    final actions = find
        .ancestor(of: row, matching: find.byType(RawGlassSwipeActions))
        .first;
    final reach = getSize(actions).width * SwipeActionsMotion.commitShare - 20;
    final ltr = Directionality.of(element(actions)) == TextDirection.ltr;
    final rightward = (side == GlassSwipeSide.leading) == ltr;
    final gesture = await startGesture(getCenter(row));
    await pump(glassPumpStep);
    await gesture.moveBy(Offset(rightward ? reach : -reach, 0));
    await pump(glassPumpStep);
    await gesture.up();
    await settleMotion();
  }

  /// Swipes the row [row] finds open on the actions of [side] and taps its
  /// action titled [title].
  Future<void> pickGlassSwipeAction(
    Finder row,
    String title, {
    GlassSwipeSide side = GlassSwipeSide.trailing,
  }) async {
    await swipeGlassRow(row, side: side);
    await tap(find.text(title));
    await settleMotion();
  }

  /// Closes the open row [row] finds, inside a `GlassSwipeActions`, a raw
  /// one or a `GlassListRow` whose delete control opened it, with a tap on
  /// its content away from its actions, and waits for it to rest closed.
  ///
  /// The open row takes that tap from its content, so the row's own
  /// `onPressed` does not hear it.
  Future<void> closeGlassSwipeActions(Finder row) async {
    final candidates = [
      ...find
          .ancestor(of: row, matching: find.byType(RawGlassSwipeActions))
          .evaluate(),
      ...find
          .descendant(
            of: row,
            matching: find.byType(RawGlassSwipeActions),
            matchRoot: true,
          )
          .evaluate(),
    ];
    for (final element in candidates) {
      final actions = _the(element);
      final content = find
          .descendant(
            of: actions,
            matching: find.byWidget(
              widget<RawGlassSwipeActions>(actions).child,
            ),
          )
          .first;
      final bounds = getRect(actions);
      final shown = getRect(content).intersect(bounds);
      if (shown.width >= bounds.width - 0.5) continue;
      await tapAt(shown.center);
      await settleMotion();
      return;
    }
    throw FlutterError('The row is not open on its swipe actions.');
  }

  /// Deletes the row [row] finds, a `GlassListRow` in a list that edits
  /// with a `GlassListAccessory.delete`, as a finger does: taps its minus,
  /// which opens the row on its Delete action, taps that action and waits.
  ///
  /// The minus is found by what a screen reader reads for it, Delete in the
  /// app's `GlassLocalizations`. Where the accessory has a `confirm`, the
  /// Delete action asks it before it deletes.
  Future<void> deleteGlassRow(Finder row) async {
    final listRow = _rowOf(row);
    final label = GlassLocalizations.of(element(listRow)).deleteLabel;
    await _tapLabeled(
      listRow,
      label,
      'The row shows no delete control: its list does not edit, or the row '
      'lists no GlassListAccessory.delete.',
    );
    await settleMotion();
    final action = find.descendant(
      of: find.descendant(
        of: listRow,
        matching: find.byType(RawGlassSwipeActions),
      ),
      matching: find.text(label),
    );
    if (action.evaluate().isEmpty) {
      throw FlutterError('The delete control opened no Delete action.');
    }
    await tapAt(getCenter(action.first));
    await settleMotion();
  }

  /// Taps the plus of the row [row] finds, a `GlassListRow` in a list that
  /// edits with a `GlassListAccessory.insert`, and waits.
  ///
  /// The plus is found by what a screen reader reads for it, Insert in the
  /// app's `GlassLocalizations`.
  Future<void> insertGlassRow(Finder row) async {
    final listRow = _rowOf(row);
    await _tapLabeled(
      listRow,
      GlassLocalizations.of(element(listRow)).insertLabel,
      'The row shows no insert control: its list does not edit, or the row '
      'lists no GlassListAccessory.insert.',
    );
    await settleMotion();
  }

  /// Taps the row [row] finds, a `GlassListRow` in a list that edits and
  /// selects (`GlassListEditing.selection`), and waits: the tap selects the
  /// row, or deselects it when it is selected.
  ///
  /// It fails where the row's list does not edit and select, as there the
  /// tap would press the row instead.
  Future<void> selectGlassRow(Finder row) async {
    final listRow = _rowOf(row);
    final editing = GlassListEditing.maybeOf(element(listRow));
    if (editing == null || !editing.editing || !editing.selects) {
      throw FlutterError(
        "The row's list does not edit and select: it needs a "
        'GlassListEditing that is editing, with a selection.',
      );
    }
    await tapAt(getCenter(listRow));
    await settleMotion();
  }

  /// Drags the row [row] finds by its reorder control [by] points down its
  /// list, or up for a negative [by], drops it and waits for the rows to
  /// rest.
  ///
  /// The finger moves in small steps a frame apart and holds still before
  /// it lifts, so the row lands where the finger left it: one row further
  /// for each row height of [by], about. The row's list must reorder
  /// (`GlassSliverListSection.onReorderItem`) and edit, where a
  /// `GlassListRow` shows its reorder control.
  Future<void> reorderGlassRow(Finder row, double by) async {
    Iterable<Element> handlesIn(Finder outer) => find
        .descendant(
          of: outer,
          matching: find.byType(RawGlassReorderHandle),
          matchRoot: true,
        )
        .evaluate();
    var handles = handlesIn(row);
    if (handles.isEmpty) handles = handlesIn(_rowOf(row));
    final handle = handles.where(
      (handle) => switch (handle.widget) {
        RawGlassReorderHandle(enabled: true) => RawGlassList.reordersOf(handle),
        _ => false,
      },
    );
    if (handle.isEmpty) {
      throw FlutterError(
        'The row shows no reorder control that drags: its list does not '
        'reorder, or it does not edit.',
      );
    }
    final from = getCenter(_the(handle.first));
    final gesture = await startGesture(from);
    await pump(glassPumpStep);
    await _slide(gesture, from, Offset(0, by));
    await gesture.up();
    await settleMotion();
  }

  /// Taps the outline chevron of the row [row] finds, a `GlassListRow` with
  /// a `GlassListAccessory.outlineDisclosure`, and waits: the chevron's
  /// `onPressed` usually expands or collapses the row.
  Future<void> toggleGlassOutlineRow(Finder row) async {
    final chevron = _outlineChevron(_rowOf(row));
    if (chevron.evaluate().isEmpty) {
      throw FlutterError(
        'The row shows no outline chevron: it lists no '
        'GlassListAccessory.outlineDisclosure, or its list edits.',
      );
    }
    await tapAt(getCenter(chevron.first));
    await settleMotion();
  }

  /// Taps the info button of the row [row] finds, a `GlassListRow` with a
  /// `GlassListAccessory.detail`, and waits.
  ///
  /// The button is found by what a screen reader reads for it: the
  /// accessory's `semanticLabel`, or More info in the app's
  /// `GlassLocalizations`. An outline row's chevron, which stands in the
  /// same place, is toggled by [toggleGlassOutlineRow].
  Future<void> tapGlassRowDetail(Finder row) async {
    final listRow = _rowOf(row);
    if (_outlineChevron(listRow).evaluate().isNotEmpty) {
      throw FlutterError(
        'The row shows an outline chevron, not an info button: '
        'toggleGlassOutlineRow taps it.',
      );
    }
    final raw = find
        .descendant(of: listRow, matching: find.byType(RawGlassListRow))
        .first;
    await _tapLabeled(
      listRow,
      widget<RawGlassListRow>(raw).infoSemanticLabel ??
          GlassLocalizations.of(element(listRow)).moreInfoLabel,
      'The row shows no info button: it lists no GlassListAccessory.detail, '
      'or its list edits.',
    );
    await settleMotion();
  }

  /// Taps [half] of the stepper [stepper] finds, its plus half by default;
  /// in right to left the halves trade sides, as the stepper's do.
  Future<void> stepGlassStepper(
    Finder stepper, {
    GlassStepperHalf half = GlassStepperHalf.increment,
  }) async {
    await tapAt(
      half.rectIn(getRect(stepper), Directionality.of(element(stepper))).center,
    );
    await settleMotion();
  }

  /// Taps the page control [pageControl] finds, a `GlassPageControl` or a
  /// raw one, on the side of the way to [page], a page a tap, until it
  /// shows [page], and waits after each tap.
  ///
  /// A tap steps toward the side of the current dot it lands on, so it taps
  /// by the end of the control the pages run to: its reading direction's,
  /// or its `direction`'s. The control's page must follow its `onChanged`.
  Future<void> selectGlassPage(Finder pageControl, int page) async {
    final raw = _inside<RawGlassPageControl>(pageControl);
    final count = widget<RawGlassPageControl>(raw).count;
    if (page < 0 || page >= count) {
      throw FlutterError('The page control has no page $page of $count.');
    }
    for (var taps = 0; taps <= count; taps++) {
      final control = widget<RawGlassPageControl>(raw);
      if (control.page == page) return;
      final box = getRect(raw);
      final forward = control.directionIn(
        Directionality.maybeOf(element(raw)),
      );
      final toward = page > control.page ? forward : flipAxisDirection(forward);
      final end = switch (toward) {
        AxisDirection.right => box.centerRight - const Offset(6, 0),
        AxisDirection.left => box.centerLeft + const Offset(6, 0),
        AxisDirection.down => box.bottomCenter - const Offset(0, 6),
        AxisDirection.up => box.topCenter + const Offset(0, 6),
      };
      await tapAt(end);
      await settleMotion();
    }
    throw FlutterError(
      'selectGlassPage could not bring the page control to page $page: does '
      'its page follow its onChanged?',
    );
  }

  /// Drags the thumb of the slider [slider] finds, a `GlassSlider` or a
  /// raw one, to [value] and waits for it to rest.
  ///
  /// The finger moves past the pan's slop, which the slider does not
  /// count, and holds still before it lifts, so the release does not
  /// glide; a stepped slider takes the stop nearest [value].
  Future<void> setGlassSlider(Finder slider, double value) async {
    final raw = _inside<RawGlassSlider>(slider);
    final widget = this.widget<RawGlassSlider>(raw);
    final box = getRect(raw);
    final metrics = widget.metrics;
    final rtl = Directionality.of(element(raw)) == TextDirection.rtl;
    double unit(double v) =>
        ((v - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);
    final along = metrics.thumbCenterAt(box.width, unit(widget.value));
    final from = Offset(
      rtl ? box.right - along : box.left + along,
      box.center.dy,
    );
    var dx = (unit(value) - unit(widget.value)) * box.width;
    if (dx == 0) return;
    dx += dx.sign * SliderMotion.panSlop;
    if (rtl) dx = -dx;
    final gesture = await startGesture(from);
    await _slide(gesture, from, Offset(dx, 0));
    await gesture.up();
    await settleMotion();
  }

  /// Turns the wheel [wheel] finds, a raw wheel or one inside a picker, to
  /// [row] with a finger and waits for it to rest; a looping wheel turns
  /// the shorter way.
  ///
  /// The finger drags slowly and holds still before it lifts, so the wheel
  /// snaps to the row under it without a glide. The wheel's value must
  /// follow its `onChanged`; it fails when 4 drags do not bring the wheel
  /// to [row].
  Future<void> selectGlassWheelRow(Finder wheel, int row) async {
    final raw = _inside<RawGlassWheel>(wheel);
    for (var drags = 0; ; drags++) {
      final widget = this.widget<RawGlassWheel>(raw);
      var rows = row - widget.value;
      if (widget.looping) {
        final count = widget.count;
        rows = ((rows % count) + count) % count;
        if (rows > count / 2) rows -= count;
      }
      if (rows == 0) return;
      if (drags == 4) break;
      final from = getCenter(raw);
      final gesture = await startGesture(from);
      await _slide(gesture, from, Offset(0, -rows * widget.cylinder.row));
      await gesture.up();
      await settleMotion();
    }
    throw FlutterError(
      'selectGlassWheelRow could not bring the wheel to row $row: does its '
      'value follow its onChanged?',
    );
  }

  /// Picks [day] on the calendar date picker [calendar] finds as a finger
  /// does: taps its month arrows until the month shows, then the day, and
  /// waits.
  ///
  /// The arrows and the days are found by what a screen reader reads for
  /// them in the picker's `GlassLocalizations`, where [calendar]'s picker
  /// shows, so another calendar on screen is left alone. It reads the month
  /// shown within 120 months of the picker's value, and fails when 240
  /// turns do not bring [day] on screen.
  Future<void> selectGlassDate(Finder calendar, DateTime day) async {
    final semantics = ensureSemantics();
    try {
      final raw = _inside<RawGlassDatePicker>(calendar);
      final words = GlassLocalizations.of(element(raw));
      final area = getRect(raw);
      FinderBase<SemanticsNode> inCalendar(RegExp label) =>
          find.semantics.byPredicate(
            (node) =>
                label.hasMatch(node.label) &&
                area.contains(_onScreen(node).center),
          );
      FinderBase<SemanticsNode> cell(DateTime date) => inCalendar(
        RegExp('^${RegExp.escape(words.dayLabel(date, today: false))}'),
      );
      DateTime? shown() {
        final value = widget<RawGlassDatePicker>(raw).value;
        for (var k = 0; k <= 120; k++) {
          for (final step in {k, -k}) {
            final month = DateTime(value.year, value.month + step, 15);
            if (cell(month).evaluate().isNotEmpty) return month;
          }
        }
        return null;
      }

      for (var turns = 0; ; turns++) {
        final target = cell(day);
        if (target.evaluate().isNotEmpty) {
          await tapAt(_onScreen(target.evaluate().first).center);
          await settleMotion();
          return;
        }
        if (turns == 240) break;
        final month = shown();
        if (month == null) break;
        final later = DateTime(day.year, day.month).isAfter(
          DateTime(month.year, month.month),
        );
        final label = later ? words.nextMonthLabel : words.previousMonthLabel;
        final arrow = inCalendar(RegExp('^${RegExp.escape(label)}\$'));
        await tapAt(_onScreen(arrow.evaluate().first).center);
        await settleMotion();
      }
      throw FlutterError(
        'selectGlassDate found no way to $day on the calendar.',
      );
    } finally {
      semantics.dispose();
    }
  }

  /// Taps the drag handle band at the top of the sheet [inSheet] lies in until
  /// the sheet rests at [detent], as a finger cycles a sheet's detents, and
  /// waits after each tap.
  ///
  /// The drag handle is found as a screen reader finds it, which reaches only
  /// the topmost sheet: a sheet under another is not stepped.
  Future<void> selectGlassSheetDetent(
    Finder inSheet,
    GlassSheetDetent detent,
  ) async {
    final semantics = ensureSemantics();
    try {
      final sheet = GlassSheet.of(element(inSheet));
      if (!sheet.detents.contains(detent)) {
        throw FlutterError('The sheet has no $detent among ${sheet.detents}.');
      }
      final dragHandle = find.semantics.byLabel(
        GlassLocalizations.of(element(inSheet)).sheetDragHandleLabel,
      );
      for (var taps = 0; taps <= sheet.detents.length; taps++) {
        if (sheet.detent == detent) return;
        await tapAt(
          _onScreen(dragHandle.evaluate().last).topCenter + const Offset(0, 4),
        );
        await settleMotion();
      }
      throw FlutterError('The sheet did not come to $detent.');
    } finally {
      semantics.dispose();
    }
  }

  /// Drags the sheet [inSheet] lies in by [by] points, down where positive,
  /// from just below its top edge, as a finger drags a sheet, holds still
  /// before lifting and waits: the sheet settles on the detent nearest to
  /// where it was let go, or goes away when let go low enough.
  ///
  /// Over plain content the sheet moves by [by]: the finger travels the
  /// drag's slop on top (`InteractionSession.panHysteresis`), as the sheet
  /// follows a finger less the slop. Over a control or a list the drag
  /// starts past the gesture arena's larger slop and the sheet comes a few
  /// points short. The sheet's frame is the dialog a screen reader hears
  /// it as.
  Future<void> dragGlassSheet(Finder inSheet, double by) async {
    final top = _sheetFrame(inSheet).topCenter + const Offset(0, 8);
    final travel = by + by.sign * InteractionSession.panHysteresis;
    final (gesture, time) = await _stampedDrag(top, [
      for (var i = 0; i < 24; i++) Offset(0, travel / 24),
      for (var i = 0; i < 8; i++) Offset.zero,
    ]);
    await gesture.up(timeStamp: time);
    await settleMotion();
  }

  /// Flings the sheet [inSheet] lies in from just below its top edge, the
  /// finger lifting at [velocity] points a second, down where positive,
  /// and waits for the sheet to settle where the release carries it.
  ///
  /// The finger jumps past the drag's slop, then moves a frame's worth of
  /// [velocity] each frame for eight frames, its events stamped a frame
  /// apart, and lifts with the last move, so the sheet reads [velocity] as
  /// the release's.
  Future<void> flingGlassSheet(Finder inSheet, double velocity) async {
    final top = _sheetFrame(inSheet).topCenter + const Offset(0, 8);
    final step = velocity * glassPumpStep.inMicroseconds / 1e6;
    final (gesture, time) = await _stampedDrag(top, [
      Offset(0, velocity.sign * 20),
      for (var i = 0; i < 8; i++) Offset(0, step),
    ]);
    await gesture.up(timeStamp: time);
    await settleMotion();
  }

  /// Drags the sheet [inSheet] lies in down by its whole height, as a
  /// finger drags a sheet away, holds still before lifting and waits for
  /// it to go.
  ///
  /// Let go at the bottom of the screen a sheet goes whatever its
  /// detents. A sheet that zoomed out of a source is dragged as
  /// [dragGlassZoomClosed] drags it. It fails when the sheet stays, as one
  /// shown with `isDismissible` false or under a `PopScope` that vetoes it
  /// does, springing back to its detent.
  Future<void> dragGlassSheetAway(Finder inSheet) async {
    if (_zoomedSheet(inSheet)) {
      await dragGlassZoomClosed(inSheet);
      return;
    }
    await dragGlassSheet(inSheet, _sheetFrame(inSheet).height);
    if (inSheet.evaluate().isNotEmpty &&
        GlassSheet.maybeOf(element(inSheet)) != null) {
      throw FlutterError(
        'The sheet did not go: it is not dismissible, or a PopScope in it '
        'vetoes the dismissal.',
      );
    }
  }

  /// Taps the bar item whose `GlassBarItem.key` is [key] where the bar
  /// draws it and waits; the bar, not the item's own box, takes the touch.
  Future<void> tapGlassBarItem(LocalKey key) async {
    await tapAt(getCenter(find.glassBarItem(key)));
    await settleMotion();
  }

  /// Taps the back button of the navigation bar on screen, which
  /// `find.backButton()` finds as it finds Flutter's, and waits for the page
  /// under it to come to rest, as flutter_test's `pageBack` does with
  /// Flutter's back buttons.
  ///
  /// It fails unless exactly one back button shows.
  Future<void> popGlassPage() async {
    final back = find.backButton();
    final shown = back.evaluate().length;
    if (shown != 1) {
      throw FlutterError(
        shown == 0
            ? 'No navigation bar shows a back button.'
            : '$shown back buttons show: popGlassPage taps one.',
      );
    }
    await tapAt(getCenter(back));
    await settleMotion();
  }

  /// Swipes the topmost page back from its leading edge, as a finger pops a
  /// `GlassPageRoute`, and waits for the page under it to come to rest.
  ///
  /// The finger crosses the whole page as [startGlassPageBackSwipe] drags it
  /// and holds still before it lifts, so the page pops for where it was let
  /// go, not for its speed.
  Future<void> swipeGlassPageBack() async {
    final gesture = await startGlassPageBackSwipe(1);
    await gesture.up();
    await settleMotion();
  }

  /// Starts a swipe back on the topmost page and holds it once the page has
  /// come [progress] of its width, returning the finger: the test moves it
  /// on, or lifts it (`TestGesture.up`) and waits with [settleMotion].
  ///
  /// The page is the topmost of the innermost navigator on screen, a
  /// column's in a split view. The finger touches 4 points in from its
  /// leading edge, halfway down, and jumps past the swipe's slop
  /// (`NavigationPopMotion.edgeHysteresis`) in one move, so the page follows
  /// it from where it touched, then slides on in small steps and holds
  /// still.
  Future<TestGesture> startGlassPageBackSwipe(double progress) async {
    final navigator = find.byType(Navigator).last;
    final page = getRect(navigator);
    final rtl = Directionality.of(element(navigator)) == TextDirection.rtl;
    final inward = rtl ? -1.0 : 1.0;
    final touch = Offset(rtl ? page.right - 4 : page.left + 4, page.center.dy);
    final travel = progress * page.width;
    final jump = math.min(travel, NavigationPopMotion.edgeHysteresis + 1);
    final gesture = await startGesture(touch);
    await pump(glassPumpStep);
    await gesture.moveBy(Offset(inward * jump, 0));
    await pump(glassPumpStep);
    await _slide(
      gesture,
      touch + Offset(inward * jump, 0),
      Offset(inward * (travel - jump), 0),
    );
    return gesture;
  }

  /// Focuses the field [field] finds, a text or search field, replaces its
  /// text with [text] as flutter_test's `enterText` does, and waits.
  Future<void> enterGlassText(Finder field, String text) async {
    final editable = find.descendant(
      of: field,
      matching: find.byType(EditableText),
    );
    await tap(editable);
    await enterText(editable, text);
    await settleMotion();
  }

  /// Enters [text] in the field [field] finds as [enterGlassText] does,
  /// then sends the action of the keyboard's action key, as a finger on it
  /// does, and waits.
  ///
  /// The action is the field's `textInputAction`, or the one the field's
  /// keyboard shows without it: done, or a new line for a field of several
  /// lines, which submits nothing.
  Future<void> submitGlassText(Finder field, String text) async {
    await enterGlassText(field, text);
    final editable = widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)).first,
    );
    await testTextInput.receiveAction(
      editable.textInputAction ??
          (editable.keyboardType == TextInputType.multiline
              ? TextInputAction.newline
              : TextInputAction.done),
    );
    await settleMotion();
  }

  /// Taps the clear button of the field [field] finds, a search field or a
  /// text field that shows one, and waits.
  ///
  /// The button is found by what a screen reader reads for it: the search
  /// field's `clearSemanticLabel`, or Clear text in the app's
  /// `GlassLocalizations`.
  Future<void> clearGlassField(Finder field) async {
    final semantics = ensureSemantics();
    try {
      final search = find.descendant(
        of: field,
        matching: find.byType(GlassSearchField),
        matchRoot: true,
      );
      final label = search.evaluate().isEmpty
          ? null
          : widget<GlassSearchField>(search.first).clearSemanticLabel;
      final button = find.descendant(
        of: field,
        matching: find.bySemanticsLabel(
          label ?? GlassLocalizations.of(element(field)).clearTextLabel,
        ),
      );
      if (button.evaluate().isEmpty) {
        throw FlutterError('The field shows no clear button.');
      }
      await tapAt(getCenter(button.first));
      await settleMotion();
    } finally {
      semantics.dispose();
    }
  }

  /// Raises the loupe of the field [field] finds, a text or search field, as
  /// a finger does, and returns that finger, still down: a tap on the middle
  /// of the field's text, which focuses it, then a long press there, held
  /// until the loupe rests over the caret.
  ///
  /// The press is held frame by frame ([glassPumpStep]) past the longest
  /// delay before a loupe rises, Flutter's `kLongPressTimeout`, so the motion
  /// clock the press waits on runs through it.
  ///
  /// Move the finger to move the caret under the loupe, and lift it
  /// (`TestGesture.up`), then [settleMotion], to take the loupe away.
  ///
  /// The loupe rises where the test runs as iOS or Android, as Flutter's
  /// magnifier does: under a `TargetPlatformVariant` of them, or flutter_test's
  /// default Android. The field needs an `Overlay` above it, such as the
  /// `Navigator` of a `WidgetsApp` with a home page, to show the loupe in.
  Future<TestGesture> raiseGlassLoupe(Finder field) async {
    final editable = find
        .descendant(of: field, matching: find.byType(EditableText))
        .first;
    Offset middle() {
      final state = this.state<EditableTextState>(editable);
      final text = state.renderEditable;
      final caret = text.getLocalRectForCaret(
        TextPosition(offset: state.textEditingValue.text.length ~/ 2),
      );
      return text.localToGlobal(caret.center);
    }

    await tapAt(middle());
    await settleMotion();
    final gesture = await startGesture(middle());
    var held = Duration.zero;
    while (held <= kLongPressTimeout) {
      await pump(glassPumpStep);
      held += glassPumpStep;
    }
    await settleMotion();
    return gesture;
  }

  /// Opens a search as a finger does and waits: taps its field, or the
  /// search tab of a `GlassTabBar`, which shows no field until it opens.
  ///
  /// Each placement starts its search on the field's focus: the navigation
  /// bar's stacked search, a toolbar's search item (`GlassBarItem.search`)
  /// and the tab bar's search tab, which focuses its field once it has
  /// turned into it. Where several searches show, [search] finds the one to
  /// open: its field, its `GlassToolbar`, or a widget around its field or its
  /// search tab, such as its bar; a field of the app's own, given to
  /// `GlassBarItem.search`, is found through [search] alone. The search tab
  /// is the last magnifier (`GlassSearchIcon`) its bar shows, as it stands
  /// after every tab.
  Future<void> openGlassSearch([Finder? search]) async {
    final fields = find
        .descendant(
          of: search == null ? find.byType(GlassSearchField) : _fieldOf(search),
          matching: find.byType(EditableText),
        )
        .hitTestable();
    final shown = fields.evaluate().length;
    if (shown > 1) {
      throw FlutterError(
        '$shown search fields show: openGlassSearch opens the one its '
        'search finds.',
      );
    }
    if (shown == 1) {
      await tapAt(getCenter(fields));
      await settleMotion();
      return;
    }
    final tab = find
        .descendant(
          of: search ?? find.byType(GlassTabBar),
          matching: find.byType(GlassSearchIcon),
        )
        .hitTestable();
    if (tab.evaluate().isEmpty) {
      throw FlutterError('No search field or search tab shows.');
    }
    await tapAt(getCenter(tab.last));
    await settleMotion();
  }

  static Finder _the(Element element) =>
      find.byElementPredicate((candidate) => identical(candidate, element));

  // [search], where it finds a toolbar, as the toolbar's search field: the
  // field stands in the bar the toolbar's page shares, not under the
  // toolbar.
  Finder _fieldOf(Finder search) {
    final items = [
      for (final element in search.evaluate())
        if (element.widget case GlassToolbar(:final items))
          ...items.whereType<GlassBarSearchItem>(),
    ];
    if (items.isEmpty) return search;
    return find.byWidgetPredicate(
      (widget) => items.any(
        (item) => switch (item.field) {
          final field? => identical(widget, field),
          null =>
            widget is GlassSearchField &&
                identical(widget.controller, item.controller),
        },
      ),
    );
  }

  /// Ends the open search as a finger does and waits for its field to turn
  /// back and its query to clear, as `GlassSearchController.closeView` ends
  /// it.
  ///
  /// It taps the search's close button, the button that shows a
  /// `GlassCloseIcon`: a glass button, which takes touches only while its
  /// search is open, or a toolbar's, which shows only then; where several
  /// show, the last. A tab bar's close button only ends the typing, as on
  /// iOS, so a tab bar's search then goes on to the selected tab, which its
  /// circle beside the field shows: it taps the circle where the bar's
  /// selector draws it, which its `RawGlassSelector.collapse` says.
  Future<void> closeGlassSearch() async {
    final buttons = find
        .ancestor(
          of: find.byType(GlassCloseIcon),
          matching: find.byType(GlassButton),
        )
        .hitTestable();
    // A toolbar's close button stands in the row of its open field.
    final rows = [
      for (final element in find.byType(GlassToolbar).evaluate())
        if ((element.widget as GlassToolbar).items.any(
          (item) => item is GlassBarSearchItem && item.controller.isOpen,
        ))
          for (final field in _fieldOf(_the(element)).evaluate())
            getRect(_the(field)),
    ];
    final onBars = [
      for (final element in find.byType(GlassCloseIcon).evaluate())
        if (element.findAncestorWidgetOfExactType<GlassButton>() == null)
          if (getCenter(_the(element)) case final center
              when rows.any(
                (row) => center.dy >= row.top && center.dy <= row.bottom,
              ))
            element,
    ];
    final close = [...buttons.evaluate(), ...onBars];
    final typing = close.isNotEmpty;
    if (typing) {
      await tapAt(getCenter(_the(close.last)));
      await settleMotion();
    }
    final searching = _searchingTabBars;
    if (searching.evaluate().isEmpty) {
      if (!typing) throw FlutterError('No search is open.');
      return;
    }
    await _leaveTabBarSearch(searching.first);
  }

  // The tab bars whose search is open.
  Finder get _searchingTabBars => find.byWidgetPredicate(
    (widget) =>
        widget is GlassTabBar &&
        switch (widget.trailing) {
          GlassTabBarSearch(:final controller) => controller.isOpen,
          _ => false,
        },
  );

  // Leaves the open search of the tab bar [bar] finds as a finger does:
  // where the field still types, which leaves the circle no touch, the
  // bar's close button ends the typing; then a tap on the circle the tabs
  // turned into, where the bar's selector draws it, closes the search onto
  // the selected tab. The circle shows the selected tab's glyph and reads as
  // that tab, while the tabs' titles stand where the bar stood.
  Future<void> _leaveTabBarSearch(Finder bar) async {
    final selector = find
        .descendant(of: bar, matching: find.byType(RawGlassSelector))
        .first;
    GlassSelectorCollapse? collapse() =>
        widget<RawGlassSelector>(selector).collapse;
    if (collapse() case final circle? when !circle.takesFinger) {
      final close = find
          .ancestor(
            of: find.descendant(of: bar, matching: find.byType(GlassCloseIcon)),
            matching: find.byType(GlassButton),
          )
          .hitTestable();
      if (close.evaluate().isNotEmpty) {
        await tapAt(getCenter(close.last));
        await settleMotion();
      }
    }
    final circle = collapse();
    if (circle == null || !circle.takesFinger) {
      throw FlutterError(
        "The tab bar's circle beside its search takes no tap.",
      );
    }
    final box = renderObject<RenderBox>(selector);
    await tapAt(box.localToGlobal(circle.circleIn(box.size).center));
    await settleMotion();
  }

  /// Drags the content of the scroll view [scrollView] finds by [by]
  /// points toward its end, a positive [by] taking the content under the
  /// top bar of its page, and waits for the bars to follow.
  ///
  /// The finger starts at the middle of the scroll view, clear of the bars,
  /// moves past the drag's slop, which scrolls nothing, then follows the
  /// content until it has moved [by], or to the end it reaches first, and
  /// holds still before it lifts, so the content does not glide on. The
  /// bars see a finger's scroll, so their edge effects fade as they do
  /// under a finger, where a jump of the content shows them at once.
  ///
  /// This is how a test drives what a scroll does to the bars: a positive
  /// [by] collapses a large title into the bar and minimizes a tab bar whose
  /// `minimizeBehavior` minimizes on a scroll down; a negative one brings
  /// them back. Neither has an action of its own.
  ///
  /// The finger moves for at most 600 frames and stops once the content
  /// has not moved for 8 of them; it fails when the content stops half a
  /// point or more short of [by].
  Future<void> scrollGlassContent(Finder scrollView, double by) async {
    final scrollable = _inside<Scrollable>(scrollView);
    final state = this.state<ScrollableState>(scrollable);
    final start = state.position.pixels;
    Offset finger(double scroll) => switch (state.axisDirection) {
      AxisDirection.down => Offset(0, -scroll),
      AxisDirection.up => Offset(0, scroll),
      AxisDirection.right => Offset(-scroll, 0),
      AxisDirection.left => Offset(scroll, 0),
    };
    final slop =
        MediaQuery.maybeGestureSettingsOf(element(scrollable))?.touchSlop ??
        kTouchSlop;
    final gesture = await startGesture(getCenter(scrollable));
    await gesture.moveBy(finger(by.sign * (slop + 0.5)));
    await pump(glassPumpStep);
    double left() {
      final position = state.position;
      final target = (start + by).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      return target - position.pixels;
    }

    var stalled = 0;
    for (var frames = 0; stalled < 8 && frames < 600; frames++) {
      if (left().abs() < 0.01) break;
      final before = state.position.pixels;
      await gesture.moveBy(finger(left().clamp(-12.0, 12.0)));
      await pump(glassPumpStep);
      stalled = state.position.pixels == before ? stalled + 1 : 0;
    }
    final short = left().abs();
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(Offset.zero);
      await pump(glassPumpStep);
    }
    await gesture.up();
    await settleMotion();
    if (short >= 0.5) {
      throw FlutterError(
        'The content stopped ${short.toStringAsFixed(1)} short of the scroll '
        'asked for: does its physics scroll, or does something else take '
        'the drag?',
      );
    }
  }

  /// Pulls the content of the scroll view [scrollView] finds down from its
  /// top far enough to start its `GlassSliverRefreshControl`, lifts the
  /// finger and waits for the refresh to end and the content to go back.
  ///
  /// The control spins until the refresh's future completes, so that
  /// future has to complete within [timeout], which [settleMotion] waits
  /// out: a fake repository's future, or one completed from a timer, which
  /// the test's fake clock runs.
  Future<void> pullGlassRefresh(
    Finder scrollView, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final scrollable = _inside<Scrollable>(scrollView);
    final gesture = await startGesture(getCenter(scrollable));
    for (var moved = 0; moved < 1000; moved += 20) {
      await gesture.moveBy(const Offset(0, 20));
      await pump(glassPumpStep);
    }
    await gesture.up();
    await settleMotion(timeout: timeout);
  }

  /// Drags the zoomed page or sheet [inPage] lies in down, holds still
  /// before lifting and waits for it to zoom back into its source.
  ///
  /// The page has to be pushed with a `GlassPageRoute.source` or shown with
  /// `showGlassFullScreen`'s `source`, the sheet shown with
  /// `showGlassSheet`'s: only what zoomed out of a source follows a finger
  /// down, shrinking. A page is dragged from where [inPage] stands by 240
  /// points, well past the 150 that dismiss it; a sheet from just below its
  /// top edge by its height and 240 points more, past its smallest detent
  /// and on by 240. The action fails when the page or the sheet stays, as
  /// one a `PopScope` holds or one that may not be dismissed does, and as a
  /// page does whose scroll view [inPage] lies in stands scrolled down: the
  /// scroll view keeps that drag.
  Future<void> dragGlassZoomClosed(Finder inPage) async {
    final route = ModalRoute.of(element(inPage));
    final (from, travel) = switch (route) {
      GlassPageRoute(source: _?) => (getCenter(inPage), _zoomTravel),
      _ when _zoomedSheet(inPage) => switch (_sheetFrame(inPage)) {
        final frame => (
          frame.topCenter + const Offset(0, 8),
          frame.height + _zoomTravel,
        ),
      },
      PresentationRouteMixin(:final presentation)
          when presentation.source != null =>
        (getCenter(inPage), _zoomTravel),
      _ => throw FlutterError(
        'The finder finds nothing on a page or a sheet that zoomed out of a '
        'source: push the page with a GlassPageRoute that names its source, '
        'or show the full-screen page or the sheet with one.',
      ),
    };
    final before = getRect(inPage);
    final under = _hitAt(from);
    final (gesture, time) = await _stampedDrag(from, [
      for (var i = 0; i < 24; i++) Offset(0, travel / 24),
      for (var i = 0; i < 8; i++) Offset.zero,
    ]);
    final followed = getRect(inPage).top - before.top;
    await gesture.up(timeStamp: time);
    await settleMotion();
    if (route?.isActive ?? false) {
      throw FlutterError(
        followed < _zoomTravel / 10
            ? 'It never followed the finger: what it lies in moved '
                  "${followed.toStringAsFixed(1)} of the finger's "
                  '${travel.toStringAsFixed(0)} points. Something under the '
                  'finger at $from kept the drag, or it may not be dismissed. '
                  'Under the finger: $under.'
            : 'It came back instead of closing: it followed the finger '
                  '${followed.toStringAsFixed(1)} points, then a PopScope '
                  'held it, or it may not be dismissed.',
      );
    }
  }

  // The first render objects a touch at [position] reaches, topmost first.
  String _hitAt(Offset position) => [
    for (final entry in hitTestOnBinding(position).path.take(6))
      entry.target.runtimeType,
  ].join(', ');

  static const double _zoomTravel = 240;

  // Whether [inSheet] lies in a sheet shown out of a source.
  bool _zoomedSheet(Finder inSheet) =>
      GlassSheet.maybeOf(element(inSheet)) != null &&
      switch (ModalRoute.of(element(inSheet))) {
        PresentationRouteMixin(:final presentation) =>
          presentation.source != null,
        _ => false,
      };

  /// Touches [title] on the section index [index] finds, as a finger picks
  /// a section, lifts the finger and waits for the list to land on the
  /// section.
  ///
  /// The touch lands on the middle of the title's touch band on the
  /// index's strip. It fails when the index has no such title or picks
  /// another one, as titles cut off past the strip's ends do.
  Future<void> pickGlassIndexTitle(Finder index, String title) async {
    final raw = _inside<RawGlassSectionIndex>(index);
    final shown = widget<RawGlassSectionIndex>(raw);
    final titles = shown.titles;
    final at = titles.indexOf(title);
    if (at < 0) {
      throw FlutterError('The index has no title "$title" among $titles.');
    }
    final label =
        shown.semanticLabel ??
        GlassLocalizations.of(element(raw)).sectionIndexLabel;
    final strip = getRect(
      find
          .descendant(
            of: raw,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is InputRegion && widget.semantics?.label == label,
            ),
          )
          .first,
    );
    final pitch = shown.metrics.touchPitch;
    final first = strip.height / 2 - titles.length * pitch / 2;
    await tapAt(
      Offset(strip.center.dx, strip.top + first + (at + 0.5) * pitch),
    );
    await settleMotion();
    final semantics = ensureSemantics();
    try {
      final picked = find.semantics.byLabel(label).evaluate();
      final value = picked.isEmpty
          ? null
          : picked.first.getSemanticsData().value;
      if (value != title) {
        final got = value == null || value.isEmpty ? 'nothing' : '"$value"';
        throw FlutterError(
          'The index picked $got where "$title" was asked for: is the title '
          "cut off past the strip's ends?",
        );
      }
    } finally {
      semantics.dispose();
    }
  }
}

TestFailure _onManualClock(String where) => TestFailure(
  'settleMotion waits on frames of the binding, which no ManualMotionClock '
  'takes, but $where and its motion has not rested: run that clock with '
  'runMotionClock.',
);

const _glassLoadWait = Duration(milliseconds: 200);
const _glassLoadLimit = Duration(seconds: 10);

var _glassLoaded = false;

Future<void> _loadGlass(WidgetTester tester) async {
  if (_glassLoaded) return;
  unawaited(precacheGlass().whenComplete(() => _glassLoaded = true));
  final waited = Stopwatch()..start();
  while (!_glassLoaded) {
    if (waited.elapsed > _glassLoadLimit) {
      throw FlutterError(
        'The glass did not load within $_glassLoadLimit. A test before this '
        'one pumped liquid glass, and a load started in a test completes '
        'only in that test: await precacheGlass() in setUpAll, outside any '
        'test.',
      );
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
}

Future<ui.Image> _captureView(WidgetTester tester, Finder finder) async {
  final rect = tester.getRect(finder);
  var root = tester.renderObject(finder);
  for (var up = root.parent; up != null; up = up.parent) {
    root = up;
  }
  final view = (root as RenderView).flutterView;
  final layer = root.debugLayer! as OffsetLayer;
  final whole = Offset.zero & view.physicalSize;
  final scene = (await tester.runAsync(() => layer.toImage(whole)))!;
  final ratio = view.devicePixelRatio;
  final cut = Rect.fromLTRB(
    (rect.left * ratio).floorToDouble(),
    (rect.top * ratio).floorToDouble(),
    (rect.right * ratio).ceilToDouble(),
    (rect.bottom * ratio).ceilToDouble(),
  ).intersect(whole);
  if (cut == whole) return scene;
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    scene,
    cut,
    Offset.zero & cut.size,
    Paint()
      ..blendMode = BlendMode.src
      ..filterQuality = FilterQuality.none,
  );
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(cut.width.toInt(), cut.height.toInt());
  } finally {
    picture.dispose();
    scene.dispose();
  }
}

extension on WidgetTester {
  Finder _inside<T extends Widget>(Finder outer) => find
      .descendant(
        of: outer,
        matching: find.byWidgetPredicate((widget) => widget is T),
        matchRoot: true,
      )
      .first;

  // An app's localizations stand below its root: its navigator reads them.
  GlassLocalizations _strings() {
    final navigators = find.byType(Navigator, skipOffstage: false).evaluate();
    return GlassLocalizations.of(
      navigators.isEmpty ? binding.rootElement! : navigators.first,
    );
  }

  Future<void> _tapAtCenter(Element element) => tapAt(
    getCenter(find.byElementPredicate((candidate) => candidate == element)),
  );

  // The list row [row] finds, or the one around what it finds, such as the
  // row's title.
  Finder _rowOf(Finder row) {
    final inside = find.descendant(
      of: row,
      matching: find.byType(GlassListRow),
      matchRoot: true,
    );
    if (inside.evaluate().isNotEmpty) return inside.first;
    final around = find.ancestor(of: row, matching: find.byType(GlassListRow));
    if (around.evaluate().isEmpty) {
      throw FlutterError(
        'The finder finds no GlassListRow and none around it.',
      );
    }
    return around.first;
  }

  // The outline chevron of [listRow]: of the row's marks, only it turns.
  Finder _outlineChevron(Finder listRow) => find.descendant(
    of: listRow,
    matching: find.byWidgetPredicate(
      (widget) => widget is GlassListRowMark && widget.turn != null,
    ),
  );

  // Taps the control inside [outer] a screen reader reads as [label], or
  // fails with [missing].
  Future<void> _tapLabeled(Finder outer, String label, String missing) async {
    final semantics = ensureSemantics();
    try {
      final control = find
          .descendant(of: outer, matching: find.bySemanticsLabel(label))
          .hitTestable();
      if (control.evaluate().isEmpty) throw FlutterError(missing);
      await tapAt(getCenter(control.first));
    } finally {
      semantics.dispose();
    }
  }

  // Taps the item of the raw selector inside [outer] that a screen reader
  // reads [index]-th: its items read in index order, from the right in
  // right to left as they stand.
  Future<void> _tapSelectorItem(Finder outer, int index) async {
    final semantics = ensureSemantics();
    try {
      final raw = _inside<RawGlassSelector>(outer);
      final count = widget<RawGlassSelector>(raw).itemCount;
      final area = getRect(raw);
      final items = [
        for (final node in this.semantics.simulatedAccessibilityTraversal())
          if (_isSelectorItem(node) && area.contains(_onScreen(node).center))
            node,
      ];
      if (items.length != count) {
        throw FlutterError(
          'The selector offers ${items.length} of its $count items to a '
          'screen reader, so its item $index cannot be told: is it a tab bar '
          'collapsed into its circle?',
        );
      }
      await tapAt(_onScreen(items[index]).center);
    } finally {
      semantics.dispose();
    }
  }

  Future<void> _pickInMenu(String title, List<String> submenus) async {
    final semantics = ensureSemantics();
    try {
      for (final submenu in [...submenus, title]) {
        final entry = find.semantics.glassMenuItem(submenu).evaluate();
        if (entry.isEmpty) {
          throw FlutterError('The menu shows no entry $submenu.');
        }
        await tapAt(_onScreen(entry.last).center);
        await settleMotion();
      }
    } finally {
      semantics.dispose();
    }
  }

  // Holds [gesture] still, a frame at a time, until [shows] finds
  // something, or lifts it and fails with [missing] after 3 s.
  Future<void> _holdUntil(
    TestGesture gesture,
    FinderBase<SemanticsNode> shows,
    String missing,
  ) async {
    var held = Duration.zero;
    while (shows.evaluate().isEmpty) {
      if (held > const Duration(seconds: 3)) {
        await gesture.up();
        throw FlutterError('$missing after a hold of $held.');
      }
      await pump(glassPumpStep);
      held += glassPumpStep;
    }
  }

  // The frame on screen of the sheet [inSheet] lies in: the node under
  // the dialog a screen reader hears the sheet as, whose own node covers
  // the screen.
  Rect _sheetFrame(Finder inSheet) {
    GlassSheet.of(element(inSheet));
    final semantics = ensureSemantics();
    try {
      SemanticsNode? node = getSemantics(inSheet);
      while (node != null &&
          node.parent?.getSemanticsData().role != SemanticsRole.dialog) {
        node = node.parent;
      }
      if (node == null) {
        throw FlutterError('The sheet reads as no dialog to a screen reader.');
      }
      return _onScreen(node);
    } finally {
      semantics.dispose();
    }
  }

  // Touches [from] and moves the finger by each of [moves], a frame apart,
  // its events stamped a frame apart so the velocity a lift reads is that
  // of the last moves; returns the finger and the time stamp of its last
  // move, for its lift.
  Future<(TestGesture, Duration)> _stampedDrag(
    Offset from,
    List<Offset> moves,
  ) async {
    var time = Duration.zero;
    final gesture = await createGesture();
    await gesture.down(from, timeStamp: time);
    await pump(glassPumpStep);
    for (final move in moves) {
      time += glassPumpStep;
      await gesture.moveBy(move, timeStamp: time);
      await pump(glassPumpStep);
    }
    return (gesture, time);
  }

  // Moves a finger by [by] in small steps a frame apart, then holds it
  // still, moving by nothing each frame, so the velocity the release reads
  // is zero.
  Future<void> _slide(TestGesture gesture, Offset from, Offset by) async {
    const steps = 24;
    for (var i = 1; i <= steps; i++) {
      await gesture.moveTo(from + by * (i / steps));
      await pump(glassPumpStep);
    }
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(Offset.zero);
      await pump(glassPumpStep);
    }
  }

  // A semantics node's rect on screen in logical pixels: its transforms
  // lead to the root's device pixels.
  Rect _onScreen(SemanticsNode node) {
    var rect = node.rect;
    for (SemanticsNode? at = node; at != null; at = at.parent) {
      final transform = at.transform;
      if (transform != null) rect = MatrixUtils.transformRect(transform, rect);
    }
    final ratio = view.devicePixelRatio;
    return Rect.fromLTRB(
      rect.left / ratio,
      rect.top / ratio,
      rect.right / ratio,
      rect.bottom / ratio,
    );
  }
}

Element? _shellOf(Element element) {
  Element? shell;
  element.visitAncestorElements((ancestor) {
    if (!_isShell(ancestor.widget)) return true;
    shell = ancestor;
    return false;
  });
  return shell;
}

bool _isSelectorItem(SemanticsNode node) {
  final data = node.getSemanticsData();
  return data.role == SemanticsRole.tab ||
      data.flagsCollection.isButton &&
          data.flagsCollection.isInMutuallyExclusiveGroup;
}

// The mouse of `showGlassTooltip`, one a test: flutter_test adds every
// mouse as one device, which the mouse tracker takes once.
final _mice = Expando<TestGesture>();

bool _isShell(Widget widget) =>
    widget is GlassTabScaffold ||
    widget is GlassTabSidebar ||
    widget is GlassSplitView;
