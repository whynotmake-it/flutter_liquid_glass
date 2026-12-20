import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassPageScrollPhysics` on the bench, beside Flutter's own paging.
class const PageViewPage({super.key}) extends StatefulWidget {
  @override
  State<PageViewPage> createState() => _PageViewPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassPageScrollPhysics on a PageView.'),
}

class _PageViewPageState() extends State<PageViewPage> {
  static const _photos = [
    Wallpaper.coast,
    Wallpaper.bloom,
    Wallpaper.alpine,
    Wallpaper.city,
  ];

  final _pages = PageController(viewportFraction: 0.92);
  var _page = 0;
  var _uikit = true;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _turnTo(int page) => _pages.animateToPage(
    page,
    duration: GlassPageScrollPhysics.turnFromCodeDuration,
    curve: GlassPageScrollPhysics.turnFromCodeCurve,
  );

  Widget _build(BuildContext context, _Level level) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 190,
        child: PageView(
          controller: _pages,
          pageSnapping: !_uikit,
          physics: _uikit ? const GlassPageScrollPhysics() : null,
          onPageChanged: (page) => setState(() => _page = page),
          children: [
            for (final photo in _photos)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ClipRSuperellipse(
                  borderRadius: const BorderRadius.all(Radius.circular(28)),
                  child: Image(image: photo.image, fit: BoxFit.cover),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      GlassPageControl(
        count: _photos.length,
        page: _page,
        style: GlassPageControl.styleFrom(
          pageIndicatorColor: GlassDynamicColor.resolve(
            GlassColors.tertiaryLabel,
            context,
          ),
          currentPageIndicatorColor: GlassDynamicColor.resolve(
            GlassColors.label,
            context,
          ),
        ),
        onChanged: _turnTo,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassPageScrollPhysics',
    summary:
        "iOS's paging for a PageView. Turn the pages with each and feel the "
        'difference.',
    stageHeight: 250,
    levels: _Level.values,
    builder: _build,
    onReset: () => setState(() => _uikit = true),
    knobs: [
      BenchChoice<bool>(
        'Paging',
        value: _uikit,
        options: const {true: "UIKit's", false: "Flutter's"},
        onChanged: (uikit) => setState(() => _uikit = uikit),
      ),
    ],
    notes: [
      const BenchNote(
        'A flick is enough',
        icon: CupertinoIcons.hand_draw_fill,
        'A release faster than 300 points a second turns the page, however '
            'short the drag was.',
      ),
      BenchNote(
        'It always settles alike',
        icon: CupertinoIcons.waveform_path,
        'Every settle takes the same 0.35 s spring. A page turned from code '
            'has a duration and a curve of its own.',
        action: 'Turn a page',
        onAction: () => _turnTo((_page + 1) % _photos.length),
      ),
    ],
  );
}
