import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class const _Plants({final bool editing = false, final bool empty = false})
    extends StatefulWidget {
  @override
  State<_Plants> createState() => _PlantsState();
}

class _PlantsState() extends State<_Plants> {
  final selection = GlassListSelectionController<String>({'Fern', 'Fig'});
  final List<Set<String>> built = [];
  final List<String> log = [];

  @override
  void dispose() {
    selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(child: child!),
    home: GlassListContextMenu<String>(
      menuBuilder: (context, values) {
        built.add(values);
        if (widget.empty) return const [];
        return [
          GlassMenuItem(
            title: 'Water ${values.length}',
            onPressed: () => log.add('water ${values.join(',')}'),
          ),
        ];
      },
      onPrimaryAction: (values) => log.add('open ${values.join(',')}'),
      child: GlassListEditing(
        editing: widget.editing,
        selection: selection,
        child: Align(
          alignment: Alignment.topCenter,
          child: GlassListSection(
            children: [
              for (final name in ['Fern', 'Fig', 'Jade'])
                GlassListRow(title: Text(name), id: name),
              GlassListRow(
                title: const Text('Lily'),
                id: 'Lily',
                onPressed: () => log.add('pressed Lily'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _hold(WidgetTester tester, String name) async {
  final finger = await tester.startGesture(tester.getCenter(find.text(name)));
  await tester.pumpMotionFrames(60);
  await finger.up();
  await tester.settleMotion();
}

void main() {
  testWidgets('a held row out of editing opens a menu over its own value', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(const _Plants());
    await _hold(tester, 'Fig');
    expect(find.text('Water 1'), findsOneWidget);
    await tester.tap(find.text('Water 1'));
    await tester.settleMotion();
    expect(tester.state<_PlantsState>(find.byType(_Plants)).log, [
      'water Fig',
    ]);
  });

  testWidgets('in editing a held row of the selection acts on all of it, '
      'one outside it on itself', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(const _Plants(editing: true));
    await _hold(tester, 'Fern');
    expect(find.text('Water 2'), findsOneWidget);
    await tester.tap(find.text('Water 2'));
    await tester.settleMotion();
    final state = tester.state<_PlantsState>(find.byType(_Plants));
    expect(state.log, ['water Fern,Fig']);
    await _hold(tester, 'Jade');
    expect(find.text('Water 1'), findsOneWidget);
    await tester.tap(find.text('Water 1'));
    await tester.settleMotion();
    expect(state.log, ['water Fern,Fig', 'water Jade']);
  });

  testWidgets('a tap runs the primary action on a row without its own '
      'press, out of editing; in editing it selects', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(const _Plants());
    final state = tester.state<_PlantsState>(find.byType(_Plants));
    await tester.tap(find.text('Jade'));
    await tester.settleMotion();
    await tester.tap(find.text('Lily'));
    await tester.settleMotion();
    expect(state.log, ['open Jade', 'pressed Lily']);
    await tester.pumpWidget(const _Plants(editing: true));
    await tester.tap(find.text('Jade'));
    await tester.settleMotion();
    expect(state.log, ['open Jade', 'pressed Lily']);
    expect(state.selection.value, {'Fern', 'Fig', 'Jade'});
  });

  testWidgets('no entries, no menu', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(const _Plants(empty: true));
    await _hold(tester, 'Fig');
    expect(find.textContaining('Water'), findsNothing);
    expect(
      tester.state<_PlantsState>(find.byType(_Plants)).built,
      anyElement(equals({'Fig'})),
    );
  });
}
