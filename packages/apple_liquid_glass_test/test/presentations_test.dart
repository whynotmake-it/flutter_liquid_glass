import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/glass_failure.dart';

final _navigator = GlobalKey<NavigatorState>();

BuildContext get _context => _navigator.currentContext!;

Widget _app(Widget home) => GlassTestApp(
  navigatorKey: _navigator,
  builder: (context, page) => GlassToaster(child: page!),
  home: home,
);

const _iPad = GlassTestWindow('1024 x 1366', size: Size(1024, 1366));

final class _Fade({super.clock}) extends PresentedProgress {
  this : super(openAnimation: const Spring(duration: 0.3));
}

void main() {
  testWidgets('pickGlassAlertAction taps the alert action, not the page '
      'text of the same title, and waits for the alert to go', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    GlassAlertAction? result;
    await tester.pumpWidget(_app(const Center(child: Text('Delete'))));
    unawaited(
      showGlassAlert(
        context: _context,
        title: const Text('Delete the note?'),
        actions: [
          const GlassAlertAction.cancel(child: Text('Cancel')),
          GlassAlertAction.destructive(
            child: const Text('Delete'),
            onPressed: () => log.add('delete'),
          ),
        ],
      ).then((action) => result = action),
    );
    await tester.settleMotion();
    expect(find.text('Delete'), findsNWidgets(2));
    await tester.pickGlassAlertAction('Delete');
    expect(log, ['delete']);
    expect(result?.isDestructive, isTrue);
    expect(find.text('Delete the note?'), findsNothing);
  });

  testWidgets('pickGlassAlertAction and dismissGlassPresentation choose in an '
      'action sheet', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const cancel = GlassAlertAction.cancel(child: Text('Cancel'));
    final results = <GlassAlertAction?>[];
    await tester.pumpWidget(_app(const SizedBox.expand()));
    Future<void> show() async {
      unawaited(
        showGlassActionSheet(
          context: _context,
          title: const Text('Share the photo'),
          actions: [
            const GlassAlertAction(child: Text('Mail')),
            cancel,
          ],
        ).then(results.add),
      );
      await tester.settleMotion();
    }

    await show();
    await tester.pickGlassAlertAction('Mail');
    await show();
    await tester.pickGlassAlertAction('Cancel');
    await show();
    await tester.dismissGlassPresentation();
    expect(results.map((action) => action?.isCancel), [false, true, true]);
    expect(find.text('Share the photo'), findsNothing);
  });

  testWidgets('dismissGlassPresentation chooses the cancel action of an '
      'action sheet shown as a popover, which draws none', (tester) async {
    _iPad.apply(tester);
    const cancel = GlassAlertAction.cancel(child: Text('Cancel'));
    GlassAlertAction? result;
    final source = GlobalKey();
    await tester.pumpWidget(
      _app(Center(child: SizedBox.square(key: source, dimension: 44))),
    );
    unawaited(
      showGlassActionSheet(
        context: _context,
        anchor: GlassAnchor.context(source.currentContext!),
        actions: const [
          GlassAlertAction(child: Text('Mail')),
          cancel,
        ],
      ).then((action) => result = action),
    );
    await tester.settleMotion();
    expect(find.text('Mail'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    await tester.dismissGlassPresentation();
    expect(result, same(cancel));
    expect(find.text('Mail'), findsNothing);
  });

  testWidgets('dismissGlassPresentation closes a popover as a tap outside '
      'does', (tester) async {
    _iPad.apply(tester);
    final source = GlobalKey();
    var closed = false;
    await tester.pumpWidget(
      _app(Center(child: SizedBox.square(key: source, dimension: 44))),
    );
    unawaited(
      showGlassPopover<void>(
        context: _context,
        anchor: GlassAnchor.context(source.currentContext!),
        builder: (context) => const Text('Details'),
      ).then((_) => closed = true),
    );
    await tester.settleMotion();
    expect(find.text('Details'), findsOneWidget);
    await tester.dismissGlassPresentation();
    expect(closed, isTrue);
    expect(find.text('Details'), findsNothing);
  });

  testWidgets("dismissGlassPresentation closes an app's own presentation "
      'through the barrier label it gives', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      showPresentation(
        _context,
        PresentationRoute<void>(
          presentation: Presentation<void, _Fade>(
            motion: (environment) => _Fade(clock: environment.clock),
            barrierLabel: 'Close the note',
            builder: (context, motion) => const Center(child: Text('Note')),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.text('Note'), findsOneWidget);
    await tester.dismissGlassPresentation();
    expect(find.text('Note'), findsNothing);
  });

  testWidgets('dismissGlassPresentation closes a sheet over dimming', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    var closed = false;
    await tester.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      showGlassSheet<void>(
        context: _context,
        builder: (context) => const Text('Filters'),
      ).then((_) => closed = true),
    );
    await tester.settleMotion();
    expect(find.text('Filters'), findsOneWidget);
    await tester.dismissGlassPresentation();
    expect(closed, isTrue);
    expect(find.text('Filters'), findsNothing);
  });

  testWidgets('a compact date picker opens its calendar, selectGlassDate picks '
      'a day there and dismissGlassPresentation closes it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var day = DateTime(2026, 10, 14);
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => Center(
            child: GlassCompactDatePicker(
              value: day,
              today: DateTime(2026, 10, 14),
              onChanged: (value) => set(() => day = value),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(GlassCompactDatePicker));
    await tester.settleMotion();
    expect(find.byType(RawGlassDatePicker), findsOneWidget);
    await tester.selectGlassDate(
      find.byType(RawGlassDatePicker),
      DateTime(2026, 11, 3),
    );
    expect(day, DateTime(2026, 11, 3));
    expect(find.byType(RawGlassDatePicker), findsOneWidget);
    await tester.dismissGlassPresentation();
    expect(find.byType(RawGlassDatePicker), findsNothing);
  });

  testWidgets('dismissGlassPresentation closes the menu over a sheet, and '
      'the sheet stays', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var room = 'Kitchen';
    await tester.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      showGlassSheet<void>(
        context: _context,
        builder: (context) => StatefulBuilder(
          builder: (context, set) => Center(
            child: GlassPopUpButton<String>(
              value: room,
              menuChildren: const [
                GlassPopUpItem(value: 'Kitchen', title: 'Kitchen'),
                GlassPopUpItem(value: 'Balcony', title: 'Balcony'),
              ],
              onChanged: (value) => set(() => room = value),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    await tester.tap(find.text('Kitchen'));
    await tester.settleMotion();
    expect(find.semantics.glassMenuItem('Balcony'), findsOne);
    await tester.dismissGlassPresentation();
    expect(find.semantics.glassMenuItem('Balcony'), findsNothing);
    expect(find.text('Kitchen'), findsOneWidget, reason: 'the sheet stays');
    await tester.pickGlassMenuItem(find.text('Kitchen'), 'Balcony');
    expect(room, 'Balcony');
    await tester.dismissGlassPresentation();
    expect(find.text('Balcony'), findsNothing);
  });

  testWidgets('pickGlassAlertAction taps the alert over a sheet, not the '
      "sheet's button of the same title", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      showGlassSheet<void>(
        context: _context,
        builder: (context) => Center(
          child: GlassButton(
            onPressed: () {
              log.add('asked');
              showGlassAlert(
                context: context,
                title: const Text('Delete the photo?'),
                actions: [
                  const GlassAlertAction.cancel(child: Text('Cancel')),
                  GlassAlertAction.destructive(
                    child: const Text('Delete'),
                    onPressed: () => log.add('deleted'),
                  ),
                ],
              );
            },
            child: const Text('Delete'),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    await tester.tap(find.text('Delete'));
    await tester.settleMotion();
    await tester.pickGlassAlertAction('Delete');
    expect(log, ['asked', 'deleted']);
    expect(find.text('Delete the photo?'), findsNothing);
    expect(find.text('Delete'), findsOneWidget, reason: 'the sheet stays');
  });

  testWidgets('dismissGlassToast swipes a toast away, and settleMotion does '
      'not wait out its time', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(const SizedBox.expand()));
    final toast = showGlassToast(
      context: _context,
      builder: (context, entry) => const GlassToast(title: Text('Copied')),
    );
    final frames = await tester.settleMotion();
    expect(glassPumpStep * frames, lessThan(GlassToaster.duration));
    expect(toast.isShown, isTrue);
    expect(find.text('Copied'), findsOneWidget);
    await tester.dismissGlassToast(find.text('Copied'));
    expect(toast.isShown, isFalse);
    expect(find.text('Copied'), findsNothing);
  });

  testWidgets('showGlassTooltip shows the message of a tooltip, and of the '
      'region at a point of a child that names several, after its own wait', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    const bar = Key('bar');
    await tester.pumpWidget(
      _app(
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassTooltip(
                message: 'New letter',
                child: SizedBox.square(key: Key('compose'), dimension: 44),
              ),
              const SizedBox(height: 80),
              GlassTooltip(
                message: 'Format',
                style: const GlassTooltipStyle(
                  waitDuration: Duration(seconds: 2),
                ),
                configurationAt: (position) => switch (position.dx) {
                  < 60 => const GlassTooltipConfiguration(
                    'Bold',
                    rect: Rect.fromLTWH(0, 0, 60, 44),
                  ),
                  > 140 => const GlassTooltipConfiguration(
                    'Italic',
                    rect: Rect.fromLTWH(140, 0, 60, 44),
                  ),
                  _ => null,
                },
                child: const SizedBox(key: bar, width: 200, height: 44),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.showGlassTooltip(find.byKey(const Key('compose')));
    expect(find.text('New letter'), findsOneWidget);

    await tester.showGlassTooltip(find.byKey(bar), at: const Offset(170, 22));
    expect(find.text('New letter'), findsNothing);
    expect(find.text('Italic'), findsOneWidget);
    expect(find.text('Bold'), findsNothing);

    final mouse = await tester.showGlassTooltip(
      find.byKey(bar),
      at: const Offset(30, 22),
    );
    expect(find.text('Bold'), findsOneWidget);
    expect(find.text('Italic'), findsNothing);

    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(find.text('Bold'), findsNothing);
  });

  testWidgets('pickGlassContextMenuItem holds a context menu open and picks '
      'an entry, inside a submenu too', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassContextMenu(
            menuChildren: [
              GlassMenuItem(title: 'Copy', onPressed: () => log.add('copy')),
              GlassSubmenu(
                title: 'Share',
                children: [
                  GlassMenuItem(
                    title: 'Mail',
                    onPressed: () => log.add('mail'),
                  ),
                ],
              ),
            ],
            child: const SizedBox(width: 120, height: 80, child: Text('Photo')),
          ),
        ),
      ),
    );
    await tester.openGlassContextMenu(find.text('Photo'));
    expect(find.semantics.glassMenuItem('Copy'), findsOne);
    expect(find.semantics.glassMenuItem('Share'), findsOne);
    expect(find.semantics.glassMenuItem('Photo'), findsNothing);
    await tester.dismissGlassPresentation();
    expect(find.semantics.glassMenuItem('Copy'), findsNothing);
    await tester.pickGlassContextMenuItem(find.text('Photo'), 'Copy');
    expect(log, ['copy']);
    await tester.pickGlassContextMenuItem(
      find.text('Photo'),
      'Mail',
      submenus: ['Share'],
    );
    expect(log, ['copy', 'mail']);
    expect(find.semantics.glassMenuItem('Mail'), findsNothing);
  });

  testWidgets('pickGlassContextMenuItem holds a list row under a list '
      'context menu', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        GlassListContextMenu(
          menuBuilder: (context, values) => [
            GlassMenuItem(
              title: 'Water',
              onPressed: () => log.add('water ${values.join()}'),
            ),
          ],
          child: const Align(
            alignment: Alignment.topCenter,
            child: GlassListSection(
              children: [
                GlassListRow(title: Text('Fern'), id: 'fern'),
                GlassListRow(title: Text('Fig'), id: 'fig'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pickGlassContextMenuItem(find.glassListRow('fig'), 'Water');
    expect(log, ['water fig']);
  });

  testWidgets('pickGlassMenuItem opens a menu anchor and picks an entry of a '
      'submenu', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var order = 'Date';
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassMenuAnchor(
            menuChildren: [
              GlassSubmenu(
                title: 'Sort By',
                children: [
                  for (final key in ['Date', 'Name'])
                    GlassMenuItem(title: key, onPressed: () => order = key),
                ],
              ),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: const Text('Sort By'),
            ),
          ),
        ),
      ),
    );
    await tester.pickGlassMenuItem(
      find.text('Sort By'),
      'Name',
      submenus: ['Sort By'],
    );
    expect(order, 'Name');
    expect(find.semantics.glassMenuItem('Date'), findsNothing);
  });

  testWidgets(
    'find.semantics.glassMenuItem finds the entry, not the pop-up button '
    'showing the same title',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          Center(
            child: GlassPopUpButton<String>(
              value: 'Kitchen',
              menuChildren: const [
                GlassPopUpItem(value: 'Kitchen', title: 'Kitchen'),
                GlassPopUpItem(value: 'Balcony', title: 'Balcony'),
              ],
              onChanged: (_) {},
            ),
          ),
        ),
      );
      expect(find.semantics.glassMenuItem('Kitchen'), findsNothing);
      await tester.tap(find.text('Kitchen'));
      await tester.settleMotion();
      expect(find.text('Kitchen'), findsNWidgets(2));
      expect(find.semantics.glassMenuItem('Kitchen'), findsOne);
      await tester.dismissGlassPresentation();
      expect(find.semantics.glassMenuItem('Kitchen'), findsNothing);
    },
  );

  testWidgets('dragGlassSheet carries a sheet toward the detent it is '
      'dragged to; flingGlassSheet throws it on; dragGlassSheetAway sends it '
      'away', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const content = Key('filters');
    String? result = 'open';
    await tester.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      showGlassSheet<String>(
        context: _context,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => const SizedBox.expand(key: content),
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    final sheet = GlassSheet.of(tester.element(find.byKey(content)));
    double top() => tester.getRect(find.bySemanticsLabel('Sheet grabber')).top;
    final medium = top();
    sheet.animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    final gap = medium - top();
    sheet.animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();

    await tester.dragGlassSheet(find.byKey(content), -gap / 4);
    expect(sheet.detent, GlassSheetDetent.medium);
    expect(top(), moreOrLessEquals(medium, epsilon: 0.5));
    await tester.dragGlassSheet(find.byKey(content), -gap * 3 / 4);
    expect(sheet.detent, GlassSheetDetent.large);
    await tester.dragGlassSheet(find.byKey(content), gap * 3 / 4);
    expect(sheet.detent, GlassSheetDetent.medium);

    await tester.flingGlassSheet(find.byKey(content), -1500);
    expect(sheet.detent, GlassSheetDetent.large);
    expect(result, 'open');

    await tester.dragGlassSheetAway(find.byKey(content));
    expect(find.byKey(content), findsNothing);
    expect(result, isNull);
  });

  testWidgets('dragGlassSheet moves a sheet by what it is given, the slop '
      'aside: let go 6 points short of halfway down it stays, 6 past it '
      'goes', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const content = Key('note');
    await tester.pumpWidget(_app(const SizedBox.expand()));
    Future<void> show() async {
      unawaited(
        showGlassSheet<void>(
          context: _context,
          builder: (context) => const SizedBox.expand(key: content),
        ),
      );
      await tester.settleMotion();
    }

    await show();
    final halfway = tester.getRect(find.byKey(content)).height / 2;
    await tester.dragGlassSheet(find.byKey(content), halfway - 6);
    expect(find.byKey(content), findsOneWidget);
    await tester.dragGlassSheet(find.byKey(content), halfway + 6);
    expect(find.byKey(content), findsNothing);
  });

  testWidgets('dragGlassSheetAway fails on a sheet that is not dismissible, '
      'which springs back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var attempts = 0;
    await tester.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      showGlassSheet<void>(
        context: _context,
        isDismissible: false,
        onDismissAttempt: () => attempts++,
        builder: (context) => const Center(child: Text('Draft')),
      ),
    );
    await tester.settleMotion();
    await expectLater(
      tester.dragGlassSheetAway(find.text('Draft')),
      throwsGlassFailure('The sheet did not go'),
    );
    expect(find.text('Draft'), findsOneWidget);
    expect(attempts, 1);
  });

  testWidgets('holdAndSlideGlassMenu holds a menu open, rests on a submenu '
      'row until its card opens and lifts on the entry', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuItem(title: 'Copy', onPressed: () => log.add('Copy')),
              GlassSubmenu(
                title: 'Sort By',
                children: [
                  GlassMenuItem(
                    title: 'Name',
                    onPressed: () => log.add('Name'),
                  ),
                  GlassMenuItem(
                    title: 'Date',
                    onPressed: () => log.add('Date'),
                  ),
                ],
              ),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    await tester.holdAndSlideGlassMenu(find.text('More'), 'Copy');
    expect(log, ['Copy']);
    expect(find.semantics.glassMenuItem('Copy'), findsNothing);
    await tester.holdAndSlideGlassMenu(
      find.text('More'),
      'Date',
      submenus: ['Sort By'],
    );
    expect(log, ['Copy', 'Date']);
    expect(find.semantics.glassMenuItem('Date'), findsNothing);
  });

  testWidgets('closeGlassFullScreen closes a full screen with Back, which a '
      'PopScope may veto, and fails where nothing takes Back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var attempts = 0;
    var canPop = true;
    late StateSetter setPop;
    String? result = 'open';
    await tester.pumpWidget(_app(const SizedBox.expand()));
    await expectLater(
      tester.closeGlassFullScreen(),
      throwsGlassFailure('The app took no Back'),
    );
    unawaited(
      showGlassFullScreen<String>(
        context: _context,
        isDismissible: false,
        onDismissAttempt: () => attempts++,
        builder: (context) => StatefulBuilder(
          builder: (context, set) {
            setPop = set;
            return PopScope(canPop: canPop, child: const Text('Player'));
          },
        ),
      ).then((value) => result = value),
    );
    await tester.settleMotion();
    setPop(() => canPop = false);
    await tester.settleMotion();
    await tester.closeGlassFullScreen();
    expect(find.text('Player'), findsOneWidget);
    expect(attempts, 1);
    setPop(() => canPop = true);
    await tester.settleMotion();
    await tester.closeGlassFullScreen();
    expect(find.text('Player'), findsNothing);
    expect(result, isNull);
  });
  testWidgets('dragGlassZoomClosed drags a zoomed page back into its '
      'source; a page pushed with no source, or one a PopScope holds, '
      'fails', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassZoomSource(
            source: link,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              width: 160,
              height: 100,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );
    Route<void> page({MotionSource? source, bool canPop = true}) =>
        GlassPageRoute<void>(
          source: source,
          builder: (context) => PopScope<void>(
            canPop: canPop,
            child: const ColoredBox(
              color: Color(0xFFFFFFFF),
              child: Center(child: Text('Detail')),
            ),
          ),
        );

    unawaited(Navigator.of(_context).push(page(source: link)));
    await tester.settleMotion();
    expect(link.isHidden, isTrue);
    await tester.dragGlassZoomClosed(find.text('Detail'));
    expect(find.text('Detail'), findsNothing);
    expect(link.isHidden, isFalse);

    unawaited(Navigator.of(_context).push(page()));
    await tester.settleMotion();
    await expectLater(
      tester.dragGlassZoomClosed(find.text('Detail')),
      throwsGlassFailure('The finder finds nothing on a page or a sheet'),
    );
    Navigator.of(_context).pop();
    await tester.settleMotion();

    unawaited(Navigator.of(_context).push(page(source: link, canPop: false)));
    await tester.settleMotion();
    await expectLater(
      tester.dragGlassZoomClosed(find.text('Detail')),
      throwsGlassFailure('It never followed the finger'),
    );
    expect(find.text('Detail'), findsOneWidget);
  });

  testWidgets('dragGlassZoomClosed and dragGlassSheetAway drag a sheet shown '
      'out of a source back into it, a short one too; a sheet shown with '
      'no source fails', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassZoomSource(
            source: link,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              width: 160,
              height: 100,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );
    Future<void> show({
      MotionSource? source,
      List<GlassSheetDetent> detents = const [GlassSheetDetent.medium],
    }) async {
      unawaited(
        showGlassSheet<void>(
          context: _context,
          source: source,
          detents: detents,
          builder: (context) => const Center(child: Text('Plant')),
        ),
      );
      await tester.settleMotion();
    }

    await show(source: link);
    expect(link.isHidden, isTrue);
    await tester.dragGlassZoomClosed(find.text('Plant'));
    expect(find.text('Plant'), findsNothing);
    expect(link.isHidden, isFalse);

    await show(source: link, detents: const [GlassSheetDetent.height(80)]);
    await tester.dragGlassSheetAway(find.text('Plant'));
    expect(find.text('Plant'), findsNothing);
    expect(link.isHidden, isFalse);

    await show();
    await expectLater(
      tester.dragGlassZoomClosed(find.text('Plant')),
      throwsGlassFailure('The finder finds nothing on a page or a sheet'),
    );
    expect(find.text('Plant'), findsOneWidget);
  });

  testWidgets('dragGlassZoomClosed fails as the sheet came back when a sheet '
      'that may not be dismissed follows the finger and stays', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassZoomSource(
            source: link,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              width: 160,
              height: 100,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );
    var attempts = 0;
    unawaited(
      showGlassSheet<void>(
        context: _context,
        source: link,
        isDismissible: false,
        onDismissAttempt: () => attempts++,
        builder: (context) => const Center(child: Text('Plant')),
      ),
    );
    await tester.settleMotion();

    await expectLater(
      tester.dragGlassZoomClosed(find.text('Plant')),
      throwsGlassFailure('It came back instead of closing'),
    );
    expect(find.text('Plant'), findsOneWidget);
    expect(attempts, 1);
  });

  testWidgets('dragGlassZoomClosed drags a full-screen page shown out of a '
      'source back into it; one that may not be dismissed fails', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassZoomSource(
            source: link,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              width: 160,
              height: 100,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );
    Future<void> show({bool isDismissible = true}) async {
      unawaited(
        showGlassFullScreen<void>(
          context: _context,
          source: link,
          isDismissible: isDismissible,
          builder: (context) => const Center(child: Text('Plant')),
        ),
      );
      await tester.settleMotion();
    }

    await show();
    expect(link.isHidden, isTrue);
    await tester.dragGlassZoomClosed(find.text('Plant'));
    expect(find.text('Plant'), findsNothing);
    expect(link.isHidden, isFalse);

    await show(isDismissible: false);
    await expectLater(
      tester.dragGlassZoomClosed(find.text('Plant')),
      throwsGlassFailure('It never followed the finger'),
    );
    expect(find.text('Plant'), findsOneWidget);
  });

  testWidgets('selectGlassDate picks on the calendar it is given, not on '
      'another on screen', (tester) async {
    _iPad.apply(tester);
    var first = DateTime(2026, 10, 14);
    var second = DateTime(2026, 10, 14);
    await tester.pumpWidget(
      _app(
        Center(
          child: StatefulBuilder(
            builder: (context, set) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassDatePicker(
                  value: first,
                  today: DateTime(2026, 10, 14),
                  onChanged: (value) => set(() => first = value),
                ),
                GlassDatePicker(
                  key: const Key('second'),
                  value: second,
                  today: DateTime(2026, 10, 14),
                  onChanged: (value) => set(() => second = value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.selectGlassDate(
      find.byKey(const Key('second')),
      DateTime(2026, 11, 3),
    );
    expect(second, DateTime(2026, 11, 3));
    expect(first, DateTime(2026, 10, 14));
  });

  testWidgets('pickGlassMenuItem opens a menu and picks an entry', (
    tester,
  ) async {
    var room = 'Kitchen';
    await tester.pumpWidget(
      _app(
        Center(
          child: StatefulBuilder(
            builder: (context, set) => Center(
              child: GlassPopUpButton<String>(
                value: room,
                menuChildren: const [
                  GlassPopUpItem(value: 'Kitchen', title: 'Kitchen'),
                  GlassPopUpItem(value: 'Balcony', title: 'Balcony'),
                ],
                onChanged: (value) => set(() => room = value),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pickGlassMenuItem(find.text('Kitchen'), 'Balcony');
    expect(room, 'Balcony');
  });

  testWidgets('selectGlassDate turns the calendar to a month and picks a day', (
    tester,
  ) async {
    var day = DateTime(2026, 10, 14);
    await tester.pumpWidget(
      _app(
        Center(
          child: StatefulBuilder(
            builder: (context, set) => GlassDatePicker(
              value: day,
              today: DateTime(2026, 10, 14),
              onChanged: (value) => set(() => day = value),
            ),
          ),
        ),
      ),
    );
    await tester.selectGlassDate(
      find.byType(GlassDatePicker),
      DateTime(2027, 1, 9),
    );
    expect(day, DateTime(2027, 1, 9));
    await tester.selectGlassDate(
      find.byType(GlassDatePicker),
      DateTime(2026, 11, 30),
    );
    expect(day, DateTime(2026, 11, 30));
  });

  testWidgets('selectGlassSheetDetent cycles a sheet to a detent with its '
      'grabber', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        Center(
          child: Builder(
            builder: (context) => GestureDetector(
              onTap: () => showGlassSheet<void>(
                context: context,
                detents: const [
                  GlassSheetDetent.medium,
                  GlassSheetDetent.large,
                ],
                builder: (context) => const Text('Filters'),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.settleMotion();
    final sheet = GlassSheet.of(tester.element(find.text('Filters')));
    expect(sheet.detent, GlassSheetDetent.medium);
    await tester.selectGlassSheetDetent(
      find.text('Filters'),
      GlassSheetDetent.large,
    );
    expect(sheet.detent, GlassSheetDetent.large);
    await tester.selectGlassSheetDetent(
      find.text('Filters'),
      GlassSheetDetent.medium,
    );
    expect(sheet.detent, GlassSheetDetent.medium);
  });
}
