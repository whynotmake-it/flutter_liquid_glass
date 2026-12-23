import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/rendering/ancestor_clip.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';

int _asked = 0;

class _CountedClip extends SingleChildRenderObjectWidget {
  const _CountedClip({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCountedClip();
}

class _RenderCountedClip extends RenderProxyBox {
  @override
  Rect describeApproximatePaintClip(RenderObject child) {
    _asked++;
    return Offset.zero & size;
  }
}

const _a = Key('a');
const _b = Key('b');

Widget _leaf(Key key, Offset at) => Positioned(
  left: at.dx,
  top: at.dy,
  child: SizedBox(key: key, width: 40, height: 30),
);

final _leaves = Stack(
  children: [
    _leaf(_a, const Offset(10, 20)),
    _leaf(_b, const Offset(70, 50)),
  ],
);

Widget _clip(Rect rect, {required Widget child}) => Stack(
  children: [
    Positioned.fromRect(
      rect: rect,
      child: ClipRect(child: child),
    ),
  ],
);

Widget _moved(Offset by, {required Widget child}) =>
    Transform.translate(offset: by, child: child);

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    Directionality(textDirection: TextDirection.ltr, child: child),
  );

  List<Rect?> clipsOfLeaves(WidgetTester tester, {required bool inFrame}) {
    FrameAncestors.current = inFrame ? FrameAncestors() : null;
    try {
      return [
        for (final key in [_a, _b])
          localPaintClipAbove(tester.renderObject(find.byKey(key))),
      ];
    } finally {
      FrameAncestors.current = null;
    }
  }

  final scenes = <String, (Widget, Matcher)>{
    'nested clips and moves': (
      _clip(
        const Rect.fromLTWH(30, 40, 300, 200),
        child: _moved(
          const Offset(7, -9),
          child: RepaintBoundary(
            child: _clip(
              const Rect.fromLTWH(5, 60, 120, 400),
              child: RepaintBoundary(
                child: Transform.scale(scale: 0.5, child: _leaves),
              ),
            ),
          ),
        ),
      ),
      everyElement(isNotNull),
    ),
    'a turn below the boundary': (
      _clip(
        const Rect.fromLTWH(30, 40, 300, 200),
        child: RepaintBoundary(
          child: Transform.rotate(angle: 0.4, child: _leaves),
        ),
      ),
      everyElement(isNull),
    ),
    'a turn above the boundary that one below it undoes': (
      _clip(
        const Rect.fromLTWH(30, 40, 300, 200),
        child: Transform.rotate(
          angle: pi / 6,
          child: RepaintBoundary(
            child: Transform.rotate(angle: -pi / 6, child: _leaves),
          ),
        ),
      ),
      everyElement(isNotNull),
    ),
  };

  for (final MapEntry(key: name, value: (scene, matches)) in scenes.entries) {
    testWidgets('a frame finds the clips a walk to the root finds: $name', (
      tester,
    ) async {
      await pump(tester, scene);
      final alone = clipsOfLeaves(tester, inFrame: false);
      expect(alone, matches);
      final inFrame = clipsOfLeaves(tester, inFrame: true);
      for (final (index, clip) in alone.indexed) {
        expect(
          inFrame[index],
          clip == null ? isNull : rectMoreOrLessEquals(clip),
        );
      }
    });
  }

  testWidgets('what clips that miss each other hold stays hidden under a '
      'repaint boundary', (tester) async {
    await pump(
      tester,
      _clip(
        const Rect.fromLTWH(0, 0, 100, 100),
        child: _moved(
          const Offset(200, 0),
          child: ClipRect(
            child: RepaintBoundary(
              child: _moved(const Offset(3, 4), child: _leaves),
            ),
          ),
        ),
      ),
    );
    final hidden = isA<Rect>().having((clip) => clip.isEmpty, 'isEmpty', true);
    expect(clipsOfLeaves(tester, inFrame: false), everyElement(hidden));
    expect(clipsOfLeaves(tester, inFrame: true), everyElement(hidden));
  });

  testWidgets('what clips above a repaint boundary is worked out once a frame '
      'for all it holds', (tester) async {
    await pump(
      tester,
      _CountedClip(child: RepaintBoundary(child: _leaves)),
    );
    _asked = 0;
    clipsOfLeaves(tester, inFrame: true);
    expect(_asked, 1);
    clipsOfLeaves(tester, inFrame: false);
    expect(_asked, 3);
  });
}
