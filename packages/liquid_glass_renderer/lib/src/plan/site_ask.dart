import 'dart:math' as math;
import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:meta/meta.dart';

/// What a filter of glass holds that no other site's does.
@immutable
final class GlassLook {
  /// The look of glass.
  const GlassLook({
    this.drawsBand = false,
    this.tint,
    this.census = ShapeCensus.one,
  });

  /// Whether this glass's shader can draw a scroll edge beside it.
  final bool drawsBand;

  /// The tint, which one filter can draw per shape, but not beside a band.
  final Object? tint;

  /// What the glass is.
  final ShapeCensus census;

  @override
  bool operator ==(Object other) =>
      other is GlassLook &&
      other.drawsBand == drawsBand &&
      other.tint == tint &&
      other.census == census;

  @override
  int get hashCode => Object.hash(drawsBand, tint, census);
}

/// What one filter's uniforms must share.
@immutable
final class FilterLook {
  /// Creates a look.
  const FilterLook({
    required this.key,
    required this.need,
    this.imageRead,
    this.glass,
  });

  /// No look of its own: a site that draws nothing through a filter, or
  /// draws its own filter over a copy read as it is, at the screen's pixels
  /// (`PlainNeed`'s share), as an app's shader does.
  static const FilterLook none = FilterLook(key: null, need: PlainNeed());

  /// Equal for glass one shader's uniforms can draw, its tint aside.
  final Object? key;

  /// What its read's copy has to be.
  final CopyNeed need;

  /// What a read of this site that can only come from an image does to it,
  /// or null where a read of it may come from the scene: glass that blurs a
  /// copy by itself.
  final ImageReadFilter? imageRead;

  /// Whether a read of it can only come from an image ([imageRead]).
  bool get imageOnly => imageRead != null;

  /// What it holds as glass, or null for a site that is not glass.
  final GlassLook? glass;

  /// How many shapes it adds to a shared atlas: none for a site that is not
  /// glass.
  int get shapes => glass?.census.shapes ?? 0;

  /// The least sigma, in logical pixels, it blurs what it shows by,
  /// whichever way: its shader's frost or blur, or its image read's blur, the
  /// lesser axis of one.
  double get blurSigma => switch (imageRead) {
    BlurredImage(:final x, :final y) => math.max(
      need.leastBlur,
      math.min(x, y),
    ),
    _ => need.leastBlur,
  };

  @override
  bool operator ==(Object other) =>
      other is FilterLook &&
      other.key == key &&
      other.need == need &&
      other.imageRead == imageRead &&
      other.glass == glass;

  @override
  int get hashCode => Object.hash(key, need, imageRead, glass);
}

/// What a site asks of a frame, in the screen's logical pixels.
///
/// A site makes one each frame and the form keeps the last while they are
/// equal, so the plan's inputs from a site changed exactly when its ask did.
@immutable
final class SiteAsk {
  /// Creates the ask of a site that draws this frame.
  const SiteAsk({
    required this.drawn,
    required this.reads,
    this.look = FilterLook.none,
    this.role,
    this.noJoin,
    this.groupsBackdrop = true,
    this.paints,
    this.clip,
    this.backdropOnly = false,
  }) : hidden = false;

  const SiteAsk._none()
    : drawn = Rect.zero,
      reads = Rect.zero,
      look = FilterLook.none,
      role = null,
      noJoin = null,
      groupsBackdrop = false,
      backdropOnly = false,
      paints = null,
      clip = null,
      hidden = true;

  /// A site that draws nothing this frame.
  static const SiteAsk none = SiteAsk._none();

  /// What it paints.
  final Rect drawn;

  /// What it reads.
  final Rect reads;

  /// What its filter must share.
  final FilterLook look;

  /// What the other sites of its read use of it, if they can use any.
  final SiteRole? role;

  /// What keeps it out of every group, if anything does.
  final NoJoin? noJoin;

  /// Whether its backdrop read may share one backdrop read with the glass
  /// beside it: it draws through its geometry or a band's paint that the shared
  /// filter takes.
  final bool groupsBackdrop;

  /// Whether its read can only be the backdrop: it lies turned on the
  /// screen, where no copy lines up with it, or no copy can replay it.
  final bool backdropOnly;

  /// Equal while what it paints is the same in place: what a read over it
  /// holds of it.
  final Object? paints;

  /// The clips between the site's layer and where it draws its read, which
  /// the walk does not pass on its way to the site, or null for none.
  final Rect? clip;

  /// Whether it draws nothing this frame.
  final bool hidden;

  @override
  bool operator ==(Object other) =>
      other is SiteAsk &&
      other.drawn == drawn &&
      other.reads == reads &&
      other.look == look &&
      other.role == role &&
      other.noJoin == noJoin &&
      other.groupsBackdrop == groupsBackdrop &&
      other.backdropOnly == backdropOnly &&
      other.paints == paints &&
      other.clip == clip &&
      other.hidden == hidden;

  @override
  int get hashCode => Object.hash(
    drawn,
    reads,
    look,
    role,
    noJoin,
    groupsBackdrop,
    backdropOnly,
    paints,
    clip,
    hidden,
  );
}

/// What the other sites of a read use of one of them.
@immutable
sealed class SiteRole {
  const SiteRole();
}

/// Glass, which draws the read it is the first glass of, with every site the
/// read holds.
///
/// What draws the read is the renderer's, which extends this role: the plan
/// tells one glass from another and nothing more.
abstract base class GlassSiteRole extends SiteRole {
  /// Creates the role.
  const GlassSiteRole();
}

/// A scroll edge that the glass over it can draw in its own filter.
final class BandSiteRole extends SiteRole {
  /// Creates the role of a band that looks like [look].
  const BandSiteRole(this.look);

  /// How it looks where it lies this frame.
  final BandLook look;

  @override
  bool operator ==(Object other) => other is BandSiteRole && other.look == look;

  @override
  int get hashCode => look.hashCode;
}

/// A site: one layer of the frame whose drawing the plan decides, the glass
/// of one glass layer or one backdrop filter (a scroll edge's band, a frost,
/// fake glass drawn in a layer). It lives as long as its layer, under one
/// [id]. Each frame it is met once, in paint order, makes one [SiteAsk] and
/// is given one [SiteFate]: hidden, leading a read, or drawn by the read
/// another site leads.
///
/// These are its facts: where the form found it and what it asks. The plan
/// reads them; the form that walks the frame writes them.
abstract base class SiteFacts {
  /// Stable while the site lives; the ledger's key.
  Object get id;

  /// Its place in paint order.
  int get order;

  /// The order of the last thing painted under its body.
  int get floor;

  /// Inherited alpha, filters and clips.
  StateChain get state;

  /// Whether its read may come only from an image or the backdrop: its look
  /// reads only an image, or it fades, and Impeller drops an opacity handed
  /// down to the filter a scene read draws through.
  bool get readsNoScene => ask.look.imageOnly || state.fades;

  /// The clip around what it draws on the screen, if any: the clips the walk
  /// found around it and those its [ask] names below it.
  Rect? get clip;

  /// Its index in the frame's sites and in [GlassPlan.fates].
  int get index;

  /// What its site asks this frame.
  SiteAsk get ask;

  /// Whether it is a scroll edge glass over it can draw.
  bool get isBand => ask.role is BandSiteRole;
}

/// What a kind of layer lets a read over it be.
enum ReadLimit {
  /// Anything: pictures and known containers.
  none,

  /// Added to the scene again but not recorded: a texture.
  sceneOnly,

  /// Cannot be drawn twice: a platform view, a foreign backdrop filter or a
  /// layer type the composer does not know.
  backdropOnly;

  /// Whether a read under this limit keeps to the backdrop: one that may not
  /// read the scene has only an image to fall back on.
  bool keepsToBackdrop({required bool noScene}) =>
      this == backdropOnly || (noScene && this == sceneOnly);
}

/// Inherited alpha, filters and clips, one link per layer that adds any.
///
/// Links are shared while a layer's value holds, so siblings compare by
/// identity first.
final class StateChain {
  /// Adds [token] under [parent], an opacity short of whole where [fades].
  StateChain(this.parent, this.token, {bool fades = false})
    : fades = fades || (parent?.fades ?? false);

  /// The state outside every layer.
  static final StateChain root = StateChain(null, null);

  /// The link above.
  final StateChain? parent;

  /// The value this link adds.
  final Object? token;

  /// Whether an opacity short of whole lies among these links.
  final bool fades;

  /// Whether both chains hold equal values in the same order.
  bool same(StateChain other) {
    StateChain? a = this;
    StateChain? b = other;
    while (true) {
      if (identical(a, b)) return true;
      if (a == null || b == null) return false;
      if (a.token != b.token) return false;
      a = a.parent;
      b = b.parent;
    }
  }
}

/// Why a site can never share a filter.
enum NoJoin {
  /// Part of a fused field, or its shapes have appearances of their own.
  field,

  /// Its glow is drawn per surface.
  glow,

  /// Its backdrop shrinks, pulls or parts around its own center.
  ownCenter,

  /// Its shadows fade with their shape, cut outside a filter drawn later.
  fadingShadows,

  /// It has no geometry yet, or draws through no filter it could share.
  noGeometry,

  /// Scaled, so its shapes lie in no atlas the others share.
  scaled,
}

/// What an image read draws alike under: the filter image reads share and
/// how its output composites ([ImageReadFilter.look]).
typedef ImageReadLook = ({Object? key, BlendMode blendMode});

/// What a read that can only come from an image does to it, past the plain
/// copy glass blurs by itself.
@immutable
sealed class ImageReadFilter {
  const ImageReadFilter();

  /// What image reads under one filter share, or null for a plain image.
  Object? get key;

  /// Where the filter applies on the screen, the whole image when null.
  Rect? get clip => null;

  /// How the filter's output composites over the image.
  BlendMode get blendMode => BlendMode.src;

  /// What an image of it draws alike under.
  ImageReadLook get look => (key: key, blendMode: blendMode);
}

/// A plain copy, which what reads it composites as it needs to.
final class PlainImage extends ImageReadFilter {
  /// A plain copy.
  const PlainImage();

  @override
  Object? get key => null;

  @override
  bool operator ==(Object other) => other is PlainImage;

  @override
  int get hashCode => (PlainImage).hashCode;
}

/// An image blurred by a mirrored Gaussian of [x] and [y] logical pixels.
final class BlurredImage extends ImageReadFilter {
  /// An image blurred by [x] and [y].
  const BlurredImage(this.x, this.y);

  /// The sigma along x, in logical pixels.
  final double x;

  /// The sigma along y, in logical pixels.
  final double y;

  @override
  Object? get key => (x, y);

  @override
  bool operator ==(Object other) =>
      other is BlurredImage && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// An image under [filter], applied as a backdrop filter over it.
final class FilteredImage extends ImageReadFilter {
  /// An image under [filter] in [clip], composited by [blendMode].
  const FilteredImage({
    required this.filter,
    this.clip,
    this.blendMode = BlendMode.src,
  });

  /// The filter.
  final ImageFilter filter;

  @override
  final Rect? clip;

  @override
  final BlendMode blendMode;

  @override
  Object? get key => filter;

  @override
  bool operator ==(Object other) =>
      other is FilteredImage &&
      other.filter == filter &&
      other.clip == clip &&
      other.blendMode == blendMode;

  @override
  int get hashCode => Object.hash(filter, clip, blendMode);
}
