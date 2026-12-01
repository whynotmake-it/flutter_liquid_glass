import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/backdrop_filter_ask.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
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

  /// The layer a read of the scene shows in.
  ReadLayer get readLayer => _read.layer ??= ReadLayer();

  /// The picture [record] draws, kept while [key] stays equal.
  PictureLayer imagePicture(
    Object key,
    Rect bounds,
    ui.Picture Function() record,
  ) {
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
  }

  /// The picture [imagePicture] last drew.
  ui.Picture? get imageShown => _imageLayer.layer?.picture;

  /// Shows the backdrop read, taken from the backdrop of [group] where the
  /// frame's plan shares one between reads.
  void showBackdrop(BackdropKey? group) {
    rig.shareBackdrop(group);
    show(null);
  }

  /// Fills the slot with [served] over [under], or with the backdrop read
  /// without [served].
  void show(Layer? served, {Layer? under}) {
    assert(under == null || served != null, 'Only a copy covers [under].');
    if (!identical(served, _imageLayer.layer)) _dropImage();
    final slot = rig.slot;
    if (slot == null) return;
    final child = served ?? rig.clip;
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
    _dropImage();
    final slot = rig.slot;
    if (slot?.firstChild != null) slot!.removeAllChildren();
  }

  /// Releases every layer.
  void dispose() {
    _imageLayer.layer = null;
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
  Offset? _origin;
  bool _frosts = false;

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
    final dpr = view.devicePixelRatio;
    final screen = siteToScreen(anchor, dpr);
    final place = ScreenPlace.of(screen);
    _origin = place is Shifted ? place.offset : null;
    final ask = backdropFilterAsk(
      clip: painted.clip,
      place: place,
      toScreen: screen,
      filter: painted.filter,
      blendMode: BlendMode.src,
      imageOnly: true,
      devicePixelRatio: dpr,
    );
    _frosts = ask.look.need.frostedByShader;
    return ask;
  }

  /// Fills the slot with the filter drawn over [copy].
  void showImage(ImageCopy copy) {
    final painted = _fake.painted!;
    final outline = _fake.clipPathLayer!.clipPath!;
    final origin = _origin!;
    final frost = _frosts ? painted.filter.frost : null;
    final shown = painted.clip.shift(origin).intersect(copy.rect);
    show(
      imagePicture(
        (copy.image, copy.placement, shown, origin, outline, frost),
        painted.clip,
        () => _images.record(
          copy,
          shown,
          origin,
          frost: frost,
          outline: outline,
        ),
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
    _images.dispose();
  }
}
