@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

enum _Bar() {
  groups,
  held,
  marks,
  overflow,
  search,
  searchOpen,
}

const _edit = ValueKey('edit');
const _add = ValueKey('add');
const _mark = ValueKey('mark');
const _list = ValueKey('list');
const _done = ValueKey('done');
const _archive = ValueKey('archive');
const _filter = ValueKey('filter');
const _inbox = ValueKey('inbox');
const _move = ValueKey('move');
const _keys = [
  _edit,
  _add,
  _mark,
  _list,
  _done,
  _archive,
  _filter,
  _inbox,
  _move,
];
const _overflowCount = 9;

const _cellSize = Size(402, 108);
const _capsuleHeight = 48.0;

GoldenCell _cell(
  _Bar bar, {
  required Brightness brightness,
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final states = {for (final key in _keys) key: WidgetStatesController()};
  for (final controller in states.values) {
    addTearDown(controller.dispose);
  }
  final search = GlassSearchController(
    text: bar == _Bar.searchOpen ? 'Glass' : null,
  );
  addTearDown(search.dispose);

  GlassBarItem item(
    ValueKey<String> key, {
    Widget? icon,
    String? label,
    bool enabled = true,
    bool selected = false,
    Widget? badge,
  }) => GlassBarItem(
    key: key,
    icon: icon,
    label: label == null ? null : Text(label),
    semanticLabel: icon == null ? null : key.value,
    onPressed: enabled ? () {} : null,
    selected: selected,
    badge: badge,
    statesController: states[key],
  );

  final items = switch (bar) {
    _Bar.groups || _Bar.held => [
      item(_edit, label: 'Edit'),
      const GlassBarSpacer.flexible(),
      item(_add, icon: const _Glyph(_Shape.plus)),
      item(_mark, icon: const _Glyph(_Shape.ring)),
      item(_list, icon: const _Glyph(_Shape.lines)),
      GlassBarItem.prominent(
        key: _done,
        label: const Text('Done'),
        onPressed: () {},
        statesController: states[_done],
      ),
    ],
    _Bar.marks => [
      item(_archive, icon: const _Glyph(_Shape.box), enabled: false),
      const GlassBarSpacer.flexible(),
      item(_filter, icon: const _Glyph(_Shape.ring), selected: true),
      item(
        _inbox,
        icon: const _Glyph(_Shape.lines),
        badge: const GlassBadge.count(3),
      ),
      item(_move, label: 'Move', enabled: false),
    ],
    _Bar.overflow => [
      for (var i = 0; i < _overflowCount; i++)
        GlassBarItem(
          key: ValueKey('item $i'),
          icon: _Glyph(_Shape.values[i % _Shape.values.length]),
          semanticLabel: 'Item $i',
          onPressed: () {},
        ),
    ],
    _Bar.search || _Bar.searchOpen => [
      item(_add, icon: const _Glyph(_Shape.plus)),
      GlassBarItem.search(controller: search),
      item(_list, icon: const _Glyph(_Shape.lines)),
    ],
  };

  void expectStates(Map<LocalKey, Set<WidgetState>> expected) {
    for (final MapEntry(:key, :value) in states.entries) {
      expect(value.value, expected[key] ?? isEmpty, reason: '$key');
    }
  }

  void expectAtRest({int? capsules}) {
    final rects = _capsules();
    if (capsules != null) expect(rects, hasLength(capsules));
    for (final rect in rects) {
      expect(rect.height, moreOrLessEquals(_capsuleHeight, epsilon: 0.5));
    }
  }

  void expectReadingOrder(LocalKey first, LocalKey last) {
    final start = _rectOf(find.glassBarItem(first)).center.dx;
    final end = _rectOf(find.glassBarItem(last)).center.dx;
    expect(
      textDirection == TextDirection.ltr ? start < end : start > end,
      isTrue,
      reason: '$first stands before $last in $textDirection',
    );
  }

  return GoldenCell(
    brightness: brightness,
    renderer: renderer,
    traits: traits,
    textDirection: textDirection,
    textScaler: textScaler,
    child: GlassEnvironmentOverride(
      formFactor: GlassFormFactor.phone,
      horizontalSizeClass: GlassSizeClass.compact,
      verticalSizeClass: GlassSizeClass.regular,
      child: GlassPageScaffold(
        backgroundColor: const Color(0x00000000),
        toolbar: GlassToolbar(items: items),
        child: const SizedBox.expand(),
      ),
    ),
    act: switch (bar) {
      _Bar.held => (tester) => holdDown(tester, find.glassBarItem(_mark)),
      _Bar.searchOpen => (tester) async {
        search.openView();
        await tester.pump();
        return null;
      },
      _Bar.groups || _Bar.marks || _Bar.overflow || _Bar.search => null,
    },
    verify: switch (bar) {
      _Bar.groups => () {
        expectStates({});
        expectReadingOrder(_edit, _mark);
        expectAtRest(capsules: 3);
        final edit =
            find.text('Edit').evaluate().first.renderObject! as RenderParagraph;
        expect(
          edit.textScaler.scale(edit.text.style!.fontSize!),
          moreOrLessEquals(
            textScaler == TextScaler.noScaling ? 17 : 21,
            epsilon: 0.01,
          ),
        );
      },
      _Bar.held => () => expectStates({
        _mark: {WidgetState.pressed},
      }),
      _Bar.marks => () {
        expectStates({
          _archive: {WidgetState.disabled},
          _filter: {WidgetState.selected},
          _move: {WidgetState.disabled},
        });
        expectAtRest(capsules: 2);
      },
      _Bar.overflow => () {
        expect(find.bySemanticsLabel('More'), findsOneWidget);
        final more = _rectOf(find.bySemanticsLabel('More'));
        final shown = [
          for (var i = 0; i < _overflowCount; i++)
            if (find.bySemanticsLabel('Item $i').evaluate().isNotEmpty)
              _rectOf(find.bySemanticsLabel('Item $i')),
        ];
        expect(shown.length, inExclusiveRange(1, _overflowCount));
        for (final rect in shown) {
          expect(rect.right, lessThanOrEqualTo(more.left));
        }
      },
      _Bar.search => () {
        expect(search.isOpen, isFalse);
        expectAtRest(capsules: 3);
        expectReadingOrder(_add, _list);
        final field = _rectOf(find.byType(GlassSearchField));
        expect(field.left, greaterThan(28 + _capsuleHeight));
      },
      _Bar.searchOpen => () {
        expect(search.isOpen, isTrue);
        final field = _rectOf(find.byType(GlassSearchField));
        expect(field.left, moreOrLessEquals(8, epsilon: 0.5));
      },
    },
  );
}

List<Rect> _capsules() => [
  for (final element in find.byType(GlassSurface).evaluate())
    if ((element.widget as GlassSurface).frame?.value case final frame?
        when frame.rect != null && frame.rect != Rect.zero && frame.opacity > 0)
      frame.rect!,
];

Rect _rectOf(Finder finder) {
  final box = finder.evaluate().first.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    "the toolbar's groups, a held item, its items' marks, its overflow and "
    'its search, in light and dark, on liquid glass',
    (tester) async {
      const columns = [Brightness.light, Brightness.dark];
      const rows = {
        'leading and trailing groups': _Bar.groups,
        'held in a group': _Bar.held,
        'disabled, selected, badge': _Bar.marks,
        'overflow': _Bar.overflow,
        'search': _Bar.search,
        'search open': _Bar.searchOpen,
      };
      await expectGoldenGrid(
        tester,
        'goldens/glass_toolbar_states.png',
        cellSize: _cellSize,
        columns: [for (final brightness in columns) brightness.name],
        rows: {
          for (final MapEntry(key: label, value: bar) in rows.entries)
            label: [
              for (final brightness in columns)
                _cell(bar, brightness: brightness),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the groups and the search under Increase Contrast, Reduce '
    'Transparency, right to left and AX3 text',
    (tester) async {
      const rows = [
        (
          'contrast light',
          Brightness.light,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'contrast dark',
          Brightness.dark,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency light',
          Brightness.light,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency dark',
          Brightness.dark,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'right to left',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.rtl,
          TextScaler.noScaling,
        ),
        (
          'AX3',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.ltr,
          goldenAX3,
        ),
      ];
      const bars = [_Bar.groups, _Bar.search];
      await expectGoldenGrid(
        tester,
        'goldens/glass_toolbar_traits.png',
        cellSize: _cellSize,
        columns: [for (final bar in bars) bar.name],
        rows: {
          for (final (label, brightness, traits, direction, scaler) in rows)
            label: [
              for (final bar in bars)
                _cell(
                  bar,
                  brightness: brightness,
                  traits: traits,
                  textDirection: direction,
                  textScaler: scaler,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the groups at rest and held on fake and flat glass',
    (tester) async {
      const rows = [
        ('fake light', FakeGlassRenderer(), Brightness.light),
        ('fake dark', FakeGlassRenderer(), Brightness.dark),
        ('flat light', FlatGlassRenderer(), Brightness.light),
        ('flat dark', FlatGlassRenderer(), Brightness.dark),
      ];
      const bars = {'rest': _Bar.groups, 'held': _Bar.held};
      await expectGoldenGrid(
        tester,
        'goldens/glass_toolbar_renderers.png',
        cellSize: _cellSize,
        columns: bars.keys.toList(),
        rows: {
          for (final (label, renderer, brightness) in rows)
            label: [
              for (final bar in bars.values)
                _cell(bar, brightness: brightness, renderer: renderer),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );
}

enum _Shape() {
  plus,
  ring,
  box,
  lines,
}

/// A bar glyph drawn in the bar's icon color, as flutter_tester has no
/// symbol font.
class const _Glyph(final _Shape shape) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    return SizedBox.square(
      dimension: icon.size ?? 22,
      child: CustomPaint(painter: _GlyphPainter(shape, icon.color!)),
    );
  }
}

class const _GlyphPainter(final _Shape shape, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final box = (Offset.zero & size).deflate(3);
    switch (shape) {
      case _Shape.plus:
        canvas
          ..drawLine(box.centerLeft, box.centerRight, paint)
          ..drawLine(box.topCenter, box.bottomCenter, paint);
      case _Shape.ring:
        canvas.drawCircle(box.center, box.shortestSide / 2, paint);
      case _Shape.box:
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(4)),
          paint,
        );
      case _Shape.lines:
        for (var i = 1; i <= 3; i++) {
          final y = box.top + box.height * i / 4;
          canvas.drawLine(Offset(box.left, y), Offset(box.right, y), paint);
        }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      shape != oldDelegate.shape || color != oldDelegate.color;
}
