---
title: Reader
---

# Reader

A book page whose glass at the foot is a bar, a pill, a panel of text settings or a row of inks, whichever the reader needs.

*Recording: The page scrolls and the bar at its foot gathers into a small pill with the percentage read. Scrolling back brings the bar out again. A tap on the text button grows a panel out of it, a slider in the panel makes the letters larger, and a tap on a sentence turns the bar into four ink colors, one of which marks the sentence.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

enum Paper(
  final String title,
  final Color page,
  final Color ink,
  final Brightness brightness,
) {
  day('Day', Color(0xFFFCFCFA), Color(0xFF1B1D1F), Brightness.light),
  sepia('Sepia', Color(0xFFF4E8D2), Color(0xFF3E2E1C), Brightness.light),
  night('Night', Color(0xFF101214), Color(0xFFC9CCCF), Brightness.dark),
}

/// What the glass at the foot of the page is: the bar, a pill while the text
/// scrolls, the text settings, or the inks for a sentence.
enum Tools() {
  bar,
  pill,
  type,
  inks,
}

const inks = {
  'Yellow': Color(0xFFFFCC00),
  'Green': Color(0xFF34C759),
  'Blue': Color(0xFF32ADE6),
  'Pink': Color(0xFFFF375F),
};

class const ReaderPage({super.key}) extends StatefulWidget {
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState() extends State<ReaderPage> {
  final _scroll = ScrollController();
  final _size = ValueNotifier<double>(19);
  final _progress = ValueNotifier<double>(0);
  final _marks = <String, Color>{};
  late final _taps = {
    for (final sentence in chapter.expand((sentences) => sentences))
      sentence: TapGestureRecognizer()..onTap = () => _tap(sentence),
  };
  var _tools = Tools.bar;
  String? _chosen;
  Paper? _paper;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final position = _scroll.position;
      _progress.value = (position.pixels / position.maxScrollExtent).clamp(
        0,
        1,
      );
    });
  }

  @override
  void dispose() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    _scroll.dispose();
    _size.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _show(Tools tools, {String? sentence}) => setState(() {
    _tools = tools;
    _chosen = sentence;
  });

  void _tap(String sentence) => _tools == Tools.bar || _tools == Tools.pill
      ? _show(Tools.inks, sentence: sentence)
      : _show(Tools.bar);

  bool _onScroll(UserScrollNotification scroll) {
    switch (scroll.direction) {
      case ScrollDirection.reverse when _tools != Tools.pill:
        _show(Tools.pill);
      case ScrollDirection.forward when _tools != Tools.bar:
        _show(Tools.bar);
      case _:
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final paper =
        _paper ??
        switch (GlassTraits.of(context).brightness) {
          Brightness.light => Paper.sepia,
          Brightness.dark => Paper.night,
        };
    return GlassTraitsOverride(
      data: GlassTraitsOverrideData(brightness: paper.brightness),
      child: GlassPageScaffold(
        backgroundColor: paper.page,
        child: NotificationListener<UserScrollNotification>(
          onNotification: _onScroll,
          child: GlassSafeAreaBar(
            edge: AxisDirection.down,
            bar: Center(heightFactor: 1, child: _glass(paper)),
            child: GlassContentScroll(
              child: CustomScrollView(
                controller: _scroll,
                slivers: [
                  const SliverToBoxAdapter(child: _Cover()),
                  SliverSafeArea(
                    top: false,
                    sliver: SliverList.list(
                      children: [
                        for (final sentences in chapter)
                          _paragraph(sentences, paper),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paragraph(List<String> sentences, Paper paper) => Padding(
    padding: const EdgeInsets.fromLTRB(26, 0, 26, 18),
    child: ValueListenableBuilder(
      valueListenable: _size,
      builder: (context, size, _) => Text.rich(
        TextSpan(
          style: TextStyle(color: paper.ink, fontSize: size, height: 1.5),
          children: [
            for (final sentence in sentences)
              TextSpan(
                text: '$sentence ',
                recognizer: _taps[sentence],
                style: TextStyle(
                  backgroundColor: sentence == _chosen
                      ? paper.ink.withValues(alpha: 0.12)
                      : _marks[sentence]?.withValues(alpha: 0.38),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _glass(Paper paper) => SizedBox(
    width: 342,
    height: _tools == Tools.type ? 170 : 52,
    child: GlassContainer(
      spacing: 14,
      child: Stack(
        children: switch (_tools) {
          Tools.bar => [
            _button(
              #contents,
              0,
              CupertinoIcons.list_bullet,
              'Contents',
              () {},
            ),
            _island(#pages, 64, const Size(214, 52), _scrubber()),
            _button(
              #type,
              290,
              CupertinoIcons.textformat_size,
              'Text settings',
              () => _show(Tools.type),
            ),
          ],
          Tools.pill => [
            _island(#pages, 131, const Size(80, 40), _percent()),
          ],
          Tools.type => [
            _island(#type, 0, const Size(342, 170), _type(paper)),
          ],
          Tools.inks => [
            for (final (index, MapEntry(key: name, value: ink))
                in inks.entries.indexed)
              _button(
                index == 1 ? #pages : name,
                index * 72.5,
                null,
                name,
                () => _mark(ink),
                tint: ink,
              ),
            _button(
              #type,
              290,
              CupertinoIcons.trash,
              'No highlight',
              () => _mark(null),
            ),
          ],
        },
      ),
    ),
  );

  void _mark(Color? ink) {
    final sentence = _chosen!;
    ink == null ? _marks.remove(sentence) : _marks[sentence] = ink;
    _show(Tools.bar);
  }

  Widget _island(
    Object id,
    double left,
    Size size,
    Widget child, {
    Color? tint,
  }) => Positioned(
    key: ValueKey(id),
    left: left,
    bottom: 0,
    width: size.width,
    height: size.height,
    child: GlassIsland(
      id: id,
      shape: const LiquidRoundedSuperellipse(radius: 26),
      glass: Glass.regular(tint: tint),
      child: child,
    ),
  );

  Widget _button(
    Object id,
    double left,
    IconData? icon,
    String label,
    VoidCallback onPressed, {
    Color? tint,
  }) => _island(
    id,
    left,
    const Size.square(52),
    tint: tint,
    Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: icon == null ? null : Icon(icon, size: 22),
      ),
    ),
  );

  Widget _scrubber() => Container(
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: ValueListenableBuilder(
      valueListenable: _progress,
      builder: (context, progress, _) => GlassSlider(
        value: progress,
        semanticLabel: 'Place in the chapter',
        onChanged: (to) =>
            _scroll.jumpTo(to * _scroll.position.maxScrollExtent),
      ),
    ),
  );

  Widget _percent() => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => _show(Tools.bar),
    child: Center(
      child: ValueListenableBuilder(
        valueListenable: _progress,
        builder: (context, progress, _) => MotionNumericText(
          '${(progress * 100).round()}%',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    ),
  );

  Widget _type(Paper paper) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ValueListenableBuilder(
          valueListenable: _size,
          builder: (context, size, _) => GlassSlider(
            value: size,
            min: 15,
            max: 31,
            semanticLabel: 'Text size',
            minimumValueLabel: const Text('A', style: TextStyle(fontSize: 15)),
            maximumValueLabel: const Text('A', style: TextStyle(fontSize: 27)),
            onChanged: (size) => _size.value = size,
          ),
        ),
        GlassSegmentedControl(
          segments: [
            for (final paper in Paper.values)
              GlassSegment(value: paper, label: Text(paper.title)),
          ],
          groupValue: paper,
          onChanged: (paper) => setState(() => _paper = paper),
        ),
      ],
    ),
  );
}

class const _Cover() extends StatelessWidget {
  static const _white = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) => Container(
    height: 290,
    margin: const EdgeInsets.only(bottom: 26),
    padding: const EdgeInsets.all(26),
    alignment: Alignment.bottomLeft,
    decoration: BoxDecoration(
      image: DecorationImage(image: Photo.coast.image, fit: BoxFit.cover),
    ),
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Chapter one', style: TextStyle(color: _white, fontSize: 17)),
        Text(
          'The lamp at Gull Rock',
          style: TextStyle(
            color: _white,
            fontSize: 32,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
        ),
      ],
    ),
  );
}

const chapter = [
  [
    'The lamp was lit forty minutes late that night, because the keeper had '
        'stopped on the stairs to listen.',
    'It was not the wind.',
    'After nine winters Ines Calloway knew every voice the wind had, and this '
        'was none of them.',
  ],
  [
    'She set the oil can down and laid a hand on the wall.',
    'The stone was cold and a little wet, as it was from October to May, and '
        'it was humming.',
    'The note was low and steady, the kind a glass gives when a finger goes '
        'round its rim.',
  ],
  [
    'There were ninety-one steps to the lamp.',
    'She climbed them slowly, one palm on the wall, and the note climbed with '
        'her.',
    'At the last landing it was strong enough to move the water in the fire '
        'bucket, ring inside ring.',
  ],
  [
    'She lit the wick, wound the clockwork and let the great lens turn.',
    'Light went out over the water in four long arms.',
    'On the second turn the humming stopped, and on the third something far '
        'out on the dark sea answered with a light of its own.',
  ],
  [
    'She wrote the hour in the log, as she had been taught.',
    'Under it, where the weather goes, she wrote a sentence she would later '
        'cross out.',
    'Then she turned the lamp down, counted to ten, and turned it up again.',
  ],
  [
    'The light on the sea went dark.',
    'She counted with it, out loud, and at ten it came back.',
  ],
];
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

This is the whole app but for its picture: `Photo` holds this site's, so give the cover one of your
own. Open `ReaderPage` as a page of an app that has a `GlassScope` above its navigator, as in
[Your first app](guide/first-app): without one, glass draws flat.

## How it is built

### One place, four tools

What the glass at the foot of the page shows is one enum. Scrolling, a button and a tap on the text
each only pick a value of it:

`website/demos/lib/demos/apps/reader.dart`

```dart
void _show(Tools tools, {String? sentence}) => setState(() {
  _tools = tools;
  _chosen = sentence;
});

void _tap(String sentence) => _tools == Tools.bar || _tools == Tools.pill
    ? _show(Tools.inks, sentence: sentence)
    : _show(Tools.bar);

bool _onScroll(UserScrollNotification scroll) {
  switch (scroll.direction) {
    case ScrollDirection.reverse when _tools != Tools.pill:
      _show(Tools.pill);
    case ScrollDirection.forward when _tools != Tools.bar:
      _show(Tools.bar);
    case _:
  }
  return false;
}
```

`UserScrollNotification` has a direction only while the reader scrolls. The scrubber moves the page
with `jumpTo`, which gives it none, so the bar stays while you drag in it.

### Islands with the same id are the same glass

Each tool is a list of islands, each a `GlassIsland`, in one `GlassContainer`. The scrubber and the
pill share the id `#pages`, and the text button and its panel share `#type`, so one flows into the
other. An island with no partner in the next list looks for other glass within the container's
`spacing`: the inks part from the scrubber and run back into it. The pill is farther than that from
the two round buttons, so they fade out where they stand.

The container stands in a `GlassSafeAreaBar`, so the text softens under the glass and the last line
ends clear of it:

`website/demos/lib/demos/apps/reader.dart`

```dart
Widget _glass(Paper paper) => SizedBox(
  width: 342,
  height: _tools == Tools.type ? 170 : 52,
  child: GlassContainer(
    spacing: 14,
    child: Stack(
      children: switch (_tools) {
        Tools.bar => [
          _button(
            #contents,
            0,
            CupertinoIcons.list_bullet,
            'Contents',
            () {},
          ),
          _island(#pages, 64, const Size(214, 52), _scrubber()),
          _button(
            #type,
            290,
            CupertinoIcons.textformat_size,
            'Text settings',
            () => _show(Tools.type),
          ),
        ],
        Tools.pill => [
          _island(#pages, 131, const Size(80, 40), _percent()),
        ],
        Tools.type => [
          _island(#type, 0, const Size(342, 170), _type(paper)),
        ],
        Tools.inks => [
          for (final (index, MapEntry(key: name, value: ink))
              in inks.entries.indexed)
            _button(
              index == 1 ? #pages : name,
              index * 72.5,
              null,
              name,
              () => _mark(ink),
              tint: ink,
            ),
          _button(
            #type,
            290,
            CupertinoIcons.trash,
            'No highlight',
            () => _mark(null),
          ),
        ],
      },
    ),
  ),
);
```

### The text takes the taps

Every sentence is a `TextSpan` with a recognizer of its own, and a mark is its `backgroundColor`.
The text size is a `ValueNotifier` that only the paragraphs and the size slider listen to, so a drag
of that slider rebuilds nothing else:

`website/demos/lib/demos/apps/reader.dart`

```dart
Widget _paragraph(List<String> sentences, Paper paper) => Padding(
  padding: const EdgeInsets.fromLTRB(26, 0, 26, 18),
  child: ValueListenableBuilder(
    valueListenable: _size,
    builder: (context, size, _) => Text.rich(
      TextSpan(
        style: TextStyle(color: paper.ink, fontSize: size, height: 1.5),
        children: [
          for (final sentence in sentences)
            TextSpan(
              text: '$sentence ',
              recognizer: _taps[sentence],
              style: TextStyle(
                backgroundColor: sentence == _chosen
                    ? paper.ink.withValues(alpha: 0.12)
                    : _marks[sentence]?.withValues(alpha: 0.38),
              ),
            ),
        ],
      ),
    ),
  ),
);
```

### The paper sets the glass

A `GlassTraitsOverride` above the page gives it the brightness of the paper. Pick the night paper
and the panel, its slider and its labels turn dark with it, in a light app too.

## Take it further

- Save the size, the paper and the marks, and pass them to the page that opens the book.
- Open a list of chapters from the contents button with a `GlassMenuAnchor`. Put it beside the
  container and not in it, because its button turns its own glass into the menu.
- Wrap a paragraph in a `GlassContextMenu` to copy or share it. The sentences keep their taps.

The widgets of this page: [containers and islands](glass/containers),
[bars of your own](widgets/safe-area-bar), [slider](widgets/slider),
[segmented control](widgets/segmented-control), [page scaffold](widgets/page-scaffold),
[traits](guide/traits) and [text that rolls](motion/text-and-symbols).
