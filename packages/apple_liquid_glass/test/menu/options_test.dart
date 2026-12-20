import 'package:apple_liquid_glass/src/motion_laws/menu_layout.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_placed.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_content.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _name = GlassMenuItem(title: 'Name', state: GlassMenuItemState.on);
const _date = GlassMenuItem(title: 'Date');
const _up = GlassMenuItem(title: 'Ascending', state: GlassMenuItemState.on);
const _down = GlassMenuItem(title: 'Descending');

const _copy = GlassMenuItem(title: 'Copy', icon: Icon(IconData(1)));
const _move = GlassMenuItem(title: 'Move', icon: Icon(IconData(2)));
const _pin = GlassMenuItem(title: 'Pin', icon: Icon(IconData(3)));
const _share = GlassMenuItem(title: 'Share', icon: Icon(IconData(4)));
const _delete = GlassMenuItem(title: 'Delete', icon: Icon(IconData(5)));

String _f(double? value) => value == null ? '-' : value.toStringAsFixed(2);

String _r(Rect rect) =>
    '${_f(rect.left)},${_f(rect.top)},${_f(rect.width)},${_f(rect.height)}';

String _title(Object? entry) => switch (entry) {
  GlassMenuItem(:final title) => title,
  GlassSubmenu(:final title) => '>$title',
  _ => '',
};

List<String> _describe(MenuLayout layout) => [
  [
    'card',
    _f(layout.width),
    _f(layout.height),
    if (layout.loading) 'loading',
  ].join(' '),
  for (final element in layout.elements)
    [
      element.kind.name,
      _r(element.rect),
      _f(element.checkCenter),
      _f(element.imageCenter),
      '${_f(element.titleStart)}-${_f(element.titleEnd)}',
      element.maxLines,
      element.target,
      element.title ?? _title(element.entry),
    ].join(' ').trimRight(),
  for (final target in layout.targets)
    [
      target.kind.name,
      _r(target.rect),
      target.element,
      if (target.keepsOpen) 'keeps',
      _title(target.entry),
    ].join(' ').trimRight(),
];

MenuLayout _card(GlassSubmenu submenu) => MenuContent(
  onChanged: ({required animate}) {},
).submenu(MenuTarget(rect: Rect.zero, entry: submenu))!;

void main() {
  test('a submenu holds its options in sections: one section per run lays '
      'out as the submenu with divided runs did when it held the options', () {
    // Recorded at 0c1b1017b from both forms, which laid out alike: the
    // submenu `singleSelection: true` (or `elementSize: medium`) with
    // its runs split by a divider, and the form below.
    expect(
      _describe(
        _card(
          const GlassSubmenu(
            title: 'Sort by',
            children: [
              GlassMenuSection(singleSelection: true, children: [_name, _date]),
              GlassMenuSection(singleSelection: true, children: [_up, _down]),
            ],
          ),
        ),
      ),
      [
        'card 250.00 271.00',
        'cardHeader 0.00,0.00,250.00,62.00 - - 28.00-222.00 1 0 Sort by',
        'row 0.00,72.00,250.00,42.00 27.70 - 43.00-222.00 3 1 Name',
        'row 0.00,114.00,250.00,42.00 27.70 - 43.00-222.00 3 2 Date',
        'separator 24.00,166.00,202.00,1.00 - - 0.00-0.00 1 -1',
        'row 0.00,177.00,250.00,42.00 27.70 - 43.00-222.00 3 3 Ascending',
        'row 0.00,219.00,250.00,42.00 27.70 - 43.00-222.00 3 4 Descending',
        'back 0.00,0.00,250.00,62.00 0 >Sort by',
        'action 0.00,72.00,250.00,42.00 1 Name',
        'action 0.00,114.00,250.00,42.00 2 Date',
        'action 0.00,177.00,250.00,42.00 4 Ascending',
        'action 0.00,219.00,250.00,42.00 5 Descending',
      ],
    );
    expect(
      _describe(
        _card(
          const GlassSubmenu(
            title: 'Edit',
            children: [
              GlassMenuSection(
                elementSize: GlassMenuElementSize.medium,
                children: [_copy, _move, _pin],
              ),
              GlassMenuSection(
                elementSize: GlassMenuElementSize.medium,
                children: [_share, _delete],
              ),
            ],
          ),
        ),
      ),
      [
        'card 250.00 217.00',
        'cardHeader 0.00,0.00,250.00,62.00 - - 28.00-222.00 1 0 Edit',
        'medium 8.00,62.00,78.00,77.00 - - 0.00-0.00 1 1 Copy',
        'medium 86.00,62.00,78.00,77.00 - - 0.00-0.00 1 2 Move',
        'medium 164.00,62.00,78.00,77.00 - - 0.00-0.00 1 3 Pin',
        'separator 24.00,139.00,202.00,1.00 - - 0.00-0.00 1 -1',
        'medium 8.00,140.00,117.00,77.00 - - 0.00-0.00 1 4 Share',
        'medium 125.00,140.00,117.00,77.00 - - 0.00-0.00 1 5 Delete',
        'back 0.00,0.00,250.00,62.00 0 >Edit',
        'action 8.00,62.00,78.00,77.00 1 Copy',
        'action 86.00,62.00,78.00,77.00 2 Move',
        'action 164.00,62.00,78.00,77.00 3 Pin',
        'action 8.00,140.00,117.00,77.00 5 Share',
        'action 125.00,140.00,117.00,77.00 6 Delete',
      ],
    );
  });
}
