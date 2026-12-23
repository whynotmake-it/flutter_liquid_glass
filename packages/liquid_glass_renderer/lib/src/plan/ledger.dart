import 'dart:ui';

import 'package:liquid_glass_renderer/src/plan/compile.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/scenery.dart';

/// What is kept between frames for the decisions, with one writer:
/// [compilePlan] returns edits and the composer applies them.
final class PlanLedger {
  /// Per read's lead.
  final Map<Object, ReadMemo> reads = Map.identity();
}

/// What a read's lead remembers.
final class ReadMemo {
  /// The frame what its glass reads last changed.
  int changedAt = 0;

  /// The frame the glass drawn from it last asked for anything but to move
  /// along with all it shows.
  int askedAt = 0;

  /// What it shows on its ground (`LiquidGlassGroundLayer`), or null where
  /// it lies on none or nothing needs it: a read that shows the same moved
  /// aside by whole pixels keeps its image and moves it along.
  ReadSight? sight;

  /// Holds that ended before they paid for their image, in a row.
  int misses = 0;

  /// The frame its image was drawn, if it has one.
  int? boughtAt;

  /// Whether its image was bought before the read held still long enough to
  /// pay for it, by the pass budget or for a copy that shows what it cuts off
  /// its glass: losing that image is no miss.
  bool boughtEarly = false;

  /// Where its copy's pixels lay: its image's, if it has one.
  ReadLayout? layout;

  /// The part of its image's room nothing changed in since the image was
  /// drawn, which the image still serves. A copy holds more than its glass
  /// reads so that glass on the move finds it; a change out there costs the
  /// image that part and nothing else.
  ///
  /// NEAR: the levels of an image mix the cells at the edge of what the glass
  /// reads with what lay past it as the image was drawn, as they do for an
  /// image nothing changed around.
  Rect? fresh;

  /// Where its image lacks what lies there now, between the glass that shares
  /// it: what it left out ([GlassRead.leavesOut]) and what changed since.
  /// Glass that comes to read there needs it drawn again.
  List<Rect> stale = const [];

  /// What its glass read as its image was drawn ([GlassRead.partReads]): once
  /// that moved in it, the image may hold what now lies between the glass.
  List<Rect> drawnFor = const [];

  /// Whether its image holds what of its ground lies past the screen's edge
  /// (`GlassRead.edge`).
  bool pastScreen = false;

  /// The frame this memo was last used, to forget leads that left.
  int seenAt = 0;

  /// The leads of the reads it holds, each with whether it read an image: a
  /// copy draws a read that reads the scene from a cut of that read's copy
  /// (`ReadLayout.nestedIn`), unlike the read's own image.
  List<(Object, bool)> nested = const [];

  /// Where its footprint was a frame ago, to see how fast it moves.
  Rect? lastFootprint;

  // Its lead leads no read this frame, so its image is gone. How long it waits
  // for the next stays known.
  void _letGo() => this
    ..layout = null
    ..boughtAt = null
    ..fresh = null
    ..stale = const []
    ..drawnFor = const [];

  /// This memo seen again at [frame], which kept its plan, what it reads
  /// last changed at [changedAt] and its glass at [askedAt], its image
  /// [fresh], what it holds [stale] and what it shows its [sight].
  ReadMemo seen(
    int frame, {
    required int changedAt,
    required int askedAt,
    required Rect? fresh,
    required List<Rect> stale,
    required ReadSight? sight,
  }) => ReadMemo()
    ..changedAt = changedAt
    ..askedAt = askedAt
    ..sight = sight
    ..fresh = fresh
    ..stale = stale
    ..drawnFor = drawnFor
    ..misses = misses
    ..boughtAt = boughtAt
    ..boughtEarly = boughtEarly
    ..layout = layout
    ..pastScreen = pastScreen
    ..seenAt = frame
    ..nested = nested
    ..lastFootprint = lastFootprint;
}

/// Edits to a [PlanLedger] that [compilePlan] asks for.
final class PlanLedgerEdits {
  static const int _forgetAfterFrames = 120;

  /// The memos to write, by lead.
  final Map<Object, ReadMemo> writes = Map.identity();

  /// Applies the edits, and forgets leads gone for a while.
  void applyTo(PlanLedger ledger, int frame) {
    ledger.reads.addAll(writes);
    if (ledger.reads.length <= writes.length) return;
    ledger.reads.removeWhere((lead, memo) {
      if (!writes.containsKey(lead)) memo._letGo();
      return frame - memo.seenAt > _forgetAfterFrames;
    });
  }
}
