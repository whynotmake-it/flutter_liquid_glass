import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_rig.dart';
import 'package:liquid_glass_renderer/src/rendering/filter_pass_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/held_clips.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';

/// Lets glass inside a fractional `Opacity` or `FadeTransition` read what
/// lies under the fade.
///
/// The engine draws a fade's content into a pass of its own, which starts
/// transparent, unless that content is one layer that takes the fade's
/// opacity itself. The seed is such a layer around the glass, an identity
/// backdrop filter: the engine draws it with the fade's opacity over the
/// real backdrop, so the glass inside blurs and refracts what is actually
/// behind it. A fade that paints more than this glass gets its pass all the
/// same, and the glass reads that empty pass, as Flutter's `BackdropFilter`
/// does there; the composer's copies read past it. The seed reads the
/// backdrop the glass's rig reads ([BackdropRig.keySeed]), so the glass
/// reads that same backdrop rather than one inside the seed's.
@internal
class OpacityPassSeed {
  final _layer = LayerHandle<OpacitySeedLayer>();

  // Whether the owner paints inside a fractional opacity pass that a backdrop
  // read needs seeded, also while [suppressed] leaves it unseeded.
  bool _insideOpacityPass = false;

  /// Where on the screen, in logical pixels, the pass begins that the
  /// owner's backdrop reads run in: the one the seed opens, also while
  /// [suppressed] leaves it unseeded, or the one around the owner. What
  /// paints above the owner's repaint boundary counts once the layers of the
  /// frame are together, after paint.
  Offset passOriginAt(double devicePixelRatio) => switch (_layer.layer) {
    null => Offset.zero,
    final seed when _insideOpacityPass => passOriginIn(seed, devicePixelRatio),
    final seed => passOriginAround(seed, devicePixelRatio),
  };

  /// Leaves the pass unseeded while the owner reads no backdrop.
  bool get suppressed => _suppressed;
  bool _suppressed = false;
  set suppressed(bool value) {
    if (value == _suppressed) return;
    _suppressed = value;
    _layer.layer
      ?..seeded = _insideOpacityPass && !value
      ..holdsClips = !value;
  }

  /// Paints [painter] inside the seed layer, which seeds only while
  /// [syncOpacityPass] finds a fractional opacity above, from the backdrop
  /// [rig] reads.
  void paint(
    PaintingContext context,
    Offset offset,
    PaintingContextCallback painter, {
    required RenderObject owner,
    required BackdropRig rig,
  }) {
    final layer = _layer.layer ??= OpacitySeedLayer(rig)
      ..filter = identityColorFilter;
    syncOpacityPass(owner);
    context.pushLayer(layer, painter, offset);
  }

  /// Runs from paint and while the frame is planned, before the update pass.
  ///
  /// Seeds iff an ancestor between [owner] and the nearest enclosing
  /// [LiquidGlassRenderObject] or backdrop filter of the app's has fractional
  /// native opacity and none is fully transparent.
  void syncOpacityPass(RenderObject owner) {
    final layer = _layer.layer;
    if (layer == null) return;
    var fractional = false;
    var blocked = false;
    // Glass nearby shares its path up, and a scroll polls all of it.
    final memo = FrameAncestors.current;
    List<RenderObject>? opaque;
    for (
      var ancestor = owner.parent;
      ancestor != null;
      ancestor = ancestor.parent
    ) {
      if (ancestor is LiquidGlassRenderObject ||
          ancestor is RenderBackdropFilter && ancestor.enabled) {
        break;
      }
      final opacity = switch (ancestor) {
        RenderOpacity() => ancestor.opacity,
        RenderAnimatedOpacity() => ancestor.opacity.value,
        _ => null,
      };
      if (opacity != null) {
        final alpha = ui.Color.getAlphaFromOpacity(opacity);
        if (alpha == 0) {
          blocked = true;
          break;
        }
        if (alpha < 255) {
          fractional = true;
          opaque?.clear();
        }
      }
      if (memo != null && ancestor.isRepaintBoundary) {
        if (memo.opaqueAbove(ancestor)) break;
        (opaque ??= []).add(ancestor);
      }
    }
    if (memo != null && opaque != null && !blocked) {
      opaque.forEach(memo.noteOpaqueAbove);
    }
    _insideOpacityPass = fractional && !blocked;
    layer
      ..seeded = _insideOpacityPass && !_suppressed
      ..holdsClips = !_suppressed;
  }

  /// Releases the retained seed layer.
  void dispose() => _layer.layer = null;
}

/// The layer around a glass's layers that seeds a fractional opacity pass
/// ([OpacityPassSeed]) and, while the glass reads its backdrop, adds the
/// shaped clips above it again around all the glass draws ([HeldClip]): its
/// read, and what it draws after the read restarts the pass.
@internal
class OpacitySeedLayer extends BackdropFilterLayer {
  /// Creates a seed that reads the backdrop [rig] reads.
  OpacitySeedLayer(this.rig);

  /// The rig whose backdrop the seed reads, which the frame's plan may have
  /// changed after paint.
  final BackdropRig rig;

  bool _seeded = false;
  bool get seeded => _seeded;
  set seeded(bool value) {
    if (value == _seeded) return;
    _seeded = value;
    markNeedsAddToScene();
  }

  /// Whether the glass inside reads its backdrop, and the shaped clips above
  /// are added again around it.
  bool get holdsClips => _holdsClips;
  bool _holdsClips = false;
  set holdsClips(bool value) {
    if (value == _holdsClips) return;
    _holdsClips = value;
    markNeedsAddToScene();
  }

  List<HeldClip> _held = const [];

  @override
  void updateSubtreeNeedsAddToScene() {
    final held = _holdsClips
        ? heldClipsAround(this, parent)
        : const <HeldClip>[];
    if (!listEquals(held, _held)) {
      _held = held;
      markNeedsAddToScene();
    }
    super.updateSubtreeNeedsAddToScene();
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    final (:pushed, :outermost) = pushHeldClips(builder, _held);
    if (_seeded) {
      rig.keySeed(this);
      // The filter's add takes the engine layer as its own to update.
      if (engineLayer is! ui.BackdropFilterEngineLayer?) engineLayer = null;
      super.addToScene(builder);
    } else {
      // Drop the native pass, but keep the retained children.
      engineLayer = null;
      addChildrenToScene(builder);
    }
    for (var i = 0; i < pushed; i++) {
      builder.pop();
    }
    if (outermost != null) engineLayer = outermost;
  }
}
