import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home) => WidgetsApp(
  color: const Color(0xFF000000),
  restorationScopeId: 'app',
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassTestScope(
    child: child!,
  ),
  home: home,
);

const _sheetText = Key('filters text');

@pragma('vm:entry-point')
Route<Object?> _sheet(BuildContext context, Object? arguments) =>
    glassSheetRoute<void>(
      context: context,
      restorationId: 'filters',
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      builder: (context) => const Align(
        alignment: Alignment.topCenter,
        child: Text('Filters', key: _sheetText),
      ),
    );

@pragma('vm:entry-point')
Route<Object?> _swappable(BuildContext context, Object? arguments) =>
    glassSheetRoute<void>(
      context: context,
      restorationId: 'swappable',
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      initialDetent: GlassSheetDetent.large,
      builder: (context) => const Align(
        alignment: Alignment.topCenter,
        child: Text('Filters', key: _sheetText),
      ),
    );

const _source = Rect.fromLTWH(462, 300, 100, 44);

const _sourceArguments = [462.0, 300.0, 100.0, 44.0];

Rect _sourceOf(Object? arguments) {
  final [left, top, width, height] = (arguments! as List<Object?>)
      .cast<double>();
  return Rect.fromLTWH(left, top, width, height);
}

@pragma('vm:entry-point')
Route<Object?> _alert(BuildContext context, Object? arguments) =>
    glassAlertRoute(
      context: context,
      title: const Text('Delete the note?'),
      actions: const [GlassAlertAction.cancel(child: Text('Cancel'))],
    );

@pragma('vm:entry-point')
Route<Object?> _actionSheet(BuildContext context, Object? arguments) =>
    glassActionSheetRoute(
      context: context,
      anchor: GlassAnchor.rect(_sourceOf(arguments)),
      actions: const [GlassAlertAction(child: Text('Copy the note'))],
    );

@pragma('vm:entry-point')
Route<Object?> _popover(BuildContext context, Object? arguments) =>
    glassPopoverRoute<void>(
      context: context,
      anchor: GlassAnchor.rect(_sourceOf(arguments)),
      builder: (context) =>
          const SizedBox(width: 200, height: 100, child: Text('Note info')),
    );

@pragma('vm:entry-point')
Route<Object?> _fullScreen(BuildContext context, Object? arguments) =>
    glassFullScreenRoute<void>(
      builder: (context) => const Center(child: Text('Note cover')),
    );

void main() {
  testWidgets("a text field restores its own text and selection, as a "
      "TextField's", (tester) async {
    await tester.pumpWidget(
      _app(
        const Center(
          child: SizedBox(
            width: 300,
            child: GlassTextField(restorationId: 'name', placeholder: 'Name'),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'Fern');
    await tester.pump();
    await tester.restartAndRestore();
    expect(find.text('Fern'), findsOneWidget);
  });

  testWidgets('a search field restores its own text', (tester) async {
    await tester.pumpWidget(
      _app(
        const Center(
          child: SizedBox(
            width: 300,
            child: GlassSearchField(restorationId: 'query'),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'moss');
    await tester.pump();
    await tester.restartAndRestore();
    expect(find.text('moss'), findsOneWidget);
  });

  testWidgets("a tab scaffold restores its own selected tab", (tester) async {
    tester.view.physicalSize = const Size(402 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        GlassTabScaffold(
          restorationId: 'tabs',
          tabs: [
            for (final name in ['One', 'Two'])
              GlassTab(
                id: name,
                icon: const SizedBox.square(dimension: 24),
                label: Text(name),
                builder: (context) => Center(child: Text('Page $name')),
              ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(find.text('Page Two'), findsOneWidget);
    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(find.text('Page Two'), findsOneWidget);
    expect(find.text('Page One'), findsNothing);
  });

  testWidgets('a tab scaffold reopens its tab by its id after the app '
      'reorders its tabs, and each tab keeps what its page restores', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var order = ['One', 'Two'];
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, _) => GlassTabScaffold(
            restorationId: 'tabs',
            tabs: [
              for (final name in order)
                GlassTab(
                  id: name,
                  icon: const SizedBox.square(dimension: 24),
                  label: Text(name),
                  builder: (context) => Center(child: _Count(name)),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('One 0'));
    await tester.pump();
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two 0'));
    await tester.pump();
    await tester.tap(find.text('Two 1'));
    await tester.pump();
    order = ['Two', 'One'];
    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(find.text('Two 2'), findsOneWidget);
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(find.text('One 1'), findsOneWidget);
  });

  testWidgets('two tab scaffolds with the same tabs restore apart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(804 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Widget scaffold(String id) => Expanded(
      child: GlassTabScaffold(
        restorationId: id,
        tabs: [
          for (final name in ['One', 'Two'])
            GlassTab(
              id: name,
              icon: const SizedBox.square(dimension: 24),
              label: Text(name),
              builder: (context) => Center(child: _Count('$id $name')),
            ),
        ],
      ),
    );
    await tester.pumpWidget(
      _app(
        Row(
          textDirection: TextDirection.ltr,
          children: [scaffold('left'), scaffold('right')],
        ),
      ),
    );
    await tester.tap(find.text('left One 0'));
    await tester.pump();
    await tester.restartAndRestore();
    expect(find.text('left One 1'), findsOneWidget);
    expect(find.text('right One 0'), findsOneWidget);
  });

  testWidgets('a sheet pushed restorably comes back at the detent it rested '
      'at', (tester) async {
    tester.view.physicalSize = const Size(402 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Center(
            child: GestureDetector(
              onTap: () => Navigator.restorablePush(context, _sheet),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.settleMotion();
    final medium = tester.getTopLeft(find.byKey(_sheetText)).dy;
    GlassSheet.of(
      tester.element(find.byKey(_sheetText)),
    ).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    final large = tester.getTopLeft(find.byKey(_sheetText)).dy;
    expect(large, lessThan(medium - 100));
    await tester.restartAndRestore();
    await tester.settleMotion();
    expect(find.byKey(_sheetText), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(_sheetText)).dy, large);
    expect(
      GlassSheet.of(tester.element(find.byKey(_sheetText))).detent,
      GlassSheetDetent.large,
    );
  });

  testWidgets('a sheet whose detents the app swapped comes back with its '
      "route's detents, at the one it rested at where the route has it, "
      'else at its initial detent', (tester) async {
    tester.view.physicalSize = const Size(402 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Center(
            child: GestureDetector(
              onTap: () => Navigator.restorablePush(context, _swappable),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.settleMotion();
    GlassSheet sheet() => GlassSheet.of(tester.element(find.byKey(_sheetText)));
    const quarter = GlassSheetDetent.fraction(0.25);
    sheet().animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();
    sheet().setDetents(const [
      quarter,
      GlassSheetDetent.medium,
      GlassSheetDetent.large,
    ]);
    await tester.settleMotion();
    expect(sheet().detent, GlassSheetDetent.medium);
    await tester.restartAndRestore();
    await tester.settleMotion();
    expect(sheet().detents, const [
      GlassSheetDetent.medium,
      GlassSheetDetent.large,
    ]);
    expect(sheet().detent, GlassSheetDetent.medium);

    sheet().setDetents(const [quarter, GlassSheetDetent.large]);
    sheet().animateTo(quarter);
    await tester.settleMotion();
    expect(sheet().detent, quarter);
    await tester.restartAndRestore();
    await tester.settleMotion();
    expect(sheet().detent, GlassSheetDetent.large);
  });

  testWidgets('every presentation pushed restorably comes back after a '
      'restart, a popover at its source', (tester) async {
    tester.view.physicalSize = const Size(1024 * 2, 1366 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final (builder, arguments, text) in [
      (_alert, null, 'Delete the note?'),
      (_actionSheet, _sourceArguments, 'Copy the note'),
      (_popover, _sourceArguments, 'Note info'),
      (_fullScreen, null, 'Note cover'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Center(
              child: GestureDetector(
                onTap: () => Navigator.restorablePush(
                  context,
                  builder,
                  arguments: arguments,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.settleMotion();
      expect(find.text(text), findsOneWidget);
      final shown = tester.getRect(find.text(text));
      await tester.restartAndRestore();
      await tester.settleMotion();
      expect(find.text(text), findsOneWidget, reason: text);
      expect(tester.getRect(find.text(text)), shown, reason: text);
      if (arguments != null) {
        expect(
          (shown.center - _source.center).distance,
          lessThan(300),
          reason: text,
        );
      }
    }
  });

  testWidgets('a calendar restores the month a chevron turned it to', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(402 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassDatePicker(
            value: DateTime(2026, 10, 14),
            today: DateTime(2026, 10, 14),
            restorationId: 'calendar',
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.text('October 2026'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Next month'));
    await tester.settleMotion();
    await tester.tap(find.bySemanticsLabel('Next month'));
    await tester.settleMotion();
    expect(find.text('December 2026'), findsOneWidget);
    await tester.restartAndRestore();
    await tester.settleMotion();
    expect(find.text('December 2026'), findsOneWidget);
    semantics.dispose();
  });
}

class const _Count(final String name) extends StatefulWidget {
  @override
  State<_Count> createState() => _CountState();
}

class _CountState() extends State<_Count> with RestorationMixin {
  final _count = RestorableInt(0);

  @override
  String get restorationId => 'count';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) =>
      registerForRestoration(_count, 'value');

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _count.value++),
    child: Text('${widget.name} ${_count.value}'),
  );
}
