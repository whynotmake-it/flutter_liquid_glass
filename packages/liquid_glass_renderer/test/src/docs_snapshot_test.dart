import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snaptest/snaptest.dart';

import 'shared.dart';

void main() {
  _docsSnapshot(
    testName: 'renderer showcase',
    snapshotName: 'renderer-showcase',
    size: const Size(1200, 540),
    child: const _Hero(),
  );
  _docsSnapshot(
    testName: 'renderer optics',
    snapshotName: 'renderer-optics',
    size: const Size(1000, 500),
    child: const _Optics(),
  );
  _docsSnapshot(
    testName: 'renderer blended geometry',
    snapshotName: 'renderer-blending',
    size: const Size(1000, 500),
    child: const _Blending(),
  );
  _docsSnapshot(
    testName: 'renderer fallback',
    snapshotName: 'renderer-fallback',
    size: const Size(1000, 500),
    child: const _Fallback(),
  );
}

void _docsSnapshot({
  required String testName,
  required String snapshotName,
  required Size size,
  required Widget child,
}) {
  final snapshotKey = ValueKey(snapshotName);
  snapTest(
    testName,
    (tester) async {
      final previousDisableShadows = debugDisableShadows;
      debugDisableShadows = false;

      tester.view
        ..physicalSize = size * 2
        ..devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: RepaintBoundary(
              key: snapshotKey,
              child: SizedBox.fromSize(
                size: size * 2,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Transform.scale(
                    scale: 2,
                    alignment: Alignment.topLeft,
                    child: SizedBox.fromSize(size: size, child: child),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await snap(name: snapshotName, from: find.byKey(snapshotKey));
      debugDisableShadows = previousDisableShadows;
    },
    settings: const SnaptestSettings(
      blockText: false,
      renderShadows: true,
      pathPrefix: '.snaptest/docs/',
    ),
    skip: skipGoldenTests,
  );
}

const _clearGlass = GlassOptics.ios27Regular(
  blur: 0,
);
const _softGlass = GlassOptics.ios27Regular(
  blur: 8,
);
const _exampleShadow = ShapeShadow(
  color: Color.from(alpha: 0.03, red: 0, green: 0, blue: 0),
  offset: Offset(0, 6),
  blurRadius: 12,
  spreadRadius: -1,
);

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => const _LoupeGrid(
    child: Center(
      child: RawGlassLayer(
        settings: _clearGlass,
        child: RawGlass(
          shadows: [_exampleShadow],
          shape: LiquidRoundedSuperellipse(radius: 82),
          child: SizedBox(width: 680, height: 164),
        ),
      ),
    ),
  );
}

class _Optics extends StatelessWidget {
  const _Optics();

  @override
  Widget build(BuildContext context) => const _LoupeGrid(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RawGlassLayer(
          settings: _clearGlass,
          child: RawGlass(
            shadows: [_exampleShadow],
            shape: LiquidRoundedSuperellipse(radius: 58),
            child: SizedBox(width: 310, height: 180),
          ),
        ),
        SizedBox(width: 72),
        RawGlassLayer(
          settings: _softGlass,
          child: RawGlass(
            shadows: [_exampleShadow],
            shape: LiquidRoundedSuperellipse(radius: 58),
            child: SizedBox(width: 310, height: 180),
          ),
        ),
      ],
    ),
  );
}

class _Blending extends StatelessWidget {
  const _Blending();

  @override
  Widget build(BuildContext context) => const _LoupeGrid(
    child: Center(
      child: SizedBox(
        width: 560,
        height: 260,
        child: RawGlassLayer(
          settings: _clearGlass,
          child: LiquidGlassBlendGroup(
            blend: 42,
            child: Stack(
              children: [
                Positioned(
                  left: 42,
                  top: 18,
                  child: RawGlass(
                    shadows: [_exampleShadow],
                    shape: LiquidOval(),
                    child: SizedBox.square(dimension: 190),
                  ),
                ),
                Positioned(
                  right: 36,
                  bottom: 18,
                  child: RawGlass(
                    shadows: [_exampleShadow],
                    shape: LiquidRoundedSuperellipse(radius: 64),
                    child: SizedBox(width: 350, height: 156),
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

class _Fallback extends StatelessWidget {
  const _Fallback();

  @override
  Widget build(BuildContext context) => const _LoupeGrid(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RawGlassLayer(
          settings: _softGlass,
          child: RawGlass(
            shadows: [_exampleShadow],
            shape: LiquidRoundedSuperellipse(radius: 58),
            child: SizedBox(width: 310, height: 180),
          ),
        ),
        SizedBox(width: 72),
        RawGlassLayer(
          fake: true,
          settings: _softGlass,
          defaultAppearance: GlassAppearance(
            colorModel: GlassColorModel.direct(
              brightness: Brightness.light,
            ),
          ),
          child: RawGlass(
            shadows: [_exampleShadow],
            shape: LiquidRoundedSuperellipse(radius: 58),
            child: SizedBox(width: 310, height: 180),
          ),
        ),
      ],
    ),
  );
}

class _LoupeGrid extends StatelessWidget {
  const _LoupeGrid({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFCEC5B4), Color(0xFFF2F0EA)],
            ),
          ),
          child: GridPaper(
            color: const Color(0xFF0F0B0A).withValues(alpha: .2),
          ),
        ),
      ),
      child,
    ],
  );
}
