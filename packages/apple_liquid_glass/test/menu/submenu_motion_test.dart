import 'dart:convert';
import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_placed.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_values.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_content.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../motion_laws/support/onset.dart' show rms;
import '../motion_laws/support/trace.dart';
import '../support/fixtures.dart';
import 'menu_stage.dart';

final _sub = submenuEntries();

final _cardContainer =
    (jsonDecode(Fixtures.read('$menuApiFixtures/card-container.json'))
            as Map<String, Object?>)['records']!
        as Map<String, Object?>;

MenuMotion _motion(
  List<GlassMenuEntry> entries, {
  MenuTuning tuning = MenuTuning.standard,
}) {
  final content = MenuContent(onChanged: ({required bool animate}) {});
  content.entries = entries;
  final motion = MenuMotionInternal.create(
    tuning: tuning,
    source: MenuSource(
      Rect.fromCenter(
        center: const Offset(201, 150),
        width: 48,
        height: 48,
      ),
    ),
    layout: content.root,
    bounds: const Size(402, 874),
    padding: const EdgeInsets.only(top: 62, bottom: 34),
  );
  motion.submenuLayout = content.submenu;
  return motion;
}

/// A touch fed to [motion] as the open menu's layer feeds it: the motion
/// follows the finger, and at the lift the layer's decision comes as a
/// command. A touch that landed on the list, a row, a header or a gap,
/// chooses the row it lifts from, as the menu's rows do, and one that
/// chooses no row closes the menu or sends a card back as the layer's
/// off-row rules do.
final class _Touch(final MenuMotion motion) {
  MenuArea? _from;

  void down(double t, Offset at) {
    _from = motion.areaAt(at);
    motion.pointerDown(t, at);
  }

  void move(double t, Offset at) => motion.pointerMove(t, at);

  void up(double t, Offset at) {
    motion.pointerUp(t);
    final to = motion.areaAt(at);
    final row = _from == MenuArea.list ? motion.rowAt(at) : null;
    if (row != null) {
      motion.select(t, row);
    } else if (to == MenuArea.beside &&
        (_from == MenuArea.beside || _from == MenuArea.list)) {
      motion.backAfterRelease(t);
    } else if (_from == MenuArea.off ||
        (_from == MenuArea.list && to == MenuArea.off && motion.topCard == 0)) {
      motion.closeAfterRelease(t);
    }
  }
}

/// Replays [name]: the first stroke opens the menu (at its lift, without
/// the tap delay), every later touch is fed at its time, shifted by the
/// difference between our menu's top and the device's; [check] runs at
/// every logged frame after the second stroke starts.
void _replay(
  String name,
  MenuMotion motion,
  void Function(double t, TraceRow frame) check, {
  double? deviceTop,
}) {
  final rows = menuRecording(name);
  final touches = rows.where((r) => r['k'] == 'touch');
  final lift = touches.firstWhere((r) => r['phase'] == 3);
  final menu = rows.firstWhere(
    (r) => r['k'] == 'frame' && r['cls'] == 'menu',
  );
  final t0 = lift.t;
  motion.open(0, sourceScale: 1);
  motion.advance(1);
  final top = deviceTop ?? menu.d('y') - menu.d('h') / 2;
  final dy = motion.menuRect.top - top;
  final touch = _Touch(motion);
  var started = false;
  for (final row in rows) {
    final t = row.t - t0;
    if (t <= 1) continue;
    if (row['k'] == 'touch') {
      final at = Offset(row.d('x'), row.d('y') + dy);
      switch (row['phase']) {
        case 0:
          started = true;
          touch.down(t, at);
        case 1:
          touch.move(t, at);
        case 3:
          touch.up(t, at);
      }
    } else if (row['k'] == 'frame' && started) {
      motion.advance(t);
      check(t, row);
    }
  }
}

Rect _windowCard(MenuMotion motion, int index) {
  final card = motion.cards[index];
  final width = motion.menuWidth;
  final local = index == 0
      ? Rect.fromLTWH(0, 0, width, motion.visibleRootHeight)
      : card.rect;
  final content = motion.contentRect;
  final scale = motion.contentScale;
  return Rect.fromLTWH(
    content.left + (width / 2 + (local.left - width / 2) * card.scale) * scale,
    content.top + local.top * card.scale * scale,
    local.width * card.scale * scale,
    local.height * card.scale * scale,
  );
}

/// The id of the root list view in capture [name].
String _listViewId(String name) {
  final view = menuRecording(
    name,
  ).firstWhere((r) => r['cls'] == 'menuList');
  return '${view['id']}';
}

void main() {
  group('submenu motion (device frames)', () {
    test('a tap opens the card: the menu grows, the root shrinks', () {
      final motion = _motion(_sub);
      final heights = <double>[];
      final widths = <double>[];
      final cardErrors = <double>[];
      final rootId = _listViewId('mm-sub-tap');
      _replay('mm-sub-tap', motion, (t, frame) {
        if (t > 4.5) return;
        if (frame['cls'] == 'menu') {
          final q = motion.cards.length < 2 ? 0.0 : motion.cards[1].progress;
          heights.add(q - (frame.d('h') - 250) / 37.2);
        }
        if (frame['cls'] == 'menuList') {
          if ('${frame['id']}' == rootId) {
            widths.add(motion.rootBlob.rect.width - frame.d('w'));
          } else if (motion.cards.length > 1) {
            final card = motion.cards[1].rect;
            cardErrors.add(card.width - frame.d('w'));
            cardErrors.add(card.height - frame.d('h'));
          }
        }
      });
      expect(motion.cards.length, 2);
      expect(heights.length, greaterThan(20));
      expect(rms(heights), lessThan(0.01), reason: 'card progress');
      expect(rms(widths), lessThan(0.1), reason: 'root list width');
      expect(cardErrors.length, greaterThan(20));
      expect(rms(cardErrors), lessThan(1), reason: 'card frame');
    });

    test('the root glass width and height replay the native parent list', () {
      final motion = _motion([
        ..._sub,
        GlassMenuWidget(
          height: 62,
          builder: (BuildContext context) => const SizedBox.shrink(),
        ),
      ]);
      final errors = <double>[];
      final rootId = _listViewId('mm-sub-tap');
      _replay('mm-sub-tap', motion, (t, frame) {
        if (t > 4.5 ||
            frame['cls'] != 'menuList' ||
            '${frame['id']}' != rootId) {
          return;
        }
        errors.add(motion.rootBlob.rect.width - frame.d('w'));
        errors.add(motion.rootBlob.rect.height - frame.d('h'));
      });
      expect(errors.length, greaterThan(40));
      expect(rms(errors), lessThan(0.1));
    });

    test('the header sends the card back into its row', () {
      final motion = _motion(_sub);
      final errors = <double>[];
      String? cardId;
      var back = false;
      _replay('mm-sub-back', motion, (t, frame) {
        if (frame['cls'] != 'menuList') return;
        if (frame.d('h') > 200 && frame.d('h') < 215) {
          cardId = '${frame['id']}';
        }
        if ('${frame['id']}' != cardId || motion.cards.length < 2) return;
        if (frame.d('h') < 205) back = true;
        if (!back) return;
        final card = motion.cards[1].rect;
        errors.add(card.height - frame.d('h'));
        errors.add(card.width - frame.d('w'));
      });
      expect(errors.length, greaterThan(20));
      expect(rms(errors), lessThan(1.5));
    });

    test('a deeper card grows on its own spring', () {
      final motion = _motion(_sub);
      final errors = <double>[];
      _replay('mm-sub-deeper', motion, (t, frame) {
        if (frame['cls'] != 'menuList') return;
        if (motion.cards.length < 3 || t > 5) return;
        if (frame.d('w') < 229 || frame.d('h') > 168) return;
        if (frame.d('w') > 249.9 && frame.d('h') > 165) return;
        final card = motion.cards[2].rect;
        errors.add(card.height - frame.d('h'));
      });
      expect(errors.length, greaterThan(8));
      expect(rms(errors), lessThan(2));
      expect(
        motion.cards.first.scale,
        moreOrLessEquals(0.97 * 0.97, epsilon: 1e-3),
      );
    });
  });

  group('live resize (device frames)', () {
    test('added rows grow the menu, a removed one shrinks it', () {
      var count = 3;
      final content = MenuContent(onChanged: ({required bool animate}) {});
      List<GlassMenuEntry> entries() => [
        for (var i = 0; i < count; i++)
          GlassMenuItem(title: 'Row $i', keepsMenuOpen: true),
      ];
      content.entries = entries();
      final motion = MenuMotion(
        source: MenuSource(
          Rect.fromCenter(
            center: const Offset(201, 150),
            width: 48,
            height: 48,
          ),
        ),
        layout: content.root,
        bounds: const Size(402, 874),
        padding: const EdgeInsets.only(top: 62, bottom: 34),
      );
      motion.submenuLayout = content.submenu;
      final rows = menuRecording('mm-resize');
      final t0 = rows
          .firstWhere(
            (r) => r['k'] == 'touch' && r['phase'] == 3,
          )
          .t;
      motion.open(0, sourceScale: 1);
      motion.advance(1);
      final errors = <double>[];
      final segments = <int, List<double>>{};
      final start = motion.menuRect.height;
      double? deviceStart;
      var touches = 0;
      for (final row in rows) {
        final t = row.t - t0;
        if (t <= 1) continue;
        if (row['k'] == 'evt') {
          touches++;
          count += row['title'] == 'Add row' ? 1 : -1;
          content.entries = entries();
          motion.updateLayout(t);
        } else if (row['k'] == 'touch' && touches == 3) {
          break;
        } else if (row['k'] == 'frame' && row['cls'] == 'menu') {
          motion.advance(t);
          deviceStart ??= row.d('h');
          errors.add(
            motion.menuRect.height - start - (row.d('h') - deviceStart),
          );
          (segments[touches] ??= []).add(errors.last);
        }
      }
      expect(errors.length, greaterThan(100));
      expect(rms(segments[1]!), lessThan(0.5), reason: 'first row added');
      expect(rms(segments[3]!), lessThan(0.3), reason: 'row removed');
      expect(
        rms(segments[2]!),
        lessThan(6),
        reason:
            'the second add started 0.02 s earlier after its action on the '
            'device than the first: the delay jitters with the display link',
      );
    });
  });
  group('continuous resize', () {
    List<GlassMenuEntry> rows(int count) => [
      for (var i = 0; i < count; i++)
        GlassMenuItem(title: 'Row $i', keepsMenuOpen: true),
    ];

    MenuMotion open(MenuContent content) {
      final motion = MenuMotion(
        source: MenuSource(
          Rect.fromCenter(
            center: const Offset(201, 150),
            width: 48,
            height: 48,
          ),
        ),
        layout: content.root,
        bounds: const Size(402, 874),
        padding: const EdgeInsets.only(top: 62, bottom: 34),
      );
      motion.submenuLayout = content.submenu;
      motion.open(0, sourceScale: 1);
      motion.advance(1);
      return motion;
    }

    test('content that grows every frame grows the menu while it grows', () {
      final content = MenuContent(onChanged: ({required bool animate}) {});
      content.entries = rows(2);
      final motion = open(content);
      final start = motion.visibleRootHeight;
      var t = 1.0;
      for (var count = 3; count <= 7; count++) {
        t += 1 / 60;
        content.entries = rows(count);
        motion.updateLayout(t);
      }
      expect(motion.visibleRootHeight, greaterThan(start));
      motion.advance(t + 2);
      expect(
        motion.visibleRootHeight,
        moreOrLessEquals(content.root(reversed: false).height, epsilon: 0.01),
      );
    });

    test('a change taken back before its delay resizes nothing', () {
      final content = MenuContent(onChanged: ({required bool animate}) {});
      content.entries = rows(3);
      final motion = open(content);
      final start = motion.visibleRootHeight;
      content.entries = rows(4);
      motion.updateLayout(1.001);
      content.entries = rows(3);
      motion.updateLayout(1.002);
      for (var t = 1.01; t < 2; t += 0.01) {
        motion.advance(t);
        expect(motion.visibleRootHeight, moreOrLessEquals(start));
      }
    });
  });
  group('touches around a submenu, as on an iPhone 16 Pro', () {
    MenuMotion opened() {
      final motion = _motion([
        ..._sub,
        for (var i = 0; i < 5; i++) GlassMenuItem(title: 'Row $i'),
      ]);
      motion.open(0, sourceScale: 1);
      motion.advance(1);
      final more =
          motion.menuRect.topLeft + elementRect(motion.layout, 'More').center;
      final touch = _Touch(motion);
      touch.down(1, more);
      touch.up(1.02, more);
      motion.advance(3);
      expect(motion.cards, hasLength(2));
      return motion;
    }

    Rect shownCard(MenuMotion motion) {
      final rest = motion.cards[1].rect.shift(motion.menuRect.topLeft);
      final flex = motion.cardFlex(1);
      return Rect.fromCenter(
        center: rest.center + flex.shift,
        width: rest.width + flex.width,
        height: rest.height + flex.height,
      );
    }

    test('a finger on the card stretches the card alone and lights it; at '
        'its lift off the menu the card springs back to rest', () {
      final motion = opened();
      final rest = shownCard(motion);
      final root = motion.rootBlob.rect;
      final start = rest.center.translate(0, 31);
      motion.pointerDown(3, start);
      for (var i = 1; i <= 10; i++) {
        motion.pointerMove(3 + i * 0.05, start.translate(0, 22.3 * i));
      }
      motion.advance(5);
      final stretched = shownCard(motion);
      // The device, settled under the still finger: a card of 250 x 208, the
      // finger 31 points below its center, then 223 points down.
      expect(stretched.width, moreOrLessEquals(243.6, epsilon: 1));
      expect(stretched.height, moreOrLessEquals(213.3, epsilon: 1));
      expect(
        stretched.center.dy - rest.center.dy,
        moreOrLessEquals(8.2, epsilon: 1),
      );
      expect(
        motion.rootBlob.rect.top,
        moreOrLessEquals(root.top, epsilon: 0.2),
      );
      expect(
        motion.rootBlob.rect.height,
        moreOrLessEquals(root.height, epsilon: 0.2),
      );
      expect(motion.rootGlow, isNull);
      expect(motion.cardGlow(1), isNotNull);
      final past = Offset(rest.center.dx, motion.menuRect.bottom + 19);
      motion.pointerMove(5, past);
      motion.pointerUp(5.1);
      motion.advance(8);
      expect(shownCard(motion).height, moreOrLessEquals(208, epsilon: 0.1));
    });

    test('a finger on the parent under the card moves, lights and highlights '
        'nothing', () {
      final motion = opened();
      final card = shownCard(motion);
      final root = motion.rootBlob.rect;
      final parent = Offset(card.center.dx, card.bottom + 6);
      expect(motion.rootBlob.rect.contains(parent), isTrue);
      motion.pointerDown(3, parent);
      motion.pointerMove(3.05, parent.translate(0, 8));
      motion.advance(4);
      expect(
        motion.rootBlob.rect.height,
        moreOrLessEquals(root.height, epsilon: 0.2),
      );
      expect(
        shownCard(motion).height,
        moreOrLessEquals(card.height, epsilon: 0.01),
      );
      expect(motion.touchGlow, isNull);
    });
  });

  group('idle frames', () {
    test('a finger resting on a row lets the clock doze once the flex has '
        'taken up the touch', () {
      final motion = _motion(_sub);
      motion.open(0, sourceScale: 1);
      motion.advance(1);
      expect(motion.isSettled, isTrue);
      expect(motion.wakeTime, isNull);
      final more = elementRect(motion.layout, 'More');
      motion.pointerDown(1, motion.menuRect.topLeft + more.center);
      motion.advance(1.01);
      expect(
        motion.wakeTime,
        moreOrLessEquals(1 + MenuTuning.standard.flexDelay),
        reason: 'nothing moves before the flex takes up the touch',
      );
      motion.advance(1.4);
      expect(motion.isSettled, isTrue);
      expect(motion.wakeTime, isNull);
    });
  });
  group('submenu close and hand-back (device frames + film)', () {
    test(
      'a menu opened again on its way out opens on its root list: its card '
      'goes back into its row from where it stood, as the native menu leaves '
      'with its card and a new one opens on its root',
      () {
        for (final delay in [0.001, 0.08, 0.15, 0.24]) {
          final motion = _motion(_sub);
          motion.open(0, sourceScale: 1);
          motion.advance(1);
          final more = motion.layout.targets.indexWhere(
            (MenuTarget target) => target.kind == MenuTargetKind.submenu,
          );
          motion.select(1, more);
          motion.advance(2);
          motion.close(2);
          motion.advance(2 + delay);
          final before = _windowCard(motion, 1);
          motion.open(2 + delay);
          final after = _windowCard(motion, 1);
          expect(after.left, closeTo(before.left, 1e-8));
          expect(after.top, closeTo(before.top, 1e-8));
          expect(after.width, closeTo(before.width, 1e-8));
          expect(after.height, closeTo(before.height, 1e-8));
          expect(motion.topCard, 0);
          motion.advance(4);
          expect(motion.isOpen, isTrue);
          expect(motion.cards, hasLength(1));
          expect(motion.rootBlob.rect.width, closeTo(motion.menuWidth, 0.05));
          final fresh = _motion(_sub);
          fresh.open(0, sourceScale: 1);
          fresh.advance(4);
          motion.close(4);
          fresh.close(4);
          var maxScale = 0.0;
          var maxRect = 0.0;
          for (var t = 4.0; t < 5; t += 0.016) {
            motion.advance(t);
            fresh.advance(t);
            maxScale = math.max(
              maxScale,
              (motion.contentScale - fresh.contentScale).abs(),
            );
            maxRect = math.max(
              maxRect,
              (motion.contentRect.width - fresh.contentRect.width).abs(),
            );
          }
          expect(maxScale, lessThan(1e-3), reason: 'closes as a fresh menu');
          expect(maxRect, lessThan(0.05));
        }
      },
    );

    for (final name in ['mm-sub-tap', 'mm-sub-back', 'mm-sub-deeper']) {
      test('$name opening and hand-back replay native window bounds', () {
        final record = TraceRow(_cardContainer[name]! as Map<String, Object?>);
        final motion = _motion(
          [
            ..._sub,
            GlassMenuWidget(
              height: 62,
              builder: (BuildContext context) => const SizedBox.shrink(),
            ),
          ],
          tuning: MenuTuning(
            submenuDelay: record.d('submenu_delay'),
            deeperSubmenuDelay:
                (record['deeper_delay'] as num?)?.toDouble() ?? 0.04,
            backDelay: (record['back_delay'] as num?)?.toDouble() ?? 0.022,
          ),
        );
        final rows = menuRecording(name);
        final initial = rows.firstWhere(
          (row) => row['k'] == 'frame' && row['cls'] == 'menu',
        );
        final listIds = rows
            .where((row) => row['cls'] == 'menuList')
            .map((row) => '${row['id']}')
            .toSet()
            .toList();
        double? dy;
        final errors = <double>[];
        final frames = <Map<String, Object?>>[];
        _replay(name, motion, (t, row) {
          dy ??= motion.menuRect.top - (initial.d('y') - initial.d('h') / 2);
          if (!motion.isOpen || row['cls'] != 'menuList') return;
          final index = listIds.indexOf('${row['id']}');
          if (index < 0 || index >= motion.cards.length) return;
          final rect = _windowCard(motion, index);
          final expected = Rect.fromCenter(
            center: Offset(row.d('x'), row.d('y') + dy!),
            width: row.d('w'),
            height: row.d('h'),
          );
          errors.addAll([
            rect.center.dx - expected.center.dx,
            rect.center.dy - expected.center.dy,
            rect.width - expected.width,
            rect.height - expected.height,
          ]);
          frames.add({
            't': t,
            'index': index,
            'actual': [rect.left, rect.top, rect.width, rect.height],
            'native': [
              expected.left,
              expected.top,
              expected.width,
              expected.height,
            ],
          });
        });
        expect(frames.length, greaterThan(50));
        expect(rms(errors), lessThan(1.5), reason: '$name window bounds');
      });
    }

    for (final name in ['mm-sub-select', 'mm-sub-tap', 'mm-sub-deeper']) {
      test('$name closing cards replay their native window bounds', () {
        final record = TraceRow(_cardContainer[name]! as Map<String, Object?>);
        final motion = _motion(
          [
            ..._sub,
            GlassMenuWidget(
              height: 62,
              builder: (BuildContext context) => const SizedBox.shrink(),
            ),
          ],
          tuning: MenuTuning(
            dismissDelay: record.d('start_after_lift'),
            submenuCloseDelay: record.d('start_after_lift'),
          ),
        );
        final rows = menuRecording(name);
        final initial = rows.firstWhere(
          (row) => row['k'] == 'frame' && row['cls'] == 'menu',
        );
        final listIds = rows
            .where((row) => row['cls'] == 'menuList')
            .map((row) => '${row['id']}')
            .toSet()
            .toList();
        double? dy;
        final errors = <double>[];
        final frames = <Map<String, Object?>>[];
        _replay(name, motion, (t, row) {
          dy ??= motion.menuRect.top - (initial.d('y') - initial.d('h') / 2);
          if (!motion.isClosing || row['cls'] != 'menuList') {
            return;
          }
          final index = listIds.indexOf('${row['id']}');
          final cards = motion.cards;
          if (index < 0 || index >= cards.length) return;
          final card = cards[index];
          final alpha = index == cards.length - 1
              ? card.closeOpacity
              : motion.contentOpacity;
          if (alpha <= 0) return;
          final width = motion.menuWidth;
          final local = index == 0
              ? Rect.fromLTWH(0, 0, width, motion.visibleRootHeight)
              : card.rect;
          final rect = _windowCard(motion, index);
          final nativeScale = row.d('w') / (local.width * card.scale);
          final expected = Rect.fromCenter(
            center: Offset(row.d('x'), row.d('y') + dy! * nativeScale),
            width: row.d('w'),
            height: row.d('h'),
          );
          errors.addAll([
            rect.center.dx - expected.center.dx,
            rect.center.dy - expected.center.dy,
            rect.width - expected.width,
            rect.height - expected.height,
          ]);
          frames.add({
            't': t,
            'index': index,
            'actual': [rect.left, rect.top, rect.width, rect.height],
            'native': [
              expected.left,
              expected.top,
              expected.width,
              expected.height,
            ],
          });
        });
        expect(frames.length, greaterThan(25));
        expect(rms(errors), lessThan(1), reason: '$name window bounds');
      });
    }

    test('the menu glass closes with its container', () {
      final fixture = jsonDecode(
        Fixtures.read('$menuApiFixtures/glass-close.json'),
      ) as Map<String, Object?>;
      final motion = _motion(_sub);
      motion.open(0, sourceScale: 1);
      motion.advance(1);
      final more = motion.layout.targets.indexWhere(
        (MenuTarget target) => target.kind == MenuTargetKind.submenu,
      );
      motion.select(1, more);
      motion.advance(2);
      final start = motion.rootBlob.rect.width;
      motion.close(2);
      final model = <double>[];
      for (var k = 0; k <= 480; k++) {
        motion.advance(2 + k / 1200);
        model.add(motion.rootBlob.rect.width / start);
      }
      double at(double t) {
        if (t <= 0) return 1;
        final x = t * 1200;
        final i = x.floor();
        if (i >= model.length - 1) return model.last;
        return model[i] + (model[i + 1] - model[i]) * (x - i);
      }

      final outside = <double>[];
      for (final MapEntry(:key, :value)
          in (fixture['records']! as Map<String, Object?>).entries) {
        final record = value! as Map<String, Object?>;
        final samples = [
          for (final raw in record['samples']! as List<Object?>)
            (raw! as List<Object?>).cast<num>(),
        ];
        final w0 = samples.first[1].toDouble();
        var best = (delay: 0.0, rms: double.infinity);
        for (var d = 0.0; d <= 0.1; d += 0.0005) {
          final errors = [
            for (final s in samples)
              if (s[0] < d + 0.3) w0 * at(s[0] - d) - s[1],
          ];
          final fit = rms(errors);
          if (fit < best.rms) best = (delay: d, rms: fit);
        }
        expect(best.rms, lessThan(0.6), reason: key);
        final carrier = _cardContainer[key] as Map<String, Object?>?;
        final lift = carrier?['start_after_lift'] as num?;
        if (lift != null) {
          expect(
            best.delay,
            moreOrLessEquals(lift.toDouble(), epsilon: 0.0015),
            reason: '$key glass and container start together',
          );
        }
        if (record['kind'] == 'outside') {
          outside.add(best.delay);
        } else {
          expect(
            best.delay,
            moreOrLessEquals(
              MenuTuning.standard.submenuCloseDelay,
              epsilon: 0.001,
            ),
          );
        }
      }
      outside.sort();
      expect(
        MenuTuning.standard.dismissDelay,
        inInclusiveRange(outside.first, outside.last + 0.001),
      );
      expect(MenuTuning.standard.cardContainerDelay, 0);
    });

    test('a card going back hands its header to its row', () {
      final motion = _motion(_sub);
      motion.open(0, sourceScale: 1);
      motion.advance(1);
      final more = motion.layout.targets.indexWhere(
        (MenuTarget target) => target.kind == MenuTargetKind.submenu,
      );
      motion.select(1, more);
      motion.advance(2);
      final row = motion.layout.targets[more].rect.center.dy;
      final open = motion.cards[1];
      expect(open.headerBold, 1);
      expect(open.chevronTurn, 1);
      expect(open.source, more);
      expect(open.contentTop + open.rect.top + 31, closeTo(row - 5, 1e-3));
      expect(motion.back(2), isTrue);
      double? last;
      MenuCard? card;
      for (var t = 2.0; t < 3.5; t += 0.001) {
        motion.advance(t);
        if (motion.cards.length < 2) break;
        card = motion.cards[1];
        final header = card.scale * (card.rect.top + card.contentTop + 31);
        final rowShown = motion.cards.first.scale * row;
        if (last != null) {
          expect((header - last).abs(), lessThan(0.5), reason: 'at $t');
        }
        last = header;
        if (card.progress < 0.01) {
          expect(header, closeTo(rowShown, 0.05));
        }
      }
      expect(card, isNotNull);
      expect(card!.headerBold, 0);
      expect(card.chevronTurn, 0);
      expect(card.rowsOpacity, 0);
      expect(card.platterOpacity, lessThan(0.2));
      expect(motion.cards.length, 1);
    });

    test('the open card shrinks with the close and fades late', () {
      final motion = _motion(_sub);
      motion.open(0, sourceScale: 1);
      motion.advance(1);
      final more = motion.layout.targets.indexWhere(
        (MenuTarget target) => target.kind == MenuTargetKind.submenu,
      );
      motion.select(1, more);
      motion.advance(2);
      final before = motion.contentRect;
      motion.close(2);
      motion.advance(2.0001);
      expect(motion.contentRect.top, closeTo(before.top, 0.5));
      expect(motion.cards.last.closeOpacity, greaterThan(0.95));
      var faded = false;
      for (var t = 2.0; t < 3; t += 0.004) {
        motion.advance(t);
        if (!motion.isPresented || motion.cards.length < 2) break;
        final p = motion.progress;
        final alpha = motion.cards.last.closeOpacity;
        if (p > 0.6) expect(alpha, greaterThan(0.4));
        if (p < 0.2 - 0.02) {
          expect(alpha, 0);
          faded = true;
        }
      }
      expect(faded, isTrue);
    });

    test('a source pressed at the open stays at its size once a menu closed '
        'from a card rests', () {
      final motion = _motion(_sub);
      motion.open(0, sourceScale: 1.2);
      motion.advance(1);
      final more = motion.layout.targets.indexWhere(
        (MenuTarget target) => target.kind == MenuTargetKind.submenu,
      );
      motion.select(1, more);
      motion.advance(2);
      motion.close(2);
      for (var t = 2.0; t < 5; t += 1 / 120) {
        motion.advance(t);
        expect(motion.buttonBlob.scale, lessThan(1.02), reason: 'at $t s');
      }
      expect(motion.isPresented, isFalse);
      expect(motion.buttonBlob.scale, closeTo(1, 0.001));
    });
  });
  group('submenu card look (device film and stills)', () {
    final film = jsonDecode(
      Fixtures.read('$menuApiFixtures/film-sub.json'),
    ) as Map<String, Object?>;

    test('the pill left by a card going back fades out with it', () {
      final pill = film['back_pill_light']! as Map<String, Object?>;
      final rows = [
        for (final row in pill['rows']! as List<Object?>)
          [for (final v in row! as List<Object?>) (v! as num).toDouble()],
      ];
      const tuning = MenuTuning.standard;
      final spring = tuning.backSpring;
      final w = 2 * math.pi / spring.response;
      double q(double t) {
        final s = t - 0.105;
        return (1 + w * s) * math.exp(-w * s);
      }

      double shown(double t) => q(t) < tuning.cardGone
          ? 0
          : math.sqrt((q(t) / tuning.cardPlatterFade).clamp(0.0, 1.0));
      final base = rows.last[1];
      final first = rows[1];
      final scale = (first[1] - base) / shown(first[0]);
      for (final row in rows.skip(1).take(3)) {
        expect(
          base + scale * shown(row[0]),
          closeTo(row[1], 0.5),
          reason: 'at ${row[0]} s',
        );
      }
      expect(shown(rows.last[0]), 0);
      expect(shown(rows[rows.length - 2][0]), greaterThan(0));
    });
  });
}
