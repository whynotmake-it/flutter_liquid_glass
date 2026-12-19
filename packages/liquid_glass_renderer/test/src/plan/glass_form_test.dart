@Tags(['composer'])
library;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/composer/glass_form.dart';
import 'package:liquid_glass_renderer/src/composer/liquid_glass_underlay.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';

import 'generated_layers.dart';

const _dpr = 2.625;

class _Blurred extends OffsetLayer {
  _Blurred(this.sigma);

  final double sigma;
}

class _Faded extends OffsetLayer {
  _Faded(this.alpha);

  int alpha;
}

typedef _Seen = ({ui.Picture? picture, Rect screen, int order});

Map<Layer, _Seen> _leaves(GlassForm form) {
  final seen = Map<Layer, _Seen>.identity();
  for (var i = 0; i < form.length; i++) {
    final node = form.nodeAt(i);
    switch (node) {
      case PictureNode(:final picture, :final screen):
        seen[node.layer] = (picture: picture, screen: screen, order: i);
      case VolatileNode(:final screen):
        seen[node.layer] = (picture: null, screen: screen, order: i);
      case OpenNode() || OutputNode():
        break;
    }
  }
  return seen;
}

void _expectSameAsFresh(GlassForm form, ContainerLayer root, String why) {
  final fresh = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
  expect(form.length, fresh.length, reason: why);
  for (var i = 0; i < form.length; i++) {
    final a = form.nodeAt(i);
    final b = fresh.nodeAt(i);
    expect(identical(a.layer, b.layer), isTrue, reason: '$why at $i');
    expect(a.extent, b.extent, reason: '$why extent at $i ${a.runtimeType}');
    if (a is OpenNode && b is OpenNode) {
      expect(a.end, b.end, reason: '$why end at $i');
      expect(a.world.dx, b.world.dx, reason: '$why dx at $i');
      expect(a.world.dy, b.world.dy, reason: '$why dy at $i');
      expect(a.world.clip, b.world.clip, reason: '$why clip at $i');
      expect(a.world.filtered, b.world.filtered, reason: '$why filtered at $i');
      expect(a.world.state.same(b.world.state), isTrue, reason: '$why at $i');
      expect(
        a.world.base.storage,
        b.world.base.storage,
        reason: '$why base at $i',
      );
    }
  }
}

void main() {
  test('a world keeps its base when given an equal matrix', () {
    final held = Matrix4.diagonal3Values(2, 2, 1);
    final world = FormWorld(held);
    final stamp = world.stamp;

    final equal = world.set(
      Matrix4.diagonal3Values(2, 2, 1),
      0,
      0,
      null,
      StateChain.root,
      spread: 0,
    );
    expect(equal, isFalse);
    expect(world.stamp, stamp);

    final moved = world.set(
      Matrix4.diagonal3Values(2, 2, 1),
      4,
      0,
      null,
      StateChain.root,
      spread: 0,
    );
    expect(moved, isTrue);
    expect(world.base, same(held));

    final scaled = Matrix4.diagonal3Values(3, 3, 1);
    expect(world.inherit(FormWorld(scaled)), isTrue);
    expect(world.base, same(scaled));
  });

  group('lower', () {
    test('an unchanged tree logs nothing but its volatile content', () {
      for (var seed = 0; seed < 200; seed++) {
        final scene = GeneratedLayers(seed);
        final form = GlassForm()
          ..lower(scene.root, _dpr, GeneratedLayers.screen);
        final stamps = [
          for (var i = 0; i < form.length; i++) form.nodeAt(i).changedAt,
        ];
        form.lower(scene.root, _dpr, GeneratedLayers.screen);
        final volatile = [
          for (var i = 0; i < form.length; i++)
            if (form.nodeAt(i) case VolatileNode(:final screen)
                when !screen.isEmpty)
              (i, screen),
        ];
        expect(form.dirty.isEmpty, volatile.isEmpty, reason: 'seed $seed');
        expect(
          form.dirty.length,
          lessThanOrEqualTo(volatile.length),
          reason: 'seed $seed',
        );
        for (final (order, screen) in volatile) {
          expect(
            form.dirty.meets(order + 1, screen),
            isTrue,
            reason: 'seed $seed: $order',
          );
        }
        for (var i = 0; i < form.length; i++) {
          if (form.nodeAt(i) is VolatileNode) continue;
          expect(form.nodeAt(i).changedAt, stamps[i], reason: 'seed $seed');
        }
      }
    });

    test('equals a fresh form after every change', () {
      for (var seed = 0; seed < 300; seed++) {
        final scene = GeneratedLayers(seed);
        final form = GlassForm()
          ..lower(scene.root, _dpr, GeneratedLayers.screen);
        for (var step = 0; step < 30; step++) {
          scene.mutate();
          form.lower(scene.root, _dpr, GeneratedLayers.screen);
          _expectSameAsFresh(form, scene.root, 'seed $seed step $step');
        }
      }
    });

    test('logs every leaf that changed, left or arrived', () {
      for (var seed = 0; seed < 300; seed++) {
        final scene = GeneratedLayers(seed);
        final form = GlassForm()
          ..lower(scene.root, _dpr, GeneratedLayers.screen);
        for (var step = 0; step < 30; step++) {
          final before = _leaves(form);
          scene.mutate();
          form.lower(scene.root, _dpr, GeneratedLayers.screen);
          final after = _leaves(form);
          void expectLogged(Rect rect, String what) {
            if (rect.isEmpty) return;
            expect(
              form.dirty.meets(1 << 30, rect),
              isTrue,
              reason: 'seed $seed step $step: $what $rect',
            );
          }

          after.forEach((layer, now) {
            final was = before[layer];
            if (was == null) {
              expectLogged(now.screen, 'arrived');
            } else if (!identical(was.picture, now.picture) ||
                was.screen != now.screen) {
              expectLogged(was.screen, 'moved from');
              expectLogged(now.screen, 'moved to');
            }
          });
          before.forEach((layer, was) {
            if (!after.containsKey(layer)) expectLogged(was.screen, 'left');
          });
        }
      }
    });

    test('a scroll logs its boundary once, not each of its cells', () {
      final list = OffsetLayer();
      for (var i = 0; i < 40; i++) {
        final cell = OffsetLayer(offset: Offset(0, i * 60.0));
        final picture = PictureLayer(const Rect.fromLTWH(0, 0, 400, 60));
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawPaint(Paint());
        picture.picture = recorder.endRecording();
        cell.append(picture);
        list.append(cell);
      }
      final root = ContainerLayer()..append(list);
      final form = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
      list.offset = const Offset(0, -10);
      form.lower(root, _dpr, GeneratedLayers.screen);
      expect(form.dirty.length, 2);
    });

    test('a fade that starts or ends logs from its own place', () {
      final fade = OpacityLayer(alpha: 200);
      final picture = PictureLayer(const Rect.fromLTWH(0, 0, 100, 100));
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawPaint(Paint());
      picture.picture = recorder.endRecording();
      fade.append(picture);
      final root = ContainerLayer()..append(fade);
      final form = GlassForm()
        ..lower(root, _dpr, GeneratedLayers.screen)
        ..lower(root, _dpr, GeneratedLayers.screen);
      final drawn = _leaves(form)[picture]!.order;
      const rect = Rect.fromLTWH(0, 0, 10, 10);
      bool fadeAt(int alpha) {
        fade.alpha = alpha;
        form.lower(root, _dpr, GeneratedLayers.screen);
        return form.dirty.meets(drawn, rect);
      }

      expect(fadeAt(100), isFalse, reason: 'a fade drawn in the same pass');
      expect(fadeAt(255), isTrue, reason: 'the fade ended');
      expect(fadeAt(255), isFalse);
      expect(fadeAt(200), isTrue, reason: 'the fade started');
    });

    test('a layer a composited update changes shows up in the walk', () {
      final fade = OpacityLayer(alpha: 200);
      final picture = PictureLayer(const Rect.fromLTWH(0, 0, 100, 100));
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawPaint(Paint());
      picture.picture = recorder.endRecording();
      fade.append(picture);
      final root = ContainerLayer()..append(fade);
      final form = GlassForm()
        ..lower(root, _dpr, GeneratedLayers.screen)
        ..lower(root, _dpr, GeneratedLayers.screen);
      expect(form.dirty.isEmpty, isTrue);
      fade.alpha = 100;
      form.lower(root, _dpr, GeneratedLayers.screen);
      expect(form.dirty.isEmpty, isFalse);
      expect(
        form.lastChangedUnder(100, const Rect.fromLTWH(0, 0, 10, 10)),
        form.frame,
      );
    });

    test('a layer type forgotten is unknown again', () {
      LiquidGlassUnderlay.registerLayer<_Blurred>(
        (layer) => LiquidGlassUnderlayEffects(transform: Matrix4.identity()),
      );
      expect(underlayEffectsOf(_Blurred(1)), isNotNull);
      LiquidGlassUnderlay.unregisterLayer<_Blurred>();
      expect(underlayEffectsOf(_Blurred(1)), isNull);
    });

    test('a blur of a known width spreads what it holds only so far', () {
      addTearDown(LiquidGlassUnderlay.unregisterLayer<_Blurred>);
      LiquidGlassUnderlay.registerLayer<_Blurred>(
        (layer) => LiquidGlassUnderlayEffects(
          transform: Matrix4.translationValues(
            layer.offset.dx,
            layer.offset.dy,
            0,
          ),
          blurSigma: layer.sigma,
        ),
      );
      PictureLayer leaf() {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawPaint(Paint());
        return PictureLayer(const Rect.fromLTWH(0, 0, 105, 42))
          ..picture = recorder.endRecording();
      }

      final known = leaf();
      final unknown = leaf();
      final root = ContainerLayer()
        ..append(
          _Blurred(5.25)
            ..offset = const Offset(210, 525)
            ..append(known),
        )
        ..append(
          ImageFilterLayer(
            imageFilter: ui.ImageFilter.blur(sigmaX: 5.25, sigmaY: 5.25),
          )..append(unknown),
        );
      final form = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
      final leaves = _leaves(form);
      expect(
        leaves[known]!.screen,
        const Rect.fromLTWH(
          80,
          200,
          40,
          16,
        ).inflate(ImpellerBlur.reach(5.25, _dpr, stretch: 1 / _dpr)),
      );
      expect(leaves[unknown]!.screen, Rect.largest);
    });

    ui.Picture drawn() {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawPaint(Paint());
      return recorder.endRecording();
    }

    // A text field's text, as a CompositedTransformTarget paints it: the
    // leader moves it, its bounds stay the clip's around it.
    test('a picture under a leader lies where its leader moves it', () {
      final section = const Offset(21, 525) & const Size(262.5, 105);
      final text = PictureLayer(section)..picture = drawn();
      final root = ContainerLayer()
        ..append(
          ClipRectLayer(clipRect: section)..append(
            LeaderLayer(link: LayerLink(), offset: section.topLeft)
              ..append(text),
          ),
        );
      final form = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
      const onScreen = Rect.fromLTWH(8, 200, 100, 40);
      expect(_leaves(form)[text]!.screen, onScreen);
      text.picture = drawn();
      form.lower(root, _dpr, GeneratedLayers.screen);
      expect(form.lastChangedUnder(form.length, onScreen), form.frame);
    });

    test('a transform under a leader takes its bounds from where the leader '
        'left them', () {
      final section = const Offset(21, 525) & const Size(262.5, 105);
      final twice = Matrix4.diagonal3Values(2, 2, 1);
      final scaled = PictureLayer(
        MatrixUtils.inverseTransformRect(twice, section),
      )..picture = drawn();
      final root = ContainerLayer()
        ..append(
          ClipRectLayer(clipRect: section)..append(
            LeaderLayer(link: LayerLink(), offset: section.topLeft)
              ..append(PictureLayer(section)..picture = drawn())
              ..append(TransformLayer(transform: twice)..append(scaled)),
          ),
        );
      final form = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
      expect(
        _leaves(form)[scaled]!.screen,
        const Rect.fromLTWH(8, 200, 100, 40),
      );
    });

    test('an opacity pushed in its parent context lies where it moves what '
        'it holds; one of a repaint boundary keeps its own bounds', () {
      final context = Offset.zero & const Size(1050, 2100);
      final inPlace = PictureLayer(context)..picture = drawn();
      final boundary = PictureLayer(Offset.zero & const Size(105, 42))
        ..picture = drawn();
      final root = ContainerLayer()
        ..append(
          OffsetLayer(offset: const Offset(0, 262.5))
            ..append(PictureLayer(context)..picture = drawn())
            ..append(
              OpacityLayer(alpha: 128, offset: const Offset(21, 525))
                ..append(inPlace),
            )
            ..append(
              OpacityLayer(alpha: 128, offset: const Offset(21, 525))
                ..append(boundary),
            ),
        );
      final form = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
      final leaves = _leaves(form);
      expect(leaves[inPlace]!.screen, const Rect.fromLTWH(0, 100, 400, 800));
      expect(leaves[boundary]!.screen, const Rect.fromLTWH(8, 300, 40, 16));
    });

    // Glass hands its painter the offset its parent would, and its own layer
    // moves what that drew.
    test("the glass's own offset moves its pictures from where its parent "
        'would draw them', () {
      final context = Offset.zero & const Size(1050, 2100);
      final moved = PictureLayer(context)..picture = drawn();
      final root = ContainerLayer()
        ..append(
          OffsetLayer(offset: const Offset(0, 262.5))
            ..append(PictureLayer(context)..picture = drawn())
            ..append(
              ThinOffsetLayer()
                ..offset = const Offset(21, 0)
                ..append(moved),
            ),
        );
      final form = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
      expect(
        _leaves(form)[moved]!.screen,
        const Rect.fromLTWH(8, 100, 400, 800),
      );
    });
  });

  group('limits', () {
    test('a read over a texture and a platform view is limited by, and '
        'names, the platform view', () {
      const physical = Rect.fromLTWH(0, 0, 262.5, 262.5);
      const rect = Rect.fromLTWH(10, 10, 44, 44);
      final root = ContainerLayer()
        ..append(TextureLayer(rect: physical, textureId: 1))
        ..append(PlatformViewLayer(rect: physical, viewId: 2))
        ..append(
          LiquidGlassBackdropFilterLayer(
            effect: LiquidGlassFilterEffect.image(
              ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
              reach: 4,
            ),
            clip: rect,
          ),
        );
      final form = GlassForm()..lower(root, _dpr, GeneratedLayers.screen);
      final site = form.sites.single;
      form.noteAsk(
        site,
        SiteAsk(
          drawn: rect,
          reads: rect.inflate(8),
        ),
      );

      expect(form.limitUnder(site), ReadLimit.backdropOnly);
      expect(form.whyLimited(site), 'a platform view lies under it');
    });

    test('glass fades under an opacity or an underlay short of whole', () {
      addTearDown(LiquidGlassUnderlay.unregisterLayer<_Faded>);
      LiquidGlassUnderlay.registerLayer<_Faded>(
        (layer) => LiquidGlassUnderlayEffects(
          transform: Matrix4.identity(),
          alpha: layer.alpha,
        ),
      );
      const rect = Rect.fromLTWH(10, 10, 44, 44);
      final opacity = OpacityLayer(alpha: 255);
      final underlay = _Faded(255);
      final root = ContainerLayer()
        ..append(
          opacity..append(
            underlay..append(
              LiquidGlassBackdropFilterLayer(
                effect: LiquidGlassFilterEffect.image(
                  ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                  reach: 4,
                ),
                clip: rect,
              ),
            ),
          ),
        );
      final form = GlassForm();
      bool fades() {
        form.lower(root, _dpr, GeneratedLayers.screen);
        return form.sites.single.state.fades;
      }

      expect(fades(), isFalse);
      opacity.alpha = 128;
      expect(fades(), isTrue);
      opacity.alpha = 255;
      underlay.alpha = 128;
      expect(fades(), isTrue);
      underlay.alpha = 255;
      expect(fades(), isFalse);
    });
  });

  group('asks', () {
    test('a site under another clip or state changes', () {
      final form = GlassForm();
      final root = ContainerLayer();
      final site = WritableSiteFacts(Object());
      const rect = Rect.fromLTWH(10, 10, 44, 44);
      final ask = SiteAsk(
        drawn: rect,
        reads: rect.inflate(8),
      );
      bool changes({Rect? clip, StateChain? state}) {
        form.lower(root, _dpr, GeneratedLayers.screen);
        site.placeInWalk(
          order: 0,
          index: 0,
          state: state ?? StateChain.root,
          clip: clip,
        );
        form.noteAsk(site, ask);
        return form.sitesChanged;
      }

      const cut = Rect.fromLTWH(0, 0, 100, 30);
      final fading = StateChain(StateChain.root, 128, fades: true);
      changes();
      expect(changes(), isFalse);
      expect(changes(clip: cut), isTrue);
      expect(changes(clip: cut), isFalse);
      expect(changes(clip: cut, state: fading), isTrue);
      expect(changes(clip: cut, state: fading), isFalse);
    });

    test('an equal ask is kept; another replans and logs what it draws', () {
      final form = GlassForm();
      final root = ContainerLayer();
      final site = WritableSiteFacts(Object());
      const rect = Rect.fromLTWH(10, 10, 44, 44);
      SiteAsk ask({NoJoin? noJoin, Object? paints}) => SiteAsk(
        drawn: rect,
        reads: rect.inflate(8),
        noJoin: noJoin,
        paints: paints,
      );
      form
        ..lower(root, _dpr, GeneratedLayers.screen)
        ..noteAsk(site, ask());
      final first = site.ask;

      form
        ..lower(root, _dpr, GeneratedLayers.screen)
        ..noteAsk(site, ask());
      expect(identical(site.ask, first), isTrue);
      expect(form.sitesChanged, isFalse);
      expect(form.dirty.isEmpty, isTrue);

      form
        ..lower(root, _dpr, GeneratedLayers.screen)
        ..noteAsk(site, ask(noJoin: NoJoin.field));
      expect(form.sitesChanged, isTrue);
      expect(form.dirty.isEmpty, isTrue, reason: 'it draws the same');

      form
        ..lower(root, _dpr, GeneratedLayers.screen)
        ..noteAsk(site, ask(noJoin: NoJoin.field, paints: 1));
      expect(form.dirty.meets(1, rect), isTrue);

      form
        ..lower(root, _dpr, GeneratedLayers.screen)
        ..noteAsk(site, SiteAsk.none);
      expect(form.dirty.meets(1, rect), isTrue, reason: 'what it drew left');
    });
  });
}
