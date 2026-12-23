import 'dart:ui' show SemanticsAction;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _drawnKey = Key('drawn');
const _white = Color(0xFFFFFFFF);

// What the builders and the content of one test saw.
class _Seen() {
  int backgrounds = 0;
  int dragHandles = 0;
  int content = 0;
  final stances = <SheetStance>[];
  final dragHandleDetails = <GlassSheetDragHandleDetails>[];
  GlassSheetBackgroundDetails? background;
}

late _Seen _seen;

Widget _content(BuildContext context) {
  _seen.content++;
  return const SizedBox.expand(key: sheetContentKey, child: Text('sheet'));
}

Widget _countedBackground(
  BuildContext context,
  GlassSheetBackgroundDetails details,
) {
  _seen.backgrounds++;
  _seen.stances.add(details.stance);
  _seen.background = details;
  return const ColoredBox(key: _drawnKey, color: Color(0xFF30C060));
}

Widget _countedDragHandle(
  BuildContext context,
  GlassSheetDragHandleDetails details,
) {
  _seen.dragHandles++;
  _seen.dragHandleDetails.add(details);
  return SizedBox(
    key: _drawnKey,
    width: 30,
    height: 8,
    child: Text(details.detent.isLarge ? 'L' : 'M'),
  );
}

Future<void> _present(
  WidgetTester tester, {
  GlassSheetStyle? style,
  GlassSheetStyle? theme,
  bool showDragHandle = true,
}) => presentSheet(
  tester,
  (context) => showGlassSheet<void>(
    context: context,
    builder: _content,
    detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
    showDragHandle: showDragHandle,
    style: style,
  ),
  theme: GlassThemeData(styles: [?theme]),
);

// The colors of the fills that show.
List<int> _fills(WidgetTester tester) => [
  for (final element in find.byType(ColoredBox).evaluate())
    if (isShown(element) && element.widget.key == null)
      (element.widget as ColoredBox).color.toARGB32(),
  for (final element in find.byType(GlassGround).evaluate())
    if (isShown(element)) (element.widget as GlassGround).color.toARGB32(),
];

// The colors of the stadiums drawn.
List<int> _handles(WidgetTester tester) => [
  for (final box in tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)))
    if (box.decoration case ShapeDecoration(
      :final color?,
      shape: StadiumBorder(),
    ))
      color.toARGB32(),
];

int _surfaces(WidgetTester tester) =>
    tester.elementList(find.byType(GlassSurface)).where(isShown).length;

void main() {
  setUp(() {
    _seen = _Seen();
  });

  testWidgets('a background builder replaces the glass and both fills: the '
      'sheet draws no glass and no fill of its own at any detent', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester);
    expect(_surfaces(tester), 1, reason: 'the default floats on glass');
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(_fills(tester), contains(_white.toARGB32()));
    expect(_surfaces(tester), 0, reason: 'docked opaque, the glass is off');

    _seen = _Seen();
    await tester.pumpWidget(const SizedBox());
    await _present(
      tester,
      style: const GlassSheetStyle(backgroundBuilder: _countedBackground),
    );
    expect(find.byType(GlassSurface), findsNothing);
    expect(_fills(tester), isNot(contains(_white.toARGB32())));
    expect(tester.getRect(find.byKey(_drawnKey)), sheetRect(tester));
    expect(_seen.background!.fill.value, 0);
    expect(_seen.background!.stance, const EdgeAttachedSheetStance());
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(find.byType(GlassSurface), findsNothing);
    expect(_fills(tester), isNot(contains(_white.toARGB32())));
    expect(_seen.background!.fill.value, 1);
    expect(_seen.backgrounds, 1);
  });

  testWidgets('the builders run when what they draw changes: not across a '
      'drag within a detent or a keyboard animation; the background on a '
      'stance change, the drag handle on a detent change and where its band '
      'shows', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      style: const GlassSheetStyle(
        backgroundBuilder: _countedBackground,
        dragHandleBuilder: _countedDragHandle,
      ),
    );
    expect((_seen.backgrounds, _seen.dragHandles), (1, 1));
    expect(_seen.dragHandleDetails.single.detent, GlassSheetDetent.medium);
    expect(_seen.dragHandleDetails.single.detents, [
      GlassSheetDetent.medium,
      GlassSheetDetent.large,
    ]);
    expect(_seen.dragHandleDetails.single.shown, isTrue);

    final medium = sheetRect(tester).top;
    final drag = await tester.startGesture(
      tester.getCenter(find.text('sheet')),
    );
    for (var i = 0; i < 12; i++) {
      await drag.moveBy(const Offset(0, -4));
      await tester.pump(glassPumpStep);
    }
    expect(sheetRect(tester).top, lessThan(medium - 20));
    for (var i = 0; i < 12; i++) {
      await drag.moveBy(const Offset(0, 4));
      await tester.pump(glassPumpStep);
    }
    await tester.pump(const Duration(milliseconds: 200));
    await drag.up();
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);
    expect((_seen.backgrounds, _seen.dragHandles), (1, 1));

    final insets = <double>[];
    for (final bottom in [
      for (var i = 1; i <= 10; i++) 30.0 * i,
      for (var i = 9; i >= 0; i--) 30.0 * i,
    ]) {
      tester.view.viewInsets = FakeViewPadding(bottom: bottom * 3);
      await tester.pump(glassPumpStep);
      insets.add(
        MediaQuery.viewInsetsOf(tester.element(find.byKey(sheetContentKey)))
            .bottom,
      );
    }
    await tester.settleMotion();
    expect(insets.toSet().length, greaterThan(5));
    expect((_seen.backgrounds, _seen.dragHandles), (1, 1));
    expect(_seen.content, 1);

    final up = await tester.startGesture(tester.getCenter(find.text('sheet')));
    for (var i = 0; i < 10; i++) {
      await up.moveBy(const Offset(0, -30));
      await tester.pump(glassPumpStep);
    }
    await up.up();
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.large);
    expect((_seen.backgrounds, _seen.dragHandles), (1, 2));
    expect(_seen.dragHandleDetails.last.detent, GlassSheetDetent.large);

    GlassTestWindows.iPhoneLandscape.apply(tester);
    await tester.settleMotion();
    expect(_seen.stances.last, const FullScreenSheetStance());
    expect(find.bySemanticsLabel('Sheet grabber'), findsNothing);
    expect((_seen.backgrounds, _seen.dragHandles), (2, 2));

    GlassTestWindows.iPhone.apply(tester);
    await tester.settleMotion();
    expect(_seen.stances.last, const EdgeAttachedSheetStance());
    expect((_seen.backgrounds, _seen.dragHandles), (3, 3));
    expect(_seen.content, 1);
  });

  testWidgets('a background that reads the detent through GlassSheet.of '
      'redraws as the detent changes, and the content does not build again', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      style: GlassSheetStyle(
        backgroundBuilder: (context, details) {
          _seen.backgrounds++;
          final large = GlassSheet.of(context).detent.isLarge;
          return ColoredBox(
            key: _drawnKey,
            color: large ? const Color(0xFF2040C0) : const Color(0xFF30C060),
            child: Text(large ? 'large ground' : 'medium ground'),
          );
        },
      ),
    );
    expect(find.text('medium ground'), findsOneWidget);
    expect((_seen.backgrounds, _seen.content), (1, 1));
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(find.text('large ground'), findsOneWidget);
    expect((_seen.backgrounds, _seen.content), (2, 1));
  });

  testWidgets(
    "what a drag handle builder draws stands in the sheet's band, which "
    'keeps its semantics, its 44 point target and its steps',
    (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      GlassTestWindows.iPhone.apply(tester);
      await _present(
        tester,
        style: const GlassSheetStyle(dragHandleBuilder: _countedDragHandle),
      );
      final dragHandle = find.bySemanticsLabel('Sheet grabber');
      expect(dragHandle, findsOneWidget);
      expect(find.bySemanticsLabel('M'), findsNothing);
      final node = tester.getSemantics(dragHandle);
      expect(node.rect.width, greaterThanOrEqualTo(44));
      expect(node.rect.height, greaterThanOrEqualTo(44));
      final data = node.getSemanticsData();
      expect(data.value, 'Medium');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(
        find.ancestor(of: find.byKey(_drawnKey), matching: dragHandle),
        findsOneWidget,
      );
      final sheet = sheetRect(tester);
      final drawn = tester.getRect(find.byKey(_drawnKey));
      expect(drawn.top - sheet.top, moreOrLessEquals(6, epsilon: 0.5));
      expect(drawn.center.dx, moreOrLessEquals(sheet.center.dx, epsilon: 0.5));
      expect(_handles(tester), isEmpty);

      perform(tester, dragHandle, SemanticsAction.increase);
      await tester.settleMotion();
      expect(sheetOf(tester).detent, GlassSheetDetent.large);
      expect(find.text('L'), findsOneWidget);
      await tester.tapAt(tester.getCenter(find.byKey(_drawnKey)));
      await tester.settleMotion();
      expect(sheetOf(tester).detent, GlassSheetDetent.medium);
      expect(find.text('M'), findsOneWidget);
      semantics.dispose();
    },
  );

  testWidgets('without a drag handle a sheet of two detents keeps its band; '
      'the builder hears shown false and the default handle draws nothing', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      showDragHandle: false,
      style: GlassSheetStyle(
        dragHandleBuilder: (context, details) {
          _seen.dragHandleDetails.add(details);
          return GlassSheetDragHandle(details: details);
        },
      ),
    );
    expect(find.bySemanticsLabel('Sheet grabber'), findsOneWidget);
    expect(_seen.dragHandleDetails.single.shown, isFalse);
    expect(_handles(tester), isEmpty);
  });

  testWidgets("a theme's colors reach builders that keep the default parts, "
      "and a part's own style wins", (tester) async {
    const handle = Color(0xFFC01040);
    const fill = Color(0xFF1040C0);
    const ownHandle = Color(0xFF10C040);
    const ownFill = Color(0xFFC0A010);
    const theme = GlassSheetStyle(
      backgroundColor: fill,
      dragHandleColor: handle,
    );
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      theme: theme,
      style: GlassSheetStyle(
        backgroundBuilder: (context, details) =>
            GlassSheetBackground(details: details),
        dragHandleBuilder: (context, details) =>
            GlassSheetDragHandle(details: details),
      ),
    );
    expect(_handles(tester), [handle.toARGB32()]);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(_fills(tester), contains(fill.toARGB32()));

    await tester.pumpWidget(const SizedBox());
    await _present(
      tester,
      theme: theme,
      style: GlassSheetStyle(
        backgroundBuilder: (context, details) => GlassSheetBackground(
          details: details,
          style: const GlassSheetStyle(backgroundColor: ownFill),
        ),
        dragHandleBuilder: (context, details) => GlassSheetDragHandle(
          details: details,
          style: const GlassSheetStyle(dragHandleColor: ownHandle),
        ),
      ),
    );
    expect(_handles(tester), [ownHandle.toARGB32()]);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(_fills(tester), contains(ownFill.toARGB32()));
    expect(_fills(tester), isNot(contains(fill.toARGB32())));
  });

  testWidgets("a theme's builders that keep the default parts draw a sheet's "
      'own colors', (tester) async {
    const ownHandle = Color(0xFF10C040);
    const ownFill = Color(0xFFC0A010);
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      theme: GlassSheetStyle(
        backgroundColor: const Color(0xFF1040C0),
        dragHandleColor: const Color(0xFFC01040),
        backgroundBuilder: (context, details) =>
            GlassSheetBackground(details: details),
        dragHandleBuilder: (context, details) =>
            GlassSheetDragHandle(details: details),
      ),
      style: const GlassSheetStyle(
        backgroundColor: ownFill,
        dragHandleColor: ownHandle,
      ),
    );
    expect(_handles(tester), [ownHandle.toARGB32()]);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(_fills(tester), contains(ownFill.toARGB32()));
  });

  testWidgets('builders that return the default parts draw as a sheet with '
      'none', (tester) async {
    Future<(int, List<int>, Rect, List<int>)> drawn(
      GlassSheetStyle? style,
    ) async {
      await tester.pumpWidget(const SizedBox());
      await _present(tester, style: style);
      final medium = (
        _surfaces(tester),
        _handles(tester),
        tester.getRect(
          find
              .descendant(
                of: find.bySemanticsLabel('Sheet grabber'),
                matching: find.byType(DecoratedBox),
              )
              .first,
        ),
      );
      sheetOf(tester).animateTo(GlassSheetDetent.large);
      await tester.settleMotion();
      return (medium.$1, medium.$2, medium.$3, _fills(tester));
    }

    GlassTestWindows.iPhone.apply(tester);
    final none = await drawn(null);
    expect(none.$1, 1);
    expect(none.$2, hasLength(1));
    expect(none.$4, contains(_white.toARGB32()));
    final kept = await drawn(
      GlassSheetStyle(
        backgroundBuilder: (context, details) =>
            GlassSheetBackground(details: details),
        dragHandleBuilder: (context, details) =>
            GlassSheetDragHandle(details: details),
      ),
    );
    expect(kept.$1, none.$1);
    expect(kept.$2, none.$2);
    expect(kept.$3, none.$3);
    expect(kept.$4, none.$4);
  });

  testWidgets('the default background follows any frame and fill it is '
      'handed, as an app that builds its own sheet hands them', (
    tester,
  ) async {
    const color = Color(0xFF123456);
    final frame = ValueNotifier(const GlassFrame());
    final fill = ValueNotifier<double>(0);
    addTearDown(frame.dispose);
    addTearDown(fill.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, child) => GlassTestScope(
          child: GlassSheetBackground(
            details: GlassSheetBackgroundDetails(
              frame: frame,
              fill: fill,
              stance: const EdgeAttachedSheetStance(),
              style: const GlassSheetStyle(),
            ),
            style: const GlassSheetStyle(backgroundColor: color),
          ),
        ),
      ),
    );
    expect(_surfaces(tester), 1);
    expect(_fills(tester), isNot(contains(color.toARGB32())));
    fill.value = 0.5;
    await tester.pump();
    expect(_surfaces(tester), 1);
    expect(_fills(tester), [color.toARGB32()]);
    fill.value = 1;
    await tester.pump();
    expect(_surfaces(tester), 0);
    expect(_fills(tester), [color.toARGB32()]);
  });
}
