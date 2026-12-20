import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/rain_row.dart';
import 'package:apple_liquid_glass_example/looks/seed_packets.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassListSection` and its rows on the bench.
class const ListPage({super.key}) extends StatefulWidget {
  @override
  State<ListPage> createState() => _ListPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'A GlassListSection of GlassListRows, as they ship.'),
  style(
    'Style',
    'GlassListStyle: the card, the text, the marks and the separators in '
        'colors of your own.',
  ),
  parts(
    'Parts',
    'GlassListStyle.builder: hold a row and it fills with water. Its text, '
        'its accessories and its press stay.',
  ),
  raw(
    'Raw',
    'RawGlassList of RawGlassListRows, as packets of seeds: drag one by its '
        'grip to sow it sooner.',
  ),
}

enum _Accessory() {
  none,
  disclosure,
  checkmark,
  detail,
}

enum _Edit() {
  off,
  delete,
  insert,
  select,
}

class _ListPageState() extends State<ListPage> {
  static const _more = ['Mist the fern', 'Turn the fig', 'Feed the lily'];
  static const _green = GlassDynamicColor.withBrightness(
    color: Color(0xFF2E7D4F),
    darkColor: Color(0xFF7FD6A0),
  );
  static const _water = Color(0x665AC8FA);

  var _accessory = _Accessory.disclosure;
  var _leading = true;
  var _subtitle = true;
  var _detail = false;
  var _headers = true;
  var _separators = true;
  var _layout = GlassListLayout.insetGrouped;
  var _edgeToEdge = false;
  var _roomy = false;
  final _tasks = ['Water the monstera', 'Repot the jade', 'Wipe the leaves'];
  var _next = 0;
  var _size = 1;
  var _edit = _Edit.off;
  var _tight = false;
  var _animation = GlassListRowAnimation.automatic;
  final _picked = GlassListSelectionController<Object>();
  var _open = false;
  final _packets = [
    const SeedPacket('Basil', 'Sow in March', Color(0xFF5B9A4B)),
    const SeedPacket('Cosmos', 'Sow in April', Color(0xFFD96C8A)),
    const SeedPacket('Calendula', 'Sow in May', Color(0xFFE79A2E)),
  ];
  String? _sown;

  void _change(VoidCallback change) =>
      withSpring(Spring.smooth, () => setState(change));

  @override
  void dispose() {
    _picked.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _accessory = _Accessory.disclosure;
    _leading = true;
    _subtitle = true;
    _detail = false;
    _headers = true;
    _separators = true;
    _layout = GlassListLayout.insetGrouped;
    _edgeToEdge = false;
    _roomy = false;
    _edit = _Edit.off;
    _tight = false;
    _animation = GlassListRowAnimation.automatic;
  });

  GlassListStyle _styleOf(BuildContext context, _Level level) {
    final green = GlassDynamicColor.resolve(_green, context);
    final layout = GlassListStyle(
      separatorIndent: _edgeToEdge ? 0 : null,
      separatorEndIndent: _edgeToEdge ? 0 : null,
      contentPadding: _roomy
          ? const EdgeInsetsDirectional.fromSTEB(24, 22, 24, 22)
          : null,
      sectionMargin: _tight ? 8 : null,
      sectionSpacing: _tight ? 12 : null,
    );
    return switch (level) {
      _Level.ios || _Level.raw => layout,
      _Level.style => layout.merge(
        GlassListSection.styleFrom(
          backgroundColor: green.withValues(alpha: 0.14),
          overlayColor: green.withValues(alpha: 0.2),
          separatorColor: green.withValues(alpha: 0.35),
          foregroundColor: green,
          secondaryColor: green.withValues(alpha: 0.75),
          disclosureColor: green.withValues(alpha: 0.6),
          titleTextStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      _Level.parts => layout.merge(
        GlassListSection.styleFrom(
          builder: (context, details) =>
              RainRow(details: details, water: _water),
        ),
      ),
    };
  }

  Widget _build(BuildContext context, _Level level) => CustomScrollView(
    shrinkWrap: true,
    clipBehavior: Clip.none,
    slivers: [
      SliverToBoxAdapter(
        child: level == _Level.raw
            ? _seeds()
            : _menus(_section(context, level)),
      ),
    ],
  );

  Widget _seeds() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 28),
    child: Column(
      children: [
        SeedPackets(
          packets: _packets,
          onReorder: (from, to) => setState(
            () => _packets.insert(to, _packets.removeAt(from)),
          ),
          onPressed: (packet) => setState(() => _sown = packet.name),
        ),
        const SizedBox(height: 8),
        Text(_sown == null ? 'Press one to sow it' : '$_sown is sown'),
      ],
    ),
  );

  Widget _section(BuildContext context, _Level level) => GlassListSection(
    layout: _layout,
    showsSeparators: _separators,
    style: _styleOf(context, level),
    header: _headers ? const Text('Living room') : null,
    footer: _headers ? const Text('Three plants by the east window.') : null,
    children: [
      for (final (name, kind, icon) in const [
        ('Monstera', 'Every 7 days', CupertinoIcons.tree),
        ('Jade plant', 'Every 14 days', CupertinoIcons.circle_fill),
        ('Peace lily', 'Every 5 days', CupertinoIcons.drop_fill),
      ])
        _plant(name, kind, icon),
    ],
  );

  Widget _plant(String name, String kind, IconData icon) => GlassListRow(
    leading: _leading
        ? SettingsIcon(icon: icon, color: GlassColors.systemGreen)
        : null,
    title: Text(name),
    subtitle: _subtitle ? Text(kind) : null,
    detail: _detail ? const Text('Today') : null,
    accessories: [
      ...switch (_accessory) {
        _Accessory.none => const <GlassListAccessory>[],
        _Accessory.disclosure => const [
          GlassListAccessory.disclosureIndicator(),
        ],
        _Accessory.checkmark => const [GlassListAccessory.checkmark()],
        _Accessory.detail => [
          GlassListAccessory.detail(onPressed: () {}),
          const GlassListAccessory.disclosureIndicator(),
        ],
      },
      if (_edit == _Edit.delete) GlassListAccessory.delete(onPressed: () {}),
      if (_edit == _Edit.insert) GlassListAccessory.insert(onPressed: () {}),
    ],
    onPressed: () {},
    id: name,
  );

  Widget _preview(BuildContext context, _Level level) => FittedBox(
    child: SizedBox(
      width: 250,
      child: level == _Level.raw
          ? SeedPackets(
              packets: const [
                SeedPacket('Basil', 'March', Color(0xFF5B9A4B)),
                SeedPacket('Cosmos', 'April', Color(0xFFD96C8A)),
              ],
              onReorder: (from, to) {},
              onPressed: (packet) {},
            )
          : Stack(
              children: [
                GlassListSection(
                  style: _styleOf(context, level).merge(
                    const GlassListStyle(sectionMargin: 0, sectionSpacing: 0),
                  ),
                  children: const [
                    GlassListRow(title: Text('Ivy')),
                    GlassListRow(title: Text('Fern')),
                  ],
                ),
                if (level == _Level.parts)
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 34,
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(26),
                      ),
                      child: ColoredBox(color: _water),
                    ),
                  ),
              ],
            ),
    ),
  );

  Widget _menus(Widget list) => GlassListContextMenu(
    menuBuilder: (context, values) => [
      GlassMenuItem(
        title: values.length == 1
            ? 'Water ${values.single}'
            : 'Water ${values.length} plants',
        icon: const Icon(CupertinoIcons.drop),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Move to the porch',
        icon: const Icon(CupertinoIcons.sun_max),
        onPressed: () {},
      ),
    ],
    child: _editing(list),
  );

  Widget _editing(Widget list) => GlassListEditing(
    editing: _edit != _Edit.off,
    selection: _edit == _Edit.select ? _picked : null,
    child: list,
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassListSection',
    summary:
        'Grouped rows, as a settings page has them, that highlight under a '
        'press.',
    stageHeight: 290,
    flush: true,
    levels: _Level.values,
    builder: _build,
    preview: _preview,
    onReset: _reset,
    knobs: [
      BenchChoice<GlassListLayout>(
        'Layout',
        value: _layout,
        options: const {
          GlassListLayout.insetGrouped: 'Inset',
          GlassListLayout.grouped: 'Grouped',
          GlassListLayout.plain: 'Plain',
        },
        onChanged: (layout) => setState(() => _layout = layout),
      ),
      BenchChoice<_Accessory>(
        'Accessory',
        value: _accessory,
        options: const {
          _Accessory.none: 'None',
          _Accessory.disclosure: 'Chevron',
          _Accessory.checkmark: 'Check',
          _Accessory.detail: 'Info',
        },
        onChanged: (accessory) => setState(() => _accessory = accessory),
      ),
      BenchChoice<_Edit>(
        'Editing',
        value: _edit,
        options: const {
          _Edit.off: 'Off',
          _Edit.delete: 'Delete',
          _Edit.insert: 'Insert',
          _Edit.select: 'Select',
        },
        onChanged: (edit) => setState(() => _edit = edit),
      ),
      BenchToggle(
        'Icon',
        semanticLabel: 'Leading icon',
        icon: CupertinoIcons.square_fill,
        value: _leading,
        onChanged: (on) => setState(() => _leading = on),
      ),
      BenchToggle(
        'Subtitle',
        icon: CupertinoIcons.text_alignleft,
        value: _subtitle,
        onChanged: (on) => setState(() => _subtitle = on),
      ),
      BenchToggle(
        'Detail',
        icon: CupertinoIcons.text_alignright,
        value: _detail,
        onChanged: (on) => setState(() => _detail = on),
      ),
      BenchToggle(
        'Header',
        semanticLabel: 'Header and footer',
        icon: CupertinoIcons.textformat_size,
        value: _headers,
        onChanged: (on) => setState(() => _headers = on),
      ),
      BenchToggle(
        'Separators',
        icon: CupertinoIcons.line_horizontal_3,
        value: _separators,
        onChanged: (on) => setState(() => _separators = on),
      ),
      BenchToggle(
        'Edge to edge',
        semanticLabel: 'Separators edge to edge',
        icon: CupertinoIcons.arrow_left_right,
        value: _edgeToEdge,
        onChanged: (on) => setState(() => _edgeToEdge = on),
      ),
      BenchToggle(
        'Roomy',
        semanticLabel: 'Roomy rows',
        icon: CupertinoIcons.arrow_up_down,
        value: _roomy,
        onChanged: (on) => setState(() => _roomy = on),
      ),
      BenchToggle(
        'Tight',
        semanticLabel: 'Tight sections',
        icon: CupertinoIcons.arrow_down_right_arrow_up_left,
        value: _tight,
        onChanged: (on) => setState(() => _tight = on),
      ),
    ],
    notes: const [
      BenchNote(
        'Hold a row',
        icon: CupertinoIcons.hand_draw_fill,
        'GlassListContextMenu opens a menu over the row, or over the whole '
            'selection when the row is one of it.',
      ),
      BenchNote(
        'A scroll is not a press',
        icon: CupertinoIcons.arrow_up_arrow_down,
        'In a scroll view the highlight waits 0.15 s, so a row does not '
            'flash as a finger scrolls past it.',
      ),
    ],
    uses: [
      BenchUse(
        'Rows that come and go',
        'With ids a section moves its rows on a spring as they change. Swipe '
            'a row to either side for its actions. In editing a task deletes '
            'from its minus and moves by its grip.',
        flush: true,
        child: _editing(_taskList()),
      ),
      BenchUse(
        'The way rows come',
        'rowAnimation says how a new row enters and an old one leaves.',
        child: GlassSegmentedControl<GlassListRowAnimation>(
          groupValue: _animation,
          segments: const [
            GlassSegment(
              value: GlassListRowAnimation.automatic,
              label: Text('Auto'),
            ),
            GlassSegment(
              value: GlassListRowAnimation.fade,
              label: Text('Fade'),
            ),
            GlassSegment(
              value: GlassListRowAnimation.left,
              label: Text('Left'),
            ),
            GlassSegment(
              value: GlassListRowAnimation.middle,
              label: Text('Middle'),
            ),
          ],
          onChanged: (animation) => setState(() => _animation = animation),
        ),
      ),
      BenchUse(
        'Outline rows',
        'GlassListAccessory.outlineDisclosure turns its chevron as the row '
            'opens, and its children stand in by their indentationLevel.',
        flush: true,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Shelves'),
              header: true,
              accessories: [
                GlassListAccessory.outlineDisclosure(
                  onPressed: () => _change(() => _open = !_open),
                ),
              ],
              expanded: _open,
            ),
            if (_open) ...const [
              GlassListRow(title: Text('Top shelf'), indentationLevel: 1),
              GlassListRow(title: Text('Pothos'), indentationLevel: 2),
              GlassListRow(title: Text('Bottom shelf'), indentationLevel: 1),
            ],
          ],
        ),
      ),
      BenchUse(
        'Pick one',
        'A checkmark on the row last pressed.',
        flush: true,
        child: GlassListSection(
          children: [
            for (final (index, name) in const [
              'Small pot',
              'Medium pot',
              'Large pot',
            ].indexed)
              GlassListRow(
                title: Text(name),
                accessories: [
                  if (_size == index) const GlassListAccessory.checkmark(),
                ],
                onPressed: () => setState(() => _size = index),
              ),
          ],
        ),
      ),
      BenchUse(
        'An index of sections',
        "GlassSectionIndex stands the sections' titles at the trailing edge. "
            'A slide jumps through every title it passes.',
        flush: true,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Plants from A to Z'),
              accessories: const [GlassListAccessory.disclosureIndicator()],
              onPressed: () => unawaited(
                Navigator.of(context, rootNavigator: true).push(
                  GlassPageRoute<void>(
                    builder: (context) => const _PlantIndex(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _taskList() {
    const add = #add;
    final ids = <Object>[..._tasks, add];
    return GlassListSection(
      ids: ids,
      rowAnimation: _animation,
      onReorderItem: (from, to) => setState(() {
        if (from >= _tasks.length) return;
        final task = _tasks.removeAt(from);
        _tasks.insert(math.min(to, _tasks.length), task);
      }),
      children: [
        for (final task in _tasks) _task(task),
        GlassListRow(
          leading: const SettingsIcon(
            icon: CupertinoIcons.plus,
            color: GlassColors.systemBlue,
          ),
          title: const Text('Add a task'),
          accessories: const [GlassListAccessory.reorder(hidden: true)],
          onPressed: () => _change(() {
            final round = _next ~/ _more.length;
            final name = _more[_next++ % _more.length];
            _tasks.add(round == 0 ? name : '$name ${round + 1}');
          }),
        ),
      ],
    );
  }

  Widget _task(String task) {
    if (_edit != _Edit.off) {
      return GlassListRow(
        title: Text(task),
        id: task,
        accessories: [
          GlassListAccessory.delete(
            onPressed: () => _change(() => _tasks.remove(task)),
          ),
        ],
      );
    }
    return GlassSwipeActions(
      trailing: [
        GlassSwipeAction(
          title: 'Done',
          destructive: true,
          onPressed: () => _change(() => _tasks.remove(task)),
        ),
      ],
      leading: [
        GlassSwipeAction(
          title: 'First',
          backgroundColor: GlassColors.systemBlue,
          onPressed: () => _change(() {
            _tasks
              ..remove(task)
              ..insert(0, task);
          }),
        ),
      ],
      child: GlassListRow(title: Text(task)),
    );
  }
}

class const _PlantIndex() extends StatelessWidget {
  static const _plants = {
    'A': ['Aloe', 'Alocasia', 'Anthurium', 'Areca palm', 'Asparagus fern'],
    'B': ['Begonia', 'Bird of paradise', 'Boston fern', 'Bromeliad'],
    'C': ['Calathea', 'Cast iron plant', 'Chinese evergreen', 'Croton'],
    'D': ['Dieffenbachia', 'Dracaena', 'Dumb cane'],
    'F': ['Fiddle leaf fig', 'Fittonia', 'Foxtail fern'],
    'H': ['Haworthia', 'Heartleaf philodendron', 'Hoya'],
    'J': ['Jade', 'Japanese aralia'],
    'K': ['Kalanchoe', 'Kentia palm'],
    'M': ['Maidenhair fern', 'Monstera', 'Money tree'],
    'P': ['Peace lily', 'Peperomia', 'Philodendron', 'Pothos', 'Prayer plant'],
    'R': ['Rattlesnake plant', 'Rubber plant'],
    'S': ['Snake plant', 'Spider plant', 'String of pearls', 'Swiss cheese'],
    'U': ['Umbrella tree'],
    'Z': ['Zebra plant', 'ZZ plant'],
  };

  @override
  Widget build(BuildContext context) {
    final letters = _plants.keys.toList();
    return GlassPageScaffold(
      navigationBar: const GlassNavigationBar(title: Text('Plants')),
      child: GlassSectionIndex(
        titles: letters,
        child: GlassContentScroll(
          child: CustomScrollView(
            slivers: [
              for (final letter in letters)
                GlassSliverListSection(
                  layout: GlassListLayout.plain,
                  header: Text(letter),
                  itemCount: _plants[letter]!.length,
                  itemBuilder: (context, i) =>
                      GlassListRow(title: Text(_plants[letter]![i])),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
