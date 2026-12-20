import 'dart:convert';
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/bar_layout.dart';
import 'package:apple_liquid_glass/src/motion_laws/glass_press_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/search_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/tab_bar_layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';
import 'support/onset.dart';
import 'support/seen_at.dart';
import 'support/trace.dart';

GlassPressMotion _lift(Size size) => GlassPressMotion.search(size: size);

const _dir = 'test/fixtures/ios27/search';

/// The probe screen: the iOS 27 simulator's iPhone 18 Pro Max, 440 x 956
/// points, keyboard 347 points tall.
const double _w = 440;
const double _h = 956;
const double _keyboard = 347;
const double _frame = 1 / 60;

Rect _rect(TraceRow r) => Rect.fromCenter(
  center: Offset(r.d('x'), r.d('y')),
  width: r.d('w'),
  height: r.d('h'),
);

/// The bottom search as a toolbar lays it out, its capsules [bottom] high:
/// the field between the items around it at rest; focused, the field and
/// its close button alone, the items where they would stand. The close
/// button stands where it would focused, at the configuration's insets.
({Rect field, Rect close, List<Rect> leading, List<Rect> trailing}) _bar({
  required double width,
  required double bottom,
  required bool focused,
  List<double> leading = const [],
  List<double> trailing = const [],
}) {
  const m = GlassBarMetrics.toolbar;
  final inset = focused
      ? SearchTuning.focusedSideInset
      : SearchTuning.restInset;
  GlassBarCapsuleSpec item(String id, double w) => GlassBarCapsuleSpec([
    GlassBarButtonSpec(id, w - 2 * m.capsulePadding, GlassBarButtonKind.custom),
  ]);
  final field = GlassBarCapsuleSpec(flexible: true, [
    GlassBarButtonSpec('field', m.titleItemMinWidth, GlassBarButtonKind.field),
  ]);
  final close = GlassBarCapsuleSpec([
    GlassBarButtonSpec('close', m.iconSize, GlassBarButtonKind.icon),
  ]);
  Map<Object, Rect> lay(List<GlassBarCapsuleSpec> run) => {
    for (final capsule in layoutGlassBar(
      leading: run,
      trailing: const [],
      width: width,
      top: bottom - m.capsuleHeight,
      leadingInset: inset,
      trailingInset: inset,
      metrics: m,
    ))
      for (final i in capsule.items) i.id: capsule.rect,
  };
  final items = lay([
    for (var i = 0; i < leading.length; i++) item('lead$i', leading[i]),
    field,
    for (var i = 0; i < trailing.length; i++) item('trail$i', trailing[i]),
  ]);
  final alone = lay([field, close]);
  return (
    field: (focused ? alone : items)['field']!,
    close: alone['close']!,
    leading: [for (var i = 0; i < leading.length; i++) items['lead$i']!],
    trailing: [for (var i = 0; i < trailing.length; i++) items['trail$i']!],
  );
}

void main() {
  final rest = _bar(
    width: _w,
    bottom: _h - SearchTuning.restInset,
    focused: false,
  );
  final focused = _bar(
    width: _w,
    bottom: _h - _keyboard - SearchTuning.keyboardGap,
    focused: true,
  );

  group('search toolbar replays the simulator', () {
    test('rest and focused geometry', () {
      expect(rest.field, const Rect.fromLTWH(28, 880, 384, 48));
      expect(focused.field, const Rect.fromLTWH(8, 551, 364, 48));
      expect(focused.close, const Rect.fromLTWH(384, 551, 48, 48));
      final items = _bar(
        width: _w,
        bottom: _h - 28,
        focused: false,
        leading: const [48],
        trailing: const [48],
      );
      expect(items.leading.single, const Rect.fromLTWH(28, 880, 48, 48));
      expect(items.field, const Rect.fromLTWH(88, 880, 264, 48));
      expect(items.trailing.single, const Rect.fromLTWH(364, 880, 48, 48));
    });

    for (final (source, dir, frame, size, keyboard) in [
      ('the simulator', _dir, _frame, const Size(_w, _h), _keyboard),
      (
        'an iPhone 16 Pro',
        'test/fixtures/ios27-device/search',
        1 / 120,
        const Size(402, 874),
        328.0,
      ),
    ]) {
      test('focus and cancel on $source: field, close button, one spring', () {
        final rest = _bar(
          width: size.width,
          bottom: size.height - SearchTuning.restInset,
          focused: false,
        );
        final focused = _bar(
          width: size.width,
          bottom: size.height - keyboard - SearchTuning.keyboardGap,
          focused: true,
        );
        final rows = Trace.load('$dir/search-toolbar.jsonl').rows;
        final focusCall = rows.event('focus');
        final cancelCall = rows.event('cancel');
        // UIKit moves the close button a few frames behind the field (two
        // on the simulator; its opacity and scale are on time; a layout
        // artifact the port does not reproduce), so its position is compared
        // at the best lag of up to four frames.
        final glass = [
          for (final r in rows)
            if (r.kind == 'V' && r['cls'] == 'glassItem') r,
        ];
        final field = [
          for (final r in glass)
            if (r.d('bw') > 200) r,
        ];
        final close = [
          for (final r in glass)
            if (r.d('bw') == 48 && r.t > focusCall) r,
        ];
        List<double> fieldErrors(
          SearchMotion motion,
          double from,
          double to,
        ) => [
          for (final r in field)
            if (r.t > from && r.t < to)
              ...() {
                final t = r.t + frame;
                final p = motion.seenAt(t).progress;
                final model = Rect.lerp(rest.field, focused.field, p)!;
                final seen = _rect(r);
                return [
                  model.left - seen.left,
                  model.width - seen.width,
                  model.top - seen.top,
                ];
              }(),
        ];
        SearchMotion focusAt(double call) {
          final motion = SearchMotion();
          motion.focus(call);
          return motion;
        }

        final (focusFit, focusRms) = bestStart(
          focusCall,
          0.6,
          (call) => fieldErrors(focusAt(call), focusCall, cancelCall),
        );
        // The field travels over 300 points; 2 points rms is 0.6 percent,
        // the gap between the read spring and the free fits.
        expect(focusRms, lessThan(2));
        List<double> closeErrors(int lagFrames) {
          final motion = focusAt(focusFit);
          final lagging = focusAt(focusFit);
          return [
            for (final r in close)
              if (r.t < cancelCall && r.d('ea') > 0)
                ...() {
                  final t = r.t + frame;
                  final p = motion.seenAt(t).progress;
                  final lagged = lagging.seenAt(t - lagFrames * frame).progress;
                  final model = Rect.lerp(rest.close, focused.close, lagged)!;
                  return [
                    (SearchMotion.appearScaleFor(p) - r.d('w') / 48) * 48,
                    (p.clamp(0.0, 1.0) - r.d('ea')) * 48,
                    model.center.dx - r.d('x'),
                    model.center.dy - r.d('y'),
                  ];
                }(),
          ];
        }

        final closeRms = [
          for (var lag = 0; lag <= 4; lag++) rms(closeErrors(lag)),
        ].reduce(math.min);
        expect(closeRms, lessThan(2));
        List<double> cancelErrors(double call) {
          final m = SearchMotion();
          m.snap(0, focused: true);
          m.unfocus(call);
          return fieldErrors(m, cancelCall, double.infinity);
        }

        final (cancelFit, cancelRms) = bestStart(
          cancelCall - 0.08,
          0.2,
          cancelErrors,
        );
        expect(cancelRms, lessThan(2));
        expect(cancelFit - cancelCall, closeTo(0, 0.04));
      });
    }

    test('the other toolbar items leave where they stand and come back', () {
      final rows = Trace.load('$_dir/search-toolbar-items.jsonl').rows;
      final focusCall = rows.event('focus');
      final cancelCall = rows.event('cancel');
      final items = _bar(
        width: _w,
        bottom: _h - 28,
        focused: false,
        leading: const [48],
        trailing: const [48],
      );
      final virtual = _bar(
        width: _w,
        bottom: _h - SearchTuning.keyboardGap,
        focused: true,
        leading: const [48],
        trailing: const [48],
      );
      final glass = [
        for (final r in rows)
          if (r.kind == 'V' && r['cls'] == 'glassItem' && r.d('bw') == 48) r,
      ];
      final fieldRows = [
        for (final r in rows)
          if (r.kind == 'V' && r['cls'] == 'glassItem' && r.d('bw') > 200) r,
      ];
      final itemsFocused = _bar(
        width: _w,
        bottom: _h - _keyboard - SearchTuning.keyboardGap,
        focused: true,
        leading: const [48],
        trailing: const [48],
      );
      List<double> fieldErrors(double call) {
        final m = SearchMotion();
        m.focus(call);
        return [
          for (final r in fieldRows)
            if (r.t > focusCall && r.t < cancelCall)
              Rect.lerp(
                    items.field,
                    itemsFocused.field,
                    m.seenAt(r.t + _frame).progress,
                  )!.left -
                  _rect(r).left,
        ];
      }

      final (focusFit, fieldRms) = bestStart(focusCall, 0.6, fieldErrors);
      expect(fieldRms, lessThan(1.5));
      final leaving = SearchMotion();
      leaving.focus(focusFit);
      final firstSeen = <int, double>{};
      for (final r in glass) {
        if (r.t > focusCall) {
          firstSeen.putIfAbsent(r['id']! as int, () => r.d('ea'));
        }
      }
      final out = <double>[];
      for (final r in glass) {
        final t = r.t + _frame;
        if (r.t <= focusCall || r.t >= cancelCall) continue;
        if ((firstSeen[r['id']! as int] ?? 0) < 0.5) continue;
        final seen = _rect(r);
        final isLead = seen.center.dx < _w / 2;
        if (seen.center.dy < 700) continue;
        final p = leaving.seenAt(t).progress;
        final home = isLead ? items.leading.single : items.trailing.single;
        out.add(home.center.dx - seen.center.dx);
        out.add(home.center.dy - seen.center.dy);
        out.add(
          (SearchMotion.appearScaleFor(1 - p) - seen.width / 48) * 48,
        );
        out.add((1 - p).clamp(0.0, 1.0) * 48 - r.d('ea') * 48);
      }
      expect(rms(out), lessThan(1.5));
      List<double> back(double call) {
        final m = SearchMotion();
        m.snap(0, focused: true);
        m.unfocus(call);
        return [
          for (final r in glass)
            if (r.t > cancelCall && _rect(r).center.dy > 700)
              ...() {
                final seen = _rect(r);
                final isLead = seen.center.dx < _w / 2;
                final p = m.seenAt(r.t + _frame).progress;
                final from = isLead
                    ? virtual.leading.single
                    : virtual.trailing.single;
                final to = isLead
                    ? items.leading.single
                    : items.trailing.single;
                final model = Rect.lerp(from, to, 1 - p)!;
                return [
                  model.center.dx - seen.center.dx,
                  model.center.dy - seen.center.dy,
                  (1 - p).clamp(0.0, 1.0) * 48 - r.d('ea') * 48,
                ];
              }(),
        ];
      }

      final (_, backRms) = bestStart(cancelCall - 0.08, 0.2, back);
      expect(backRms, lessThan(1.5));
    });

    test('a held touch lifts the field like a glass button', () {
      final rows = Trace.load('$_dir/search-hold.jsonl').rows;
      final touches = [
        for (final r in rows)
          if (r.kind == 'touch') r,
      ];
      final down = touches.first.t;
      final up = touches.last.t;
      final field = [
        for (final r in rows)
          if (r.kind == 'V' &&
              r['cls'] == 'glassItem' &&
              r.d('bw') == 384 &&
              r.t < up)
            r,
      ];
      List<double> errors(double at) {
        final press = _lift(const Size(384, 48));
        press.pointerDown(at, Offset.zero);
        final out = <double>[];
        for (final r in field) {
          final t = r.t + _frame;
          press.advance(t);
          out.add((press.scale - r.d('w') / 384) * 384);
        }
        return out;
      }

      final (_, rms) = bestStart(down - 0.02, 0.05, errors);
      expect(rms, lessThan(0.35));
    });
  });

  group('search toolbar touches replay an iPhone 16 Pro', () {
    const dir = 'test/fixtures/ios27-device/search';
    const size = Size(402, 874);
    const keyboard = 328.0;
    final rest = _bar(
      width: size.width,
      bottom: size.height - SearchTuning.restInset,
      focused: false,
    );
    final focused = _bar(
      width: size.width,
      bottom: size.height - keyboard - SearchTuning.keyboardGap,
      focused: true,
    );

    test('a tap focuses once the keyboard rises; the close button ends', () {
      final trace = Trace.load('$dir/search-tap.jsonl');
      final rows = trace.rows;
      final ups = trace.lifts;
      final keyboardRise = rows
          .firstWhere((r) => r['cls'] == 'keyboard' && r.t > ups[0])
          .t;
      final field = [
        for (final r in rows)
          if (r['cls'] == 'glassItem' && r.d('bw') > 200) r,
      ];
      List<double> errors(SearchMotion motion, double from, double to) => [
        for (final r in field)
          if (r.t > from && r.t < to)
            ...() {
              final p = motion.seenAt(r.t).progress;
              final model = Rect.lerp(rest.field, focused.field, p)!;
              return [model.top - r.d('y') + 24];
            }(),
      ];
      SearchMotion at(double start, {required bool focus}) {
        final motion = SearchMotion();
        if (!focus) motion.snap(0, focused: true);
        if (focus) {
          motion.focus(start, delay: 0);
        } else {
          motion.unfocus(start - SearchTuning.transitionDelay);
        }
        return motion;
      }

      final (focusStart, focusRms) = bestStart(
        ups[0],
        0.4,
        (start) => errors(at(start, focus: true), ups[0], ups[1]),
      );
      expect(focusRms, lessThan(2));
      expect(
        focusStart - keyboardRise,
        closeTo(SearchMotion.keyboardLag, 0.012),
      );
      final (closeStart, closeRms) = bestStart(
        ups[1],
        0.2,
        (start) => errors(at(start, focus: false), ups[1], double.infinity),
      );
      expect(closeRms, lessThan(2));
      expect(
        closeStart - ups[1],
        closeTo(SearchTuning.transitionDelay, 0.02),
      );
    });

    test('a held touch lifts the field like a glass button', () {
      final rows = Trace.load('$dir/search-hold.jsonl').rows;
      final touches = [
        for (final r in rows)
          if (r.kind == 'touch') r,
      ];
      final down = touches.first.t;
      final up = touches.last.t;
      final width = rest.field.width;
      final field = [
        for (final r in rows)
          if (r['cls'] == 'glassItem' && r.d('bw') == width && r.t < up) r,
      ];
      List<double> errors(double at) {
        final press = _lift(Size(width, 48));
        press.pointerDown(at, Offset.zero);
        final out = <double>[];
        for (final r in field) {
          final t = r.t;
          press.advance(t);
          out.add((press.scale - r.d('w') / width) * width);
        }
        return out;
      }

      // The device rows are compared as stamped: the lift shows 0.034 s
      // after the contact, GlassPressMotion.searchDelay less the one 60 Hz
      // frame the simulator rows are shifted by.
      final (at, rms) = bestStart(down - 0.05, 0.1, errors);
      expect(rms, lessThan(0.4));
      expect(at - down, closeTo(-1 / 60, 0.01));
    });
  });

  test('a tab bar search takes the focus mid-morph and falls straight back '
      '(iPhone 16 Pro, screen-recording session)', () {
    final trace = Trace.load('test/fixtures/ios27-device/search/vid-tab.jsonl');
    final rows = trace.rows;
    final ups = trace.lifts;
    final field = [
      for (final r in rows)
        if (r['cls'] == 'searchTextField') r,
    ];
    // The field reads its focused place 0.159 s after the lift of the tap
    // on the search circle, long before the morph settles.
    final present = rows.firstWhere((r) => r['e'] == 'willPresentSearch').t;
    expect(present - ups[0], lessThan(SearchTuning.tabActivationDelay));
    // The close tap: the field falls from above the keyboard straight to
    // its place above the tab circle.
    final close = ups[1];
    const restY = 822.0;
    final focusedY = field.lastWhere((r) => r.t < close).d('y');
    var last = focusedY;
    for (final r in field) {
      final t = r.t;
      if (t <= close || t > close + 0.6) continue;
      expect(r.d('y'), greaterThanOrEqualTo(last - 0.5));
      expect(r.d('y'), lessThanOrEqualTo(restY + 0.5));
      last = r.d('y');
    }
    final (fall, rms) = bestStart(close, 0.12, (double start) {
      final motion = SearchMotionInternal.tabFocus();
      motion.snap(0, focused: true);
      motion.unfocus(start, delay: 0);
      return [
        for (final r in field)
          if (r.t > close && r.t < close + 0.6)
            ...() {
              motion.advance(r.t);
              final p = motion.seenAt(r.t).progress;
              return [restY + (focusedY - restY) * p - r.d('y')];
            }(),
      ];
    });
    expect(rms, lessThan(1));
    // 0.064 s here, 0.038 s in tab-search-focus: tabUnfocusDelay is the
    // middle of the two.
    expect(fall - close, closeTo(SearchTuning.tabUnfocusDelay, 0.016));
  });

  test('a tab bar search rises once the keyboard does (iPhone 16 Pro)', () {
    final trace = Trace.load(
      'test/fixtures/ios27-device/search/tab-search-focus.jsonl',
    );
    final rows = trace.rows;
    final ups = trace.lifts;
    final keyboardRise = rows
        .firstWhere((r) => r['cls'] == 'keyboard' && r.t > ups[0])
        .t;
    final field = [
      for (final r in rows)
        if (r['cls'] == 'field') r,
    ];
    const restY = 822.0;
    final focusedY = field.lastWhere((r) => r.t < ups[1]).d('y');
    List<double> errors(double start, {required bool focus}) {
      final motion = SearchMotionInternal.tabFocus();
      if (focus) {
        motion.focus(start, delay: 0);
      } else {
        motion.snap(0, focused: true);
        motion.unfocus(start, delay: 0);
      }
      final from = focus ? ups[0] : ups[1];
      final to = focus ? ups[1] : ups[1] + 0.6;
      return [
        for (final r in field)
          if (r.t > from && r.t < to)
            ...() {
              motion.advance(r.t);
              final p = motion.seenAt(r.t).progress;
              return [restY + (focusedY - restY) * p - r.d('y')];
            }(),
      ];
    }

    final (rise, riseRms) = bestStart(
      keyboardRise,
      0.2,
      (start) => errors(start, focus: true),
    );
    expect(riseRms, lessThan(1.5));
    expect(
      rise - keyboardRise,
      closeTo(SearchTuning.tabKeyboardLag, 0.015),
    );
    final (fall, fallRms) = bestStart(
      ups[1],
      0.15,
      (start) => errors(start, focus: false),
    );
    expect(fallRms, lessThan(1.5));
    expect(fall - ups[1], closeTo(SearchTuning.tabUnfocusDelay, 0.015));
  });

  group('SearchMotion', () {
    test('the transition starts after the measured delay', () {
      final motion = SearchMotion();
      motion.focus(0);
      motion.advance(SearchTuning.transitionDelay - 0.001);
      expect(motion.seenAt(motion.now).progress, 0);
      motion.advance(1);
      expect(motion.seenAt(1).progress, closeTo(1, 1e-3));
      expect(motion.isSettled, isTrue);
    });

    test('a reversal mid-way keeps the velocity', () {
      final motion = SearchMotion();
      motion.focus(0);
      motion.advance(0.15);
      final p = motion.seenAt(0.15).progress;
      motion.unfocus(0.15);
      motion.advance(0.15 + SearchTuning.transitionDelay);
      expect(
        motion.seenAt(0.15 + SearchTuning.transitionDelay).progress,
        greaterThan(p),
      );
      motion.advance(2);
      expect(motion.seenAt(2).progress, closeTo(0, 1e-3));
    });

    test('a focus waits for the keyboard, and starts anyway at the limit', () {
      final waiting = SearchMotion();
      waiting.focusAfterKeyboard(0);
      expect(waiting.isFocused, isTrue);
      waiting.advance(0.2);
      expect(waiting.seenAt(0.2).progress, 0);
      waiting.keyboardRose(0.2, lag: SearchMotion.keyboardLag);
      expect(waiting.waitsForKeyboard, isFalse);
      expect(waiting.seenAt(0.2 + SearchMotion.keyboardLag).progress, 0);
      expect(waiting.seenAt(0.25).progress, greaterThan(0));
      final timedOut = SearchMotion();
      timedOut.focusAfterKeyboard(0);
      expect(timedOut.seenAt(SearchTuning.keyboardWaitLimit).progress, 0);
      expect(timedOut.waitsForKeyboard, isFalse);
      expect(timedOut.seenAt(0.4).progress, greaterThan(0));
      expect(timedOut.seenAt(2).progress, 1);
      expect(timedOut.isSettled, isTrue);
    });

    test('a quick tap barely lifts the field; reduced motion never does', () {
      final press = _lift(const Size(384, 48));
      press.pointerDown(0, Offset.zero);
      press.advance(0.04);
      expect(press.scale, 1);
      press.pointerUp(0.04, Offset.zero);
      press.advance(1);
      expect(press.scale, closeTo(1, 1e-4));
      MotionTraits.debugPlatformOverride = const MotionTraits(
        reduceMotion: true,
      );
      addTearDown(() => MotionTraits.debugPlatformOverride = null);
      final calm = _lift(const Size(384, 48));
      calm.pointerDown(0, Offset.zero);
      calm.advance(0.5);
      expect(calm.scale, 1);
    });
  });

  group('tab bar search replays the simulator', () {
    test('rest, searching and focused geometry', () {
      final g = searchTabLayout(
        size: const Size(_w, _h),
        barWidth: 188,
        keyboard: _keyboard,
      );
      expect(g.bar, const Rect.fromLTWH(21, 873, 188, 62));
      expect(g.search, const Rect.fromLTWH(357, 873, 62, 62));
      expect(g.tab, const Rect.fromLTWH(28, 880, 48, 48));
      expect(g.field, const Rect.fromLTWH(88, 880, 324, 48));
      expect(g.focusedField, const Rect.fromLTWH(8, 553, 368, 48));
      expect(g.close, const Rect.fromLTWH(384, 553, 48, 48));
    });

    test('a wide bar rests as one group 640 wide at the middle and focuses '
        'its field at the middle (iPhone 18 Pro in landscape, iOS 27.2 '
        'simulator)', () {
      final g = searchTabLayout(
        size: const Size(874, 402),
        barWidth: 588,
        keyboard: 200,
        metrics: GlassTabBarMetrics.wide,
      );
      expect(g.bar, const Rect.fromLTWH(117, 338, 588, 44));
      expect(g.search, const Rect.fromLTWH(713, 338, 44, 44));
      expect(g.tab, const Rect.fromLTWH(117, 338, 44, 44));
      expect(g.field, const Rect.fromLTRB(117 + 44 + 12, 338, 757, 382));
      expect(g.focusedField.left, closeTo(139.84, 0.01));
      expect(g.focusedField.width, closeTo(542.32, 0.01));
      expect(g.focusedField.height, 44);
      expect(g.close.right, closeTo(139.84 + 594.32, 0.01));
      expect(g.close.size, const Size.square(44));
      expect(g.close.bottom, 402 - 200 - 8);
    });

    test('a search tab bar minimizes to two circles with the accessory '
        'between them, and keeps the accessory above the tab circle while '
        'searching (iOS 27.2 simulator)', () {
      final phone = searchTabLayout(
        size: const Size(402, 874),
        barWidth: 290,
      );
      expect(phone.minimizedSearch, const Rect.fromLTWH(326, 798, 48, 48));
      expect(phone.accessory, const Rect.fromLTWH(21, 735, 360, 48));
      expect(phone.inlineAccessory, const Rect.fromLTRB(90, 798, 312, 846));
      expect(
        phone.searchingAccessory,
        const Rect.fromLTWH(28, 742, 346, 48),
      );
      final wide = searchTabLayout(
        size: const Size(874, 402),
        barWidth: 588,
        metrics: GlassTabBarMetrics.wide,
      );
      expect(wide.minimizedSearch, const Rect.fromLTWH(713, 338, 44, 44));
      expect(wide.accessory, const Rect.fromLTWH(117, 282, 640, 48));
      expect(wide.inlineAccessory, const Rect.fromLTWH(175, 338, 524, 44));
      expect(wide.searchingAccessory, wide.accessory);
      final rtl = searchTabLayout(
        size: const Size(402, 874),
        barWidth: 290,
        textDirection: TextDirection.rtl,
      );
      expect(rtl.minimizedSearch, const Rect.fromLTWH(28, 798, 48, 48));
      expect(rtl.inlineAccessory, const Rect.fromLTRB(90, 798, 312, 846));
    });

    test('the bar and the search circle trade places on the tab spring', () {
      final data = (jsonDecode(
        Fixtures.read('$_dir/tab-search-video.json'),
      ) as Map).cast<String, Object?>();
      final rows = [
        for (final row in data['rows']! as List)
          TraceRow((row as Map).cast<String, Object?>()),
      ];
      final g = searchTabLayout(size: const Size(_w, _h), barWidth: 188);
      // The video's dark-pixel runs on row 924 cross each capsule where
      // its rounded end meets the row; a capsule of height h centered at
      // cy is that far inside its box: r - sqrt(r^2 - (924 - cy)^2).
      double inset(Rect r) {
        final radius = r.height / 2;
        final dy = (924 - r.center.dy).abs();
        return radius - math.sqrt(math.max(0, radius * radius - dy * dy));
      }

      List<double> errors(double start) {
        final spring = MotionValue<double>(
          0,
          spring: SearchTuning.tabSpring,
        );
        spring.retarget(start, 1);
        final out = <double>[];
        for (final row in rows) {
          final t = row.t;
          final runs = [
            for (final run in (row['runs']! as List).cast<List<Object?>>())
              if ((run[1]! as num) - (run[0]! as num) <= 3)
                (run[0]! as num).toDouble(),
          ];
          if (runs.length < 4 || t < start - 0.02) continue;
          final q = spring.valueAt(t);
          final bar = Rect.lerp(g.bar, g.tab, q)!;
          final search = Rect.lerp(g.search, g.field, q)!;
          double nearest(double x) =>
              runs.reduce((a, b) => (a - x).abs() < (b - x).abs() ? a : b);
          final barEdge = bar.right - inset(bar);
          final searchEdge = search.left + inset(search);
          final a = barEdge - nearest(barEdge);
          final b = searchEdge - nearest(searchEdge);
          // One frame of the video catches the glass mid-redraw without
          // the tab circle's edge; frames that far off are skipped.
          if (a.abs() > 12 || b.abs() > 12) continue;
          out.add(a);
          out.add(b);
        }
        return out;
      }

      final firstT = rows.first.t;
      final (_, rms) = bestStart(firstT, 0.4, errors);
      expect(rms, lessThan(3));
    });
  });
}
