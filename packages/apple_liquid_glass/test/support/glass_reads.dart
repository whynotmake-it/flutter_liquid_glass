import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'capturing_view.dart';

export 'capturing_view.dart' show skipWithoutCopies;

/// The window the glass host tests read copies in: a phone's width, 600
/// points tall, at 2x, which keeps their copies small.
const glassHostWindow = GlassTestWindow(
  '402 x 600 at 2x',
  size: Size(402, 600),
  devicePixelRatio: 2,
);

/// The glass reads of a test's frames, from its creation to the test's end.
final class GlassReadsProbe() {
  /// Listens to [LiquidGlassFrameReports] until the test ends.
  this {
    void listen(LiquidGlassFrameReport report) => _last = report;
    LiquidGlassFrameReports.addListener(listen);
    addTearDown(() => LiquidGlassFrameReports.removeListener(listen));
  }

  LiquidGlassFrameReport? _last;

  /// The last frame's report; fails the test when no frame reported glass.
  LiquidGlassFrameReport get last =>
      _last ?? fail('No frame reported its glass.');

  /// Pumps [count] paced frames of [glassPumpStep] ([pacedFrame]), in which
  /// the copies' raster work finishes.
  Future<void> pumpFrames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await pacedFrame(tester, glassPumpStep);
    }
  }

  /// Expects the last frame's glass to read, and none of it from the
  /// backdrop.
  void expectReadsCopies() {
    final report = last;
    expect(report.reads, isNotEmpty);
    expect(
      report.reads.map((read) => read.source),
      everyElement(isNot(LiquidGlassReadSource.backdrop)),
    );
  }
}
