import 'package:flutter/foundation.dart';

/// A kind of pass the glass of a frame draws, in a frame's report.
enum LiquidGlassPassKind {
  /// The layers under glass drawn again into a copy, or into an image.
  copy,

  /// The blur and fill levels a copy carries beside it: up to three passes,
  /// one that averages the copy into its finer levels, one into the coarser
  /// levels and the fill levels, and one between for fill levels read as
  /// rows.
  levels,

  /// A frost drawn into a copy at its own pixels.
  frost,

  /// Impeller's blur of a copy that has no room for its levels, or of an
  /// image.
  blur,

  /// A layer that halves a copy into a coarser one.
  halving,

  /// The glass shader, or a filter's own pass, drawing what a read holds:
  /// a copy, an image or the backdrop.
  glass,

  /// Glass that draws the same frame after frame, shown from an image of what
  /// its shader drew: no pass of its own, and one texel a pixel.
  finished,

  /// A read of the backdrop: Impeller ends the pass the glass draws into and
  /// starts it again over what it drew, once for each backdrop the reads of
  /// a frame share. Counted over the view.
  backdrop,
}

/// What passes of one kind drew in a frame.
@immutable
final class LiquidGlassPassWork {
  /// Creates the work of [passes] passes that wrote [pixels] pixels and read
  /// [reads] texels.
  const LiquidGlassPassWork({this.passes = 0, this.pixels = 0, this.reads = 0});

  /// How many passes, each an offscreen target.
  final int passes;

  /// The pixels they wrote, in the pixels of the targets they drew into.
  final int pixels;

  /// The texels they read; a bilinear read between two texels counts once.
  /// Left at 0 where a pass's reads are not counted: the glass shader's and
  /// Impeller's blur's, which a frame's pixels stand for.
  final int reads;

  /// The work of both.
  LiquidGlassPassWork operator +(LiquidGlassPassWork other) =>
      LiquidGlassPassWork(
        passes: passes + other.passes,
        pixels: pixels + other.pixels,
        reads: reads + other.reads,
      );

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassPassWork &&
      other.passes == passes &&
      other.pixels == pixels &&
      other.reads == reads;

  @override
  int get hashCode => Object.hash(passes, pixels, reads);

  @override
  String toString() => 'passes $passes  pixels $pixels  reads $reads';
}
