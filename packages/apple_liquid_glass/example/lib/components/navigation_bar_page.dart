import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/mini_window.dart';
import 'package:apple_liquid_glass_example/components/video_page.dart';
import 'package:apple_liquid_glass_example/looks/bloom_item.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// The bars of a page on the bench, in a small window of their own.
class const NavigationBarPage({super.key}) extends StatefulWidget {
  @override
  State<NavigationBarPage> createState() => _NavigationBarPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassNavigationBar and GlassToolbar, as they ship.'),
  style(
    'Style',
    'GlassNavigationBarStyle and GlassToolbarStyle: the glass, the glyphs '
        'and the titles.',
  ),
  parts(
    'Parts',
    'itemBuilder: petals that open behind a glyph while you hold it.',
  ),
}

enum _Items() {
  icons,
  labels,
  prominent,
}

/// What the knobs chose for the journal's bars.
class const _Bars({
  final bool large = true,
  final bool inBar = false,
  final bool subtitle = false,
  final bool largeSubtitle = false,
  final bool titleMenu = false,
  final bool titleItem = false,
  final bool filtering = false,
  final bool barBelow = false,
  final bool search = false,
  final bool toolbar = true,
  final bool tinted = false,
  final bool dark = false,
  final bool beside = false,
  final _Items items = _Items.icons,
  final GlassBackButtonDisplayMode back = GlassBackButtonDisplayMode.title,
  final GlassScrollEdgeEffect edge = GlassScrollEdgeEffect.automatic,
}) {
  _Bars copyWith({
    bool? large,
    bool? inBar,
    bool? subtitle,
    bool? largeSubtitle,
    bool? titleMenu,
    bool? titleItem,
    bool? filtering,
    bool? barBelow,
    bool? search,
    bool? toolbar,
    bool? tinted,
    bool? dark,
    bool? beside,
    _Items? items,
    GlassBackButtonDisplayMode? back,
    GlassScrollEdgeEffect? edge,
  }) => _Bars(
    large: large ?? this.large,
    inBar: inBar ?? this.inBar,
    subtitle: subtitle ?? this.subtitle,
    largeSubtitle: largeSubtitle ?? this.largeSubtitle,
    titleMenu: titleMenu ?? this.titleMenu,
    titleItem: titleItem ?? this.titleItem,
    filtering: filtering ?? this.filtering,
    barBelow: barBelow ?? this.barBelow,
    search: search ?? this.search,
    toolbar: toolbar ?? this.toolbar,
    tinted: tinted ?? this.tinted,
    dark: dark ?? this.dark,
    beside: beside ?? this.beside,
    items: items ?? this.items,
    back: back ?? this.back,
    edge: edge ?? this.edge,
  );
}

class _NavigationBarPageState() extends State<NavigationBarPage> {
  var _bars = const _Bars();

  void _set(_Bars bars) => setState(() => _bars = bars);

  void _open(Widget page) => unawaited(
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(GlassPageRoute<void>(builder: (context) => page)),
  );

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'GlassNavigationBar',
    summary:
        'The bars of a page: capsules of glass whose items travel when they '
        'change, and a large title that folds into the bar as the page '
        'scrolls.',
    ground: BenchGround.dunes,
    stageHeight: 318,
    flush: true,
    onReset: () => _set(const _Bars()),
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 88,
      height: 48,
      child: CustomPaint(
        painter: _BarsPicture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => MiniWindow(
      size: const Size(370, 300),
      home: (context) => _Journal(bars: _bars, level: level, small: true),
    ),
    knobs: [
      BenchChoice<_Items>(
        'Items',
        value: _bars.items,
        options: const {
          _Items.icons: 'Icons',
          _Items.labels: 'Labels',
          _Items.prominent: 'Prominent',
        },
        onChanged: (items) => _set(_bars.copyWith(items: items)),
      ),
      BenchChoice<GlassScrollEdgeEffect>(
        'Edge under the bar',
        value: _bars.edge,
        options: const {
          GlassScrollEdgeEffect.automatic: 'Automatic',
          GlassScrollEdgeEffect.soft: 'Soft',
          GlassScrollEdgeEffect.hard: 'Hard',
          GlassScrollEdgeEffect.hidden: 'None',
        },
        onChanged: (edge) => _set(_bars.copyWith(edge: edge)),
      ),
      BenchChoice<GlassBackButtonDisplayMode>(
        'Back button, on the whole screen',
        value: _bars.back,
        options: const {
          GlassBackButtonDisplayMode.title: 'Title',
          GlassBackButtonDisplayMode.generic: 'Generic',
          GlassBackButtonDisplayMode.minimal: 'Minimal',
        },
        onChanged: (back) => _set(_bars.copyWith(back: back)),
      ),
      BenchToggle(
        'Large title',
        icon: CupertinoIcons.textformat_size,
        semanticLabel: 'Large title',
        value: _bars.large,
        onChanged: (on) => _set(_bars.copyWith(large: on)),
      ),
      BenchToggle(
        'Large in bar',
        icon: CupertinoIcons.textformat,
        semanticLabel: 'Large title in the bar',
        value: _bars.inBar,
        onChanged: (on) => _set(_bars.copyWith(inBar: on)),
      ),
      BenchToggle(
        'Subtitle',
        icon: CupertinoIcons.text_alignleft,
        semanticLabel: 'Subtitle under the inline title',
        value: _bars.subtitle,
        onChanged: (on) => _set(_bars.copyWith(subtitle: on)),
      ),
      BenchToggle(
        'Large subtitle',
        icon: CupertinoIcons.text_append,
        semanticLabel: 'Subtitle under the large title',
        value: _bars.largeSubtitle,
        onChanged: (on) => _set(_bars.copyWith(largeSubtitle: on)),
      ),
      BenchToggle(
        'Title menu',
        icon: CupertinoIcons.chevron_down,
        semanticLabel: 'A menu from the title',
        value: _bars.titleMenu,
        onChanged: (on) => _set(_bars.copyWith(titleMenu: on)),
      ),
      BenchToggle(
        'Title capsule',
        icon: CupertinoIcons.capsule,
        semanticLabel: 'A capsule in place of the title, with the same menu',
        value: _bars.titleItem,
        onChanged: (on) => _set(_bars.copyWith(titleItem: on)),
      ),
      BenchToggle(
        'Badge',
        icon: CupertinoIcons.bell,
        semanticLabel: 'Filter on, with a badge',
        value: _bars.filtering,
        onChanged: (on) => _set(_bars.copyWith(filtering: on)),
      ),
      BenchToggle(
        'Edit',
        icon: CupertinoIcons.pencil,
        semanticLabel: 'Edit beside the back button',
        value: _bars.beside,
        onChanged: (on) => _set(_bars.copyWith(beside: on)),
      ),
      BenchToggle(
        'Search',
        icon: CupertinoIcons.search,
        semanticLabel: 'Search field under the title',
        value: _bars.search,
        onChanged: (on) => _set(_bars.copyWith(search: on)),
      ),
      BenchToggle(
        'Bar below',
        icon: CupertinoIcons.rectangle_split_3x1,
        semanticLabel: 'A bar of its own under it (GlassSafeAreaBar)',
        value: _bars.barBelow,
        onChanged: (on) => _set(_bars.copyWith(barBelow: on)),
      ),
      BenchToggle(
        'Toolbar',
        icon: CupertinoIcons.rectangle_dock,
        semanticLabel: 'Toolbar at the bottom',
        value: _bars.toolbar,
        onChanged: (on) => _set(_bars.copyWith(toolbar: on)),
      ),
      BenchToggle(
        'Tinted',
        icon: CupertinoIcons.paintbrush,
        semanticLabel: 'A tinted toolbar',
        value: _bars.tinted,
        onChanged: (on) => _set(_bars.copyWith(tinted: on)),
      ),
      BenchToggle(
        'Dark bars',
        icon: CupertinoIcons.moon,
        semanticLabel: 'Bars dark over the page',
        value: _bars.dark,
        onChanged: (on) => _set(_bars.copyWith(dark: on)),
      ),
    ],
    notes: const [
      BenchNote(
        'Items travel',
        'Press Select on the stage: items of one id slide to their new '
            'places, the others melt away, and the capsules reshape around '
            'them.',
        icon: CupertinoIcons.arrow_right_arrow_left,
      ),
      BenchNote(
        'The title folds',
        'Scroll the journal: the large title slides under the bar and the '
            'inline one fades in over it.',
        icon: CupertinoIcons.textformat_size,
      ),
    ],
    uses: [
      BenchUse(
        'On the whole screen',
        'The same page as the knobs have it, with a back button, a search '
            'and a page that grows out of the Write item.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: Builder(
            builder: (context) => GlassButton.prominent(
              onPressed: () => _open(
                _Journal(
                  bars: _bars,
                  level: BenchPage.levelOf<_Level>(context),
                ),
              ),
              child: const Text('Open the journal'),
            ),
          ),
        ),
      ),
      BenchUse(
        'Bars over a film',
        'The same bars and buttons over a playing picture: the glass reads '
            'what moves under it every frame.',
        flush: true,
        child: GlassListSection(
          children: [
            GlassListRow(
              leading: const SettingsIcon(
                icon: CupertinoIcons.play_rectangle_fill,
                color: GlassColors.systemGray,
              ),
              title: const Text('A film'),
              accessories: const [GlassListAccessory.disclosureIndicator()],
              onPressed: () =>
                  _open(const VideoPage(previousPageTitle: 'Bars')),
            ),
          ],
        ),
      ),
    ],
  );
}

/// A page that is all bars: what the knobs chose, and a Select item that
/// swaps the items of both bars where they stand.
class const _Journal({
  required final _Bars bars,
  required final _Level level,

  /// Whether the page stands in the stage's small window, with no page
  /// under it to go back to.
  final bool small = false,
}) extends StatefulWidget {
  @override
  State<_Journal> createState() => _JournalState();
}

class _JournalState() extends State<_Journal> {
  static const _entries = [
    ('Repotted the monstera', 'Its roots had circled the pot twice.'),
    ('First flower on the lily', 'White, and gone by Thursday.'),
    ('Moved the fern', 'Away from the radiator, toward the bath.'),
    ('Cuttings in water', 'Four of pothos, one of jade.'),
    ('Aphids', 'On the new leaves. Soap and patience.'),
    ('A new pot', 'Glazed, blue, a little too big.'),
    ('The fig dropped a leaf', 'It does this when it is moved.'),
    ('Fed everything', 'Half strength, as the bottle says.'),
    ('Roots on the cuttings', 'The pothos first, as always.'),
    ('Turned the pots', 'A quarter each, toward the window.'),
    ('The aloe has pups', 'Three, at the foot of it.'),
    ('Dusted the leaves', 'The rubber plant shines again.'),
    ('Rain water', 'A bucket of it, for the calathea.'),
    ('Nothing happened', 'Which is how plants like it.'),
  ];

  static const _ink = GlassDynamicColor.withBrightness(
    color: Color(0xFF5B2A86),
    darkColor: Color(0xFFD9B8FF),
  );
  static const _lilac = Glass.regular(tint: Color(0x40B57BEA));
  static const _plum = GlassBarItemStyle(
    foregroundColor: WidgetStatePropertyAll(_ink),
    prominentColor: Color(0xFF8E44AD),
  );

  bool get _styled => widget.level == _Level.style;

  GlassBarItemBuilder? get _itemBuilder => widget.level == _Level.parts
      ? (context, details) => BloomItem(details: details)
      : null;

  final _query = TextEditingController();
  final _write = MotionSource();

  List<GlassMenuEntry> _titleMenuEntries() => [
    GlassMenuItem(
      title: 'Rename',
      icon: const Icon(CupertinoIcons.pencil),
      onPressed: () {},
    ),
    GlassMenuItem(
      title: 'Export',
      icon: const Icon(CupertinoIcons.share),
      onPressed: () {},
    ),
  ];
  final _picked = <int>{};
  var _selecting = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _select() => setState(() => _selecting = true);

  void _done() => setState(() {
    _selecting = false;
    _picked.clear();
  });

  GlassBarItem _selectIcon() => GlassBarItem(
    icon: const Icon(CupertinoIcons.checkmark_circle),
    semanticLabel: 'Select',
    onPressed: _select,
  );

  List<GlassBarEntry> _trailing() => _selecting
      ? [GlassBarItem.prominent(label: const Text('Done'), onPressed: _done)]
      : switch (widget.bars.items) {
          _Items.icons => [
            GlassBarItem(
              icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
              semanticLabel: 'Filter',
              selected: widget.bars.filtering,
              badge: widget.bars.filtering ? const GlassBadge.count(2) : null,
              onPressed: () {},
            ),
            _selectIcon(),
          ],
          _Items.labels => [
            GlassBarItem(label: const Text('Select'), onPressed: _select),
          ],
          _Items.prominent => [
            _selectIcon(),
            const GlassBarSpacer(),
            GlassBarItem.prominent(
              icon: const Icon(CupertinoIcons.plus),
              semanticLabel: 'Add',
              badge: const GlassBadge.count(3),
              menuChildren: [
                GlassMenuItem(
                  title: 'New entry',
                  icon: const Icon(CupertinoIcons.square_pencil),
                  onPressed: () {},
                ),
                GlassMenuItem(
                  title: '3 drafts',
                  icon: const Icon(CupertinoIcons.doc_on_doc),
                  onPressed: () {},
                ),
              ],
            ),
          ],
        };

  GlassBarItem _status(String text) => GlassBarItem.custom(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    ),
  );

  Brightness? get _brightness => widget.bars.dark ? Brightness.dark : null;

  Color? get _barColor => widget.bars.dark ? const Color(0xFF22313F) : null;

  GlassToolbar _toolbar() => GlassToolbar(
    style: GlassToolbarStyle(
      brightness: _brightness,
      itemStyle: !widget.bars.tinted && _styled ? _plum : null,
      glass: widget.bars.tinted
          ? const Glass.regular(tint: Color(0x3334C759))
          : _styled
          ? _lilac
          : null,
    ),
    itemBuilder: _itemBuilder,
    items: _selecting
        ? [
            GlassBarItem(
              icon: const Icon(CupertinoIcons.share),
              semanticLabel: 'Share',
              onPressed: () {},
            ),
            const GlassBarSpacer.flexible(),
            _status('${_picked.length} picked'),
            const GlassBarSpacer.flexible(),
            GlassBarItem(
              icon: const Icon(CupertinoIcons.trash),
              semanticLabel: 'Delete',
              tint: GlassColors.systemRed,
              onPressed: () {},
            ),
          ]
        : [
            GlassBarItem(
              icon: const Icon(CupertinoIcons.camera),
              semanticLabel: 'Add a photo',
              menuChildren: [
                GlassMenuItem(
                  title: 'Take a photo',
                  icon: const Icon(CupertinoIcons.camera),
                  onPressed: () {},
                ),
                GlassMenuItem(
                  title: 'Choose from the library',
                  icon: const Icon(CupertinoIcons.photo),
                  onPressed: () {},
                ),
              ],
            ),
            const GlassBarSpacer.flexible(),
            _status('${_entries.length} entries'),
            const GlassBarSpacer.flexible(),
            GlassBarItem(
              icon: const Icon(CupertinoIcons.square_pencil),
              semanticLabel: 'Write',
              zoomSource: _write,
              onPressed: () => Navigator.of(context).push(
                GlassPageRoute<void>(
                  source: _write,
                  title: 'New entry',
                  builder: (context) => const GlassPageScaffold(
                    navigationBar: GlassNavigationBar(title: Text('New entry')),
                    child: Center(child: Text('Today the fern...')),
                  ),
                ),
              ),
            ),
          ],
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      style: _styled
          ? GlassNavigationBarStyle(
              brightness: _brightness,
              backgroundColor: _barColor,
              foregroundColor: _ink,
              titleTextStyle: const TextStyle(fontWeight: FontWeight.w800),
              largeTitleTextStyle: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w300,
                letterSpacing: 1.2,
              ),
              itemStyle: _plum,
              glass: _lilac,
            )
          : GlassNavigationBarStyle(
              brightness: _brightness,
              backgroundColor: _barColor,
            ),
      itemBuilder: _itemBuilder,
      title: widget.bars.large ? null : const Text('Journal'),
      largeTitle: widget.bars.large ? const Text('Journal') : null,
      largeTitleInBar: widget.bars.inBar && !widget.bars.titleItem,
      subtitle: widget.bars.subtitle
          ? Text('${_entries.length} entries since spring')
          : null,
      largeSubtitle: widget.bars.large && widget.bars.largeSubtitle
          ? const Text('Kept since spring')
          : null,
      titleItem: widget.bars.titleItem
          ? GlassBarItem(
              label: const Text('Journal'),
              menuChildren: _titleMenuEntries(),
            )
          : null,
      titleMenu: widget.bars.titleMenu && !widget.bars.titleItem
          ? _titleMenuEntries()
          : null,
      previousPageTitle: widget.small ? null : 'Bar',
      backButtonDisplayMode: widget.bars.back,
      leading: widget.bars.beside
          ? [GlassBarItem(label: const Text('Edit'), onPressed: _select)]
          : const [],
      leadingSupplementsBackButton: widget.bars.beside,
      trailing: _trailing(),
      searchField: widget.bars.search
          ? GlassSearchField(
              controller: _query,
              placeholder: 'Search the journal',
            )
          : null,
    ),
    toolbar: widget.bars.toolbar ? _toolbar() : null,
    child: _barBelowOf(
      GlassContentScroll(
        edgeEffects: GlassScrollEdgeEffects(top: widget.bars.edge),
        child: ListenableBuilder(
          listenable: _query,
          builder: (context, _) {
            final query = _query.text.trim().toLowerCase();
            return ListView(
              children: [
                for (final (index, (title, note)) in _entries.indexed)
                  if ('$title $note'.toLowerCase().contains(query))
                    GlassListRow(
                      leading: _selecting
                          ? Icon(
                              _picked.contains(index)
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              color: GlassDynamicColor.resolve(
                                _picked.contains(index)
                                    ? GlassColors.systemBlue
                                    : GlassColors.tertiaryLabel,
                                context,
                              ),
                            )
                          : null,
                      title: Text(title),
                      subtitle: Text(note),
                      detail: Text('${index + 1} d'),
                      onPressed: () {
                        if (!_selecting) return;
                        setState(() {
                          if (!_picked.remove(index)) _picked.add(index);
                        });
                      },
                    ),
              ],
            );
          },
        ),
      ),
    ),
  );

  var _span = 'All';

  Widget _barBelowOf(Widget content) {
    if (!widget.bars.barBelow) return content;
    return GlassSafeAreaBar(
      edge: AxisDirection.up,
      bar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: GlassSegmentedControl<String>(
          segments: [
            for (final span in ['All', 'This week', 'This month'])
              GlassSegment(value: span, label: Text(span)),
          ],
          groupValue: _span,
          onChanged: (span) => setState(() => _span = span),
        ),
      ),
      child: content,
    );
  }
}

class const _BarsPicture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final tint = level == _Level.style ? const Color(0xFFB57BEA) : color;
    final faint = Paint()..color = tint.withValues(alpha: 0.35);
    final strong = Paint()..color = tint;
    void capsule(Rect rect) => canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      faint,
    );
    for (final top in const [2.0, 30.0]) {
      capsule(Rect.fromLTWH(2, top, 16, 16));
      capsule(Rect.fromLTWH(size.width - 34, top, 32, 16));
      for (final x in [10.0, size.width - 26, size.width - 10]) {
        final center = Offset(x, top + 8);
        if (level == _Level.parts) {
          for (var i = 0; i < 6; i++) {
            canvas.drawCircle(
              center + Offset.fromDirection(i * math.pi / 3, 4),
              3,
              Paint()..color = const Color(0xFFFF8FB4),
            );
          }
        }
        canvas.drawCircle(center, 2.6, strong);
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(26, 7, size.width - 68, 5),
        const Radius.circular(2.5),
      ),
      strong,
    );
  }

  @override
  bool shouldRepaint(_BarsPicture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
