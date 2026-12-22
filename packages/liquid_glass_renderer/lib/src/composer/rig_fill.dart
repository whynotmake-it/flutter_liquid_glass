import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/backdrop_filter_ask.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/finished_glass.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/composer/site_placement.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_rig.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:meta/meta.dart';

/// What the frame's composer shows in a [BackdropRig]'s slot: the read of a
/// copy, an image of one, or the rig's own backdrop read.
@internal
class RigFill {
  /// Creates what the composer shows in [rig]'s slot.
  RigFill(this.rig);

  /// The rig.
  final BackdropRig rig;

  final _read = LayerHandle<ReadLayer>();
  final _imageLayer = LayerHandle<PictureLayer>();
  Object? _imageKey;

  /// The glass the picture of an image draws, once it is finished.
  final finished = FinishedGlass();
  Map<LiquidGlassPassKind, LiquidGlassPassWork> _imageWork = const {};
  Map<LiquidGlassPassKind, LiquidGlassPassWork> _backdropWork = const {};
  Map<LiquidGlassPassKind, LiquidGlassPassWork> _standing = const {};

  /// What the layers the slot shows draw every frame the scene holds them.
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get standingWork => _standing;

  /// The layer a read of the scene shows in.
  ReadLayer get readLayer => _read.layer ??= ReadLayer();

  /// The picture [record] draws, kept while [key] stays equal, which does
  /// [work] every frame it is shown.
  PictureLayer imagePicture(
    Object key,
    Rect bounds,
    ui.Picture Function() record, {
    required Map<LiquidGlassPassKind, LiquidGlassPassWork> work,
  }) {
    _imageWork = work;
    final previous = _imageLayer.layer;
    if (previous != null && _imageKey == key) return previous;
    final picture = PictureLayer(bounds)..picture = record();
    _imageLayer.layer = picture;
    _imageKey = key;
    return picture;
  }

  // Its picture holds the image it reads, an atlas other glass may have left.
  void _dropImage() {
    _imageLayer.layer = null;
    _imageKey = null;
    finished.drop();
  }

  /// The picture [imagePicture] last drew.
  ui.Picture? get imageShown => _imageLayer.layer?.picture;

  /// Shows the backdrop read, taken from the backdrop of [group] where the
  /// frame's plan shares one between reads, which does [work] every frame.
  void showBackdrop(
    BackdropKey? group, {
    required Map<LiquidGlassPassKind, LiquidGlassPassWork> work,
  }) {
    _backdropWork = work;
    rig.shareBackdrop(group);
    show(null);
  }

  /// Fills the slot with [served] over [under], or with the backdrop read
  /// without [served].
  void show(Layer? served, {Layer? under}) {
    assert(under == null || served != null, 'Only a copy covers [under].');
    final finishes = served != null && identical(served, finished.layer);
    if (!finishes && !identical(served, _imageLayer.layer)) _dropImage();
    final slot = rig.slot;
    final child = served ?? rig.clip;
    _standing = switch (served) {
      _ when slot == null || child == null => const {},
      null => _backdropWork,
      final ReadLayer read => read.standingWork,
      _ when finishes => finished.work,
      _ => _imageWork,
    };
    if (slot == null) return;
    if (child == null) {
      slot.removeAllChildren();
      return;
    }
    final first = under ?? child;
    if (identical(slot.firstChild, first) &&
        identical(first.nextSibling, under == null ? null : child) &&
        child.nextSibling == null) {
      return;
    }
    slot.removeAllChildren();
    if (under != null) {
      under.remove();
      slot.append(under);
    }
    child.remove();
    slot.append(child);
  }

  /// Leaves the slot empty: another layer draws this glass.
  void hide() {
    _standing = const {};
    _dropImage();
    final slot = rig.slot;
    if (slot?.firstChild != null) slot!.removeAllChildren();
  }

  /// Releases every layer.
  void dispose() {
    _dropImage();
    _read.layer = null;
  }
}

/// What the frame's composer shows in a [FakeBackdropRig]'s slot: the filter
/// the rig last painted, drawn over an image of a copy, which reads an image
/// whenever it reads a copy.
@internal
final class FakeRigFill extends RigFill {
  /// Creates what the composer shows in [rig]'s slot.
  FakeRigFill(FakeBackdropRig super.rig);

  FakeBackdropRig get _fake => rig as FakeBackdropRig;

  final _images = ImageFilterRecorder();
  late SitePlacement _at;
  bool _frosts = false;
  double _devicePixelRatio = 1;

  /// What the filter the rig last painted draws every frame it reads the
  /// backdrop.
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get backdropWork {
    final painted = _fake.painted;
    if (painted == null) return const {};
    return backdropFilterWork(
      painted.clip.size * _devicePixelRatio,
      blurs: blursBackdrop(painted.filter),
    );
  }

  /// What the frame's plan reads of the filter the rig last painted: the
  /// backdrop filter reads the whole backdrop, not the backdrop cut at the
  /// clip, so a filtered copy is filtered over all it holds.
  SiteAsk ask(ViewPixels view) {
    final painted = _fake.painted;
    final anchor = rig.slot;
    _frosts = false;
    if (anchor == null || painted == null || _fake.clipPathLayer == null) {
      return SiteAsk.none;
    }
    final dpr = _devicePixelRatio = view.devicePixelRatio;
    final at = _at = SitePlacement(siteToScreen(anchor, dpr));
    final ask = backdropFilterAsk(
      clip: painted.clip,
      at: at,
      filter: painted.filter,
      blendMode: BlendMode.src,
      imageOnly: true,
      devicePixelRatio: dpr,
    );
    _frosts = ask.look.need.frostedByShader;
    return ask;
  }

  /// Fills the slot with the filter of [read] drawn over [copy].
  void showImage(GlassRead read, ImageCopy copy) {
    final painted = _fake.painted!;
    final outline = _fake.clipPathLayer!.clipPath!;
    final at = SitePlacement(copy.screenOf(read).transform(_at.toScreen));
    final frost = _frosts ? painted.filter.frost!.scaledBy(at.scale!) : null;
    final shown = at.shown(painted.clip).intersect(copy.rect);
    show(
      imagePicture(
        (copy.image, copy.placement, shown, at, outline, frost),
        painted.clip,
        () => _images.record(
          copy,
          shown,
          at.toLocal(),
          frost: frost,
          outline: outline,
        ),
        work: {
          LiquidGlassPassKind.glass: passOver(shown.size * _devicePixelRatio),
        },
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
    _images.dispose();
  }
}
