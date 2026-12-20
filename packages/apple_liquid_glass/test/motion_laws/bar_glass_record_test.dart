// The glass of the bars as it draws, frame by frame on an iPhone 16 Pro
// surface, in a push, a pop, a zoom, a cross-fade, a toolbar swap, a hide and
// a show of the navigation bar and toolbar the example's bars page builds,
// held to the frames in test/fixtures/bar_glass.json channel by channel within
// an rms. A body's rect, scale, opacity and tint are read by `_drawnGlass`
// alone; an item's center, size, scale, presence and blur from the layer it
// is drawn in. The fixture is written again with UPDATE_BAR_GLASS=1 when a
// change in the bars' glass is meant, which prints each channel's rms against
// the old one for the commit.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/surfaces/island.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _update = Platform.environment['UPDATE_BAR_GLASS'] == '1';
const _path = 'test/fixtures/bar_glass.json';

/// One frame of a 60 Hz display, to the microsecond a test's clock counts.
const _frame = Duration(microseconds: 16667);

// --- the scenes -------------------------------------------------------------

const _entries = [
  ('Repotted the monstera', 'Its roots had circled the pot twice.'),
  ('First flower on the lily', 'White, and gone by Thursday.'),
  ('Moved the fern', 'Away from the radiator, toward the bath.'),
  ('Cuttings in water', 'Four of pothos, one of jade.'),
];

/// The names the record gives the items it draws by their icons.
final _iconNames = {
  CupertinoIcons.drop_fill: 'flat',
  CupertinoIcons.gear: 'settings',
  CupertinoIcons.line_horizontal_3_decrease: 'filter',
  CupertinoIcons.checkmark_circle: 'select',
  CupertinoIcons.camera: 'camera',
  CupertinoIcons.square_pencil: 'write',
  CupertinoIcons.share: 'share',
  CupertinoIcons.trash: 'trash',
};

/// The toolbar's count between its flexible spaces.
class const _Status(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

GlassBarItem _icon(
  IconData icon,
  String label, {
  MotionSource? zoomSource,
  Color? tint,
  List<GlassMenuEntry>? menuChildren,
}) => GlassBarItem(
  icon: Icon(icon),
  semanticLabel: label,
  zoomSource: zoomSource,
  tint: tint,
  menuChildren: menuChildren,
  onPressed: menuChildren == null ? () {} : null,
);

/// The component page the journal is pushed from.
Widget _componentPage() => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: GlassNavigationBar(
    title: const Text('GlassNavigationBar'),
    previousPageTitle: 'Components',
    backButtonDisplayMode: GlassBackButtonDisplayMode.minimal,
    trailing: [
      _icon(CupertinoIcons.drop_fill, 'Draw flat'),
      _icon(CupertinoIcons.gear, 'Settings'),
    ],
  ),
  child: const SizedBox.expand(),
);

/// The journal with its toolbar, whose Select swaps the items of both bars
/// where they stand.
Widget _journal(_Stage stage) => ValueListenableBuilder(
  valueListenable: stage.selecting,
  builder: (context, selecting, _) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Journal'),
      previousPageTitle: 'Bar',
      trailing: selecting
          ? [
              GlassBarItem.prominent(
                label: const Text('Done'),
                onPressed: () {},
              ),
            ]
          : [
              _icon(CupertinoIcons.line_horizontal_3_decrease, 'Filter'),
              _icon(CupertinoIcons.checkmark_circle, 'Select'),
            ],
    ),
    toolbar: GlassToolbar(
      items: selecting
          ? [
              _icon(CupertinoIcons.share, 'Share'),
              const GlassBarSpacer.flexible(),
              const GlassBarItem.custom(child: _Status('0 picked')),
              const GlassBarSpacer.flexible(),
              _icon(
                CupertinoIcons.trash,
                'Delete',
                tint: GlassColors.systemRed,
              ),
            ]
          : [
              _icon(
                CupertinoIcons.camera,
                'Add a photo',
                menuChildren: [
                  GlassMenuItem(title: 'Take a photo', onPressed: () {}),
                ],
              ),
              const GlassBarSpacer.flexible(),
              GlassBarItem.custom(child: _Status('${_entries.length} entries')),
              const GlassBarSpacer.flexible(),
              _icon(
                CupertinoIcons.square_pencil,
                'Write',
                zoomSource: stage.write,
              ),
            ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (title, note) in _entries)
            GlassListRow(title: Text(title), subtitle: Text(note)),
        ],
      ),
    ),
  ),
);

/// A page with a navigation bar and no toolbar: [title] over [text].
Widget _plainPage(String title, String text) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(title: Text(title)),
  child: Center(child: Text(text)),
);

/// What a scene drives: the app's navigator and the journal's state.
final class _Stage() {
  final navigator = GlobalKey<NavigatorState>();
  final selecting = ValueNotifier(false);
  final write = MotionSource();

  void push(Widget Function() page, {MotionSource? source, String? title}) =>
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            source: source,
            title: title,
            builder: (_) => page(),
          ),
        ),
      );

  void pushJournal() => push(() => _journal(this));

  void pop() => navigator.currentState!.pop();
}

Widget _app(_Stage stage, {required bool crossFades}) => MotionTraitsOverride(
  reduceMotion: crossFades,
  prefersCrossFade: crossFades,
  child: WidgetsApp(
    navigatorKey: stage.navigator,
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(child: child!),
    home: _componentPage(),
  ),
);

/// A scene: the steps that lead to its start, each followed by frames enough
/// to rest, the change it records, and how many frames after the change it
/// records, past the frame its glass comes to rest in.
typedef _Scene = ({
  List<void Function(_Stage stage)> before,
  void Function(_Stage stage) change,
  int frames,
  bool crossFades,
});

/// The scenes: the journal pushed over the component page and popped; the
/// zoom out of its write item; the push under Prefer Cross-Fade Transitions;
/// Select swapping the items of both bars; and a hide, a push of a page with
/// no toolbar over the journal, and a show, the pop that brings it back.
final Map<String, _Scene> _scenes = {
  'push': (
    before: const [],
    change: (stage) => stage.pushJournal(),
    frames: 80,
    crossFades: false,
  ),
  'pop': (
    before: [(stage) => stage.pushJournal()],
    change: (stage) => stage.pop(),
    frames: 80,
    crossFades: false,
  ),
  'zoom': (
    before: [(stage) => stage.pushJournal()],
    change: (stage) => stage.push(
      () => _plainPage('New entry', 'Today the fern...'),
      source: stage.write,
      title: 'New entry',
    ),
    frames: 60,
    crossFades: false,
  ),
  'cross-fade': (
    before: const [],
    change: (stage) => stage.pushJournal(),
    frames: 50,
    crossFades: true,
  ),
  'toolbar swap': (
    before: [(stage) => stage.pushJournal()],
    change: (stage) => stage.selecting.value = true,
    frames: 80,
    crossFades: false,
  ),
  'hide': (
    before: [(stage) => stage.pushJournal()],
    change: (stage) => stage.push(() => _plainPage('Letter 1', 'Dear reader,')),
    frames: 60,
    crossFades: false,
  ),
  'show': (
    before: [
      (stage) => stage.pushJournal(),
      (stage) => stage.push(() => _plainPage('Letter 1', 'Dear reader,')),
    ],
    change: (stage) => stage.pop(),
    frames: 60,
    crossFades: false,
  ),
};

// --- what the bars draw ----------------------------------------------------

/// One glass body as a bar draws it: `rect` in the coordinates of `box`,
/// scaled by `scaleX` and `scaleY` about its center, at `opacity`, tinted by
/// `tint` (its alpha the share of the tint the body takes) or by none.
typedef _Drawn = ({
  RenderBox box,
  Rect rect,
  double scaleX,
  double scaleY,
  double opacity,
  Color? tint,
});

/// The glass bodies the bar [view] draws now: the bodies its container draws
/// (a union per capsule, and the ones leaving), under the fade of the bar's
/// band, with the tint a frame gives in place of the glass's.
List<_Drawn> _drawnGlass(Finder view) {
  final element = find
      .descendant(of: view, matching: find.byType(GlassContainer))
      .evaluate()
      .single;
  final drawing = GlassContainer.debugDrawn(element);
  expect(drawing.islands, isEmpty, reason: 'every capsule is a union');
  var fade = 1.0;
  element.visitAncestorElements((ancestor) {
    if (ancestor.widget case MotionTransition(:final opacity?)) {
      fade *= opacity.value;
    }
    return ancestor.widget is! GlassBarView;
  });
  return [
    for (final frame in [...drawing.unions, ...drawing.leaving])
      if (frame.drawnOpacity * fade > 0)
        (
          box: element.renderObject! as RenderBox,
          rect: frame.rect!,
          scaleX: frame.scaleX,
          scaleY: frame.scaleY,
          opacity: frame.drawnOpacity * fade,
          tint: switch (frame.tint) {
            final tint? => tint.withValues(
              alpha: tint.a * frame.drawnTintAmount,
            ),
            null => null,
          },
        ),
  ];
}

/// A body as the record holds it: its rect in global coordinates, its scale,
/// its opacity and its tint's alpha, red, green and blue (all 0 untinted).
List<double> _bodyRow(_Drawn body) {
  final rect = MatrixUtils.transformRect(
    body.box.getTransformTo(null),
    body.rect,
  );
  final tint = body.tint;
  return [
    rect.left,
    rect.top,
    rect.width,
    rect.height,
    body.scaleX,
    body.scaleY,
    body.opacity,
    if (tint == null) ...[0, 0, 0, 0] else ...[tint.a, tint.r, tint.g, tint.b],
  ];
}

/// The items the bar [view] draws now, by name: each glyph's center in
/// global coordinates, its laid out width and height, the scale it is drawn
/// at, its presence (the alpha of the layers it is drawn through) and the
/// sigma of the blur its layer adds (half the item's blur, none below 0.05).
///
/// An item is known by its icon ([_iconNames]), the toolbar's count as
/// `status`, else its text; a second item of the same name on the same bar
/// adds `#2`. An item its bar does not draw has no entry.
Map<String, List<double>> _drawnItems(Finder view) {
  final names = <RenderObject, String>{};
  final counts = <String, int>{};
  for (final item
      in find
          .descendant(
            of: view,
            matching: find.byWidgetPredicate(
              (widget) => widget.runtimeType.toString() == '_BarItem',
            ),
          )
          .evaluate()) {
    final name = _nameOf(item);
    final seen = counts[name] = (counts[name] ?? 0) + 1;
    names[item.renderObject!] = seen == 1 ? name : '$name#$seen';
  }
  if (names.isEmpty) return const {};
  final items = names.keys.first.parent!;
  final boundary = _boundaryOf(items);
  final toGlobal = boundary.getTransformTo(null);
  final out = <String, List<double>>{};
  for (final (box, layer)
      in _painted[items] ?? const <(RenderBox, MotionTransitionLayer)>[]) {
    final name = names[box];
    if (name == null) continue;
    final (transform, alpha, blur) = _drawnThrough(
      layer,
      boundary.debugLayer!,
    );
    if (alpha <= 0) continue;
    final global = toGlobal.clone()..multiply(transform);
    final at = MatrixUtils.transformPoint(
      global,
      box.size.center(Offset.zero),
    );
    out[name] = [
      at.dx,
      at.dy,
      box.size.width,
      box.size.height,
      global.getMaxScaleOnAxis(),
      alpha,
      blur,
    ];
  }
  return out;
}

bool _isBarItems(RenderObject object) =>
    object.runtimeType.toString() == '_RenderBarItems';

RenderObject _boundaryOf(RenderObject object) {
  var boundary = object;
  while (!boundary.isRepaintBoundary) {
    boundary = boundary.parent!;
  }
  return boundary;
}

/// The items each bar painted last, in the order it painted them, with the
/// layer each was painted in.
final _painted = Expando<List<(RenderBox, MotionTransitionLayer)>>();

/// Hears what the bars paint, as [debugOnProfilePaint]: as a bar paints an
/// item, the layer it has just pushed for it is the last layer of its
/// repaint boundary.
void _hearPaint(RenderObject object) {
  if (_isBarItems(object)) {
    _painted[object] = [];
    return;
  }
  final items = object.parent;
  if (items == null || !_isBarItems(items)) return;
  Layer last = _boundaryOf(items).debugLayer!;
  while (last is ContainerLayer && last.lastChild != null) {
    last = last.lastChild!;
  }
  _painted[items]!.add((object as RenderBox, last as MotionTransitionLayer));
}

/// The transform from what [layer] draws to the box of the repaint boundary
/// whose layer is [boundary], and the alpha and blur it is drawn through:
/// the blur in what [layer] draws, where a layer it shares with other items
/// blurs it too.
(Matrix4, double, double) _drawnThrough(
  MotionTransitionLayer layer,
  Layer boundary,
) {
  final transform = layer.total;
  var alpha = (layer.alpha ?? 255) / 255;
  var blurSquared = layer.blur * layer.blur;
  Layer child = layer;
  for (
    var parent = layer.parent;
    parent != null && !identical(parent, boundary);
    parent = parent.parent
  ) {
    if (parent case MotionTransitionLayer(:final blur) when blur > 0) {
      final drawn = blur / transform.getMaxScaleOnAxis();
      blurSquared += drawn * drawn;
    }
    final step = Matrix4.identity();
    parent.applyTransform(child, step);
    transform.setFrom(step..multiply(transform));
    alpha *= switch (parent) {
      MotionTransitionLayer(alpha: final a?) => a / 255,
      OpacityLayer(alpha: final a?) => a / 255,
      _ => 1,
    };
    child = parent;
  }
  return (transform, alpha, math.sqrt(blurSquared));
}

String _nameOf(Element item) {
  String? name;
  void visit(Element element) {
    if (name != null) return;
    switch (element.widget) {
      case _Status():
        name = 'status';
      case Icon(:final icon?):
        name = _iconNames[icon] ?? 'icon ${icon.codePoint}';
      case Text(:final data?):
        name = data;
      default:
        element.visitChildren(visit);
    }
  }

  item.visitChildren(visit);
  return name ?? 'item';
}

Finder _bar(GlassBarKind kind) => find.byWidgetPredicate(
  (widget) => widget is GlassBarView && widget.kind == kind,
);

/// One frame of the record: each bar's bodies and items.
Map<String, Object> _read() => {
  for (final kind in GlassBarKind.values) ...{
    '${kind.name} bodies': [
      for (final body in _drawnGlass(_bar(kind))) _bodyRow(body),
    ],
    '${kind.name} items': _drawnItems(_bar(kind)),
  },
};

/// Runs [scene] and reads its frames: the rest it starts from, then each
/// frame after its change.
Future<List<Map<String, Object>>> _run(
  WidgetTester tester,
  _Scene scene,
) async {
  GlassTestWindows.iPhone.apply(tester);
  final stage = _Stage();
  addTearDown(stage.selecting.dispose);
  debugOnProfilePaint = _hearPaint;
  try {
    await tester.pumpWidget(_app(stage, crossFades: scene.crossFades));
    await _pumps(tester, 120);
    for (final step in scene.before) {
      step(stage);
      await _pumps(tester, 120);
    }
    final frames = [_read()];
    scene.change(stage);
    for (var i = 0; i < scene.frames; i++) {
      await tester.pump(_frame);
      frames.add(_read());
    }
    await _pumps(tester, 30);
    expect(
      _rms(frames.last, _read()).values.every((rms) => rms == 0),
      isTrue,
      reason: 'the glass rests by the last frame recorded',
    );
    await tester.pumpWidget(const SizedBox());
    return frames;
  } finally {
    debugOnProfilePaint = null;
  }
}

Future<void> _pumps(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(_frame);
  }
}

// --- the comparison ----------------------------------------------------------

/// The channels of a bar and the rms each may part from the record by: what
/// the record's rounding and an 8-bit alpha that rounds the other way in a
/// frame leave, far under what shows.
const _tolerances = {
  'rect': 0.01,
  'scale': 1e-3,
  'opacity': 2e-3,
  'tint': 2e-3,
  'item center': 0.01,
  'item size': 0.01,
  'item scale': 1e-3,
  'item presence': 2e-3,
  'item blur': 0.01,
};

/// The squared errors and sample counts of each channel.
final class _Sums() {
  final Map<String, double> squared = {};
  final Map<String, int> counts = {};

  void add(String channel, Iterable<double> a, Iterable<double> b) {
    final x = a.toList();
    final y = b.toList();
    for (var k = 0; k < x.length; k++) {
      final d = x[k] - y[k];
      squared[channel] = (squared[channel] ?? 0) + d * d;
      counts[channel] = (counts[channel] ?? 0) + 1;
    }
  }

  Map<String, double> get rms => {
    for (final MapEntry(key: channel, value: sum) in squared.entries)
      channel: math.sqrt(sum / counts[channel]!),
  };
}

List<double> _numbers(Object? row) => [
  for (final v in row! as List<Object?>) (v! as num).toDouble(),
];

/// Adds one bar's bodies of a frame: each recorded body is paired with the
/// nearest drawn one (by rect, then opacity, scale and tint), and one left
/// unpaired on either side is held against the same body at opacity 0.
void _addBodies(_Sums sums, String bar, List<Object?> was, List<Object?> now) {
  final a = [for (final row in was) _numbers(row)];
  final b = [for (final row in now) _numbers(row)];
  double cost(List<double> x, List<double> y) {
    var sum = 0.0;
    for (var k = 0; k < x.length; k++) {
      final d = (x[k] - y[k]) * (k < 4 ? 1 : 100);
      sum += d * d;
    }
    return sum;
  }

  final pairs =
      [
        for (var i = 0; i < a.length; i++)
          for (var j = 0; j < b.length; j++) (cost(a[i], b[j]), i, j),
      ]..sort(
        (p, q) => p.$1 != q.$1
            ? p.$1.compareTo(q.$1)
            : p.$2 != q.$2
            ? p.$2.compareTo(q.$2)
            : p.$3.compareTo(q.$3),
      );
  final usedA = <int>{};
  final usedB = <int>{};
  void add(List<double> x, List<double> y) {
    sums.add('$bar rect', x.take(4), y.take(4));
    sums.add('$bar scale', x.skip(4).take(2), y.skip(4).take(2));
    sums.add('$bar opacity', [x[6]], [y[6]]);
    sums.add('$bar tint', x.skip(7), y.skip(7));
  }

  for (final (_, i, j) in pairs) {
    if (usedA.contains(i) || usedB.contains(j)) continue;
    usedA.add(i);
    usedB.add(j);
    add(a[i], b[j]);
  }
  for (var i = 0; i < a.length; i++) {
    if (!usedA.contains(i)) add(a[i], [...a[i].take(6), 0, ...a[i].skip(7)]);
  }
  for (var j = 0; j < b.length; j++) {
    if (!usedB.contains(j)) add([...b[j].take(6), 0, ...b[j].skip(7)], b[j]);
  }
}

/// Adds one bar's items of a frame, paired by name; one drawn on one side
/// only is held against the same item at presence 0.
void _addItems(
  _Sums sums,
  String bar,
  Map<String, Object?> was,
  Map<String, Object?> now,
) {
  for (final name in {...was.keys, ...now.keys}) {
    final x = was.containsKey(name) ? _numbers(was[name]) : null;
    final y = now.containsKey(name) ? _numbers(now[name]) : null;
    final a = x ?? [...y!.take(5), 0, ...y.skip(6)];
    final b = y ?? [...x!.take(5), 0, ...x.skip(6)];
    sums.add('$bar item center', a.take(2), b.take(2));
    sums.add('$bar item size', a.skip(2).take(2), b.skip(2).take(2));
    sums.add('$bar item scale', [a[4]], [b[4]]);
    sums.add('$bar item presence', [a[5]], [b[5]]);
    sums.add('$bar item blur', [a[6]], [b[6]]);
  }
}

/// Each channel's rms between the frames [was] and [now].
Map<String, double> _rms(Object was, Object now) {
  final a = was is List<Object?> ? was : [was];
  final b = now is List<Object?> ? now : [now];
  final sums = _Sums();
  for (var f = 0; f < math.min(a.length, b.length); f++) {
    final x = a[f]! as Map<String, Object?>;
    final y = b[f]! as Map<String, Object?>;
    for (final kind in GlassBarKind.values) {
      final bar = kind.name;
      _addBodies(
        sums,
        bar,
        x['$bar bodies']! as List<Object?>,
        y['$bar bodies']! as List<Object?>,
      );
      _addItems(
        sums,
        bar,
        x['$bar items']! as Map<String, Object?>,
        y['$bar items']! as Map<String, Object?>,
      );
    }
  }
  return sums.rms;
}

/// [value] as the fixture holds it: every number to four decimals, a whole
/// one as an integer.
Object? _rounded(Object? value) => switch (value) {
  final double v => switch (double.parse(v.toStringAsFixed(4))) {
    final r when r == r.truncateToDouble() => r.toInt(),
    final r => r,
  },
  final List<Object?> list => [for (final v in list) _rounded(v)],
  final Map<String, Object?> map => {
    for (final MapEntry(:key, :value) in map.entries) key: _rounded(value),
  },
  _ => value,
};

String _table(Map<String, double> rms) => rms.entries
    .map(
      (entry) =>
          '  ${entry.key}: ${entry.value.toStringAsExponential(2)} '
          '(tolerance ${_toleranceOf(entry.key)})',
    )
    .join('\n');

double _toleranceOf(String channel) =>
    _tolerances[channel.substring(channel.indexOf(' ') + 1)]!;

void main() {
  final file = File(_path);
  final fixture = file.existsSync()
      ? jsonDecode(file.readAsStringSync()) as Map<String, Object?>
      : const <String, Object?>{};
  final recorded =
      fixture['scenes'] as Map<String, Object?>? ?? const <String, Object?>{};
  final written = <String, Object?>{};
  if (_update) {
    // A record of some scenes alone would drop the others'.
    tearDownAll(() {
      if (written.length != _scenes.length) return;
      file.writeAsStringSync(
        '${jsonEncode({
          'frameMicroseconds': _frame.inMicroseconds,
          'scenes': written,
        })}\n',
      );
    });
  }

  for (final MapEntry(key: name, value: scene) in _scenes.entries) {
    testWidgets("$name draws the bars' glass as recorded, live", (
      tester,
    ) async {
      final images = debugGlassIslandSnapshots;
      final now = _rounded(await _run(tester, scene))! as List<Object?>;
      expect(
        debugGlassIslandSnapshots,
        images,
        reason: '$name: an island left on an image of its glass',
      );
      final was = recorded[name] as List<Object?>?;
      if (_update) {
        written[name] = now;
        if (was != null) {
          debugPrint(
            '$name, rms against the old record:\n${_table(_rms(was, now))}',
          );
        }
        return;
      }
      expect(fixture['frameMicroseconds'], _frame.inMicroseconds);
      expect(was, isNotNull, reason: 'no recording of $name');
      expect(now.length, was!.length, reason: '$name, frames');
      final rms = _rms(was, now);
      final over = {
        for (final MapEntry(key: channel, value: value) in rms.entries)
          if (value > _toleranceOf(channel)) channel,
      };
      expect(over, isEmpty, reason: '$name, rms per channel:\n${_table(rms)}');
    });
  }

  testWidgets('a page zoomed out of an item that shares its capsule holds '
      "the capsule: the bar draws none of its items while the page holds it, "
      "and draws the page's own items", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final stage = _Stage();
    addTearDown(stage.selecting.dispose);
    debugOnProfilePaint = _hearPaint;
    addTearDown(() => debugOnProfilePaint = null);
    await tester.pumpWidget(_app(stage, crossFades: false));
    await _pumps(tester, 120);
    Widget page(String title, List<GlassBarItem> trailing) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: Text(title),
        trailing: trailing,
      ),
      child: const SizedBox.expand(),
    );
    stage.push(
      () => page('Plants', [
        _icon(
          CupertinoIcons.line_horizontal_3_decrease,
          'Filter',
          zoomSource: stage.write,
        ),
        _icon(CupertinoIcons.checkmark_circle, 'Select'),
      ]),
    );
    await _pumps(tester, 120);
    Iterable<String> drawn() => _drawnItems(_bar(GlassBarKind.navigation)).keys;
    expect(drawn(), containsAll(['filter', 'select']));
    final capsule = stage.write.geometry!.rect;
    stage.push(
      () => page('Filter', [
        _icon(CupertinoIcons.gear, 'Settings'),
        _icon(CupertinoIcons.drop_fill, 'Water'),
      ]),
      source: stage.write,
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(_frame);
      expect(drawn(), isNot(anyOf(contains('filter'), contains('select'))));
      if (stage.write.geometry case final geometry?) {
        expect(geometry.rect, rectMoreOrLessEquals(capsule, epsilon: 0.01));
      }
    }
    await _pumps(tester, 60);
    expect(drawn(), containsAll(['settings', 'flat']));
    stage.pop();
    for (var i = 0; i < 6; i++) {
      await tester.pump(_frame);
      expect(drawn(), isNot(anyOf(contains('filter'), contains('select'))));
    }
    await _pumps(tester, 120);
    expect(drawn(), containsAll(['filter', 'select']));
    expect(stage.write.geometry!.rect, rectMoreOrLessEquals(capsule));
    debugOnProfilePaint = null;
    await tester.pumpWidget(const SizedBox());
  });
}
