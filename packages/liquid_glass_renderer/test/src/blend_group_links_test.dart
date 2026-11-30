import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/raw_shape_frame.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_blend_group.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

class _Link extends GlassGroupLink {
  bool get listened => hasListeners;
}

void main() {
  test('a group follows its link only while it is attached', () {
    final link = _Link();
    addTearDown(link.dispose);
    final group = RenderLiquidGlassBlendGroup(
      renderLink: null,
      devicePixelRatio: 1,
      link: link,
      blend: 10,
    );
    expect(link.onMembershipChanged, isNull);
    group.attach(PipelineOwner());
    expect(link.onMembershipChanged, isNotNull);
    expect(link.listened, isTrue);
    group
      ..detach()
      ..dispose();
    expect(link.onMembershipChanged, isNull);
    expect(link.listened, isFalse);
  });

  testWidgets('a group moved to another layer registers on that layer', (
    tester,
  ) async {
    final group = GlobalKey();
    Widget tree({required int on}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          for (final i in [0, 1])
            Expanded(
              child: RawGlassLayer(
                key: ValueKey('layer $i'),
                child: i == on
                    ? LiquidGlassBlendGroup(
                        key: group,
                        child: const RawGlass(
                          shape: LiquidOval(),
                          child: SizedBox(width: 40, height: 40),
                        ),
                      )
                    : const SizedBox(),
              ),
            ),
        ],
      ),
    );
    await tester.pumpWidget(tree(on: 0));
    await tester.pumpWidget(tree(on: 1));
    final render = group.currentContext!.findRenderObject()!;
    final blend = render is RenderLiquidGlassBlendGroup
        ? render
        : _below<RenderLiquidGlassBlendGroup>(render);
    expect(blend.renderLink, same(_above<LiquidGlassRenderObject>(blend).link));
  });

  testWidgets('a glowing glass in a group moved to another layer glows on '
      'that layer and leaves the first', (tester) async {
    final group = GlobalKey();
    final frame = ValueNotifier(
      const RawShapeFrame(
        shape: LiquidOval(),
        glow: LiquidGlassGlow(sigma: 8, gain: 0.5),
      ),
    );
    addTearDown(frame.dispose);
    Widget tree({required int on}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          for (final i in [0, 1])
            Expanded(
              child: RawGlassLayer(
                key: ValueKey('layer $i'),
                child: i == on
                    ? LiquidGlassBlendGroup(
                        key: group,
                        child: RawGlass.live(
                          frame: frame,
                          child: const SizedBox(width: 40, height: 40),
                        ),
                      )
                    : const SizedBox(),
              ),
            ),
        ],
      ),
    );
    await tester.pumpWidget(tree(on: 0));
    final glass = tester.allRenderObjects.whereType<RenderLiquidGlass>().single;
    LiquidGlassRenderObject layer(int i) {
      final node = tester.renderObject(find.byKey(ValueKey('layer $i')));
      return node is LiquidGlassRenderObject
          ? node
          : _below<LiquidGlassRenderObject>(node);
    }

    expect(layer(0).link.lit, same(glass));
    await tester.pumpWidget(tree(on: 1));
    expect(layer(1).link.lit, same(glass));
    expect(layer(0).link.lit, isNull);
  });
}

T _above<T extends RenderObject>(RenderObject node) {
  for (var at = node.parent; at != null; at = at.parent) {
    if (at is T) return at;
  }
  throw StateError('No $T above $node');
}

T _below<T extends RenderObject>(RenderObject node) {
  T? found;
  void visit(RenderObject child) {
    if (found != null) return;
    if (child is T) {
      found = child;
      return;
    }
    child.visitChildren(visit);
  }

  node.visitChildren(visit);
  return found ?? (throw StateError('No $T below $node'));
}
