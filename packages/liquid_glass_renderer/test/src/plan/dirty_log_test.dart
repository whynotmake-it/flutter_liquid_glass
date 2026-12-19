import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/plan/scenery.dart';

Rect _cell(int column, {int row = 0}) =>
    Rect.fromLTWH(column * 40.0, row * 40.0, 10, 10);

bool _naiveMeets(List<(int, Rect)> all, int before, Rect footprint) => all.any(
  (span) =>
      span.$1 < before &&
      !span.$2.isEmpty &&
      !footprint.isEmpty &&
      span.$2.overlaps(footprint),
);

void main() {
  test('a rect a span of no later order holds is kept once', () {
    final log = DirtyLog()
      ..add(4, const Rect.fromLTWH(0, 0, 100, 100))
      ..add(4, const Rect.fromLTWH(0, 0, 100, 100))
      ..add(7, const Rect.fromLTWH(10, 10, 20, 20));
    expect(log.length, 1);

    log.add(3, const Rect.fromLTWH(10, 10, 20, 20));
    expect(log.length, 2, reason: 'it changed before the span holding it');
    expect(log.meets(4, const Rect.fromLTWH(15, 15, 1, 1)), isTrue);
  });

  test('answers as every rect it was given does, while it does not merge', () {
    final random = math.Random(7);
    for (var seed = 0; seed < 2000; seed++) {
      final log = DirtyLog();
      final all = <(int, Rect)>[];
      final count = 1 + random.nextInt(30);
      for (var i = 0; i < count; i++) {
        final order = random.nextInt(8);
        final rect = Rect.fromLTWH(
          random.nextInt(6) * 10.0,
          random.nextInt(6) * 10.0,
          random.nextInt(4) * 10.0,
          random.nextInt(4) * 10.0,
        );
        if (log.length == DirtyLog.capacity) break;
        log.add(order, rect);
        all.add((order, rect));
      }
      for (var probe = 0; probe < 40; probe++) {
        final before = random.nextInt(10);
        final footprint = Rect.fromLTWH(
          random.nextInt(7) * 10.0 - 5,
          random.nextInt(7) * 10.0 - 5,
          random.nextInt(3) * 10.0 + 1,
          random.nextInt(3) * 10.0 + 1,
        );
        expect(
          log.meets(before, footprint),
          _naiveMeets(all, before, footprint),
          reason: 'seed $seed: $before $footprint',
        );
      }
    }
  });

  test('past its capacity a rect joins the span it grows least', () {
    final log = DirtyLog();
    for (var i = 0; i < DirtyLog.capacity; i++) {
      log.add(10 + i, _cell(i));
    }
    log.add(40, _cell(0, row: 1));

    expect(log.length, DirtyLog.capacity);
    expect(
      log.meets(11, _cell(0, row: 1)),
      isTrue,
      reason: 'the smaller order',
    );
    for (var i = 1; i < DirtyLog.capacity; i++) {
      expect(
        log.meets(1 << 30, _cell(i, row: 1)),
        isFalse,
        reason: 'column $i of the row below',
      );
    }
  });

  test('past its capacity answers at least what it was given', () {
    final random = math.Random(11);
    for (var seed = 0; seed < 500; seed++) {
      final log = DirtyLog();
      final all = <(int, Rect)>[];
      for (var i = 0; i < 40; i++) {
        final order = random.nextInt(50);
        final rect = Rect.fromLTWH(
          random.nextInt(40) * 10.0,
          random.nextInt(80) * 10.0,
          1 + random.nextInt(50) * 1.0,
          1 + random.nextInt(50) * 1.0,
        );
        log.add(order, rect);
        all.add((order, rect));
      }
      expect(log.length, lessThanOrEqualTo(DirtyLog.capacity));
      for (final (order, rect) in all) {
        expect(log.meets(order + 1, rect), isTrue, reason: 'seed $seed');
      }
    }
  });
}
