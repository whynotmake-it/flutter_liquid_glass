import 'dart:convert';

import '../../support/fixtures.dart';

/// One touch sample recorded by the UIKit probe.
class const TraceTouch(
  /// Seconds on the device's media clock.
  final double t,

  /// UITouch.Phase: 0 began, 1 moved, 2 stationary, 3 ended, 4 cancelled.
  final int phase,

  /// Window-space x, in points.
  final double x,

  /// Window-space y, in points.
  final double y,
) {
  /// Creates a touch sample.
  this;

  /// The [phase] of a touch's first sample.
  static const int began = 0;

  /// The [phase] of a touch's samples as the finger moves.
  static const int moved = 1;

  /// The [phase] of a touch's last sample, as the finger lifts.
  static const int ended = 3;
}

/// One decoded row of a probe recording, of any kind: a map, with the
/// readers of its fields.
extension type const TraceRow(Map<String, Object?> raw)
    implements Map<String, Object?> {
  /// The row's kind: `touch`, `frame`, `L`, `V`, `evt`, `state`, `start`.
  String? get kind => raw['k'] as String?;

  /// Seconds on the device's media clock.
  double get t => d('t');

  /// Reads a numeric field.
  double d(String key) => (raw[key]! as num).toDouble();

  /// Reads an optional numeric field.
  double? opt(String key) => (raw[key] as num?)?.toDouble();
}

/// One presentation-layer sample of a tracked UIKit view.
class TraceFrame(
  /// The decoded row.
  final Map<String, Object?> raw,
) {
  /// Creates a frame sample from its decoded JSON row.
  this;

  /// Seconds on the device's media clock.
  double get t => _d('t');

  /// The view's class name; compacted lens fixtures omit it.
  String get cls => raw['cls'] as String? ?? 'lens';

  /// A stable identity of the view within one recording.
  int get id => raw['id']! as int;

  /// Window-space center x of the bounding box, in points.
  double get x => _d('x');

  /// Window-space center y of the bounding box, in points.
  double get y => _d('y');

  /// Bounding-box width including the layer transform, in points.
  double get w => _d('w');

  /// Bounding-box height including the layer transform, in points.
  double get h => _d('h');

  /// Presentation bounds width, in points.
  double get bw => _d('bw');

  /// Presentation bounds height, in points.
  double get bh => _d('bh');

  /// Layer transform scale x.
  double get sx => _d('sx');

  /// Layer transform scale y.
  double get sy => _d('sy');

  /// Layer opacity.
  double get a => _d('a');

  /// Reads a numeric field.
  double _d(String key) => (raw[key]! as num).toDouble();

  /// Reads an optional numeric field.
  double? opt(String key) => (raw[key] as num?)?.toDouble();

  /// The layer path of a layer row, such as `0.0.1`.
  String? get path => raw['p'] as String?;

  /// Layer translation x, in points.
  double get tx => _d('tx');
}

/// A probe recording: touches and per-frame samples of tracked views.
class Trace(
  /// Every touch sample, in recording order.
  final List<TraceTouch> touches,

  /// Every frame sample, in recording order.
  final List<TraceFrame> frames, {

  /// Every layer-tree sample, in recording order; rows are logged only
  /// when a layer changed.
  final List<TraceFrame> layers = const [],

  /// Every control event row (`valueChanged`, `touchDown`, ...).
  final List<Map<String, Object?>> events = const [],

  /// Every control state row (`on`, `v`, ...), logged when it changed.
  final List<Map<String, Object?>> states = const [],

  /// Every row of the recording, of every kind, in recording order.
  final List<TraceRow> rows = const [],
}) {
  /// Creates a trace from decoded parts.
  this;

  /// Loads a probe jsonl file.
  factory Trace.load(String path) {
    final touches = <TraceTouch>[];
    final frames = <TraceFrame>[];
    final layers = <TraceFrame>[];
    final events = <Map<String, Object?>>[];
    final states = <Map<String, Object?>>[];
    final rows = <TraceRow>[];
    for (final line in Fixtures.lines(path)) {
      if (line.trim().isEmpty) continue;
      final row = TraceRow((jsonDecode(line) as Map).cast<String, Object?>());
      rows.add(row);
      switch (row.kind) {
        case 'touch':
          touches.add(
            TraceTouch(
              (row['t']! as num).toDouble(),
              row['phase']! as int,
              (row['x']! as num).toDouble(),
              (row['y']! as num).toDouble(),
            ),
          );
        case 'frame':
          frames.add(TraceFrame(row));
        case 'L':
          layers.add(TraceFrame(row));
        case 'evt':
          events.add(row);
        case 'state':
          states.add(row);
      }
    }
    return Trace(
      touches,
      frames,
      layers: layers,
      events: events,
      states: states,
      rows: rows,
    );
  }

  /// The stamps of the touches' lifts, in recording order.
  List<double> get lifts => [
    for (final touch in touches)
      if (touch.phase == TraceTouch.ended) touch.t,
  ];

  /// A cursor over [touches]: a touch arrives [lag] after its stamp.
  StampCursor<TraceTouch> cursor({double lag = 0}) =>
      StampCursor(touches, (touch) => touch.t, lag: lag);

  /// Layer samples of the layer at [path].
  List<TraceFrame> layer(String path) => [
    for (final f in layers)
      if (f.path == path) f,
  ];

  /// Frames of views of class [cls] whose center lies within [yRange].
  List<TraceFrame> track(String cls, {(double, double)? yRange}) => [
    for (final f in frames)
      if (f.cls == cls &&
          (yRange == null || (f.y >= yRange.$1 && f.y <= yRange.$2)))
        f,
  ];
}

/// The readers of a recording's rows.
extension TraceRows on List<TraceRow> {
  /// The time of the first `evt` row whose event (`e`) or scripted action
  /// (`a`) is [name].
  double event(String name) => firstWhere(
    (r) => r.kind == 'evt' && (r['e'] == name || r['a'] == name),
  ).t;
}

/// Hands out the items of a time-ordered list once each, up to a time: an
/// item arrives [lag] after its [stamp].
class StampCursor<T>(
  final List<T> items,
  final double Function(T item) stamp, {
  final double lag = 0,
}) {
  int _next = 0;

  /// Calls [feed] with each item not handed out yet that arrives by [t].
  void until(double t, void Function(T item) feed) {
    while (_next < items.length && stamp(items[_next]) + lag <= t) {
      feed(items[_next++]);
    }
  }
}
