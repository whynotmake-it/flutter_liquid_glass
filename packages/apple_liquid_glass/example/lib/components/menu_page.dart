import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/leaf_menu.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

GlassMenuItemState _on(bool on) =>
    on ? GlassMenuItemState.on : GlassMenuItemState.off;

/// Glass menus on the bench, out of a button.
class const MenuPage({super.key}) extends StatefulWidget {
  @override
  State<MenuPage> createState() => _MenuPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'A GlassMenuAnchor and its GlassMenuItems, as they ship.'),
  style(
    'Style',
    'GlassMenuStyle: the text, the highlight, the separators and the '
        'destructive color.',
  ),
  parts(
    'Parts',
    'GlassMenuStyle.rowBuilder and highlightBuilder: seeds under the icons '
        'and a leaf that slides under your finger.',
  ),
  size(
    'Size',
    'GlassMenuMetrics: a narrow menu with short rows, for a pointer.',
  ),
}

class _MenuPageState() extends State<MenuPage> {
  static const _plum = GlassDynamicColor.withBrightness(
    color: Color(0xFF4A1D8C),
    darkColor: Color(0xFFD9C2FF),
  );
  static const _lilac = Color(0xFF8E5BD0);

  var _size = GlassMenuElementSize.large;
  var _icons = true;
  var _sections = true;
  var _favorite = false;
  var _sort = 'Thirst';
  var _more = false;
  var _water = 'Every week';
  var _light = 'Bright';
  var _mist = 0.4;

  static GlassMenuStyle? _styleOf(_Level level) => switch (level) {
    _Level.ios => null,
    _Level.style => GlassMenuStyle(
      textStyle: const TextStyle(
        color: _plum,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      highlightColor: _lilac.withValues(alpha: 0.35),
      separatorColor: _lilac.withValues(alpha: 0.6),
      destructiveColor: const Color(0xFFD6336C),
    ),
    _Level.parts => LeafMenu.style,
    _Level.size => const GlassMenuStyle(
      textStyle: TextStyle(fontSize: 15),
      metrics: GlassMenuMetrics(
        width: 190,
        rowHeight: 32,
        imageCenter: 32,
        titleStart: 52,
        titleEnd: 172,
        chevronCenter: 168,
      ),
    ),
  };

  List<GlassMenuEntry> _actions() => [
    for (final (title, icon) in const [
      ('Water', CupertinoIcons.drop),
      ('Move', CupertinoIcons.arrow_right_arrow_left),
      ('Share', CupertinoIcons.share),
    ])
      GlassMenuItem(
        title: title,
        icon: Icon(icon),
        iconVisibility: _icons
            ? GlassMenuIconVisibility.automatic
            : GlassMenuIconVisibility.hidden,
        onPressed: () {},
      ),
  ];

  List<GlassMenuEntry> _menu() => [
    if (_sections)
      GlassMenuSection(elementSize: _size, children: _actions())
    else
      ..._actions(),
    GlassMenuItem(
      title: _favorite ? 'Unfavorite' : 'Favorite',
      icon: const Icon(CupertinoIcons.heart),
      selectedIcon: const Icon(CupertinoIcons.heart_fill),
      iconVisibility: _icons
          ? GlassMenuIconVisibility.automatic
          : GlassMenuIconVisibility.hidden,
      state: _on(_favorite),
      onPressed: () => setState(() => _favorite = !_favorite),
    ),
    GlassMenuItem(
      title: 'Compost',
      icon: const Icon(CupertinoIcons.trash),
      iconVisibility: _icons
          ? GlassMenuIconVisibility.automatic
          : GlassMenuIconVisibility.hidden,
      destructive: true,
      onPressed: () {},
    ),
  ];

  Widget _build(BuildContext context, _Level level) => GlassMenuAnchor(
    style: _styleOf(level),
    menuChildren: _menu(),
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Open the menu'),
    ),
  );

  Widget _preview(BuildContext context, _Level level) {
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    final ink = level == _Level.style
        ? GlassDynamicColor.resolve(_plum, context)
        : label;
    return GlassSurface(
      shape: const LiquidRoundedSuperellipse(radius: 12),
      child: SizedBox(
        width: level == _Level.size ? 56 : 74,
        height: level == _Level.size ? 40 : 52,
        child: CustomPaint(painter: _MenuPicture(level, ink)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassMenuAnchor',
    summary:
        'A menu that grows out of the glass of what opened it: a control, a '
        'bar item, or anything under a GlassContextMenu.',
    ground: BenchGround.alpine,
    stageHeight: 130,
    levels: _Level.values,
    builder: _build,
    preview: _preview,
    onReset: () => setState(() {
      _size = GlassMenuElementSize.large;
      _icons = true;
      _sections = true;
    }),
    knobs: [
      BenchChoice<GlassMenuElementSize>(
        "The section's size",
        value: _size,
        options: const {
          GlassMenuElementSize.small: 'Small',
          GlassMenuElementSize.medium: 'Medium',
          GlassMenuElementSize.large: 'Large',
        },
        onChanged: (size) => setState(() => _size = size),
      ),
      BenchToggle(
        'Icons',
        icon: CupertinoIcons.drop_fill,
        value: _icons,
        onChanged: (on) => setState(() => _icons = on),
      ),
      BenchToggle(
        'Section',
        semanticLabel: 'Actions in a section',
        icon: CupertinoIcons.rectangle_split_3x1_fill,
        value: _sections,
        onChanged: (on) => setState(() => _sections = on),
      ),
    ],
    notes: const [
      BenchNote(
        'One finger does it all',
        icon: CupertinoIcons.hand_draw_fill,
        'Hold the button, slide to a row and let go: the menu opens under '
            'the finger and the release picks.',
      ),
      BenchNote(
        'The glass is the same glass',
        icon: CupertinoIcons.drop_fill,
        'The button does not fade into a menu: its glass grows into it and '
            'runs back on the way home.',
      ),
    ],
    uses: [
      BenchUse(
        'A menu that changes while open',
        'A row with keepsMenuOpen runs its action and stays: here it shows '
            'more rows, and the menu grows on a spring. A GlassSubmenu '
            'unfolds in place.',
        child: Stage(
          backdrop: Wallpaper.dunes,
          height: 96,
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuItem(
                title: 'New plant',
                icon: const Icon(CupertinoIcons.plus),
                onPressed: () {},
              ),
              if (_more)
                GlassMenuItem(
                  title: 'New room',
                  icon: const Icon(CupertinoIcons.house),
                  onPressed: () {},
                ),
              GlassMenuItem(
                title: _more ? 'Show less' : 'Show more',
                icon: Icon(
                  _more
                      ? CupertinoIcons.chevron_up
                      : CupertinoIcons.chevron_down,
                ),
                keepsMenuOpen: true,
                onPressed: () => setState(() => _more = !_more),
              ),
              GlassSubmenu(
                title: 'Sort by',
                subtitle: _sort,
                icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
                children: [
                  GlassMenuSection(
                    singleSelection: true,
                    children: [
                      for (final sort in const ['Thirst', 'Name', 'Room'])
                        GlassMenuItem(
                          title: sort,
                          state: _on(sort == _sort),
                          onPressed: () => setState(() => _sort = sort),
                        ),
                    ],
                  ),
                ],
              ),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: const Text('Options'),
            ),
          ),
        ),
      ),
      BenchUse(
        'Out of a row',
        'The menu grows out of anything, here the value of a list row. Pick '
            'another, and it rides the closing menu back into the row.',
        flush: true,
        child: GlassListSection(
          children: [
            _PopUpRow(
              title: 'Water',
              options: const [
                'Every day',
                'Every 3 days',
                'Every week',
                'Every two weeks',
              ],
              value: _water,
              onChanged: (water) => setState(() => _water = water),
            ),
            _PopUpRow(
              title: 'Light',
              options: const ['Shade', 'Bright', 'Full sun'],
              value: _light,
              onChanged: (light) => setState(() => _light = light),
            ),
          ],
        ),
      ),
      BenchUse(
        'Hold anything',
        'GlassContextMenu lifts its child under a long press and grows the '
            'menu beside it. A tap on the lifted picture opens a page that '
            'grows out of it (onPreviewPressed).',
        child: Stage(
          height: null,
          child: Row(
            children: [
              for (final wallpaper in const [
                Wallpaper.bloom,
                Wallpaper.dunes,
                Wallpaper.alpine,
              ]) ...[
                Expanded(
                  child: GlassContextMenu(
                    onPreviewPressed: (preview) => Navigator.of(context).push(
                      GlassPageRoute<void>(
                        source: preview,
                        title: wallpaper.title,
                        builder: (_) => GlassPageScaffold(
                          navigationBar: GlassNavigationBar(
                            title: Text(wallpaper.title),
                          ),
                          child: SizedBox.expand(
                            child: Image(
                              image: wallpaper.image,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                    menuChildren: [
                      GlassMenuItem(
                        title: 'Share ${wallpaper.title}',
                        icon: const Icon(CupertinoIcons.share),
                        onPressed: () {},
                      ),
                      GlassMenuItem(
                        title: 'Set as cover',
                        icon: const Icon(CupertinoIcons.photo),
                        onPressed: () {},
                      ),
                      GlassMenuItem(
                        title: 'Delete',
                        icon: const Icon(CupertinoIcons.trash),
                        destructive: true,
                        onPressed: () {},
                      ),
                    ],
                    child: ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Image(image: wallpaper.image, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),
                if (wallpaper != Wallpaper.alpine) const SizedBox(width: 10),
              ],
            ],
          ),
        ),
      ),
      BenchUse(
        'A control in a row',
        'GlassMenuWidget puts any widget in a menu, here a slider for the '
            'mist. The menu stays open while you drag.',
        child: Stage(
          backdrop: Wallpaper.coast,
          height: 96,
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuItem(
                title: 'Mist now',
                icon: const Icon(CupertinoIcons.drop),
                onPressed: () {},
              ),
              GlassMenuWidget(
                id: #mist,
                builder: (context) => GlassSlider(
                  value: _mist,
                  semanticLabel: 'Mist',
                  onChanged: (mist) => setState(() => _mist = mist),
                ),
              ),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: Text('Mist ${(_mist * 100).round()} %'),
            ),
          ),
        ),
      ),
    ],
  );
}

class _MenuPicture(final _Level level, final Color ink) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const rows = 3;
    final step = size.height / rows;
    final line = Paint()
      ..color = ink.withValues(alpha: 0.55)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < rows; row++) {
      final y = step * (row + 0.5);
      final lit = level == _Level.parts && row == 1;
      if (lit) {
        const round = Radius.circular(8);
        const tip = Radius.circular(2);
        canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            5,
            y - 8,
            size.width - 5,
            y + 8,
            topLeft: round,
            bottomRight: round,
            topRight: tip,
            bottomLeft: tip,
          ),
          Paint()..color = const Color(0xFF2F9E62),
        );
      }
      final paint = lit
          ? (Paint()
              ..color = const Color(0xFFFFFFFF)
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round)
          : line;
      canvas
        ..drawCircle(Offset(15, y), 3.5, paint)
        ..drawLine(
          Offset(27, y),
          Offset(size.width - 18.0 - 8 * row, y),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_MenuPicture oldDelegate) =>
      level != oldDelegate.level || ink != oldDelegate.ink;
}

class const _PopUpRow({
  required final String title,
  required final List<String> options,
  required final String value,
  required final ValueChanged<String> onChanged,
}) extends StatefulWidget {
  @override
  State<_PopUpRow> createState() => _PopUpRowState();
}

class _PopUpRowState() extends State<_PopUpRow> {
  final _menu = GlassMenuController();

  @override
  Widget build(BuildContext context) => GlassListRow(
    title: Text(widget.title),
    detail: GlassMenuAnchor(
      controller: _menu,
      semanticLabel: widget.title,
      menuChildren: [
        GlassMenuSection(
          singleSelection: true,
          children: [
            for (final option in widget.options)
              GlassMenuItem(
                title: option,
                state: _on(option == widget.value),
                onPressed: () => widget.onChanged(option),
              ),
          ],
        ),
      ],
      builder: (context, controller, child) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(widget.value)),
          const SizedBox(width: 4),
          Icon(
            CupertinoIcons.chevron_up_chevron_down,
            size: 15,
            color: DefaultTextStyle.of(context).style.color,
          ),
        ],
      ),
    ),
    onPressed: _menu.open,
  );
}
