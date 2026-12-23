import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/drop_search.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassSearchField` on the bench.
class const SearchFieldPage({super.key}) extends StatefulWidget {
  @override
  State<SearchFieldPage> createState() => _SearchFieldPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassSearchField as it ships.'),
  style(
    'Style',
    'GlassSearchField.styleFrom: tinted glass, text and cursor in colors of '
        'your own.',
  ),
  raw(
    'Raw',
    'RawGlassSearchField as two drops of glass: the magnifier runs into the '
        'field while you type.',
  ),
}

class _SearchFieldPageState() extends State<SearchFieldPage> {
  static const _plants = [
    'Boston fern',
    'Calathea',
    'Fiddle-leaf fig',
    'Jade plant',
    'Monstera',
    'Peace lily',
    'Pothos',
    'Snake plant',
    'String of pearls',
  ];
  static const _white = Color(0xFFFFFFFF);
  static const _plum = Color(0xFF6B3FA0);

  final _stage = TextEditingController();
  final _filter = TextEditingController();
  var _enabled = true;

  @override
  void dispose() {
    _stage.dispose();
    _filter.dispose();
    super.dispose();
  }

  Widget _field(_Level level, [TextEditingController? controller]) =>
      switch (level) {
        _Level.raw => DropSearch(
          controller: controller,
          placeholder: 'Search plants',
          accent: _plum,
          enabled: _enabled,
        ),
        _Level.ios || _Level.style => GlassSearchField(
          controller: controller,
          placeholder: 'Search plants',
          enabled: _enabled,
          style: level == _Level.ios
              ? null
              : GlassSearchField.styleFrom(
                  backgroundColor: _plum.withValues(alpha: 0.8),
                  foregroundColor: _white,
                  placeholderColor: _white.withValues(alpha: 0.7),
                  iconColor: _white,
                  cursorColor: _white,
                ),
        ),
      };

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassSearchField',
    summary:
        'A capsule of glass to type a search into, with a button that clears '
        'it.',
    stageHeight: 150,
    ground: BenchGround.coast,
    levels: _Level.values,
    builder: (context, level) => _field(level, _stage),
    preview: (context, level) => FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(width: 200, child: _field(level)),
    ),
    onReset: () => setState(() {
      _stage.clear();
      _enabled = true;
    }),
    knobs: [
      BenchToggle(
        'Enabled',
        icon: CupertinoIcons.hand_point_right_fill,
        value: _enabled,
        onChanged: (on) => setState(() => _enabled = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It lifts under a finger',
        icon: CupertinoIcons.hand_draw_fill,
        'Hold the field: its glass rises as a button does, a moment later, '
            'and a tap puts the cursor in it.',
      ),
      BenchNote(
        'In a bar it does more',
        icon: CupertinoIcons.search,
        'A GlassSearchController runs a search from a navigation bar or a tab '
            "bar's search tab, with a page of results of its own.",
      ),
    ],
    uses: [
      BenchUse(
        'A list that narrows as you type',
        'onChanged gives every keystroke, and the list keeps what matches.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassSearchField(
              controller: _filter,
              placeholder: 'Filter',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            for (final plant in _plants)
              if (plant.toLowerCase().contains(_filter.text.toLowerCase()))
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      const Icon(CupertinoIcons.tree, size: 18),
                      Text(plant),
                    ],
                  ),
                ),
          ],
        ),
      ),
    ],
  );
}
