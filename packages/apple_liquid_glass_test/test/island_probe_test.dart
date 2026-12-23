import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/glass_failure.dart';

Widget _island(String id, {Object? union}) => GlassIsland(
  key: ValueKey(id),
  id: id,
  union: union,
  child: const SizedBox(width: 44, height: 44),
);

Widget _scoped(Widget container) => Directionality(
  textDirection: TextDirection.ltr,
  child: GlassTestScope(
    child: Align(alignment: Alignment.topLeft, child: container),
  ),
);

Widget _app(Set<String> shown, {double scale = 1}) => _scoped(
  Transform.scale(
    scale: scale,
    alignment: Alignment.topLeft,
    child: GlassContainer(
      spacing: 12,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _island('alone'),
          const SizedBox(width: 40),
          if (shown.contains('b')) _island('b', union: #pair),
          if (shown.contains('c')) _island('c', union: #pair),
          const SizedBox(width: 40),
          if (shown.contains('gone')) _island('gone'),
        ],
      ),
    ),
  ),
);

Rect _unionOf(WidgetTester tester) => tester
    .getRect(find.byKey(const ValueKey('b')))
    .expandToInclude(tester.getRect(find.byKey(const ValueKey('c'))));

void main() {
  testWidgets('a container draws an island, a union and a leaving island', (
    tester,
  ) async {
    var shown = {'b', 'c', 'gone'};
    late StateSetter set;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return _app(shown);
        },
      ),
    );
    await tester.settleMotion();

    final rest = tester.probeGlassContainer();
    expect(rest.islands.map((body) => body.id), ['alone', 'gone']);
    expect(rest.unions, hasLength(1));
    expect(rest.leaving, isEmpty);
    expect(rest.island(find.byKey(const ValueKey('b'))), isNull);
    final alone = rest.island(find.byKey(const ValueKey('alone')))!;
    expect(alone.kind, GlassContainerBodyKind.island);
    expect(alone.rect, tester.getRect(find.byKey(const ValueKey('alone'))));
    expect(alone.opacity, 1);
    expect(alone.swell, 1);
    expect(
      alone,
      GlassContainerBody(
        kind: GlassContainerBodyKind.island,
        frame: alone.frame,
        rect: alone.rect,
        id: 'alone',
      ),
    );
    expect(
      () => rest.island(find.byKey(const ValueKey('nowhere'))),
      throwsFlutterError,
    );
    expect(
      () => tester.probeGlassContainer(find.byKey(const ValueKey('nowhere'))),
      throwsFlutterError,
    );
    final union = rest.unions.single;
    expect(union.kind, GlassContainerBodyKind.union);
    expect(union.rect, _unionOf(tester));
    expect(union.opacity, 1);
    expect(rest.shownByContainer, [union]);

    set(() => shown = {'b', 'c'});
    await tester.pump();
    await tester.pump(glassPumpStep);
    final leaving = tester.probeGlassContainer().leaving;
    expect(leaving, hasLength(1));
    expect(leaving.single.kind, GlassContainerBodyKind.leaving);
    expect(leaving.single.opacity, greaterThan(0));
    expect(tester.probeGlassContainer().shownByContainer, hasLength(2));

    await tester.settleMotion();
    expect(tester.probeGlassContainer().leaving, isEmpty);
    expect(tester.probeGlassContainer().shownByContainer, hasLength(1));
  });

  testWidgets("a container's probe lists its own islands, not those of a "
      'container inside it', (tester) async {
    await tester.pumpWidget(
      _scoped(
        GlassContainer(
          key: const ValueKey('outer'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _island('own'),
              const SizedBox(width: 40),
              GlassContainer(child: _island('inner')),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final outer = tester.probeGlassContainer(
      find.byKey(const ValueKey('outer')),
    );
    expect(outer.islands.map((body) => body.id), ['own']);
    expect(
      () => outer.island(find.byKey(const ValueKey('inner'))),
      throwsA(
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          contains("is not one of the probed container's"),
        ),
      ),
    );
    expect(
      tester.probeGlassContainers().map(
        (probe) => probe.islands.map((body) => body.id).single,
      ),
      ['own', 'inner'],
    );
  });

  testWidgets('island fails on a finder of anything but the island', (
    tester,
  ) async {
    await tester.pumpWidget(_app({'b', 'c'}));
    await tester.settleMotion();
    expect(
      () => tester.probeGlassContainer().island(find.byType(Row)),
      throwsA(
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          contains('needs a finder of the GlassIsland itself'),
        ),
      ),
    );
  });

  testWidgets('probeGlassContainers fails where it finds no container', (
    tester,
  ) async {
    await tester.pumpWidget(_scoped(_island('alone')));
    expect(
      tester.probeGlassContainers,
      throwsGlassFailure('probeGlassContainers found no container'),
    );
  });

  testWidgets('bodies are where they show under a scaling ancestor', (
    tester,
  ) async {
    await tester.pumpWidget(_app({'b', 'c'}, scale: 0.5));
    await tester.settleMotion();
    final probe = tester.probeGlassContainer();
    expect(
      probe.island(find.byKey(const ValueKey('alone')))!.rect,
      const Rect.fromLTWH(0, 0, 22, 22),
    );
    expect(probe.unions.single.rect, _unionOf(tester));
  });

  test('a body shows at its scale about its center while its opacity is '
      'above 0', () {
    const rect = Rect.fromLTWH(10, 20, 100, 40);
    const body = GlassContainerBody(
      kind: GlassContainerBodyKind.island,
      frame: GlassFrame(scaleX: 1.5, scaleY: 0.5),
      rect: rect,
    );
    expect(
      body.scaledRect,
      Rect.fromCenter(center: rect.center, width: 150, height: 20),
    );
    expect(body.isShown, isTrue);
    const faded = GlassContainerBody(
      kind: GlassContainerBodyKind.leaving,
      frame: GlassFrame(opacity: 0),
      rect: rect,
    );
    expect(faded.isShown, isFalse);
    expect(faded.scaledRect, rect);
  });
}
