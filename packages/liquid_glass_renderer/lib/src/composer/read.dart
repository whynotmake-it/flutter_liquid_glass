import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart'
    show InPlaceFrost, frostInPlace;
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/finished_glass.dart';
import 'package:liquid_glass_renderer/src/composer/frame_clock.dart';
import 'package:liquid_glass_renderer/src/composer/glass_form.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/impeller.dart';
import 'package:liquid_glass_renderer/src/plan/ledger.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';

/// What lies under one read of a frame, drawn again from the frame's own
/// layers: the layer tree before the read's lead, in the read's footprint.
///
/// The read's filter reads it: Impeller renders it into a target of its render
/// target cache, ahead of the frame's pass in the frame's one submission, and
/// draws the filter's output straight into the pass. The text in the copy is
/// the frame's own, sharing its glyph atlas and its text shadow cache, which an
/// image drawn between frames empties.
@internal
final class ReplayedCopy {
  /// The copy of [read], replayed from the layers of the frame a form
  /// lowered, under the frame's plan.
  ReplayedCopy(this.read, this._form);

  /// The read this copy is for.
  final GlassRead read;

  final GlassForm _form;

  /// The copy of [inner], which this one holds.
  ReplayedCopy of(GlassRead inner) => ReplayedCopy(inner, _form);

  /// Adds the copy at [place]'s corner, inside [within]. What holds between
  /// scenes is kept in [retained], the layers of the reader [builder]'s part
  /// of the scene belongs to.
  void addTo(
    ui.SceneBuilder builder,
    CornerPlace place,
    Rect within,
    RetainedLayers retained,
  ) {
    builder.pushClipRect(place.copyIn(within), clipBehavior: Clip.hardEdge);
    _replay(builder, place, place.copyOrigin, retained);
    builder.pop();
  }

  // Adds the glass of [site] if this copy, drawn at [at], holds its read.
  void _addRetainedSite(PlanSite site, SceneOut out, CornerRead at) {
    if (site.fate case LeadFate(read: final led)
        when read.nested.contains(led)) {
      site.addOutput(out, at);
    }
  }

  void _replay(
    ui.SceneBuilder builder,
    CopyPlace place,
    Offset origin,
    RetainedLayers retained,
  ) {
    final halvings = place.layout.halvings;
    if (!kReleaseMode) {
      for (var i = 1; i <= halvings; i++) {
        GlassWork.addPass(
          LiquidGlassPassKind.halving,
          passOver(place.replayed.size / (1 << i).toDouble()),
        );
      }
    }
    if (halvings > 0) builder.pushOffset(origin.dx, origin.dy);
    for (var i = 0; i < halvings; i++) {
      builder.pushImageFilter(halvingFilter);
    }
    final out = SceneOut(
      builder,
      place.deviceToCopy(halvings > 0 ? Offset.zero : origin),
      retained,
      flat: read.flat,
    );
    final rect = place.layout.view.logical(place.replayed);
    final top = _form.top;
    if (top is OpenNode) {
      // An image holds what the copy in the frame does, and has room for it
      // (_Tile.reach).
      final at = switch (place) {
        final CornerPlace corner => CornerRead(this, corner),
        ImagePlace() => CornerRead.inFrame(this),
      };
      _Replay(out, this, at, rect).from(top);
    }
    out.finish();
    for (var i = 0; i < halvings; i++) {
      builder.pop();
    }
    if (halvings > 0) builder.pop();
  }
}

// Adds what lies before a read's stop in a rect of the screen: past it,
// nothing of the frame lies under the glass.
final class _Replay {
  _Replay(this.out, this.copy, this.at, this.rect)
    : start = switch (copy.read.ground) {
        final ground? when encloses(ground.shown.inflate(moveSlack), rect) =>
          ground.order,
        _ => 0,
      },
      stop = copy.read.stop;

  final SceneOut out;
  final ReplayedCopy copy;

  // The copy where it is drawn, for the glass it holds.
  final CornerRead at;
  final Rect rect;

  // The ground that hides all below it in [rect], where one does.
  final int start;
  final int stop;

  void from(OpenNode top) {
    out.mark();
    top.enter(out, rect);
    children(top);
    out.leave();
  }

  // False once the replay reached the lead.
  bool children(OpenNode node) {
    final read = copy.read;
    for (var child = node.first; child != null; child = child.next) {
      if (child.order >= stop) return false;
      if (child.order < start && (child is! OpenNode || child.end <= start)) {
        continue;
      }
      switch (child) {
        case PictureNode(:final screen):
          final layer = child.layer as PictureLayer;
          // Glass moved its shadows into its slot this frame.
          if (!identical(layer.parent, node.layer)) continue;
          if (layer.picture == null || !meets(screen, rect)) continue;
          if (read.leavesOut(screen)) continue;
          if (!kReleaseMode) GlassWork.replayed++;
          out.picture(layer.picture!);
        case OutputNode(:final site?):
          copy._addRetainedSite(site, out, at);
        case OutputNode():
          break;
        case VolatileNode(
          kind: VolatileKind.texture,
          layer: final TextureLayer texture,
          :final screen,
        ):
          if (meets(screen, rect) && !read.leavesOut(screen)) {
            out.texture(texture);
          }
        case VolatileZone():
          break;
        case final SiteNode site:
          if (!site.holdsComposed &&
              site.end <= stop &&
              !meets(site.bounds, rect)) {
            continue;
          }
          out.mark();
          site.enter(out, rect);
          if (site.site.outputsInPlace) {
            copy._addRetainedSite(site.site, out, at);
          }
          final through = site.site.drawsChildren
              ? children(site)
              : site.end <= stop;
          out.leave();
          if (!through) return false;
        case final OpenNode open:
          if (!open.holdsComposed &&
              open.end <= stop &&
              !meets(open.bounds, rect)) {
            continue;
          }
          if (_addRetainedLayer(open)) continue;
          out.mark();
          // What clips the ground cuts nothing a copy over it shows.
          if (open is! ClipNode || open.order >= start) open.enter(out, rect);
          final through = children(open);
          out.leave();
          if (!through) return false;
      }
    }
    return true;
  }

  // Adds [open] as one layer the reader keeps between scenes, while it holds
  // no glass and nothing in it changed: a scroll moves rows, not what lies in
  // them. False where it has to be walked, as it is where the copy leaves some
  // of it out.
  bool _addRetainedLayer(OpenNode open) {
    final layers = out.retained;
    if (open.holdsComposed ||
        open.flatDrawsOtherwise ||
        open.contentAt == copy._form.frame ||
        layers.retains(open) ||
        open.end - open.order < _retainedLayers ||
        copy.read.hasGaps && _holdsLeftOut(open)) {
      return false;
    }
    final moves = open is ShiftNode;
    out.mark();
    if (moves) open.enter(out, rect);
    out.settle();
    final builder = out.builder;
    if (layers.take(open, open.contentAt) case final held?) {
      builder.addRetained(held);
    } else {
      layers.keep(open, open.contentAt, builder.pushOffset(0, 0));
      final inner = SceneOut(builder, null, layers);
      if (!moves) open.enter(inner, Rect.largest);
      _addWhole(open, inner);
      inner.finish();
      builder.pop();
    }
    out.leave();
    return true;
  }

  bool _holdsLeftOut(OpenNode node) {
    final read = copy.read;
    if (!meets(node.bounds, read.footprint)) return false;
    for (var child = node.first; child != null; child = child.next) {
      if (switch (child) {
        PictureNode(picture: _?, :final screen) => read.leavesOut(screen),
        final OpenNode open => _holdsLeftOut(open),
        _ => false,
      }) {
        return true;
      }
    }
    return false;
  }

  // All that [node] holds, wherever it lies now: the next frames' reads keep it
  // as it moves into them.
  void _addWhole(OpenNode node, SceneOut out) {
    for (var child = node.first; child != null; child = child.next) {
      switch (child) {
        case PictureNode(:final picture?):
          if (!kReleaseMode) GlassWork.replayed++;
          out.picture(picture);
        case final OpenNode open:
          out.mark();
          open.enter(out, Rect.largest);
          _addWhole(open, out);
          out.leave();
        default:
          break;
      }
    }
  }
}

// Fewer layers than this add no fewer calls to a scene held than walked: an
// offset and its picture take as many as an offset and a held layer.
const _retainedLayers = 3;

final class _Tile {
  _Tile(this.copy, this.imageRead)
    : _pixels = ImagePlace.reservedOf(copy.read.layout);

  final ReplayedCopy copy;
  final ImageReadFilter imageRead;
  final (int, int) _pixels;

  ReadLayout get layout => copy.read.layout;

  int get width => _pixels.$1;
  int get height => _pixels.$2;

  // The copy and the levels under it, from its top left.
  Size get reserved => Size(width.toDouble(), height.toDouble());

  // Set once packed.
  late ImagePlace place;

  Offset get offset => place.at;
  Rect get bounds => place.bounds;

  bool get filtered => imageRead is! PlainImage;

  // How far into the image, in its pixels, the copy reaches before it is
  // halved to its own pixels ([ReadLayout.halvings]), and glass it holds at
  // finer pixels than its own before that is halved into it: Impeller draws
  // a layer no further than the image it draws into. Cut there, a frost at a
  // copy of 8 x 8 or 16 x 16 pixels kept a part of what it held and left the
  // rest of its glass sharp, 182 to 190 levels off the frame
  // (clipped_image_read_test), and glass the width of the copy read half of
  // what it held and drew it at half its size (nested_level_bound_test).
  Offset get reach {
    final share = layout.share.toDouble();
    final drawn = (1 << layout.halvings).toDouble();
    var reach = offset + bounds.size.bottomRight(Offset.zero) * drawn;
    for (final inner in copy.read.nested) {
      if (inner.source is! SceneRead) continue;
      final corner = CornerPlace.nestedIn(
        inner.layout,
        CornerPlace.inFrame(layout),
      );
      if (corner == null || corner.layerHalvings == 0) continue;
      final finer = (1 << corner.layerHalvings).toDouble();
      final end =
          (corner.device.topLeft +
              corner.layerSize.bottomRight(Offset.zero) * finer -
              place.zero) /
          share;
      reach = Offset(max(reach.dx, end.dx), max(reach.dy, end.dy));
    }
    return reach;
  }

  bool get layered => layout.imageFilterBlurs;

  late final InPlaceFrost inPlace = frostInPlace(place);

  late final CopyLevelPasses? levels = switch (place.levels) {
    final strip? => CopyLevelPasses.of(strip, Offset.zero),
    null => null,
  };

  late final ui.ImageFilter? blur = blurInPlace(place);
}

// Every image drawn on its own costs the raster thread a render pass, a
// texture and a command buffer, and the GPU driver a submission.
final class _ImageCopies {
  // Sampling between pixels at a copy's edge reads no neighbour.
  static const int _gap = 2;
  static const int _rowWidth = 2048;
  static const int _maxHeight = 4096;

  // A copy that lies text on quarters of its pixels is drawn with its passes
  // into an image as far above and left of their pixels as the frame adds
  // the read's layers, where the read has a copy in the frame.
  static const _bias = Offset(
    ImpellerLayers.nestedOriginBias,
    ImpellerLayers.nestedOriginBias,
  );

  // The copies' blurs, held across frames: dart:ui converts each new filter
  // to a native one again.
  static final _blurs = <(double, double), ui.ImageFilter>{};

  static ui.ImageFilter _blur(double sigmaX, double sigmaY) {
    final key = (sigmaX, sigmaY);
    if (_blurs[key] case final held?) return held;
    if (_blurs.length >= 16) _blurs.clear();
    if (!kReleaseMode) GlassWork.filters++;
    return _blurs[key] = ui.ImageFilter.blur(
      sigmaX: sigmaX,
      sigmaY: sigmaY,
      tileMode: glassBlurTileMode,
    );
  }

  final _held = Map<Object, ImageCopy>.identity();

  // What the images keep of the frame between the scenes they are drawn from.
  final _layers = RetainedLayers();

  ImageCopy? held(GlassRead read) => _held[read.lead.id];

  /// Gives [read] the image [ImageCopy] that [carrier] holds.
  void share(GlassRead read, GlassRead carrier) {
    final copy = _held[carrier.lead.id]!;
    final id = read.lead.id;
    final own = _held[id];
    if (own != null &&
        own.image.isCloneOf(copy.image) &&
        own.placement == copy.placement) {
      return;
    }
    own?.image.dispose();
    _held[id] = copy.clone();
  }

  // Draws [tiles], which hold no glass one of them reads from an image not yet
  // drawn.
  void draw(List<_Tile> tiles) {
    final runs = <Object?, List<_Tile>>{};
    for (final tile in tiles) {
      runs
          .putIfAbsent(
            !tile.filtered
                ? null
                : (tile.imageRead.key, tile.layout.share, tile.layered),
            () => [],
          )
          .add(tile);
    }
    _pack(runs.values.toList());
  }

  void _pack(List<List<_Tile>> runs) {
    final batch = [for (final run in runs) ...run];
    final starts = Set<_Tile>.identity();
    for (final run in runs) {
      starts.add(run.first);
    }
    var start = 0;
    while (start < batch.length) {
      final tiles = <_Tile>[];
      var x = 0;
      var y = 0;
      var row = 0;
      var width = 0;
      for (final tile in batch.skip(start)) {
        final limit = tile.width > _rowWidth ? tile.width : _rowWidth;
        if (x > 0 && (x + tile.width > limit || starts.contains(tile))) {
          x = 0;
          y += row + _gap;
          row = 0;
        }
        if (tiles.isNotEmpty && y + tile.height > _maxHeight) break;
        tile.place = ImagePlace(
          tile.layout,
          Offset(x.toDouble(), y.toDouble()),
        );
        tiles.add(tile);
        x += tile.width + _gap;
        if (x - _gap > width) width = x - _gap;
        if (tile.height > row) row = tile.height;
      }
      start += tiles.length;
      var reach = Offset(width.toDouble(), (y + row).toDouble());
      for (final tile in tiles) {
        final own = tile.reach;
        reach = Offset(max(reach.dx, own.dx), max(reach.dy, own.dy));
      }
      _draw(tiles, reach.dx.ceil(), reach.dy.ceil());
    }
  }

  void _draw(List<_Tile> tiles, int width, int height) {
    if (!kReleaseMode) GlassWork.images++;
    final b = ui.SceneBuilder();
    void add(_Tile tile, Rect within) {
      b.pushClipRect(within, clipBehavior: Clip.hardEdge);
      tile.copy._replay(b, tile.place, tile.offset, _layers);
      b.pop();
    }

    final isolated = <_Tile>[];
    final layered = <(Object?, int), List<_Tile>>{};
    for (final tile in tiles) {
      if (!tile.filtered) {
        final filter = tile.inPlace.filter;
        final levels = tile.levels;
        final blur = tile.blur;
        final biased =
            tile.place.quartersText && tile.copy.read.inFrame != null;
        if (biased) b.pushOffset(-_bias.dx, -_bias.dy);
        if (filter == null && levels == null && blur == null) {
          add(tile, tile.bounds);
        } else {
          final size = tile.bounds.size;
          b.pushOffset(tile.offset.dx, tile.offset.dy);
          if (blur != null) {
            b.pushClipRect(Offset.zero & size, clipBehavior: Clip.hardEdge);
          }
          drawThroughCopyPasses(
            b,
            origin: Offset.zero,
            levels: levels,
            levelSize: tile.reserved,
            blur: blur,
            frost: filter,
            copySize: size,
            draw: () {
              b.pushClipRect(Offset.zero & size, clipBehavior: Clip.hardEdge);
              tile.copy._replay(b, tile.place, Offset.zero, _layers);
              b.pop();
            },
          );
          if (blur != null) b.pop();
          b.pop();
        }
        if (biased) b.pop();
      } else if (tile.layered) {
        layered
            .putIfAbsent((tile.imageRead.key, tile.layout.share), () => [])
            .add(tile);
      } else {
        isolated.add(tile);
      }
    }
    for (final group in layered.values) {
      if (!kReleaseMode) GlassWork.blurLayers++;
      final first = group.first;
      var bounds = first.bounds;
      for (final tile in group.skip(1)) {
        bounds = bounds.expandToInclude(tile.bounds);
      }
      if (!kReleaseMode) {
        GlassWork.addPass(
          LiquidGlassPassKind.blur,
          impellerBlurOver(bounds.size),
        );
      }
      b
        ..pushClipRect(bounds, clipBehavior: Clip.hardEdge)
        // Impeller takes an image filter's sigmas in the pixels it draws
        // into, whatever the canvas scale: here the copies' own.
        ..pushImageFilter(switch (first.imageRead) {
          BlurredImage(:final x, :final y) => _blur(
            x * first.layout.pixels,
            y * first.layout.pixels,
          ),
          _ => throw StateError('Images blurred alike are blurred.'),
        });
      for (final tile in group) {
        add(tile, tile.bounds);
      }
      b
        ..pop()
        ..pop();
    }
    // A copy's own filter stands under the view's scale, as the backdrop
    // filter it replaces does. In a layer around its copy it reads that layer
    // alone; drawn straight into the image, Impeller blurs the whole image.
    for (final tile in isolated) {
      final imageRead = tile.imageRead;
      final clip =
          imageRead.clip?.intersect(tile.place.rect) ?? tile.place.rect;
      // Impeller takes a backdrop filter's matrix about where its clip starts
      // once the canvas is moved, as the copy's place moves it. Starting the
      // canvas at the clip and carrying the filter there and back keeps the
      // matrix in the screen's coordinates.
      final there = Matrix4.translationValues(clip.left, clip.top, 0);
      final back = Matrix4.translationValues(-clip.left, -clip.top, 0);
      final filter = switch (imageRead) {
        FilteredImage(:final filter) => ui.ImageFilter.compose(
          outer: ui.ImageFilter.matrix(back.storage),
          inner: ui.ImageFilter.compose(
            outer: filter,
            inner: ui.ImageFilter.matrix(there.storage),
          ),
        ),
        BlurredImage(:final x, :final y) => _blur(x, y),
        PlainImage() => throw StateError('A plain image is not filtered.'),
      };
      if (!kReleaseMode) {
        GlassWork.addPass(
          LiquidGlassPassKind.blur,
          impellerBlurOver(clip.size),
        );
      }
      b.pushClipRect(tile.bounds, clipBehavior: Clip.antiAliasWithSaveLayer);
      add(tile, tile.bounds);
      b
        ..pushTransform(tile.place.screenToImage.multiplied(there).storage)
        ..pushClipRect(Offset.zero & clip.size, clipBehavior: Clip.hardEdge)
        ..pushBackdropFilter(filter, blendMode: imageRead.blendMode)
        ..pop()
        ..pop()
        ..pop()
        ..pop();
    }
    final scene = b.build();
    if (!kReleaseMode) {
      GlassWork.addPass(
        LiquidGlassPassKind.copy,
        LiquidGlassPassWork(passes: 1, pixels: width * height),
      );
    }
    final image = scene.toImageSync(width, height);
    scene.dispose();
    for (final tile in tiles) {
      final id = tile.copy.read.lead.id;
      _held[id]?.image.dispose();
      _held[id] = ImageCopy(
        image.clone(),
        tile.place,
        tile.filtered ? 0 : tile.inPlace.sigma,
      );
    }
    image.dispose();
  }

  void retain(Set<Object> keep) {
    _held.removeWhere((id, copy) {
      if (keep.contains(id)) return false;
      copy.image.dispose();
      return true;
    });
  }

  /// The frame's images are drawn.
  void drawn() => _layers.built();

  void dispose() {
    retain(const {});
    _layers.dispose();
  }
}

/// Draws a frame's [GlassPlan]: every route of the frame is a value in there.
@internal
final class GlassEmit {
  final _imageCopies = _ImageCopies();
  final _finisher = GlassFinisher();

  /// Whether the frame [clock] stands at shows glass otherwise under a plan
  /// that stands.
  bool isDue(FrameClock clock) => _finisher.isDue(clock);

  /// Whether a few more frames that change nothing would show glass finished.
  bool settles(FrameClock clock) => _finisher.settles(clock);

  final _backdropKeys = <BackdropKey>[];

  BackdropKey? _backdropKeyOf(GlassRead read) {
    final group = switch (read.source) {
      BackdropRead(:final group?) => group,
      _ => null,
    };
    if (group == null) return null;
    while (_backdropKeys.length <= group) {
      _backdropKeys.add(BackdropKey());
    }
    return _backdropKeys[group];
  }

  /// Tells each site of [form] its fate and draws what the reads need before
  /// the scene is built, the reads that nest the most last, so what a copy
  /// nests is drawn by then.
  void emit(
    GlassPlan plan,
    GlassForm form,
    PlanLedger ledger,
    FrameClock clock,
  ) {
    _finisher.begin(clock, plan.basis);
    final reads = plan.reads;
    var mostNesting = 0;
    final keep = Set<Object>.identity();
    for (final read in reads) {
      if (read.source is ImageRead) keep.add(read.lead.id);
      mostNesting = max(mostNesting, read.nesting);
    }
    _imageCopies.retain(keep);
    for (var i = 0; i < plan.fates.length; i++) {
      form.siteNodes[i].site.beginFate(plan.fates[i]);
    }
    FlutterGpuGeometryRenderer.flush();
    for (var nesting = 0; nesting <= mostNesting; nesting++) {
      final tiles = <_Tile>[];
      for (final read in reads) {
        if (read.nesting != nesting) continue;
        if (read.source case ImageRead(:final held)) {
          if (read.imageOf != null) continue;
          if (held && _imageCopies.held(read) != null) continue;
          tiles.add(
            _Tile(
              ReplayedCopy(read, form),
              read.lead.ask.look.imageRead ?? const PlainImage(),
            ),
          );
        }
      }
      if (tiles.isNotEmpty) _imageCopies.draw(tiles);
      for (final read in reads) {
        if (read.nesting == nesting && read.source is ImageRead) {
          if (read.imageOf case final carrier?) {
            _imageCopies.share(read, carrier);
          }
        }
      }
      for (final read in reads) {
        if (read.nesting != nesting) continue;
        form.siteNodes[read.lead.index].site.show(read, switch (read.source) {
          SceneRead() => ScenePixels(
            CornerRead.inFrame(ReplayedCopy(read, form)),
          ),
          ImageRead() => ImagePixels(
            _imageCopies.held(read)!,
            _finisher,
            stillSince: switch (ledger.reads[read.lead.id]!) {
              final memo => max(memo.changedAt, memo.askedAt),
            },
          ),
          BackdropRead() => BackdropPixels(_backdropKeyOf(read)),
        });
      }
    }
    _imageCopies.drawn();
  }

  /// Lets go of what the frame's reads hold.
  void dispose() => _imageCopies.dispose();
}
