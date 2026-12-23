import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

// Shows a sheet from the home page and returns its content's context.
Future<BuildContext> _lower(
  WidgetTester tester, {
  List<GlassSheetDetent> detents = const [GlassSheetDetent.large],
  bool reduceMotion = false,
  WidgetBuilder? builder,
}) async {
  late BuildContext lower;
  await presentSheet(
    tester,
    (context) => showGlassSheet<void>(
      context: context,
      detents: detents,
      builder: (context) {
        lower = context;
        return builder?.call(context) ?? sheetContent(context);
      },
    ),
    traits: GlassTraitsOverrideData(reduceMotion: reduceMotion),
  );
  return lower;
}

RenderObject _box(WidgetTester tester, Finder content) {
  var node = tester.renderObject(content);
  while (node.runtimeType.toString() != '_RenderSheetBox') {
    node = node.parent!;
  }
  return node;
}

PaintPattern _covers(double alpha) => paints
  ..something((method, arguments) {
    if (method != #drawRect) return false;
    final color = (arguments[1] as Paint).color;
    return color.r == 0 && (color.a - alpha).abs() < 1e-6;
  });

// An app's own presentation that rides one progress in.
final class _Lift() extends PresentedProgress {
  this : super(openAnimation: Spring.snappy);
}

// What an app's docked presentation publishes to the host it stacks on.
final class _AppPresence(final _Lift motion, [final double deep = 0])
    implements GlassStackedPresence {
  late final MotionSelection<Object?> _moved = motion.select(
    (m) => (m.progress, m.presence),
  );

  @override
  double get entry => motion.progress.clamp(0.0, 1.0);

  @override
  double get dock => 1;

  @override
  double get recede => entry * dock;

  @override
  double get dimming => entry;

  @override
  PresenceStatus get presence => motion.presence;

  @override
  double get stackedDimming => deep;

  @override
  void addListener(VoidCallback listener) => _moved.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _moved.removeListener(listener);
}

// An app's host: records the dimming of what stacks on it.
final class _AppHost([final double docked = 0]) implements GlassStackHost {
  @override
  double get dock => docked;

  GlassStackedPresence? stacked;
  final List<double> dimmings = [];

  void _heard() => dimmings.add(stacked!.dimming);

  @override
  void stack(GlassStackedPresence presence) {
    stacked?.removeListener(_heard);
    stacked = presence..addListener(_heard);
  }

  @override
  void unstack(GlassStackedPresence presence) {
    if (!identical(presence, stacked)) return;
    presence.removeListener(_heard);
    stacked = null;
  }
}

class const _AppLayer({
  required final _Lift motion,
  required final GlassStackHost? on,
  required final WidgetBuilder builder,
  final double deep = 0,
  final GlassStackHost? host,
  final GlassInterfaceLevel? level = GlassInterfaceLevel.elevated,
}) extends StatefulWidget {
  @override
  State<_AppLayer> createState() => _AppLayerState();
}

class _AppLayerState() extends State<_AppLayer> {
  late final _AppPresence _presence = _AppPresence(widget.motion, widget.deep);

  @override
  void initState() {
    super.initState();
    widget.on?.stack(_presence);
  }

  @override
  void dispose() {
    widget.on?.unstack(_presence);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPresentationBoundary(
    level: widget.level,
    stackHost: widget.host,
    child: Builder(builder: widget.builder),
  );
}

// Shows an app's own presentation from [from]; it stacks on the host there
// when [stacks].
void _showApp(
  BuildContext from, {
  bool stacks = true,
  double deep = 0,
  GlassStackHost? host,
  GlassInterfaceLevel? level = GlassInterfaceLevel.elevated,
  WidgetBuilder? builder,
}) {
  final on = stacks ? GlassPresentationBoundary.maybeStackHostOf(from) : null;
  unawaited(
    showPresentation<void>(
      from,
      PresentationRoute(
        presentation: Presentation<void, _Lift>(
          motion: (_) => _Lift(),
          builder: (context, motion) => _AppLayer(
            motion: motion,
            on: on,
            deep: deep,
            host: host,
            level: level,
            builder:
                builder ??
                (context) => const SizedBox(
                  key: Key('app'),
                  width: 100,
                  height: 100,
                ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a medium sheet over a medium one hides it once it lands, and '
      'shows it again in the first frame it leaves', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final lower = await _lower(
      tester,
      detents: const [GlassSheetDetent.medium],
    );
    expect(_box(tester, find.byKey(sheetContentKey)), isNot(paintsNothing));
    unawaited(
      showGlassSheet<void>(
        context: lower,
        detents: const [GlassSheetDetent.medium],
        builder: (context) => const SizedBox.expand(key: Key('upper')),
      ),
    );
    await tester.settleMotion();
    expect(_box(tester, find.byKey(sheetContentKey)), paintsNothing);

    Navigator.of(lower).pop();
    await tester.pump(glassPumpStep);
    expect(_box(tester, find.byKey(sheetContentKey)), isNot(paintsNothing));
  });

  testWidgets('under Reduce Motion a docked sheet keeps its place while a '
      'sheet stacks on it, and still takes the cover', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final lower = await _lower(tester, reduceMotion: true);
    unawaited(
      showGlassSheet<void>(
        context: lower,
        builder: (context) => const SizedBox.expand(key: Key('upper')),
      ),
    );
    for (var i = 0; i < 90; i++) {
      await tester.pump(glassPumpStep);
      final sheet = sheetRect(tester);
      expect(sheet.width, moreOrLessEquals(402, epsilon: 1e-6), reason: '$i');
      expect(sheet.top, moreOrLessEquals(62, epsilon: 1e-6), reason: '$i');
    }
    expect(_box(tester, find.byKey(sheetContentKey)), _covers(0.12));
  });

  testWidgets("an app's own presentation that stacks its presence on a "
      'docked sheet presses it back and covers it as a sheet does', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final lower = await _lower(tester);
    _showApp(lower);
    await tester.settleMotion();
    expect(find.byKey(const Key('app')), findsOneWidget);
    expect(sheetRect(tester).width, moreOrLessEquals(402 - 32, epsilon: 0.5));
    expect(_box(tester, find.byKey(sheetContentKey)), _covers(0.12));

    Navigator.of(lower).pop();
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402, epsilon: 0.5));
    expect(_box(tester, find.byKey(sheetContentKey)), isNot(_covers(0.12)));
  });

  testWidgets("what is stacked on an app's presentation deepens the cover of "
      'the sheet below it to 0.16', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final lower = await _lower(tester);
    _showApp(lower, deep: 1);
    await tester.settleMotion();
    expect(_box(tester, find.byKey(sheetContentKey)), _covers(0.16));
  });

  testWidgets("a sheet shown from inside an app's host docked at 1 rests a "
      'band below the window top; at 0 it rests at the top', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    for (final (dock, top) in const [(1.0, 72.0), (0.0, 62.0)]) {
      await tester.pumpWidget(const SizedBox());
      late BuildContext inside;
      await presentSheet(
        tester,
        (context) => _showApp(
          context,
          stacks: false,
          host: _AppHost(dock),
          builder: (context) {
            inside = context;
            return const SizedBox(key: Key('app'), width: 100, height: 100);
          },
        ),
      );
      unawaited(
        showGlassSheet<void>(
          context: inside,
          builder: (context) => const SizedBox.expand(key: sheetContentKey),
        ),
      );
      await tester.settleMotion();
      expect(sheetRect(tester).top, moreOrLessEquals(top, epsilon: 0.5));
    }
  });

  testWidgets("a sheet shown from inside an app's host adds no page dim; the "
      'host hears its dimming come in', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final host = _AppHost();
    late BuildContext inside;
    await presentSheet(
      tester,
      (context) => _showApp(
        context,
        stacks: false,
        host: host,
        builder: (context) {
          inside = context;
          return const SizedBox(key: Key('app'), width: 100, height: 100);
        },
      ),
    );
    expect(pageDims, findsNothing);
    unawaited(
      showGlassSheet<void>(
        context: inside,
        builder: (context) => const SizedBox.expand(key: sheetContentKey),
      ),
    );
    await tester.settleMotion();
    expect(pageDims, findsNothing, reason: 'the host covers instead');
    expect(host.stacked, isNotNull);
    expect(host.dimmings.first, lessThan(0.5));
    expect(host.dimmings.last, moreOrLessEquals(1, epsilon: 1e-3));

    Navigator.of(inside).pop();
    await tester.settleMotion();
    expect(host.stacked, isNull);
  });

  testWidgets("an app's presentation shown from a form sheet's card leaves "
      'the card drawn and uncovered (declared: no dim under it)', (
    tester,
  ) async {
    GlassTestWindows.iPadPro11.apply(tester);
    late BuildContext card;
    await presentSheet(
      tester,
      (context) => showGlassSheet<void>(
        context: context,
        sizing: GlassSheetSizing.form,
        builder: (context) {
          card = context;
          return const SizedBox.expand(key: sheetContentKey);
        },
      ),
    );
    _showApp(card);
    await tester.settleMotion();
    expect(find.byKey(const Key('app')), findsOneWidget);
    expect(
      tester.layers.whereType<ClipRSuperellipseLayer>().where(
        (layer) => layer.clipRSuperellipse!.width == 580,
      ),
      hasLength(1),
      reason: 'the card still paints under the presentation',
    );
    expect(_box(tester, find.byKey(sheetContentKey)), isNot(_covers(0.12)));
  });

  testWidgets('a sheet shown from a menu open in a docked sheet stacks on '
      'that sheet', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext row;
    await _lower(
      tester,
      builder: (context) => SizedBox.expand(
        key: sheetContentKey,
        child: Align(
          alignment: Alignment.topCenter,
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuWidget(
                height: 44,
                builder: (context) {
                  row = context;
                  return const SizedBox(height: 44, child: Text('row'));
                },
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
    await tester.tap(find.text('More'));
    await tester.settleMotion();
    unawaited(
      showGlassSheet<void>(
        context: row,
        builder: (context) => const SizedBox.expand(key: Key('upper')),
      ),
    );
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402 - 32, epsilon: 0.5));
  });

  testWidgets("a presentation of the app's that keeps the level of where it "
      'was shown keeps its stack too: a sheet shown from inside it stacks on '
      'the sheet below', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final lower = await _lower(tester);
    late BuildContext inside;
    _showApp(
      lower,
      stacks: false,
      level: null,
      builder: (context) {
        inside = context;
        return const SizedBox(key: Key('app'), width: 100, height: 100);
      },
    );
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402, epsilon: 0.5));
    unawaited(
      showGlassSheet<void>(
        context: inside,
        builder: (context) => const SizedBox.expand(key: Key('upper')),
      ),
    );
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402 - 32, epsilon: 0.5));
    expect(pageDims, findsOneWidget, reason: 'the stacked sheet adds no dim');
  });

  testWidgets('a tint adjustment in a sheet keeps its stack: a sheet shown '
      'from inside it stacks on that sheet', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext inside;
    await _lower(
      tester,
      builder: (context) => SizedBox.expand(
        key: sheetContentKey,
        child: GlassTintAdjustment(
          mode: GlassTintAdjustmentMode.normal,
          child: Builder(
            builder: (context) {
              inside = context;
              return const Text('tinted');
            },
          ),
        ),
      ),
    );
    unawaited(
      showGlassSheet<void>(
        context: inside,
        builder: (context) => const SizedBox.expand(key: Key('upper')),
      ),
    );
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402 - 32, epsilon: 0.5));
  });

  testWidgets('a sheet shown from a full screen stacks on nothing and dims '
      'the page as a first sheet', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final lower = await _lower(tester);
    late BuildContext inside;
    unawaited(
      showGlassFullScreen<void>(
        context: lower,
        builder: (context) {
          inside = context;
          return const SizedBox.expand(key: Key('full'));
        },
      ),
    );
    await tester.settleMotion();
    final before = pageDims.evaluate().length;
    unawaited(
      showGlassSheet<void>(
        context: inside,
        builder: (context) => const SizedBox.expand(key: Key('upper')),
      ),
    );
    await tester.settleMotion();
    expect(pageDims.evaluate().length, before + 1);
  });
}
