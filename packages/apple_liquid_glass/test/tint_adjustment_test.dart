import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _source = Key('source');
const _blue = Color(0xFF0088FF);

Widget _app({required void Function(BuildContext context) onPresent}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, child) => GlassTestScope(child: child!),
      home: Column(
        children: [
          const _Tinted('page'),
          Builder(
            builder: (context) => GestureDetector(
              key: _source,
              behavior: HitTestBehavior.opaque,
              onTap: () => onPresent(context),
              child: const SizedBox(width: 120, height: 48),
            ),
          ),
        ],
      ),
    );

class const _Tinted(final String label) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text(label, style: TextStyle(color: GlassTheme.tintOf(context)));
}

Color _tintOf(WidgetTester tester, String label) =>
    tester.renderObject<RenderParagraph>(find.text(label)).text.style!.color!;

void _tablet(WidgetTester tester) {
  tester.view.physicalSize = const Size(1024, 768) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('a sheet shown from a popover keeps its accent while the page '
      'under the popover turns grey', (tester) async {
    _tablet(tester);
    await tester.pumpWidget(
      _app(
        onPresent: (context) => unawaited(
          showGlassPopover<void>(
            context: context,
            anchor: GlassAnchor.context(context),
            builder: (context) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(
                showGlassSheet<void>(
                  context: context,
                  builder: (context) => const _Tinted('sheet'),
                ),
              ),
              child: const SizedBox(
                width: 200,
                height: 60,
                child: _Tinted('popover'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(_tintOf(tester, 'page'), isSameColorAs(_blue));
    await tester.tap(find.byKey(_source));
    await tester.settleMotion();
    expect(_tintOf(tester, 'popover'), isSameColorAs(_blue));
    expect(_tintOf(tester, 'page'), isNot(isSameColorAs(_blue)));

    await tester.tap(find.text('popover'));
    await tester.settleMotion();
    expect(_tintOf(tester, 'sheet'), isSameColorAs(_blue));
  });

  testWidgets('a GlassTintAdjustment sets its subtree, and does not reach '
      'what is presented from it', (tester) async {
    _tablet(tester);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => GlassTestScope(child: child!),
        home: GlassTintAdjustment(
          mode: GlassTintAdjustmentMode.dimmed,
          child: Column(
            children: [
              const _Tinted('page'),
              Builder(
                builder: (context) => GestureDetector(
                  key: _source,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => unawaited(
                    showGlassSheet<void>(
                      context: context,
                      builder: (context) => const _Tinted('sheet'),
                    ),
                  ),
                  child: const SizedBox(width: 120, height: 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(
      _tintOf(tester, 'page'),
      isSameColorAs(GlassTintAdjustment.dim(_blue)),
    );
    await tester.tap(find.byKey(_source));
    await tester.settleMotion();
    expect(_tintOf(tester, 'sheet'), isSameColorAs(_blue));
  });

  testWidgets("an app's own presentation dims what lies under it past half "
      'its way in, and a normal subtree stays as it is', (tester) async {
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Column(
            children: [
              const _Tinted('page'),
              const GlassTintAdjustment(
                mode: GlassTintAdjustmentMode.normal,
                child: _Tinted('kept'),
              ),
              GlassPresentationBoundary(
                level: null,
                child: GlassTintDimming(
                  progress: progress,
                  child: const _Tinted('own'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(_tintOf(tester, 'page'), isSameColorAs(_blue));
    progress.value = 0.4;
    await tester.pump();
    expect(_tintOf(tester, 'page'), isSameColorAs(_blue));
    progress.value = 0.6;
    await tester.pump();
    expect(
      _tintOf(tester, 'page'),
      isSameColorAs(GlassTintAdjustment.dim(_blue)),
    );
    expect(_tintOf(tester, 'kept'), isSameColorAs(_blue));
    expect(_tintOf(tester, 'own'), isSameColorAs(_blue));
    progress.value = 0;
    await tester.pump();
    expect(_tintOf(tester, 'page'), isSameColorAs(_blue));
  });

  testWidgets('a dimming follows the progress it is given now, and leaving '
      'it undims', (tester) async {
    final first = ValueNotifier<double>(1);
    final second = ValueNotifier<double>(0);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    Widget app(ValueListenable<double>? progress) => Directionality(
      textDirection: TextDirection.ltr,
      child: GlassTestScope(
        child: Column(
          children: [
            const _Tinted('page'),
            GlassPresentationBoundary(
              level: null,
              child: progress == null
                  ? const _Tinted('own')
                  : GlassTintDimming(
                      progress: progress,
                      child: const _Tinted('own'),
                    ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(app(first));
    await tester.pump();
    expect(
      _tintOf(tester, 'page'),
      isSameColorAs(GlassTintAdjustment.dim(_blue)),
    );
    await tester.pumpWidget(app(second));
    await tester.pump();
    expect(_tintOf(tester, 'page'), isSameColorAs(_blue));
    second.value = 1;
    await tester.pump();
    expect(
      _tintOf(tester, 'page'),
      isSameColorAs(GlassTintAdjustment.dim(_blue)),
    );
    await tester.pumpWidget(app(null));
    await tester.pump();
    expect(_tintOf(tester, 'page'), isSameColorAs(_blue));
  });

  test('the dim is the grey of the luminance at 0.8 of the alpha', () {
    final grey = GlassTintAdjustment.dim(_blue.withValues(alpha: 0.5));
    expect(grey.a, moreOrLessEquals(0.4));
    expect([grey.r, grey.g], everyElement(moreOrLessEquals(grey.b)));
    expect(grey.r, moreOrLessEquals(0.53, epsilon: 0.01));
  });

  testWidgets("colorsOf gives the scheme's colors over the native ones, "
      'resolved for the traits', (tester) async {
    late GlassResolvedColorScheme colors;
    await tester.pumpWidget(
      GlassTheme(
        data: const GlassThemeData(
          colorScheme: GlassColorScheme(
            label: GlassDynamicColor.withBrightness(
              color: Color(0xFF000011),
              darkColor: Color(0xFF000022),
            ),
          ),
        ),
        child: GlassTraitsOverride(
          data: const GlassTraitsOverrideData(brightness: Brightness.dark),
          child: Builder(
            builder: (context) {
              colors = GlassTheme.colorsOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(colors.label, isSameColorAs(const Color(0xFF000022)));
    expect(
      [colors.secondaryLabel, colors.tertiaryLabel, colors.quaternaryLabel],
      [
        isSameColorAs(GlassColors.secondaryLabel.darkColor),
        isSameColorAs(GlassColors.tertiaryLabel.darkColor),
        isSameColorAs(GlassColors.quaternaryLabel.darkColor),
      ],
    );
  });
}
