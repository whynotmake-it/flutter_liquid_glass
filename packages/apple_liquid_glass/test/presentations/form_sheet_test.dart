// Today's form sheet, frame by frame at 60 Hz: on an iPhone 16 Pro, where the
// form sizing is the page sheet, and on an iPad Pro 11 inch in portrait,
// where it is the card. The sheet's one view keeps these frames or declares
// each difference against them.
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

// The form sizing's page sheet at rest on the phone.
const _phoneRest = Rect.fromLTRB(0, 62, 402, 874);

Future<void> _present(
  WidgetTester tester, {
  WidgetBuilder builder = sheetContent,
  bool isDismissible = true,
  bool reduceMotion = false,
  GlassSheetStyle? style,
  VoidCallback? onDismissAttempt,
  ValueChanged<String?>? onResult,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    GlassTestApp(
      traits: GlassTraitsOverrideData(reduceMotion: reduceMotion),
      home: sheetOpener(
        (context) => showGlassSheet<String>(
          context: context,
          builder: builder,
          sizing: GlassSheetSizing.form,
          isDismissible: isDismissible,
          style: style,
          onDismissAttempt: onDismissAttempt,
        ).then((value) => onResult?.call(value)),
      ),
    ),
  );
  expect(_reachesPage(tester), isTrue, reason: 'nothing covers the page yet');
  await tester.tap(find.text('present'));
}

Future<void> _presentAtRest(
  WidgetTester tester, {
  WidgetBuilder builder = sheetContent,
  bool isDismissible = true,
  GlassSheetStyle? style,
  VoidCallback? onDismissAttempt,
  ValueChanged<String?>? onResult,
  Rect rest = formCardRest,
}) async {
  await _present(
    tester,
    builder: builder,
    isDismissible: isDismissible,
    style: style,
    onDismissAttempt: onDismissAttempt,
    onResult: onResult,
  );
  await tester.settleMotion(step: formSheetFrame);
  expect(sheetRect(tester), rectMoreOrLessEquals(rest, epsilon: 1e-6));
}

bool get _shown => find.byKey(sheetContentKey).evaluate().isNotEmpty;

// Whether a touch just inside the page's top edge, above every sheet,
// reaches the page.
bool _reachesPage(WidgetTester tester) {
  final finder = find.byWidgetPredicate(
    (w) => w is ColoredBox && w.color == sheetPageColor,
  );
  final page = tester.renderObject(finder);
  final rect = tester.getRect(finder);
  return tester
      .hitTestOnBinding(Offset(rect.center.dx, rect.top + 2))
      .path
      .any((entry) => identical(entry.target, page));
}

List<double> _cardRow(WidgetTester tester) => [
  sheetRect(tester).top,
  pageDim(tester),
];

List<double> _phoneRow(WidgetTester tester) {
  final sheet = sheetRect(tester);
  return [sheet.top, sheet.left, pageDim(tester)];
}

// The rows after each frame until [done] holds after one; [each] checks
// every frame recorded.
Future<List<List<double>>> _frames(
  WidgetTester tester,
  List<double> Function() row, {
  required bool Function() done,
  void Function()? each,
}) async {
  final rows = <List<double>>[];
  for (var i = 0; i < 120; i++) {
    await tester.pump(formSheetFrame);
    if (done()) return rows;
    rows.add(row());
    each?.call();
  }
  fail('no end in 120 frames');
}

bool _rests(WidgetTester tester, Rect rest) =>
    (sheetRect(tester).top - rest.top).abs() < 1e-3 &&
    (pageDim(tester) - 0.2).abs() < 1e-6;

bool _cardRests(WidgetTester tester) => _rests(tester, formCardRest);

void _atRest(WidgetTester tester) {
  expect(sheetRect(tester), rectMoreOrLessEquals(formCardRest, epsilon: 1e-6));
  expect(pageDim(tester), moreOrLessEquals(0.2, epsilon: 1e-9));
}

void _cardInPlace(WidgetTester tester) {
  final sheet = sheetRect(tester);
  expect(sheet.left, moreOrLessEquals(formCardRest.left, epsilon: 1e-6));
  expect(sheet.width, moreOrLessEquals(formCardRest.width, epsilon: 1e-6));
  expect(sheet.height, moreOrLessEquals(formCardRest.height, epsilon: 1e-6));
}

// On a difference, the failure lists today's frames as rows to paste.
void _expectFrames(
  List<List<double>> actual,
  List<List<double>> expected, {
  required List<int> decimals,
  required String reason,
}) {
  bool near(int n, int i) =>
      (actual[n][i] - expected[n][i]).abs() <= math.pow(10, -decimals[i]);
  final same =
      actual.length == expected.length &&
      [
        for (var n = 0; n < actual.length; n++)
          for (var i = 0; i < decimals.length; i++) near(n, i),
      ].every((near) => near);
  if (same) return;
  String row(List<double> row) => [
    for (final (i, value) in row.indexed) value.toStringAsFixed(decimals[i]),
  ].join(', ');
  fail(
    "$reason: the frames differ from the table; today's are\n"
    "${actual.map((r) => '[${row(r)}],').join('\n')}",
  );
}

// A finger down at the card's centre that moves [distance] points down at
// [speed] points per second, a move a frame, and lifts on the last move: a
// release at [speed] when [distance] is whole moves, slower otherwise.
Future<void> _drag(
  WidgetTester tester,
  double distance, {
  required double speed,
  void Function()? each,
}) async {
  final step = speed * formSheetFrame.inMicroseconds / 1e6;
  final finger = await tester.createGesture();
  var time = Duration.zero;
  var moved = 0.0;
  await finger.down(formCardRest.center, timeStamp: time);
  while (distance - moved > 1e-9) {
    final move = (distance - moved).clamp(0.0, step);
    moved += move;
    time += formSheetFrame;
    await finger.moveBy(Offset(0, move), timeStamp: time);
    await tester.pump(formSheetFrame);
    each?.call();
  }
  await finger.up(timeStamp: time);
}

// A release moving down at [speed] points per second after six moves.
Future<void> _flick(WidgetTester tester, double speed) => _drag(
  tester,
  speed * 6 * formSheetFrame.inMicroseconds / 1e6,
  speed: speed,
);

// The radius of each corner of the clip the card's content draws in: the
// clip layer as wide as the card.
List<double> _corners(WidgetTester tester) {
  final width = sheetRect(tester).width;
  final clip = tester.layers
      .whereType<ClipRSuperellipseLayer>()
      .map((layer) => layer.clipRSuperellipse!)
      .singleWhere((clip) => (clip.width - width).abs() < 0.01);
  return [clip.tlRadiusX, clip.trRadiusX, clip.blRadiusX, clip.brRadiusX];
}

Future<void> _backGesture(
  WidgetTester tester,
  String method, {
  double progress = 0,
}) async {
  final message = const StandardMethodCodec().encodeMethodCall(
    MethodCall(method, <String, Object?>{
      'touchOffset': const <double>[5, 300],
      'progress': progress,
      'swipeEdge': 0,
    }),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.backGesture.name,
    message,
    (_) {},
  );
}

// The phone's open, a row a frame: top, left, dim.
const _phoneOpen = <List<double>>[
  [874.00, 0.00, 0.0000],
  [843.22, 0.00, 0.0076],
  [772.69, 0.00, 0.0250],
  [685.39, 0.00, 0.0465],
  [594.97, 0.00, 0.0687],
  [509.08, 0.00, 0.0899],
  [431.58, 0.00, 0.1090],
  [363.96, 0.00, 0.1256],
  [306.38, 0.00, 0.1398],
  [258.23, 0.00, 0.1517],
  [218.53, 0.00, 0.1614],
  [186.15, 0.00, 0.1694],
  [159.98, 0.00, 0.1759],
  [139.00, 0.00, 0.1810],
  [122.28, 0.00, 0.1852],
  [109.04, 0.00, 0.1884],
  [98.59, 0.00, 0.1910],
  [90.39, 0.00, 0.1930],
  [83.97, 0.00, 0.1946],
  [78.97, 0.00, 0.1958],
  [75.08, 0.00, 0.1968],
  [72.06, 0.00, 0.1975],
  [69.73, 0.00, 0.1981],
  [67.93, 0.00, 0.1985],
  [66.54, 0.00, 0.1989],
  [65.47, 0.00, 0.1991],
  [64.65, 0.00, 0.1993],
  [64.02, 0.00, 0.1995],
  [63.54, 0.00, 0.1996],
  [63.17, 0.00, 0.1997],
  [62.89, 0.00, 0.1998],
  [62.68, 0.00, 0.1998],
  [62.51, 0.00, 0.1999],
  [62.39, 0.00, 0.1999],
  [62.30, 0.00, 0.1999],
  [62.22, 0.00, 0.1999],
  [62.17, 0.00, 0.2000],
  [62.13, 0.00, 0.2000],
];

// Its close after Navigator.pop.
const _phoneClose = <List<double>>[
  [62.00, 0.00, 0.2000],
  [92.78, 0.00, 0.1924],
  [163.31, 0.00, 0.1750],
  [250.61, 0.00, 0.1535],
  [341.03, 0.00, 0.1313],
  [426.92, 0.00, 0.1101],
  [504.42, 0.00, 0.0910],
  [572.04, 0.00, 0.0744],
  [629.62, 0.00, 0.0602],
  [677.77, 0.00, 0.0483],
  [717.47, 0.00, 0.0386],
  [749.85, 0.00, 0.0306],
  [776.02, 0.00, 0.0241],
  [797.00, 0.00, 0.0190],
  [813.72, 0.00, 0.0148],
  [826.96, 0.00, 0.0116],
  [837.41, 0.00, 0.0090],
  [845.61, 0.00, 0.0070],
  [852.03, 0.00, 0.0054],
  [857.03, 0.00, 0.0042],
  [860.92, 0.00, 0.0032],
  [863.94, 0.00, 0.0025],
  [866.27, 0.00, 0.0019],
  [868.07, 0.00, 0.0015],
  [869.46, 0.00, 0.0011],
  [870.53, 0.00, 0.0009],
  [871.35, 0.00, 0.0007],
  [871.98, 0.00, 0.0005],
  [872.46, 0.00, 0.0004],
  [872.83, 0.00, 0.0003],
  [873.11, 0.00, 0.0002],
  [873.32, 0.00, 0.0002],
  [873.49, 0.00, 0.0001],
];

// The card's open, a row a frame: top, dim.
const _cardOpen = <List<double>>[
  [1210.00, 0.0000],
  [1174.56, 0.0076],
  [1093.34, 0.0250],
  [992.82, 0.0465],
  [888.70, 0.0687],
  [789.81, 0.0899],
  [700.56, 0.1090],
  [622.70, 0.1256],
  [556.40, 0.1398],
  [500.96, 0.1517],
  [455.24, 0.1614],
  [417.95, 0.1694],
  [387.82, 0.1759],
  [363.66, 0.1810],
  [344.42, 0.1852],
  [329.16, 0.1884],
  [317.14, 0.1910],
  [307.69, 0.1930],
  [300.30, 0.1946],
  [294.54, 0.1958],
  [290.06, 0.1968],
  [286.59, 0.1975],
  [283.90, 0.1981],
  [281.82, 0.1985],
  [280.22, 0.1989],
  [278.99, 0.1991],
  [278.05, 0.1993],
  [277.33, 0.1995],
  [276.77, 0.1996],
  [276.35, 0.1997],
  [276.03, 0.1998],
  [275.78, 0.1998],
  [275.59, 0.1999],
  [275.45, 0.1999],
  [275.34, 0.1999],
  [275.26, 0.1999],
  [275.20, 0.2000],
  [275.15, 0.2000],
  [275.11, 0.2000],
];

// Its close after Navigator.pop, after a release that dismisses, and under
// Reduce Motion alike.
const _cardClose = <List<double>>[
  [275.00, 0.2000],
  [310.44, 0.1924],
  [391.66, 0.1750],
  [492.18, 0.1535],
  [596.30, 0.1313],
  [695.19, 0.1101],
  [784.44, 0.0910],
  [862.30, 0.0744],
  [928.60, 0.0602],
  [984.04, 0.0483],
  [1029.76, 0.0386],
  [1067.05, 0.0306],
  [1097.18, 0.0241],
  [1121.34, 0.0190],
  [1140.58, 0.0148],
  [1155.84, 0.0116],
  [1167.86, 0.0090],
  [1177.31, 0.0070],
  [1184.70, 0.0054],
  [1190.46, 0.0042],
  [1194.94, 0.0032],
  [1198.41, 0.0025],
  [1201.10, 0.0019],
  [1203.18, 0.0015],
  [1204.78, 0.0011],
  [1206.01, 0.0009],
  [1206.95, 0.0007],
  [1207.67, 0.0005],
  [1208.23, 0.0004],
  [1208.65, 0.0003],
  [1208.97, 0.0002],
  [1209.22, 0.0002],
  [1209.41, 0.0001],
];

// After predictive back commits at a progress of 0.5.
const _backCommit = <List<double>>[
  [932.64, 0.0593],
  [1055.18, 0.0331],
  [1132.51, 0.0166],
  [1179.92, 0.0064],
  [1207.79, 0.0005],
  [1223.10, 0.0000],
  [1230.53, 0.0000],
  [1233.16, 0.0000],
  [1232.99, 0.0000],
  [1231.32, 0.0000],
  [1228.94, 0.0000],
  [1226.35, 0.0000],
  [1223.81, 0.0000],
  [1221.48, 0.0000],
  [1219.42, 0.0000],
  [1217.65, 0.0000],
  [1216.16, 0.0000],
  [1214.93, 0.0000],
  [1213.91, 0.0000],
  [1213.10, 0.0000],
  [1212.44, 0.0000],
  [1211.91, 0.0000],
  [1211.49, 0.0000],
  [1211.16, 0.0000],
  [1210.90, 0.0000],
  [1210.70, 0.0000],
  [1210.54, 0.0000],
];

// After it cancels there.
const _backCancel = <List<double>>[
  [724.78, 0.1038],
  [684.17, 0.1125],
  [633.91, 0.1232],
  [581.85, 0.1344],
  [532.40, 0.1449],
  [487.78, 0.1545],
  [448.85, 0.1628],
  [415.70, 0.1699],
  [387.98, 0.1758],
  [365.12, 0.1807],
  [346.48, 0.1847],
  [331.41, 0.1879],
  [319.33, 0.1905],
  [309.71, 0.1926],
  [302.08, 0.1942],
  [296.07, 0.1955],
  [291.35, 0.1965],
  [287.65, 0.1973],
  [284.77, 0.1979],
  [282.53, 0.1984],
  [280.79, 0.1988],
  [279.45, 0.1990],
  [278.41, 0.1993],
  [277.61, 0.1994],
  [277.00, 0.1996],
  [276.53, 0.1997],
  [276.16, 0.1998],
  [275.89, 0.1998],
  [275.67, 0.1999],
  [275.51, 0.1999],
  [275.39, 0.1999],
  [275.30, 0.1999],
  [275.22, 0.2000],
  [275.17, 0.2000],
  [275.13, 0.2000],
  [275.10, 0.2000],
];

void main() {
  testWidgets('on an iPhone 16 Pro the form sizing is the page sheet: its '
      'frames through open and close, modal from the first frame of the open '
      'to the last before the exit, the page reached from the exit on', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester);
    void modal() => expect(_reachesPage(tester), isFalse);
    final open = await _frames(
      tester,
      () => _phoneRow(tester),
      done: () => _rests(tester, _phoneRest),
      each: modal,
    );
    _expectFrames(open, _phoneOpen, decimals: [2, 2, 4], reason: 'open');
    expect(sheetRect(tester), rectMoreOrLessEquals(_phoneRest, epsilon: 1e-6));
    modal();
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    final reached = <bool>[];
    final close = await _frames(
      tester,
      () => _phoneRow(tester),
      done: () => !_shown,
      each: () => reached.add(_reachesPage(tester)),
    );
    _expectFrames(close, _phoneClose, decimals: [2, 2, 4], reason: 'close');
    expect(reached, everyElement(isTrue));
    expect(_reachesPage(tester), isTrue);
  });

  testWidgets('on an iPad the card slides up and back down on these frames, '
      'never sideways, and dims with its progress; it keeps every touch from '
      'the page from the first frame of the open to the last before the '
      'exit, and the page is reached from the exit on', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    await _present(tester);
    void modal() {
      _cardInPlace(tester);
      expect(_reachesPage(tester), isFalse);
    }

    final open = await _frames(
      tester,
      () => _cardRow(tester),
      done: () => _cardRests(tester),
      each: modal,
    );
    _expectFrames(open, _cardOpen, decimals: [2, 4], reason: 'open');
    modal();
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    final reached = <bool>[];
    final close = await _frames(
      tester,
      () => _cardRow(tester),
      done: () => !_shown,
      each: () {
        _cardInPlace(tester);
        reached.add(_reachesPage(tester));
      },
    );
    _expectFrames(close, _cardClose, decimals: [2, 4], reason: 'close');
    expect(reached, everyElement(isTrue));
    expect(_reachesPage(tester), isTrue);
  });

  testWidgets('a finger dragging the card moves nothing: each frame of the '
      'drag shows it at rest, and a release short of both thresholds leaves '
      'it there', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    String? result = 'pending';
    await _presentAtRest(tester, onResult: (value) => result = value);
    await _drag(tester, 300, speed: 900, each: () => _atRest(tester));
    for (var i = 0; i < 30; i++) {
      await tester.pump(formSheetFrame);
      _atRest(tester);
    }
    expect(result, 'pending');
  });

  testWidgets('a release dismisses from 1000 pt/s down or 450 points down past '
      "the slop, each on its own, and the card leaves on the close's frames, "
      'from rest speed', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    const slop = 10.0;
    for (final (name, drag, leaves)
        in <(String, Future<void> Function(), bool)>[
          ('999 pt/s', () => _flick(tester, 999), false),
          ('1001 pt/s', () => _flick(tester, 1001), true),
          (
            '449.5 points',
            () => _drag(tester, 449.5 + slop, speed: 600),
            false,
          ),
          ('450.5 points', () => _drag(tester, 450.5 + slop, speed: 600), true),
        ]) {
      String? result = 'pending';
      await _presentAtRest(tester, onResult: (value) => result = value);
      await drag();
      if (!leaves) {
        await tester.settleMotion(step: formSheetFrame);
        _atRest(tester);
        expect(result, 'pending', reason: name);
        continue;
      }
      final frames = await _frames(
        tester,
        () => _cardRow(tester),
        done: () => !_shown,
        each: () => _cardInPlace(tester),
      );
      // The release starts the close in its own frame: the close's frames
      // from the first that moves.
      _expectFrames(
        frames,
        _cardClose.skip(1).toList(),
        decimals: [2, 4],
        reason: name,
      );
      await tester.pump();
      expect(result, isNull, reason: name);
    }
  });

  testWidgets('isDismissible false refuses a fast release, a long one and a '
      'tap on the dim, each calling onDismissAttempt', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    var attempts = 0;
    String? result = 'pending';
    await _presentAtRest(
      tester,
      isDismissible: false,
      onDismissAttempt: () => attempts++,
      onResult: (value) => result = value,
    );
    Future<void> still() async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(formSheetFrame);
        _atRest(tester);
      }
    }

    await _flick(tester, 1500);
    await still();
    expect(attempts, 1);
    await _drag(tester, 520, speed: 600);
    await still();
    expect(attempts, 2);
    await tester.tapAt(const Offset(417, 100));
    await still();
    expect(attempts, 3);
    expect(result, 'pending');
  });

  testWidgets("a keyboard raises the card's centre to half the keyboard's top "
      'in the frame its inset moves, no higher than the margin, and the '
      'content reads the part of it over the card', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    late double keyboard;
    late EdgeInsets insets;
    await _presentAtRest(
      tester,
      builder: (context) {
        keyboard = GlassKeyboard.heightOf(context);
        insets = MediaQuery.viewInsetsOf(context);
        return sheetContent(context);
      },
    );
    for (final [inset, top, covered] in const <List<double>>[
      [0, 275, 0],
      [40, 255, 0],
      [120, 215, 0],
      [240, 155, 0],
      [360, 95, 0],
      [480, 35, 0],
      [490, 32, 0],
      [600, 32, 82],
      [600, 32, 82],
      [480, 35, 0],
      [300, 125, 0],
      [100, 225, 0],
      [0, 275, 0],
    ]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset * 2);
      await tester.pump(formSheetFrame);
      final reason = 'keyboard $inset';
      expect(
        sheetRect(tester).top,
        moreOrLessEquals(top, epsilon: 1e-6),
        reason: reason,
      );
      _cardInPlace(tester);
      expect(
        keyboard,
        moreOrLessEquals(covered, epsilon: 1e-6),
        reason: reason,
      );
      expect(insets, EdgeInsets.only(bottom: keyboard), reason: reason);
    }
  });

  testWidgets("the card's corners are 32 points, or the style's "
      'cornerRadius', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    for (final (style, radius) in const [
      (null, 32.0),
      (GlassSheetStyle(cornerRadius: 20), 20.0),
    ]) {
      await _presentAtRest(tester, style: style);
      expect(_corners(tester), [radius, radius, radius, radius]);
    }
  });

  testWidgets("the card's content lays out in a compact width at the card's "
      'size, with no safe area of its own, also on a card wide enough to '
      'read a regular width by itself', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    for (final (style, rest) in const [
      (null, formCardRest),
      (
        GlassSheetStyle(formSize: Size(700, 500)),
        Rect.fromLTWH(67, 355, 700, 500),
      ),
    ]) {
      late GlassEnvironment environment;
      late MediaQueryData media;
      await _presentAtRest(
        tester,
        style: style,
        rest: rest,
        builder: (context) {
          environment = GlassEnvironment.of(context);
          media = MediaQuery.of(context);
          return sheetContent(context);
        },
      );
      final page = GlassEnvironment.of(tester.element(find.text('present')));
      expect(page.horizontalSizeClass, GlassSizeClass.regular);
      expect(environment.horizontalSizeClass, GlassSizeClass.compact);
      expect(environment.verticalSizeClass, GlassSizeClass.regular);
      expect(media.size.width, moreOrLessEquals(rest.width, epsilon: 1e-6));
      expect(media.size.height, moreOrLessEquals(rest.height, epsilon: 1e-6));
      expect(media.padding, EdgeInsets.zero);
      expect(media.viewPadding, EdgeInsets.zero);
      expect(media.viewInsets, EdgeInsets.zero);
    }
  });

  testWidgets("predictive back holds the card at the gesture's progress, "
      'closes it on commit and puts it back on cancel', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    for (final commits in [true, false]) {
      String? result = 'pending';
      await _presentAtRest(tester, onResult: (value) => result = value);
      final navigator = Navigator.of(
        tester.element(find.byKey(sheetContentKey)),
      );
      await _backGesture(tester, 'startBackGesture');
      await tester.pump(formSheetFrame);
      for (final progress in [0.1, 0.25, 0.5]) {
        await _backGesture(
          tester,
          'updateBackGestureProgress',
          progress: progress,
        );
        await tester.pump(formSheetFrame);
        expect(
          sheetRect(tester).top,
          moreOrLessEquals(formCardRest.top + progress * 935, epsilon: 1e-6),
        );
        expect(
          pageDim(tester),
          moreOrLessEquals(0.2 * (1 - progress), epsilon: 1e-9),
        );
        _cardInPlace(tester);
        expect(_reachesPage(tester), isFalse);
      }
      expect(navigator.userGestureInProgress, isTrue);
      await _backGesture(
        tester,
        commits ? 'commitBackGesture' : 'cancelBackGesture',
      );
      final frames = await _frames(
        tester,
        () => _cardRow(tester),
        done: () => commits ? !_shown : _cardRests(tester),
        each: () => _cardInPlace(tester),
      );
      _expectFrames(
        frames,
        commits ? _backCommit : _backCancel,
        decimals: [2, 4],
        reason: commits ? 'commit' : 'cancel',
      );
      expect(navigator.userGestureInProgress, isFalse);
      await tester.pump();
      expect(result, commits ? isNull : 'pending');
    }
  });

  testWidgets('under Reduce Motion the card opens and closes on the same '
      'frames', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    late bool reduced;
    await _present(
      tester,
      reduceMotion: true,
      builder: (context) {
        reduced = GlassTraits.of(context).reduceMotion;
        return sheetContent(context);
      },
    );
    final open = await _frames(
      tester,
      () => _cardRow(tester),
      done: () => _cardRests(tester),
      each: () => _cardInPlace(tester),
    );
    expect(reduced, isTrue);
    _expectFrames(open, _cardOpen, decimals: [2, 4], reason: 'reduced open');
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    final close = await _frames(
      tester,
      () => _cardRow(tester),
      done: () => !_shown,
      each: () => _cardInPlace(tester),
    );
    _expectFrames(close, _cardClose, decimals: [2, 4], reason: 'reduced close');
  });
}
