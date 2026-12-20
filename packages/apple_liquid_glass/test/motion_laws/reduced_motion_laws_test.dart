// Every law that answers Reduce Motion, run under both traits and sampled
// every frame, against the trajectories in
// test/fixtures/reduced_motion_laws.json. The fixture pins what the laws
// draw, so a change in how they reach their reduced springs keeps it; it is
// written again with UPDATE_REDUCED_LAWS=1 when a change in motion is meant.
import 'dart:io';

import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/bar_motion.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor.dart';
import 'package:flutter/painting.dart';

import '../support/motion_record.dart';

final _update = Platform.environment['UPDATE_REDUCED_LAWS'] == '1';
const _path = 'test/fixtures/reduced_motion_laws.json';

const List<LensSlot> _slots = [
  LensSlot(center: 50, width: 90),
  LensSlot(center: 140, width: 90),
  LensSlot(center: 230, width: 90),
  LensSlot(center: 320, width: 90),
];

List<double> _lens(LensMotion m) => [
  m.travelCenter,
  m.center,
  m.size.width,
  m.size.height,
  m.scaleX,
  m.scaleY,
  m.lift,
  m.selected.toDouble(),
];

Map<double, void Function(double t)> _scrub(
  LensMotion m, {
  required double start,
  required double from,
  required double to,
}) => {
  start: (t) => m.pointerDown(t, from),
  for (var i = 1; i <= 36; i++)
    start + i * sampleFrame: (t) =>
        m.pointerMove(t, from + (to - from) * i / 36),
  start + 0.4: (t) => m.pointerUp(t, to),
};

List<List<double>> _lensRun(LensMotion m) => sampleMotion(
  m,
  () => _lens(m),
  to: 3,
  events: {
    0.1: (t) => m.pointerDown(t, 230),
    0.18: (t) => m.pointerUp(t, 230),
    ..._scrub(m, start: 1, from: 230, to: 320),
    ..._scrub(m, start: 2, from: 140, to: 50),
  },
);

final Map<String, List<List<double>> Function(MotionTraits traits)> _laws = {
  'lens tab bar': (traits) {
    final m = LensMotion.tabBar(
      slots: _slots,
      selected: 0,
      height: 54,
      clock: ManualMotionClock(),
    )..traits = traits;
    return _lensRun(m);
  },
  'lens segmented': (traits) {
    final m = LensMotion.segmented(
      slots: _slots,
      selected: 0,
      height: 32,
      clock: ManualMotionClock(),
    )..traits = traits;
    return _lensRun(m);
  },
  'search tab': (traits) {
    final m = SearchTabMotion(open: false, clock: ManualMotionClock())
      ..traits = traits;
    return sampleMotion(
      m,
      () => [m.morph, if (m.activated) 1 else 0],
      to: 1.5,
      events: {
        0.05: (t) => m.turn(t, open: true),
        0.2: (t) => m.turn(t, open: false),
        0.3: (t) => m.turn(t, open: true),
        0.9: (t) => m.turn(t, open: false),
      },
    );
  },
  'tab minimize': (traits) {
    final m = TabBarMinimizeMotion(clock: ManualMotionClock())..traits = traits;
    return sampleMotion(
      m,
      () => [m.morph, m.hint, m.press, m.accessoryX, m.accessoryY],
      to: 2,
      events: {
        0.05: (t) => m.setMinimized(t, minimized: true),
        0.15: (t) => m.setMinimized(t, minimized: false),
        0.3: (t) => m.setMinimized(t, minimized: true),
        1: (t) => m.pressDown(t, 40),
        1.1: m.pressUp,
      },
    );
  },
  'bar': (traits) {
    List<GlassBarCapsuleLayout> nav(
      List<GlassBarCapsuleSpec> leading,
      List<GlassBarCapsuleSpec> trailing,
    ) => layoutGlassBar(
      leading: leading,
      trailing: trailing,
      width: 402,
      top: 62,
      leadingInset: 16,
      trailingInset: 16,
      metrics: GlassBarMetrics.navigation,
    );
    GlassBarCapsuleSpec icons(List<String> ids) => GlassBarCapsuleSpec([
      for (final id in ids) GlassBarButtonSpec(id, 22, GlassBarButtonKind.icon),
    ]);
    const back = GlassBarCapsuleSpec([
      GlassBarButtonSpec('back', 0, GlassBarButtonKind.back),
    ]);
    const cancel = GlassBarCapsuleSpec([
      GlassBarButtonSpec('cancel', 54, GlassBarButtonKind.label),
    ]);
    final first = nav(
      [back],
      [
        icons(['share']),
      ],
    );
    final second = nav(
      [cancel],
      [
        icons(['share', 'plus']),
      ],
    );
    final third = nav([], [
      icons(['plus']),
    ]);
    final m = BarItemMotion(clock: ManualMotionClock())..traits = traits;
    m.setLayout(0, first);
    return sampleMotion(
      m,
      () => [
        for (final c in m.capsules) ...[...rectSample(c.rect), c.opacity],
        for (final i in m.items) ...[
          i.center.dx,
          i.center.dy,
          i.size.width,
          i.size.height,
          i.scale,
          i.presence,
          i.blur,
        ],
      ],
      to: 2,
      events: {
        0.1: (t) => m.setLayout(t, second),
        0.35: (t) => m.setLayout(t, third),
        1.2: (t) => m.setLayout(t, first),
      },
    );
  },
  'presence': (traits) {
    final m = PartPresence.inlineTitle(shown: false, clock: ManualMotionClock())
      ..traits = traits;
    return sampleMotion(
      m,
      () => [m.progress],
      to: 1.5,
      events: {
        0.05: m.open,
        0.2: m.leave,
        0.3: m.open,
        0.8: m.leave,
      },
    );
  },
  'tap menu': (traits) {
    final m = MenuMotion(
      source: MenuSource(const Rect.fromLTWH(151, 300, 100, 44)),
      bounds: const Size(402, 874),
      padding: const EdgeInsets.only(top: 62, bottom: 34),
      itemCount: 4,
      clock: ManualMotionClock(),
    )..traits = traits;
    return _menuRun(m, {
      0: m.open,
      1: m.close,
      1.1: m.open,
      1.6: m.close,
    });
  },
  'context menu, full open then close': (traits) =>
      _menuRun(_contextMenu(traits), null, closeAt: 1),
  'context menu, closed early': (traits) =>
      _menuRun(_contextMenu(traits), null, closeAt: 0.05),
  'context menu, reopened mid-close': (traits) {
    final m = _contextMenu(traits);
    return _menuRun(m, {
      0: m.open,
      1: m.close,
      1.08: m.open,
      1.7: m.close,
    });
  },
};

MenuMotion _contextMenu(MotionTraits traits) {
  final held = Rect.fromCenter(
    center: const Offset(201, 300),
    width: 282,
    height: 160,
  );
  final lift = GlassContextMenuInternal.previewScale(held.size);
  return MenuMotion.context(
    source: MenuSource(held),
    bounds: const Size(402, 874),
    padding: const EdgeInsets.only(top: 62, bottom: 34),
    layout: ({required bool reversed}) =>
        MenuLayout.uniform(4, rowHeight: 42, inset: 10, reversed: reversed),
    attachment: MenuAttachment(
      held: held,
      preview: Rect.fromCenter(
        center: held.center,
        width: held.width * lift,
        height: held.height * lift,
      ),
    ),
    clock: ManualMotionClock(),
  )..traits = traits;
}

List<List<double>> _menuRun(
  MenuMotion m,
  Map<double, void Function(double t)>? events, {
  double closeAt = 1,
}) => sampleMotion(
  m,
  () => [
    m.progress,
    ...rectSample(m.menuBlob.rect),
    m.menuBlob.scale,
    m.menuBlob.radius,
    ...rectSample(m.buttonBlob.rect),
    m.glassOpacity,
    m.contentOpacity,
    m.buttonLookOpacity,
    if (m.isPresented) 1 else 0,
  ],
  to: 3,
  events: events ?? {0: m.open, closeAt: m.close},
);

String _key(String law, MotionTraits traits) =>
    '$law, ${traits.reduceMotion ? 'reduced' : 'full'}';

void main() {
  const traits = [
    MotionTraits(reduceMotion: true),
    MotionTraits(),
  ];

  holdToRecording(_path, {
    for (final MapEntry(key: law, value: run) in _laws.entries)
      for (final t in traits) _key(law, t): () => run(t),
  }, update: _update);
}
