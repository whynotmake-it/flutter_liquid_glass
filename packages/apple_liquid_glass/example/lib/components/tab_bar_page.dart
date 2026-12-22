import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/message_bubble.dart';
import 'package:apple_liquid_glass_example/looks/season_bar.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A tab bar on the bench, and an app under it.
class const TabBarPage({super.key}) extends StatefulWidget {
  @override
  State<TabBarPage> createState() => _TabBarPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'A GlassTabBar of GlassTabDestinations, as it ships.'),
  style(
    'Style',
    'GlassTabBarStyle: the glass, the lens, and a color for the tab under '
        'it.',
  ),
  parts(
    'Parts',
    'GlassTabBarStyle.builder: a lens that turns from season to season as '
        'you drag it.',
  ),
}

enum _End() {
  nothing,
  add,
  water,
}

const _tabs = [
  ('Plants', CupertinoIcons.tree, null),
  ('Rooms', CupertinoIcons.house, CupertinoIcons.house_fill),
  ('Journal', CupertinoIcons.book, CupertinoIcons.book_fill),
  ('Wishes', CupertinoIcons.heart, CupertinoIcons.heart_fill),
  ('Shop', CupertinoIcons.cart, CupertinoIcons.cart_fill),
];

const _water = Color(0xFF0A84FF);

Widget? _badgeOf(int index) => switch (index) {
  1 => const GlassBadge.indicator(),
  2 => const GlassBadge.count(3),
  _ => null,
};

GlassTabBarStyle? _styleOf(_Level level, int tabs) => switch (level) {
  _Level.ios => null,
  _Level.style => GlassTabBarStyle(
    backgroundColor: const WidgetStatePropertyAll(Color(0x332FA866)),
    thumbColor: const WidgetStatePropertyAll(Color(0x402FA866)),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const GlassDynamicColor.withBrightness(
              color: Color(0xFF0B6B3A),
              darkColor: Color(0xFF7FE3A8),
            )
          : null,
    ),
  ),
  _Level.parts => SeasonBar.styleFor(tabs),
};

class _TabBarPageState() extends State<TabBarPage> {
  static const _side = 21.0;

  var _tabCount = 4.0;
  var _selected = 0;
  var _end = _End.nothing;
  var _badges = true;
  var _minimizes = true;
  var _accessory = false;
  var _search = false;
  var _prominent = false;
  var _added = 0;

  void _reset() => setState(() {
    _tabCount = 4;
    _selected = 0;
    _end = _End.nothing;
    _badges = true;
    _minimizes = true;
    _accessory = false;
    _search = false;
    _prominent = false;
    _added = 0;
  });

  int get _count => _tabCount.round();

  GlassTabBarTrailing? get _trailing => switch (_end) {
    _ when _prominent => null,
    _End.nothing => null,
    _End.add => GlassTabBarAction(
      icon: const Icon(CupertinoIcons.plus),
      semanticLabel: 'Add a plant',
      onPressed: () => setState(() => _added++),
    ),
    _End.water => GlassTabBarCustomTrailing(
      (context, details) => const GlassSurface.interactive(
        shape: LiquidOval(),
        child: CustomPaint(
          painter: _WaterRing(0.7),
          child: SizedBox.expand(
            child: Icon(CupertinoIcons.drop_fill, size: 20, color: _water),
          ),
        ),
      ),
    ),
  };

  void _open(_Level level) => unawaited(
    Navigator.of(context, rootNavigator: true).push(
      GlassPageRoute<void>(
        builder: (context) => _Greenhouse(
          level: level,
          tabs: _count,
          badges: _badges,
          minimizes: _minimizes,
          accessory: _accessory,
          search: _search && !_prominent && _end != _End.add,
          adds: _end == _End.add && !_prominent,
          prominent: _prominent,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'GlassTabBar',
    summary:
        'The bar at the bottom of an app: a lens of glass that slides '
        'between two to five tabs and follows the finger.',
    ground: BenchGround.aurora,
    stageHeight: 200,
    flush: true,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 96,
      height: 34,
      child: CustomPaint(
        painter: _TabsPicture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: _side),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassTabBar(
            selectedIndex: _selected.clamp(0, _count - 1),
            onDestinationSelected: (index) => setState(() => _selected = index),
            style: _styleOf(level, _count),
            bottomAccessory: _accessory ? const _Reminder() : null,
            trailing: _trailing,
            destinations: [
              for (final (index, (name, icon, selected)) in _tabs.indexed.take(
                _count,
              ))
                GlassTabDestination(
                  id: name,
                  icon: Icon(icon),
                  selectedIcon: selected == null ? null : Icon(selected),
                  label: Text(name),
                  prominent: _prominent && index == _count - 1,
                  badge: _badges ? _badgeOf(index) : null,
                ),
            ],
          ),
          if (_added > 0) ...[
            const SizedBox(height: 10),
            PhotoText('Added: $_added'),
          ],
        ],
      ),
    ),
    knobs: [
      BenchAmount(
        'Tabs',
        value: _tabCount,
        min: 2,
        max: 5,
        ticks: 4,
        shows: (tabs) => '${tabs.round()}',
        onChanged: (tabs) => setState(() => _tabCount = tabs.roundToDouble()),
      ),
      BenchChoice<_End>(
        'Beside it',
        value: _end,
        options: const {
          _End.nothing: 'Nothing',
          _End.add: 'An action',
          _End.water: 'Your own',
        },
        onChanged: (end) => setState(() => _end = end),
      ),
      BenchToggle(
        'Badges',
        icon: CupertinoIcons.bell,
        value: _badges,
        onChanged: (on) => setState(() => _badges = on),
      ),
      BenchToggle(
        'Accessory',
        icon: CupertinoIcons.drop,
        semanticLabel: 'An accessory above it',
        value: _accessory,
        onChanged: (on) => setState(() => _accessory = on),
      ),
      BenchToggle(
        'Prominent',
        icon: CupertinoIcons.circle,
        semanticLabel: 'The last tab prominent, in a circle (no search)',
        value: _prominent,
        onChanged: (on) => setState(() => _prominent = on),
      ),
      BenchToggle(
        'Search tab',
        icon: CupertinoIcons.search,
        semanticLabel: 'A search tab',
        value: _search,
        onChanged: (on) => setState(() => _search = on),
      ),
      BenchToggle(
        'Tucks away',
        icon: CupertinoIcons.arrow_down_right_arrow_up_left,
        semanticLabel: 'Tucks away on a scroll down',
        value: _minimizes,
        onChanged: (on) => setState(() => _minimizes = on),
      ),
    ],
    notes: const [
      BenchNote(
        'Drag it',
        'Hold the bar and slide: the lens lifts, magnifies the tabs it '
            'passes and settles on the one you let go over.',
        icon: CupertinoIcons.hand_draw,
      ),
    ],
    uses: [
      BenchUse(
        'An app under it',
        'In a GlassTabScaffold the bar tucks away as the page scrolls, '
            'carries its accessory along and opens into a search. Open a '
            'plant, and the bar turns into the line you write to it on.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: Builder(
            builder: (context) => GlassButton.prominent(
              onPressed: () => _open(BenchPage.levelOf<_Level>(context)),
              child: const Text('Open the greenhouse'),
            ),
          ),
        ),
      ),
    ],
  );
}

/// An app of its own under the tab bar the knobs chose.
class const _Greenhouse({
  required final _Level level,
  required final int tabs,
  required final bool badges,
  required final bool minimizes,
  required final bool accessory,
  required final bool search,
  required final bool adds,
  required final bool prominent,
}) extends StatefulWidget {
  @override
  State<_Greenhouse> createState() => _GreenhouseState();
}

class _GreenhouseState() extends State<_Greenhouse> {
  static const _rows = [
    'Monstera',
    'Jade plant',
    'Peace lily',
    'Boston fern',
    'Pothos',
    'Snake plant',
    'Calathea',
    'Fiddle-leaf fig',
    'String of pearls',
    'Aloe',
    'Rubber plant',
    'Spider plant',
    'Olive tree',
    'Maidenhair',
    'Hoya',
    'Begonia',
  ];

  var _seedlings = 0;
  final _search = GlassSearchController();
  final _searchFocus = FocusNode(debugLabel: 'Plant search');

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _ask(BuildContext context, String plant) =>
      GlassTabStack.of(context).push(
        GlassPage<void>(
          key: ValueKey(plant),
          child: _Questions(plant: plant),
        ),
      );

  Widget _page(
    BuildContext context,
    String title,
    Iterable<String> rows,
  ) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: Text(title),
      previousPageTitle: 'Tab bar',
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final row in rows)
                GlassListRow(
                  leading: const SettingsIcon(
                    icon: CupertinoIcons.tree,
                    color: GlassColors.systemGreen,
                  ),
                  title: Text(row),
                  subtitle: Text(title),
                  onPressed: () => _ask(context, row),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    style: _styleOf(widget.level, widget.tabs),
    backgroundColor: GlassColors.systemGroupedBackground,
    minimizeBehavior: widget.minimizes
        ? GlassTabBarMinimizeBehavior.onScrollDown
        : GlassTabBarMinimizeBehavior.automatic,
    bottomAccessory: widget.accessory ? const _Reminder() : null,
    search: widget.search
        ? GlassTabBarSearch(
            controller: _search,
            field: GlassSearchField(
              controller: _search,
              focusNode: _searchFocus,
              placeholder: 'Find a plant',
            ),
          )
        : null,
    action: widget.adds
        ? GlassTabBarAction(
            icon: const Icon(CupertinoIcons.plus),
            semanticLabel: 'Add a plant',
            onPressed: () => setState(() => _seedlings++),
          )
        : null,
    tabs: [
      for (final (index, (name, icon, selected)) in _tabs.indexed.take(
        widget.tabs,
      ))
        GlassTab(
          id: name,
          icon: Icon(icon),
          selectedIcon: selected == null ? null : Icon(selected),
          label: Text(name),
          prominent: widget.prominent && index == widget.tabs - 1,
          badge: widget.badges ? _badgeOf(index) : null,
          builder: (context) => _page(context, name, [
            for (var i = _seedlings; i > 0; i--) 'Seedling $i',
            ..._rows,
          ]),
        ),
    ],
    searchBuilder: widget.search
        ? (context) => ListenableBuilder(
            listenable: _search,
            builder: (context, _) {
              final query = _search.text.trim().toLowerCase();
              return _page(context, 'Search', [
                for (final row in _rows)
                  if (row.toLowerCase().contains(query)) row,
              ]);
            },
          )
        : null,
  );
}

/// A conversation about a plant, whose line of islands takes the tab bar's
/// place: the tabs turn into the message field, and the circle beside them
/// into the button that sends it.
class const _Questions({
  required final String plant,
}) extends StatefulWidget {
  @override
  State<_Questions> createState() => _QuestionsState();
}

class _QuestionsState() extends State<_Questions> {
  final _draft = TextEditingController();
  late final _messages = <(String, bool)>[
    ('How is the ${widget.plant.toLowerCase()} doing?', false),
    ('Two new leaves this week.', true),
    ('Water it on Friday, then let it dry out.', false),
  ];

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _send() {
    final text = _draft.text.trim();
    if (text.isEmpty) return;
    setState(() => _messages.add((text, true)));
    _draft.clear();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    hidesTabBar: true,
    resizeToAvoidBottomInset: false,
    navigationBar: GlassNavigationBar(title: Text(widget.plant)),
    child: GlassKeyboardBar(
      bar: _line(context),
      child: GlassContentScroll(
        keyboardDismissBehavior: GlassKeyboardDismissBehavior.interactive,
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: _messages.length,
          itemBuilder: (context, index) {
            final (text, mine) = _messages[_messages.length - 1 - index];
            return MessageBubble(text: text, mine: mine);
          },
        ),
      ),
    ),
  );

  Widget _line(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: GlassContainer(
      slot: GlassTabBar.maybeSlotOf(context),
      spacing: 8,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: GlassIsland(
              id: 'field',
              shape: const LiquidRoundedSuperellipse(radius: 25),
              carriesChild: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: GlassTextField(
                  controller: _draft,
                  placeholder: 'Message',
                  style: const GlassTextFieldStyle(
                    borderStyle: GlassTextFieldBorderStyle.none,
                    placeholderColor: WidgetStatePropertyAll(
                      GlassColors.secondaryLabel,
                    ),
                  ),
                  maxLines: 5,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          RawGlassButton(
            semanticLabel: 'Send',
            onPressed: _send,
            builder: (context, details) => GlassIsland.live(
              id: 'send',
              frame: details.body,
              states: details.statesListenable,
              child: details.label,
            ),
            child: const SizedBox.square(
              dimension: 50,
              child: Icon(CupertinoIcons.arrow_up, size: 22),
            ),
          ),
        ],
      ),
    ),
  );
}

class const _Reminder() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      children: [
        Icon(CupertinoIcons.drop_fill, size: 18),
        SizedBox(width: 10),
        Expanded(
          child: GlassDefaultTextStyle(
            role: GlassTextRole.subheadline,
            child: Text(
              'The fern is thirsty',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ),
  );
}

class const _WaterRing(final double level) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(size.width * 0.14);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawOval(ring, stroke..color = _water.withValues(alpha: 0.25))
      ..drawArc(
        ring,
        -math.pi / 2,
        2 * math.pi * level,
        false,
        stroke..color = _water,
      );
  }

  @override
  bool shouldRepaint(_WaterRing oldDelegate) => level != oldDelegate.level;
}

class const _TabsPicture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final (lens, dot) = switch (level) {
      _Level.ios => (color.withValues(alpha: 0.5), color),
      _Level.style => (const Color(0x802FA866), const Color(0xFF2FA866)),
      _Level.parts => (const Color(0xFFF5A623), const Color(0xFFFFFFFF)),
    };
    final body = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(size.height / 2)),
      Paint()..color = color.withValues(alpha: 0.22),
    );
    final slot = size.width / 3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(slot, 0, slot, size.height).inflate(
          level == _Level.parts ? 3 : -3,
        ),
        Radius.circular(size.height / 2),
      ),
      Paint()..color = lens,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(slot * (i + 0.5), size.height / 2),
        4,
        Paint()..color = i == 1 ? dot : color,
      );
    }
  }

  @override
  bool shouldRepaint(_TabsPicture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
