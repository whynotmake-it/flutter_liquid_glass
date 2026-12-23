@Tags(['composer'])
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/glass_form.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import '../plan_watch.dart';
import '../shared.dart';
import 'generated_layers.dart';

const _dpr = 2.625;
final Rect _screen = Offset.zero & (GeneratedLayers.screen / _dpr);

/// One thing a read could see: a leaf, what it draws, where and under what.
typedef _Seen = (Layer, ui.Picture?, Rect, List<Object?>);

List<Object?> _tokens(StateChain? chain) => [
  for (var at = chain; at != null; at = at.parent) at.token,
];

// What a read at [lead] over [band] holds, worked out from the walk's result
// alone: this keeps the old signature's idea of a frame, so it knows nothing
// of the dirty log it checks.
List<_Seen> _signature(GlassForm form, Layer lead, Rect band) {
  final seen = <_Seen>[];
  final open = <OpenNode>[];
  for (var i = 0; i < form.length; i++) {
    final node = form.nodeAt(i);
    while (open.isNotEmpty && open.last.end <= i) {
      open.removeLast();
    }
    if (identical(node.layer, lead)) break;
    final state = _tokens(open.lastOrNull?.world.state);
    switch (node) {
      case PictureNode(:final picture, :final screen):
        if (!screen.isEmpty && screen.overlaps(band)) {
          seen.add((node.layer, picture, screen, state));
        }
      case VolatileNode(:final screen):
        if (!screen.isEmpty && screen.overlaps(band)) {
          seen.add((node.layer, null, screen, state));
        }
      case OutputNode():
        break;
      case BackdropFilterNode(:final screen):
        if (!screen.isEmpty && screen.overlaps(band)) {
          seen.add((node.layer, null, screen, state));
        }
        open.add(node);
      case OpenNode():
        open.add(node);
    }
  }
  return seen;
}

bool _same(List<_Seen> a, List<_Seen> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    final (leafA, pictureA, rectA, stateA) = a[i];
    final (leafB, pictureB, rectB, stateB) = b[i];
    if (!identical(leafA, leafB) || !identical(pictureA, pictureB)) {
      return false;
    }
    if (rectA != rectB) return false;
    if (stateA.length != stateB.length) return false;
    for (var j = 0; j < stateA.length; j++) {
      if (stateA[j] != stateB[j]) return false;
    }
  }
  return true;
}

int? _orderOf(GlassForm form, Layer layer) {
  for (var i = 0; i < form.length; i++) {
    if (identical(form.nodeAt(i).layer, layer)) return i;
  }
  return null;
}

// Where the origin of what [layer] holds lies on the screen, in the device
// pixels the generated trees are laid out in: they only move their layers.
Offset _originOf(ContainerLayer layer) {
  var at = Offset.zero;
  for (ContainerLayer? link = layer; link != null; link = link.parent) {
    if (link is TransformLayer) {
      at += MatrixUtils.getAsTranslation(link.transform!)!;
    }
    if (link is OffsetLayer) at += link.offset;
  }
  return at;
}

// One thing [ground] and what lies over it show in a band: a picture or the
// ground's color, where it lies, and what fades, filters and cuts it there.
typedef _Shown = (Object?, Rect, List<Object>);

// What shows in [logicalBand] from the ground at [ground] up to [lead], worked
// out from the layers alone, so it knows nothing of the walk it checks.
List<_Shown> _shownOn(
  GlassForm form,
  int ground,
  Layer lead,
  Rect logicalBand,
) {
  final band = logicalBand.topLeft * _dpr & logicalBand.size * _dpr;
  // What clips the ground itself cuts nothing that glass on it shows, but
  // what lies wholly past it is left out.
  final around = <Layer>{};
  for (
    Layer? link = form.nodeAt(ground).layer.parent;
    link != null;
    link = link.parent
  ) {
    around.add(link);
  }
  final shown = <_Shown>[];
  for (var i = ground; i < form.length; i++) {
    final layer = form.nodeAt(i).layer;
    if (identical(layer, lead)) break;
    final how = <Object>[];
    var within = Rect.largest;
    for (var link = layer.parent; link != null; link = link.parent) {
      final origin = link.parent == null ? Offset.zero : _originOf(link);
      switch (link) {
        case OpacityLayer(:final alpha) when alpha != 255:
          how.add(alpha!);
        case ImageFilterLayer(:final imageFilter):
          how.add(imageFilter!);
        case ClipRectLayer(clipRect: final cut?) ||
                ClipRRectLayer(clipRRect: RRect(outerRect: final cut))
            when around.contains(link):
          within = within.intersect(cut.shift(origin));
        case ClipRectLayer(:final clipRect):
          final cut = clipRect!.shift(origin);
          if (!cut.contains(band.topLeft) || !cut.contains(band.bottomRight)) {
            how.add(cut);
          }
        case ClipRRectLayer(:final clipRRect):
          final cut = clipRRect!.shift(origin);
          final corners = [
            band.topLeft,
            band.topRight,
            band.bottomLeft,
            band.bottomRight,
          ];
          if (!corners.every(cut.contains)) how.add(cut.outerRect);
        default:
          break;
      }
    }
    final origin = _originOf(layer.parent!);
    bool shows(Rect rect) {
      final spread = how.any((e) => e is ui.ImageFilter) ? 20.0 : 0.0;
      final cut = how.whereType<Rect>().fold(
        rect.intersect(within),
        (a, b) => a.intersect(b),
      );
      return !cut.isEmpty && cut.inflate(spread).overlaps(band);
    }

    switch (layer) {
      case LiquidGlassGroundLayer(:final color) when i == ground:
        shown.add((color, Rect.zero, how));
      case PictureLayer(:final picture, :final canvasBounds):
        final where = canvasBounds.shift(origin);
        if (shows(where)) shown.add((picture, where, how));
      case TextureLayer(:final rect) || PlatformViewLayer(:final rect):
        if (shows(rect.shift(origin))) {
          shown.add((Object(), Rect.zero, how));
        }
      default:
        break;
    }
  }
  return shown;
}

bool _movedOnly(List<_Shown> now, List<_Shown> was, Offset by) {
  bool moved(Rect now, Rect was) {
    final then = was.shift(by);
    return (now.topLeft - then.topLeft).distance < 0.01 &&
        (now.bottomRight - then.bottomRight).distance < 0.01;
  }

  if (now.length != was.length) return false;
  for (final (index, (what, where, how)) in now.indexed) {
    final (before, lay, fared) = was[index];
    if (what != before || how.length != fared.length) return false;
    if (what is! Color && !moved(where, lay)) return false;
    for (final (at, effect) in how.indexed) {
      final same = switch ((effect, fared[at])) {
        (final Rect cut, final Rect cutBefore) => moved(cut, cutBefore),
        (final effect, final before) => effect == before,
      };
      if (!same) return false;
    }
  }
  return true;
}

PictureLayer _picture(Rect rect) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(rect, Paint());
  final layer = PictureLayer(rect)..picture = recorder.endRecording();
  return layer;
}

void main() {
  group('layers that change places', () {
    const glassKey = ValueKey('glass');
    const pictureKey = ValueKey('picture');

    Widget places({required bool glassFirst}) {
      const glass = KeyedSubtree(
        key: glassKey,
        child: RawGlassLayer(
          settings: GlassOptics.ios27Regular(),
          child: RawGlass(
            shape: LiquidRoundedSuperellipse(radius: 28),
            child: SizedBox.expand(),
          ),
        ),
      );
      const picture = RepaintBoundary(
        key: pictureKey,
        child: ColoredBox(color: Color(0xFF80A040), child: SizedBox.expand()),
      );
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          children: glassFirst ? [glass, picture] : [picture, glass],
        ),
      );
    }

    testWidgets('a held read sees a retained layer that came under it', (
      tester,
    ) async {
      useView(tester, const Size(400, 400));
      debugLiquidGlassReadsCopies = true;
      await tester.pumpWidget(places(glassFirst: true));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final watch = PlanWatch();
      await tester.pumpWidget(places(glassFirst: false));
      expect(watch.last!.reads.last.changed, isTrue);
    }, skip: skipProperGlassTests);
  });

  testWidgets('a held read sees it when a follower of what it holds leaves', (
    tester,
  ) async {
    useView(tester, const Size(400, 800));
    debugLiquidGlassReadsCopies = true;
    const settings = GlassOptics.ios27Regular();

    Widget glassAt(double left) => Positioned(
      key: ValueKey(left),
      left: left,
      top: 100,
      width: 90,
      height: 60,
      child: const RawGlassLayer(
        settings: settings,
        child: RawGlass(
          shape: LiquidRoundedSuperellipse(radius: 20),
          child: SizedBox.expand(),
        ),
      ),
    );

    Widget scene({required bool follower}) => Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(400, 800)),
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xFF204060))),
            glassAt(20),
            if (follower) glassAt(130),
            Positioned(
              key: const ValueKey('upper'),
              left: 40,
              top: 130,
              width: 200,
              height: 90,
              child: RawGlassLayer(
                settings: settings.copyWith(),
                defaultAppearance: const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    glintStrength: 1,
                  ),
                ),
                child: const RawGlass(
                  shape: LiquidRoundedSuperellipse(radius: 28),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(scene(follower: true));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final watch = PlanWatch();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pumpWidget(scene(follower: true));
    final before = watch.last!;
    expect(before.reads.first.members, hasLength(2));
    expect(before.reads.last.nested, hasLength(1));
    await tester.pumpWidget(scene(follower: false));
    expect(watch.last!.reads.last.changed, isTrue);
  }, skip: skipProperGlassTests);

  testWidgets('a shape that grows under the glass own repaint boundary '
      'shows in the same frame', (tester) async {
    useView(tester, const Size(400, 800));
    debugLiquidGlassReadsCopies = true;
    final width = ValueNotifier<double>(100);
    addTearDown(width.dispose);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(400, 800)),
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: Color(0xFF204060)),
              ),
              RawGlassLayer(
                settings: const GlassOptics.ios27Regular(),
                child: RepaintBoundary(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: ValueListenableBuilder(
                      valueListenable: width,
                      builder: (_, value, _) => SizedBox(
                        width: value,
                        height: 60,
                        child: const RawGlass(
                          shape: LiquidRoundedSuperellipse(radius: 20),
                          child: SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final watch = PlanWatch();
    width.value = 200;
    await tester.pump(const Duration(milliseconds: 16));
    final drawn = watch.last!.reads.single.lead.ask.drawn;
    expect(drawn.width, greaterThan(150));
  }, skip: skipProperGlassTests);

  test('what left from just under a read is under it in the log', () {
    const rect = Rect.fromLTWH(0, 0, 100, 100);
    final root = ContainerLayer();
    final gone = _picture(rect);
    final lead = _picture(rect);
    root
      ..append(gone)
      ..append(lead);
    final form = GlassForm()..lower(root, _dpr, _screen);
    gone.remove();
    form.lower(root, _dpr, _screen);
    expect(form.dirty.meets(_orderOf(form, lead)!, rect), isTrue);
  });

  test('a change under a read is in the log, whatever changed', () {
    for (var seed = 0; seed < 300; seed++) {
      final scene = GeneratedLayers(seed);
      final random = Random(seed);
      final form = GlassForm()..lower(scene.root, _dpr, _screen);
      if (form.length == 0) continue;

      Layer pickLead() {
        final at = form.length - 1 - random.nextInt(max(form.length ~/ 3, 1));
        return form.nodeAt(at).layer;
      }

      Rect pickBand() => Rect.fromLTWH(
        random.nextDouble() * 300,
        random.nextDouble() * 800,
        40 + random.nextDouble() * 200,
        40 + random.nextDouble() * 200,
      );

      var lead = pickLead();
      var band = pickBand();
      var held = _signature(form, lead, band);
      for (var step = 0; step < 40; step++) {
        scene.mutate();
        form.lower(scene.root, _dpr, _screen);
        final order = _orderOf(form, lead);
        if (order == null) {
          lead = pickLead();
          band = pickBand();
          held = _signature(form, lead, band);
          continue;
        }
        final now = _signature(form, lead, band);
        if (!_same(held, now)) {
          expect(
            form.dirty.meets(order, band),
            isTrue,
            reason:
                'seed $seed step $step: what lies under the read at $order '
                'changed and the log says it held',
          );
        }
        held = now;
      }
    }
  });

  test('a sight that shows what another did, moved, shows the same pictures '
      'under the same effects', () {
    var rode = 0;
    var changed = 0;
    for (var seed = 0; seed < 600; seed++) {
      final scene = GeneratedLayers(seed);
      final random = Random(seed);
      final form = GlassForm()..lower(scene.root, _dpr, _screen);
      if (form.length == 0) continue;
      for (var pick = 0; pick < 4; pick++) {
        final order = random.nextInt(form.length);
        final lead = form.nodeAt(order).layer;
        final band = Rect.fromLTWH(
          random.nextDouble() * 300,
          random.nextDouble() * 800,
          40 + random.nextDouble() * 200,
          40 + random.nextDouble() * 200,
        );
        final ground = form.groundUnder(
          order,
          band,
          band,
          glass: order,
          drawn: band,
        );
        if (ground == null) continue;
        final page = form.nodeAt(ground.order).layer.parent! as OffsetLayer;
        final sight = form.sightOver(ground, order, band);
        final shown = _shownOn(form, ground.order, lead, band);
        final origin = _originOf(page);
        final roll = random.nextInt(4);
        if (roll < 2) {
          page.offset = Offset(
            random.nextDouble() * 100,
            random.nextDouble() * 400,
          );
        }
        if (roll > 0) scene.mutate(draws: roll < 3);
        form.lower(scene.root, _dpr, _screen);
        final orderNow = _orderOf(form, lead);
        if (orderNow == null) continue;
        final by = (_originOf(page) - origin) / _dpr;
        final bandNow = band.shift(by);
        final groundNow = form.groundUnder(
          orderNow,
          bandNow,
          bandNow,
          glass: orderNow,
          drawn: bandNow,
        );
        if (groundNow == null ||
            !identical(form.nodeAt(groundNow.order).layer.parent, page)) {
          continue;
        }
        final sightNow = form.sightOver(groundNow, orderNow, bandNow);
        if (!sightNow.shows(sight.movedBy(by))) {
          changed++;
          continue;
        }
        if (by != Offset.zero) rode++;
        expect(
          _movedOnly(
            _shownOn(form, groundNow.order, lead, bandNow),
            shown,
            by * _dpr,
          ),
          isTrue,
          reason: 'seed $seed pick $pick moved $by',
        );
      }
    }
    expect(rode, greaterThan(100));
    expect(changed, greaterThan(100));
  });

  group('glass under glass', () {
    const upperKey = ValueKey('upper');

    Widget scene({
      double left = 40,
      double width = 200,
      double glint = 0.4,
      double alpha = 1,
      bool lower = true,
    }) {
      const settings = GlassOptics.ios27Regular();
      return Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(400, 800)),
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: Color(0xFF204060)),
              ),
              if (lower)
                Positioned(
                  left: left,
                  top: 100,
                  width: width,
                  height: 90,
                  child: Opacity(
                    opacity: alpha,
                    child: RawGlassLayer(
                      settings: settings.copyWith(),
                      defaultAppearance: GlassAppearance(
                        colorModel: GlassColorModel.direct(
                          brightness: Brightness.light,
                          glintStrength: glint,
                        ),
                      ),
                      child: const RawGlass(
                        shape: LiquidRoundedSuperellipse(radius: 28),
                        child: SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              const Positioned(
                left: 60,
                top: 140,
                width: 200,
                height: 90,
                child: RepaintBoundary(
                  child: RawGlassLayer(
                    settings: settings,
                    child: RawGlass(
                      key: upperKey,
                      shape: LiquidRoundedSuperellipse(radius: 28),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final changes = <String, Widget>{
      'moves': scene(left: 70),
      'grows': scene(width: 240),
      'shades differently': scene(glint: 1),
      'fades': scene(alpha: 0.5),
      'fades out': scene(alpha: 0),
      'leaves': scene(lower: false),
    };

    for (final MapEntry(key: what, value: changed) in changes.entries) {
      testWidgets('a held read sees it when the lower glass $what', (
        tester,
      ) async {
        useView(tester, const Size(400, 800));
        debugLiquidGlassReadsCopies = true;
        await tester.pumpWidget(scene());
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        final watch = PlanWatch();
        await tester.pumpWidget(changed);
        final upper = tester.renderObject(find.byKey(upperKey)).parent!.parent!;
        final plan = watch.last!;
        final held = plan.reads.last;
        expect(held.changed, isTrue, reason: 'read of $upper');
      }, skip: skipProperGlassTests);
    }
  });
}
