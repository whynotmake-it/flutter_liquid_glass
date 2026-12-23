// A glass child keeps its State whatever the glass around it does: its
// visibility going past 1 and to 0, full glass finishing loading, a pill
// sliding back into a bar with an overshooting visibility.

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  setUp(_Probe.created.clear);

  const shape = LiquidRoundedSuperellipse(radius: 20);
  const probeChild = SizedBox(width: 120, height: 44, child: _Probe());
  const visibilitySteps = <double>[0.5, 1, 1.1, 0.95, 1, 0, 1];

  Widget framed(Widget child) => Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: child),
  );

  /// One glass shape with visibility [v], set through a
  /// [LiquidGlassVisibility] above it or, [viaAppearance], unclamped in its
  /// appearance.
  Widget visibilityScene(
    double v, {
    required bool fake,
    required bool grouped,
    required bool viaAppearance,
  }) {
    final appearance = viaAppearance
        ? const GlassAppearance(
            colorModel: GlassColorModel.direct(
              brightness: Brightness.light,
            ),
          ).copyWith(visibility: v)
        : null;
    Widget glass = RawGlass(
      shape: shape,
      appearance: appearance,
      child: probeChild,
    );
    if (!viaAppearance) {
      glass = LiquidGlassVisibility(visibility: v, child: glass);
    }
    if (grouped) {
      glass = LiquidGlassBlendGroup(child: glass);
    }
    return framed(RawGlassLayer(fake: fake, child: glass));
  }

  /// Mounts [scene] at visibility 1, then steps through [visibilitySteps]
  /// and requires that no new probe State is created after the baseline.
  Future<void> driveVisibilitySequence(
    WidgetTester tester,
    Widget Function(double v) scene,
  ) async {
    await tester.pumpWidget(scene(1));
    final baseline = _Probe.created.length;
    var firstBad = -1;
    for (var i = 0; i < visibilitySteps.length; i++) {
      await tester.pumpWidget(scene(visibilitySteps[i]));
      if (firstBad < 0 && _Probe.created.length > baseline) {
        firstBad = i;
      }
    }
    expect(
      _Probe.created,
      hasLength(baseline),
      reason:
          'probe State must survive the visibility sequence; first extra '
          'State appeared at step $firstBad '
          '(visibility=${firstBad < 0 ? "-" : visibilitySteps[firstBad]}); '
          'total States ${_Probe.created.length}, baseline $baseline',
    );
  }

  for (final fake in [false, true]) {
    for (final (grouped, viaAppearance) in [
      (false, false),
      (true, false),
      (true, true),
    ]) {
      final glass =
          '${fake ? 'fake' : 'real'} glass'
          '${grouped ? ' in a blend group' : ''}';
      final visibility = viaAppearance
          ? 'the visibility of its appearance'
          : 'its visibility';
      testWidgets(
        "$glass keeps its child's state while $visibility goes past 1 and "
        'to 0',
        (tester) async {
          await driveVisibilitySequence(
            tester,
            (v) => visibilityScene(
              v,
              fake: fake,
              grouped: grouped,
              viaAppearance: viaAppearance,
            ),
          );
        },
        skip: !fake && skipProperGlassTests,
      );
    }
  }

  for (final (name, child) in [
    (
      'a glass child',
      const RawGlass(shape: shape, child: probeChild),
    ),
    ('a plain child', const _Probe()),
  ]) {
    testWidgets(
      'a glass layer keeps the state of $name when full glass finishes '
      'loading',
      (tester) async {
        debugOverrideLiquidGlassSupport(const LiquidGlassSupport.pending());
        addTearDown(() => debugOverrideLiquidGlassSupport(null));
        await tester.pumpWidget(framed(RawGlassLayer(child: child)));
        expect(_drawsFake(tester), isTrue);
        expect(_drawsReal(tester), isFalse);
        for (var frame = 0; frame < 4 && !_drawsReal(tester); frame++) {
          await tester.pump();
        }
        expect(_drawsReal(tester), isTrue, reason: 'full glass loaded');
        expect(
          _Probe.created,
          hasLength(1),
          reason: 'the swap from fake to real glass remounted the child',
        );
      },
      skip: skipProperGlassTests,
    );
  }

  for (final fake in [false, true]) {
    testWidgets(
      '${fake ? 'fake' : 'real'} glass: a pill sliding back into a bar with '
      'an overshooting visibility mounts its child once',
      (tester) async {
        await tester.pumpWidget(_CollapseScene(fake: fake, open: false));
        await tester.pumpAndSettle();
        await tester.pumpWidget(_CollapseScene(fake: fake, open: true));
        await tester.pumpAndSettle();
        _Probe.created.clear();
        await tester.pumpWidget(_CollapseScene(fake: fake, open: false));
        for (var frame = 0; frame < 50; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(_Probe.created, hasLength(1));
      },
      skip: !fake && skipProperGlassTests,
    );
  }
}

bool _drawsFake(WidgetTester tester) => tester.allRenderObjects
    .whereType<RenderConsolidatedFakeGlassLayer>()
    .isNotEmpty;

bool _drawsReal(WidgetTester tester) =>
    tester.allRenderObjects.whereType<RenderLiquidGlassLayer>().isNotEmpty;

/// Records every [State] created so tests can detect subtree remounts.
class _Probe extends StatefulWidget {
  const _Probe();

  static final List<State<StatefulWidget>> created = [];

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    _Probe.created.add(this);
  }

  @override
  Widget build(BuildContext context) => const Text('probe');
}

const _toolbarAppearance = GlassAppearance(
  colorModel: Ios27RegularLook(
    brightness: Brightness.light,
  ),
);

const _pillShadows = [
  ShapeShadow(color: Color(0x1A000000), blurRadius: 30),
];

/// A bottom bar: an expanding grouped container and a pill that slides in
/// and out through an [AnimatedSwitcher] while
/// its glass visibility follows the (overshooting) switch animation.
class _CollapseScene extends StatefulWidget {
  const _CollapseScene({required this.fake, required this.open});

  final bool fake;
  final bool open;

  @override
  State<_CollapseScene> createState() => _CollapseSceneState();
}

class _CollapseSceneState extends State<_CollapseScene> {
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 360,
          child: RawGlassLayer(
            fake: widget.fake,
            defaultAppearance: _toolbarAppearance,
            child: LiquidGlassBlendGroup(
              blend: 7,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 64),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      switchInCurve: Curves.easeOutBack,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) => SlideTransition(
                        position:
                            Tween(
                              begin: const Offset(0, 1),
                              end: Offset.zero,
                            ).animate(
                              animation,
                            ),
                        child: AnimatedBuilder(
                          animation: animation,
                          builder: (_, c) {
                            return RawGlass(
                              shape: const LiquidRoundedSuperellipse(
                                radius: 22,
                              ),
                              shadows: _pillShadows,
                              appearance: _toolbarAppearance.copyWith(
                                visibility: animation.value,
                              ),
                              child: c!,
                            );
                          },
                          child: child,
                        ),
                      ),
                      child: widget.open
                          ? const SizedBox.shrink(key: ValueKey('empty'))
                          : const KeyedSubtree(
                              key: ValueKey('pill'),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 11,
                                ),
                                child: _Probe(),
                              ),
                            ),
                    ),
                  ),
                  RawGlass(
                    shape: const LiquidRoundedSuperellipse(
                      radius: 28,
                    ),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 550),
                      curve: Curves.easeOut,
                      child: SizedBox(
                        width: 300,
                        height: widget.open ? 256 : 56,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
