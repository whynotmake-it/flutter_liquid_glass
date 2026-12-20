import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/leaf_dots.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassPageControl` on the bench, over a pager it turns.
class const PageControlPage({super.key}) extends StatefulWidget {
  @override
  State<PageControlPage> createState() => _PageControlPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios(
    'iOS',
    'GlassPageControl as it ships. Under X-ray it is drawn from its public '
        'part.',
  ),
  style(
    'Style',
    'GlassPageControl.styleFrom: the dots and the platter in colors of your '
        'own.',
  ),
  parts(
    'Parts',
    'GlassPageControlStyle.builder: the stock dots on a capsule of glass in '
        'place of the platter.',
  ),
  raw(
    'Raw',
    "RawGlassPageControl with buds for dots. The current page's opens into "
        'a leaf.',
  ),
}

enum _Part(
  @override final Color color,
  @override final String tag,
  @override final String title,
  @override final String replaced,
) implements BenchPart {
  indicators(
    Color(0xFF0A84FF),
    'indicators',
    'GlassPageControlIndicators',
    'their colors: Style; kept at Parts; drawn anew: Raw',
  ),
}

class _PageControlPageState() extends State<PageControlPage> {
  static const _white = Color(0xFFFFFFFF);
  static const _faint = Color(0x73FFFFFF);
  static const _clear = Color(0x00FFFFFF);
  static const _sun = Color(0xFFFFCC00);
  static const _leaf = Color(0xFF7BE495);

  final _pages = PageController();
  final _stories = PageController();
  final _storyTimer = GlassPageControlTimer(
    duration: 2.5,
    resetsToInitialPageAfterEnd: true,
  );
  var _count = 5;
  var _page = 0;
  var _story = 0;
  var _background = GlassPageControlBackground.automatic;
  var _scrubs = true;

  @override
  void dispose() {
    _pages.dispose();
    _stories.dispose();
    _storyTimer.dispose();
    super.dispose();
  }

  void _turn(PageController pages, int page) => unawaited(
    pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    ),
  );

  void _onChanged(int page) {
    if (_pages.hasClients) _turn(_pages, page);
    setState(() => _page = page);
  }

  Widget _control(GlassPageControlStyle? style) => GlassPageControl(
    count: _count,
    page: _page,
    backgroundStyle: _background,
    allowsContinuousInteraction: _scrubs,
    semanticLabel: 'Page',
    style: style,
    onChanged: _onChanged,
  );

  static GlassPageControlBuilder _parts({
    Color dots = _faint,
    Color current = _white,
    Color platter = const Color(0x3DFFFFFF),
    Color onPlatter = _faint,
  }) =>
      (context, details) => XrayPart(
        part: _Part.indicators,
        child: GlassPageControlIndicators(
          details: details,
          pageIndicatorColor: dots,
          currentPageIndicatorColor: current,
          platterColor: platter,
          platterIndicatorColor: onPlatter,
        ),
      );

  Widget _build(BuildContext context, _Level level) {
    final xray = XrayPart.isOn(context);
    return switch (level) {
      _Level.ios => _control(
        xray ? GlassPageControlStyle(builder: _parts()) : null,
      ),
      _Level.style => _control(
        xray
            ? GlassPageControlStyle(
                builder: _parts(
                  dots: _sun.withValues(alpha: 0.5),
                  current: _sun,
                  platter: const Color(0x66000000),
                  onPlatter: _sun.withValues(alpha: 0.5),
                ),
              )
            : GlassPageControl.styleFrom(
                pageIndicatorColor: _sun.withValues(alpha: 0.5),
                currentPageIndicatorColor: _sun,
                platterColor: const Color(0x66000000),
                platterIndicatorColor: _sun.withValues(alpha: 0.5),
              ),
      ),
      _Level.parts => _control(
        GlassPageControlStyle(
          builder: (context, details) => GlassSurface(
            glass: const Glass.clear(),
            states: details.statesListenable,
            child: _parts(platter: _clear)(context, details),
          ),
        ),
      ),
      _Level.raw => RawGlassPageControl(
        count: _count,
        page: _page,
        backgroundStyle: _background,
        allowsContinuousInteraction: _scrubs,
        semanticLabel: 'Page',
        onChanged: _onChanged,
        builder: (context, details) => LeafDots(details: details, color: _leaf),
      ),
    };
  }

  Widget _photo(Widget child, {double height = 220}) => ClipRSuperellipse(
    borderRadius: const BorderRadius.all(Radius.circular(28)),
    child: SizedBox(height: height, child: child),
  );

  Widget _onStage(BuildContext context, _Level level) => SizedBox(
    width: 300,
    child: _photo(
      height: 180,
      Stack(
        fit: StackFit.expand,
        children: [
          PageView(
            controller: _pages,
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              for (final wallpaper in Wallpaper.values.take(_count))
                Image(image: wallpaper.image, fit: BoxFit.cover),
            ],
          ),
          Align(
            alignment: const Alignment(0, 0.86),
            child: _build(context, level),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassPageControl',
    summary:
        'Dots that follow a pager as it turns. A finger held on them lifts a '
        'platter and scrubs through the pages.',
    stageHeight: 204,
    levels: _Level.values,
    builder: _onStage,
    preview: (context, level) => DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        image: DecorationImage(
          image: Wallpaper.coast.image,
          fit: BoxFit.cover,
        ),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: _build(context, level),
        ),
      ),
    ),
    parts: _Part.values,
    onReset: () {
      if (_pages.hasClients) _pages.jumpToPage(0);
      setState(() {
        _count = 5;
        _page = 0;
        _background = GlassPageControlBackground.automatic;
        _scrubs = true;
      });
    },
    knobs: [
      BenchChoice<int>(
        'Pages',
        value: _count,
        options: const {1: '1', 3: '3', 5: '5', 6: '6'},
        onChanged: (count) => setState(() {
          _count = count;
          _page = _page.clamp(0, count - 1);
        }),
      ),
      BenchChoice<GlassPageControlBackground>(
        'Background',
        value: _background,
        options: const {
          GlassPageControlBackground.automatic: 'Automatic',
          GlassPageControlBackground.prominent: 'Prominent',
          GlassPageControlBackground.minimal: 'Minimal',
        },
        onChanged: (background) => setState(() => _background = background),
      ),
      BenchToggle(
        'Scrubs',
        semanticLabel: 'Scrubs under a finger',
        icon: CupertinoIcons.hand_draw_fill,
        value: _scrubs,
        onChanged: (on) => setState(() => _scrubs = on),
      ),
      BenchToggle(
        'Stories',
        semanticLabel: 'The stories turn by themselves',
        icon: CupertinoIcons.play_fill,
        value: _storyTimer.isRunning,
        onChanged: (on) => setState(
          on ? _storyTimer.resume : _storyTimer.pause,
        ),
      ),
    ],
    notes: const [
      BenchNote(
        'It scrubs',
        icon: CupertinoIcons.hand_draw_fill,
        'Tap beside the dots to step a page. Hold them and slide: the pages '
            'run with the finger.',
      ),
      BenchNote(
        'One page shows nothing',
        icon: CupertinoIcons.eye_slash_fill,
        'With a single page the control hides, unless hidesForSinglePage is '
            'off.',
      ),
    ],
    uses: [
      BenchUse(
        'Pages and dots in one',
        "GlassPageView puts the two together, as SwiftUI's page style does: "
            'the dots follow the pages and turn them.',
        child: _photo(
          GlassPageView(
            backgroundStyle: _background,
            semanticLabel: 'Wallpapers',
            children: [
              for (final wallpaper in Wallpaper.values.take(3))
                Image(image: wallpaper.image, fit: BoxFit.cover),
            ],
          ),
        ),
      ),
      BenchUse(
        'Stories down the side',
        'With direction down the dots stand on end. A GlassPageControlTimer '
            'fills them and turns the pages: start it with Stories.',
        child: _photo(
          Stack(
            fit: StackFit.expand,
            children: [
              PageView(
                controller: _stories,
                scrollDirection: Axis.vertical,
                onPageChanged: (page) => setState(() => _story = page),
                children: [
                  for (final wallpaper in Wallpaper.values.take(4))
                    Image(image: wallpaper.image, fit: BoxFit.cover),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: GlassPageControl(
                    count: 4,
                    page: _story,
                    direction: AxisDirection.down,
                    timer: _storyTimer,
                    backgroundStyle: _background,
                    onChanged: (page) => _turn(_stories, page),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
