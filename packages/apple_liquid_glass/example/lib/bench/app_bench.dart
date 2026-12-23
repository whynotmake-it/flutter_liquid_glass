// The app bench: one launch drives the gallery through a scripted journey
// with synthesized touches, the way a person uses it, and measures every
// step for BENCH_SCENE_S. Each step prints a `GLASS_BENCH <step> a..b` line
// and its frame timings, in the glass bench's format, so the same Mac side
// splits the phone's rail energy by step.
//
// With BENCH_CENSUS the steps run short and, instead of timing, the bench
// walks the layer tree after every frame and prints what each step asks the
// GPU for: layers by type and the renderer's offscreen images. Only the
// census listens to the composer's frame reports and wraps the app in a
// probe whose layer it walks: timed frames carry neither.
//
// With BENCH_WORK the bench listens to the frame reports too and prints, for
// each step, what its glass drew (`GLASS_WORK`, a row of the host's
// test/bench/glass_work.txt), so the phone's work is read beside its GPU
// time.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/app.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/bench/stand/bars_page.dart';
import 'package:apple_liquid_glass_example/bench/stand/feed_page.dart';
import 'package:apple_liquid_glass_example/bench/stand/rows_page.dart';
import 'package:apple_liquid_glass_example/bench/stand/sheet_source_page.dart';
import 'package:apple_liquid_glass_example/bench/stand/stand_home.dart';
import 'package:apple_liquid_glass_example/bench/stand/toolbar_search_page.dart';
import 'package:apple_liquid_glass_example/bench/stand/video_page.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/menu_page.dart';
import 'package:apple_liquid_glass_example/home.dart';
import 'package:apple_liquid_glass_example/scenes/lava_page.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

const _census = bool.fromEnvironment('BENCH_CENSUS');
const _measured = Duration(
  seconds: int.fromEnvironment(
    'BENCH_SCENE_S',
    defaultValue: _census ? 4 : 20,
  ),
);
const _settle = Duration(milliseconds: 2500);
const _only = String.fromEnvironment('BENCH_STEPS');
const _work = bool.fromEnvironment('BENCH_WORK');

// Every glass reads its backdrop live, for the whole run.
const _live = bool.fromEnvironment('BENCH_LIVE');

// A build with BENCH_RENDERER=flat prices glass against flat in the real
// gallery.
final _settings = GallerySettings(
  renderer: GalleryRenderer.values.byName(
    const String.fromEnvironment('BENCH_RENDERER', defaultValue: 'liquid'),
  ),
);

// The crowd: BENCH_CROWD glass buttons in a grid over every page, so builds
// with different counts price glass by count.
const _crowd = int.fromEnvironment('BENCH_CROWD');

// A spread crowd stands 4 to a row with wide gaps, so no glass lies in
// another's copy.
const _spread = bool.fromEnvironment('BENCH_CROWD_SPREAD');

// A grouped crowd sits in one GlassGroup: one glass layer that reads what
// lies behind it once.
const _grouped = bool.fromEnvironment('BENCH_CROWD_GROUPED');

class const _Crowd() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final crowd = Stack(
      children: [
        for (var i = 0; i < _crowd; i++)
          Positioned(
            left: _spread ? 16.0 + (i % 4) * 100 : 20.0 + (i % 5) * 76,
            top: _spread ? 120.0 + (i ~/ 4) * 130 : 150.0 + (i ~/ 5) * 80,
            child: GlassButton(
              onPressed: () {},
              semanticLabel: 'Crowd $i',
              child: const Icon(CupertinoIcons.heart),
            ),
          ),
      ],
    );
    return IgnorePointer(
      child: _grouped ? GlassGroup(child: crowd) : crowd,
    );
  }
}

final _clock = Stopwatch();

// The time the journey glides, stamps and windows by: the stopwatch's on
// the phone, a test's own clock on the host.
Duration Function() _elapsed = () => _clock.elapsed;

final _probe = GlobalKey();

/// The census's root: a repaint boundary whose layer holds every layer the
/// app paints.
class const _Probe({required super.child, super.key})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderProbe();
}

class _RenderProbe() extends RenderProxyBox {
  @override
  bool get isRepaintBoundary => true;

  ContainerLayer? get root => layer;
}

double _seconds() => _elapsed().inMicroseconds / 1e6;

void main() {
  _clock.start();
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(precacheLiquidGlass());
  final app = GalleryApp(settings: _settings, home: const StandHome());
  runApp(_census ? _Probe(key: _probe, child: app) : app);
  unawaited(_Journey().run());
}

class _Window(final String step, final double start) {
  this : wallStart = DateTime.now().millisecondsSinceEpoch / 1e3;

  final double wallStart;
  double end = 0;
  double wallEnd = 0;
  final raster = <double>[];
  final build = <double>[];
  int images = 0;
  int walked = 0;
  final layers = <String, int>{};
  final misses = <String, int>{};
  final work = BenchWork();
}

/// What the glass of one step drew, summed over its frames' reports.
@visibleForTesting
class BenchWork() {
  final _passes = <int>[];
  final _work = <LiquidGlassPassKind, LiquidGlassPassWork>{};

  /// Whether no frame was added.
  bool get isEmpty => _passes.isEmpty;

  /// Adds the frame [report] tells of.
  void add(LiquidGlassFrameReport report) {
    _passes.add(report.passes);
    for (final MapEntry(:key, :value) in report.work.entries) {
      _work[key] = (_work[key] ?? const LiquidGlassPassWork()) + value;
    }
  }

  /// [step]'s row of test/bench/glass_work.txt: its frames, its median passes
  /// and, by kind of pass, the thousands of pixels written and texels read a
  /// frame.
  String row(String step) {
    final passes = [..._passes]..sort();
    final line = StringBuffer(
      '${step.padRight(25)} frames ${passes.length.toString().padLeft(3)}'
      '  passes ${passes[passes.length ~/ 2].toString().padLeft(2)}',
    );
    String thousands(int sum) =>
        (sum / passes.length / 1000).round().toString();
    for (final kind in LiquidGlassPassKind.values) {
      final work = _work[kind];
      if (work == null || work.pixels == 0) continue;
      line.write('  ${kind.name} ${thousands(work.pixels)}k');
      if (work.reads > 0) line.write('/${thousands(work.reads)}k');
    }
    return '$line';
  }
}

/// The height of a navigation bar's row below the status bar.
const _barRow = 44.0;

Future<void> _toggleSwitch(_Journey j, bool Function() open) async {
  while (open()) {
    await j.tap(j.center(j.find<GlassSwitch>()));
    await j.wait(700);
  }
}

/// One step of the journey: [enter] brings the app to the screen, [act]
/// keeps using it until the window closes.
class const _Step(
  final String name, {
  final Future<void> Function(_Journey)? enter,
  final Future<void> Function(_Journey, bool Function() open)? act,
}) {}

final _steps = <_Step>[
  _Step('photos_still', enter: (j) => j.tapTab('Photos')),
  _Step('photos_scroll', act: (j, open) => j.scrolling(open)),
  // Scrolls at a speed that repeats run to run: a drag that eases in and
  // out leaves no fling, so every run draws the same frames.
  _Step(
    'photos_drag',
    act: (j, open) async {
      final x = j.screen.width * 0.5;
      final top = j.screen.height * 0.3;
      final bottom = j.screen.height * 0.75;
      while (open()) {
        await j.drag(Offset(x, bottom), Offset(x, top), 1500);
        await j.drag(Offset(x, top), Offset(x, bottom), 1500);
      }
    },
  ),
  _Step(
    'photo_zoom',
    act: (j, open) async {
      while (open()) {
        await j.tap(j.center(j.find<GlassZoomSource>(index: 4)));
        await j.wait(1400);
        await j.back();
        await j.wait(1400);
      }
    },
  ),
  _Step('controls_still', enter: (j) => j.tapTab('Controls')),
  _Step('controls_scroll', act: (j, open) => j.scrolling(open)),
  _Step(
    'controls_slider',
    enter: (j) => j.scrollTo<GlassSlider>(),
    act: (j, open) async {
      final slider = j.rect(j.find<GlassSlider>());
      while (open()) {
        await j.drag(
          slider.centerLeft + const Offset(24, 0),
          slider.centerRight - const Offset(24, 0),
          900,
        );
        await j.drag(
          slider.centerRight - const Offset(24, 0),
          slider.centerLeft + const Offset(24, 0),
          900,
        );
      }
    },
  ),
  // The page stands where each step puts it, not where the fling before left
  // it: under the navigation bar's band the switch's frames read through two
  // more copies. The switch clear of the band goes last, so the steps that
  // follow start from that page.
  _Step(
    'controls_switch_under_bar',
    enter: (j) => j.placeAt<GlassSwitch>(j.topInset + _barRow + 2),
    act: _toggleSwitch,
  ),
  _Step(
    'controls_switch',
    enter: (j) => j.placeAt<GlassSwitch>(300),
    act: _toggleSwitch,
  ),
  _Step(
    'tabbar_drag',
    act: (j, open) async {
      while (open()) {
        await j.drag(j.tabCenter('Liquid'), j.tabCenter('Photos'), 1100);
        await j.wait(500);
        await j.drag(j.tabCenter('Photos'), j.tabCenter('Controls'), 1100);
        await j.wait(500);
      }
    },
  ),
  _Step('present_still', enter: (j) => j.tapTab('Present')),
  _Step(
    'present_menu',
    act: (j, open) async {
      while (open()) {
        await j.tap(j.center(j.findLabel('More')));
        await j.wait(1200);
        await j.tap(Offset(j.screen.width - 12, j.screen.height * 0.45));
        await j.wait(1000);
      }
    },
  ),
  _Step(
    'present_sheet',
    enter: (j) => j.scrollToText('Sheet with detents'),
    act: (j, open) async {
      while (open()) {
        await j.tap(j.center(j.findText('Sheet with detents')));
        await j.wait(1500);
        await j.back();
        await j.wait(1200);
      }
    },
  ),
  _Step(
    'music_scroll',
    enter: (j) async {
      await j.scrollToText('Music app');
      await j.tap(j.center(j.findText('Music app')));
    },
    act: (j, open) => j.scrolling(open),
  ),
  _Step(
    'liquid_drift',
    enter: (j) async {
      await j.back();
      await j.wait(800);
      await j.tapTab('Liquid');
      await j.wait(6000);
    },
  ),
  _Step(
    'liquid_drag',
    act: (j, open) async {
      final drop = j.screen.center;
      while (open()) {
        await j.drag(drop, drop + const Offset(-90, 140), 700);
        await j.wait(1500);
      }
    },
  ),
  _Step('motion_still', enter: (j) => j.tapTab('Motion')),
  _Step('motion_scroll', act: (j, open) => j.scrolling(open)),
  // The island's steps draw over a drifting wallpaper, so the capsule at
  // rest draws a frame every vsync too and the two windows compare per
  // frame.
  _Step(
    'island_capsule_rest',
    enter: (j) async {
      await j.home();
      unawaited(
        j._root.push(
          GlassPageRoute<void>(builder: (context) => const _IslandStand()),
        ),
      );
      await j.wait(1500);
      await j.tap(j.islandTap);
      await j.wait(_islandInto.inMilliseconds);
    },
  ),
  // Each tap lands as the flight before it settles: out of the capsule first,
  // where the step before left the island.
  _Step(
    'island_capsule_flight',
    act: (j, open) async {
      for (var out = true; open(); out = !out) {
        await j.tap(j.islandTap);
        await j.wait((out ? _islandOut : _islandInto).inMilliseconds);
      }
    },
  ),
  // Below the large detent and short of the docking progress where the
  // glass gives way to the opaque fill: the sheet floats on glass while
  // its bottom corners follow the finger.
  _Step(
    'sheet_float_drag',
    enter: (j) async {
      await j.home();
      await j.tapTab('Present');
      await j.scrollToText('Sheet with detents');
      await j.tap(j.center(j.findText('Sheet with detents')));
      await j.wait(1500);
    },
    act: (j, open) async {
      final from = j.center(j.findText('Places'));
      final up = j.screen.height;
      await j.hold(from, [
        from.translate(0, -up * 0.15),
        from.translate(0, -up * 0.04),
      ], open);
    },
  ),
  _Step(
    'sheet_scroll_band',
    enter: (j) async {
      await j.home();
      await j.listSheet(band: true);
    },
    act: (j, open) => j.sheetScrolling(open),
  ),
  _Step(
    'sheet_scroll_plain',
    enter: (j) async {
      await j.home();
      await j.listSheet(band: false);
    },
    act: (j, open) => j.sheetScrolling(open),
  ),
  // The plain step with an app's own rows, each filling through a vibrant
  // fill of its own, in place of a list section's card.
  _Step(
    'sheet_scroll_own_rows',
    enter: (j) async {
      await j.home();
      await j.listSheet(band: false, ownRows: true);
    },
    act: (j, open) => j.sheetScrolling(open),
  ),
  // A list sheet held by its bar and moved down and up, its rows a list
  // section's, then an app's own as above.
  for (final ownRows in [false, true])
    _Step(
      ownRows ? 'sheet_hold_own_rows' : 'sheet_hold_section',
      enter: (j) async {
        await j.home();
        await j.listSheet(band: false, ownRows: ownRows);
      },
      act: (j, open) async {
        final sheet = j.rect(j.find<_ListSheet>());
        final from = Offset(sheet.center.dx, sheet.top + 24);
        final down = j.screen.height;
        await j.hold(from, [
          from.translate(0, down * 0.12),
          from.translate(0, down * 0.02),
        ], open);
      },
    ),
  _Step(
    'page_card_swipe',
    enter: (j) async {
      await j.home();
      await j.scrollToText('Music app');
      await j.tap(j.center(j.findText('Music app')));
      await j.wait(1500);
    },
    act: (j, open) => j.holdPage(open),
  ),
  // Glass over glass on both the page that slides and the one under it.
  _Step(
    'glass_page_swipe',
    enter: (j) async {
      await j.stand(const MenuPage());
      await j.push(const MenuPage());
    },
    act: (j, open) => j.holdPage(open),
  ),
  _Step(
    'bar_push_pop',
    enter: (j) => j.stand(const BarsPage()),
    act: (j, open) async {
      while (open()) {
        await j.tap(j.center(j.findText('Letter')));
        await j.wait(1400);
        j.findText('Dear reader,');
        await j.back();
        await j.wait(1400);
        j.findText('Letter');
      }
    },
  ),
  // The bars hide as the library hides them, under a pushed page that has
  // none, and show again as it pops.
  _Step(
    'bar_hide',
    enter: (j) => j.stand(const BarsPage()),
    act: (j, open) async {
      while (open()) {
        await j.tap(j.center(j.findText('Photo')));
        await j.wait(1400);
        j.find<BarsPhotoPage>();
        await j.back();
        await j.wait(1400);
        j.findText('Photo');
      }
    },
  ),
  // A tap on the field asks for the platform's keyboard, which on Android
  // comes unannounced; closing the search lets the field go and the
  // keyboard down.
  _Step(
    'toolbar_search_focus',
    enter: (j) => j.stand(const ToolbarSearchPage()),
    act: (j, open) async {
      while (open()) {
        final field = j.find<GlassSearchField>();
        await j.tap(j.center(field));
        await j.wait(1500);
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused?.findAncestorWidgetOfExactType<GlassSearchField>() ==
            null) {
          throw StateError('app bench: the search field took no focus');
        }
        if ((field.widget as GlassSearchField).controller
            case final GlassSearchController search) {
          search.closeView();
        } else {
          throw StateError('app bench: the search field has no search');
        }
        await j.wait(1500);
      }
    },
  ),
  _Step(
    'bars_scroll_under',
    enter: (j) => j.stand(const BarsPage()),
    act: (j, open) => j.scrolling(open),
  ),
  _Step(
    'sheet_liquid_zoom',
    enter: (j) => j.stand(const SheetSourcePage()),
    act: (j, open) async {
      while (open()) {
        await j.tap(j.center(j.findLabel('Watering')));
        await j.wait(1500);
        j.findText('Fern');
        await j.back();
        await j.wait(1400);
        j.findLabel('Watering');
      }
    },
  ),
  // A component's page as the gallery shows it: the component on its ground,
  // over a glass sheet of its parameters that never leaves. The slider drags
  // once more with the sheet down to its bar, so the pair prices the sheet.
  _Step('component_still', enter: (j) => j.openComponent('Slider')),
  _Step('component_slider', act: (j, open) => j.holdSlider(open)),
  _Step(
    'component_slider_low',
    enter: (j) async {
      await j.dragPanel(j.screen.height - 20);
    },
    act: (j, open) => j.holdSlider(open),
  ),
  _Step(
    'component_panel',
    enter: (j) async {
      await j.dragPanel(j.topInset);
      (j.panel.widget as CustomScrollView).controller!.jumpTo(160);
    },
    act: (j, open) async {
      final panel = j.rect(j.panel);
      final low = Offset(panel.center.dx, panel.top + panel.height * 0.75);
      await j.hold(low, [low.translate(0, -160), low], open);
    },
  ),
  // The deepest glass the gallery stacks: a menu over a photo in the sheet,
  // which lies over another photo, while a finger slides along its rows.
  _Step(
    'component_menu',
    enter: (j) async {
      await j.openComponent('Menu');
      await j.dragPanel(j.topInset);
      await j.scrollToText('Options');
      await j.tap(j.center(j.findText('Options')));
      await j.wait(1500);
    },
    act: (j, open) async {
      final first = j.center(j.findText('New plant'));
      await j.hold(first, [j.center(j.findText('Show more')), first], open);
    },
  ),
  _Step(
    'spinners_still',
    enter: (j) => j.openComponent('Activity indicator'),
  ),
  _Step('lava_still', enter: (j) => j.stand(const LavaPage())),
  _Step(
    'rows_scroll',
    enter: (j) => j.stand(const RowsPage()),
    act: (j, open) => j.scrolling(open),
  ),
  _Step('video_still', enter: (j) => j.stand(const VideoPage())),
  _Step(
    'feed_scroll',
    enter: (j) => j.stand(const FeedPage()),
    act: (j, open) => j.scrolling(open),
  ),
];

/// The names of the bench's steps, in the order the journey runs them.
@visibleForTesting
Iterable<String> get debugAppBenchSteps => _steps.map((step) => step.name);

/// Runs the step named [name] on the app on screen as the journey runs it,
/// its act for as long as [open] says, with no window measured; its fingers
/// glide by [elapsed] where given, a test's clock, so a run on the host
/// draws the same frames every time.
@visibleForTesting
Future<void> debugRunAppBenchStep(
  String name, {
  required bool Function() open,
  Duration Function()? elapsed,
}) async {
  _clock.start();
  _elapsed = elapsed ?? () => _clock.elapsed;
  final journey = _Journey().._attach();
  final step = _steps.firstWhere(
    (step) => step.name == name,
    orElse: () => throw StateError('app bench: no step $name'),
  );
  await step.enter?.call(journey);
  await journey.wait(_settle.inMilliseconds);
  await step.act?.call(journey, open);
}

// How long the island flies into the capsule and out of it: the frames
// each flight draws on the host, 47 and 60 at 16 ms.
const _islandInto = Duration(milliseconds: 750);
const _islandOut = Duration(milliseconds: 950);

/// A page whose island flies into its navigation bar's capsule on a tap
/// anywhere on the page and back out of it on the next.
class const _IslandStand() extends StatefulWidget {
  @override
  State<_IslandStand> createState() => _IslandStandState();
}

class _IslandStandState() extends State<_IslandStand> {
  var _inBar = false;

  void _toggle() => setState(() => _inBar = !_inBar);

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Notes'),
      trailing: [
        if (_inBar)
          GlassBarItem(
            key: const ValueKey(#compose),
            icon: const Icon(CupertinoIcons.square_pencil),
            semanticLabel: 'Compose',
            onPressed: _toggle,
          ),
      ],
    ),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DriftingWallpaper(wallpaper: Wallpaper.dunes),
          if (!_inBar)
            Positioned(
              left: 40,
              top: 300,
              width: 120,
              height: 60,
              child: Builder(
                builder: (context) => GlassIsland(
                  id: #compose,
                  namespace: GlassNavigationBar.maybeNamespaceOf(context),
                  child: const Center(
                    child: Icon(CupertinoIcons.square_pencil),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A floating sheet's page: a navigation bar over a list whose top band,
/// with [band], fades the rows scrolled under the bar through the content's
/// mask. The bottom band never shows, so the pair of steps prices one band.
///
/// With [ownRows] the rows are an app's own, each filling through a
/// [GlassVibrantFill] of its own, where a [GlassListSection]'s card fills
/// all its rows through one.
class const _ListSheet({
  required final bool band,
  final bool ownRows = false,
}) extends StatelessWidget {
  static const _colors = [
    GlassColors.systemBlue,
    GlassColors.systemOrange,
    GlassColors.systemGreen,
    GlassColors.systemRed,
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(
      automaticallyImplyLeading: false,
      title: Text('Library'),
    ),
    child: GlassContentScroll(
      edgeEffects: GlassScrollEdgeEffects(
        top: band
            ? GlassScrollEdgeEffect.automatic
            : GlassScrollEdgeEffect.hidden,
        bottom: GlassScrollEdgeEffect.hidden,
      ),
      child: ListView(
        controller: GlassSheet.scrollControllerOf(context),
        children: [
          if (ownRows)
            for (var i = 0; i < 48; i++)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 1),
                child: GlassVibrantFill(
                  color: GlassDynamicColor.resolve(
                    GlassColors.secondarySystemGroupedBackground,
                    context,
                  ),
                  vibrancy: const GlassVibrancy(light: -15.3, dark: 15.3),
                  child: SizedBox(
                    height: 56,
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        SettingsIcon(
                          icon: CupertinoIcons.music_note_2,
                          color: _colors[i % _colors.length],
                        ),
                        const SizedBox(width: 12),
                        Text('Track $i'),
                      ],
                    ),
                  ),
                ),
              )
          else
            GlassListSection(
              children: [
                for (var i = 0; i < 48; i++)
                  GlassListRow(
                    leading: SettingsIcon(
                      icon: CupertinoIcons.music_note_2,
                      color: _colors[i % _colors.length],
                    ),
                    title: Text('Track $i'),
                    subtitle: const Text('Album'),
                    onPressed: () {},
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}

class _Journey() {
  final _windows = <_Window>[];
  _Window? _open;
  var _pointer = 1;
  late final Rect screen;

  /// The status bar's height, where a navigation bar's row begins.
  late final double topInset;
  late final NavigatorState _root;

  Future<void> run() async {
    if (_live) debugLiquidGlassReadsCopies = false;
    SchedulerBinding.instance.addTimingsCallback(_timings);
    if (_census) {
      LiquidGlassFrameReports.addListener(_reported);
      SchedulerBinding.instance.addPersistentFrameCallback(_frame);
    }
    if (_work) LiquidGlassFrameReports.addListener(_worked);
    await wait(4000);
    _attach();
    _root.overlay!.insert(OverlayEntry(builder: (_) => const _Crowd()));
    final only = _only.isEmpty ? null : _only.split(',').toSet();
    for (final step in _steps) {
      try {
        await _take(step, only);
      } on Object catch (error) {
        _open = null;
        debugPrint('APP_BENCH_SKIP ${step.name}: $error');
      }
    }
    _report();
    debugPrint('GLASS_BENCH done');
  }

  void _attach() {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView!;
    screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
    topInset = view.padding.top / view.devicePixelRatio;
    _root = _elements()
        .whereType<StatefulElement>()
        .map((e) => e.state)
        .whereType<NavigatorState>()
        .first;
  }

  Future<void> _take(_Step step, Set<String>? only) async {
    await step.enter?.call(this);
    await wait(_settle.inMilliseconds);
    if (only != null && !only.contains(step.name)) {
      await step.act?.call(this, () => false);
      return;
    }
    final window = _Window(step.name, _seconds());
    debugPrint('APP_BENCH_START ${step.name}');
    _open = window;
    final end = window.start + _measured.inMicroseconds / 1e6;
    bool open() => _seconds() < end;
    if (step.act case final act?) {
      await act(this, open);
    }
    while (open()) {
      await wait(100);
    }
    _open = null;
    window.end = _seconds();
    window.wallEnd = DateTime.now().millisecondsSinceEpoch / 1e3;
    _windows.add(window);
    debugPrint('GLASS_BENCH ${step.name} ${window.start}..${window.end}');
  }

  void _reported(LiquidGlassFrameReport report) {
    final open = _open;
    if (open == null) return;
    open.images += report.imagesDrawn;
    open.misses.update('composer frames', (n) => n + 1, ifAbsent: () => 1);
    open.misses.update(
      'composer reads',
      (n) => n + report.reads.length,
      ifAbsent: () => report.reads.length,
    );
  }

  void _worked(LiquidGlassFrameReport report) => _open?.work.add(report);

  void _timings(List<FrameTiming> timings) {
    final open = _open;
    if (open == null || _census) return;
    for (final t in timings) {
      open.raster.add(t.rasterDuration.inMicroseconds / 1e3);
      open.build.add(t.buildDuration.inMicroseconds / 1e3);
    }
  }

  void _frame(Duration _) {
    final open = _open;
    if (open == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_open != open) return;
      open.walked++;
      final probe = _probe.currentContext?.findRenderObject();
      if (probe is _RenderProbe) _walk(probe.root, open.layers);
    });
  }

  static void _walk(Layer? layer, Map<String, int> counts) {
    if (layer == null) return;
    final name = switch (layer) {
      OpacityLayer(:final alpha?) when alpha == 255 => null,
      OffsetLayer() when layer.runtimeType == OffsetLayer => null,
      ClipRectLayer(clipBehavior: Clip.hardEdge) => null,
      PictureLayer() => 'PictureLayer',
      _ => '${layer.runtimeType}',
    };
    if (name != null) counts[name] = (counts[name] ?? 0) + 1;
    if (name == 'BackdropFilterLayer') {
      final chain = <String>[];
      for (
        var up = layer.parent;
        up != null && chain.length < 7;
        up = up.parent
      ) {
        chain.add('${up.runtimeType}');
      }
      final key = '$name < ${chain.join(' < ')}';
      counts[key] = (counts[key] ?? 0) + 1;
    }
    if (layer is ContainerLayer) {
      for (
        var child = layer.firstChild;
        child != null;
        child = child.nextSibling
      ) {
        _walk(child, counts);
      }
    }
  }

  void _report() {
    double pct(List<double> v, double p) {
      if (v.isEmpty) return 0;
      final s = [...v];
      s.sort();
      return s[math.min(s.length - 1, (s.length * p).floor())];
    }

    final budget =
        1000 /
        WidgetsBinding
            .instance
            .platformDispatcher
            .implicitView!
            .display
            .refreshRate;
    final lines = <Map<String, Object?>>[];
    for (final w in _windows) {
      final seconds = w.end - w.start;
      final line = {
        'scene': w.step,
        'start': w.start,
        'end': w.end,
        'wall_start': w.wallStart,
        'wall_end': w.wallEnd,
        'frames': w.raster.length,
        'raster_p50': pct(w.raster, 0.5),
        'raster_p90': pct(w.raster, 0.9),
        'raster_max': pct(w.raster, 1),
        'raster_late': w.raster.where((ms) => ms > budget).length,
        'build_p50': pct(w.build, 0.5),
        if (_census) 'images_per_s': w.images / seconds,
      };
      lines.add(line);
      debugPrint('GLASS_BENCH_WINDOW ${jsonEncode(line)}', wrapWidth: 1 << 20);
      if (!w.work.isEmpty) {
        debugPrint('GLASS_WORK ${w.work.row(w.step)}', wrapWidth: 1 << 20);
      }
      if (_census && w.walked > 0) {
        final per = {
          for (final MapEntry(:key, :value) in w.layers.entries)
            key: (value / w.walked).toStringAsFixed(1),
        };
        debugPrint(
          'APP_CENSUS ${w.step} frames=${w.walked} '
          'images/frame=${(w.images / w.walked).toStringAsFixed(2)} '
          'misses=${jsonEncode(w.misses)} '
          '${jsonEncode(per)}',
          wrapWidth: 1 << 20,
        );
      }
    }
    // The iPhone's bench reads the windows from a file: its log is not at hand.
    final dir = Directory('${Directory.systemTemp.path}/glass_bench');
    dir.createSync();
    File(
      '${dir.path}/report.json',
    ).writeAsStringSync(jsonEncode({'windows': lines}));
    final anchor = _windows.first;
    final first = {
      'scene': anchor.step,
      'start': anchor.start,
      'end': anchor.end,
      'wall_start': anchor.wallStart,
    };
    debugPrint(
      'GLASS_BENCH_REPORT ${jsonEncode({
        'windows': [first],
      })}',
      wrapWidth: 1 << 20,
    );
  }

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  Iterable<Element> _elements() sync* {
    final stack = <Element>[WidgetsBinding.instance.rootElement!];
    while (stack.isNotEmpty) {
      final element = stack.removeLast();
      yield element;
      final children = <Element>[];
      element.visitChildren(children.add);
      stack.addAll(children.reversed);
    }
  }

  bool _onScreen(Element element) {
    final box = element.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (!rect.overlaps(screen.deflate(1))) return false;
    final own = <RenderObject>{};
    void collect(Element e) {
      if (e.renderObject case final RenderObject node) own.add(node);
      e.visitChildren(collect);
    }

    collect(element);
    return _hits(rect.center).any((entry) => own.contains(entry.target));
  }

  Iterable<HitTestEntry> _hits(Offset at) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      at,
      WidgetsBinding.instance.platformDispatcher.implicitView!.viewId,
    );
    return result.path;
  }

  Element _first(bool Function(Widget) test, String what, int index) {
    final found = _elements()
        .where((e) => test(e.widget) && _onScreen(e))
        .toList();
    if (found.length <= index) {
      final all = [
        for (final e in _elements().where((e) => test(e.widget)))
          if (e.findRenderObject() case final RenderBox box when box.hasSize)
            _describe(box),
      ];
      throw StateError('app bench: no $what on screen (off screen: $all)');
    }
    return found[index];
  }

  String _describe(RenderBox box) {
    final r = box.localToGlobal(Offset.zero) & box.size;
    final path = _hits(r.center)
        .take(40)
        .map((e) => e.target.runtimeType)
        .join(" < ");
    return 'routes ${_routes()} ${r.left.round()},${r.top.round()} '
        '${r.width.round()}x${r.height.round()} hits $path';
  }

  List<String> _routes() => [
    for (final e in _elements())
      if (e is StatefulElement && e.state is NavigatorState)
        _top(e.state as NavigatorState),
  ];

  String _top(NavigatorState navigator) {
    Route<Object?>? top;
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    return '${top.runtimeType}';
  }

  Element find<T extends Widget>({int index = 0}) =>
      _first((w) => w is T, '$T', index);

  Element findText(String text) =>
      _first((w) => w is Text && w.data == text, 'text "$text"', 0);

  Element findLabel(String label) => _first(
    (w) => switch (w) {
      Semantics(:final properties) => properties.label == label,
      GlassButton(:final semanticLabel) => semanticLabel == label,
      _ => false,
    },
    'label "$label"',
    0,
  );

  Rect rect(Element element) {
    final box = element.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Offset center(Element element) => rect(element).center;

  Offset tabCenter(String label) {
    final tabs = _elements()
        .where((e) => e.widget is Text && (e.widget as Text).data == label)
        .map(rect)
        .where((r) => r.center.dy > screen.height * 0.8)
        .toList();
    if (tabs.isEmpty) throw StateError('app bench: no tab "$label"');
    return tabs.last.center;
  }

  Future<void> tapTab(String label) async {
    await tap(tabCenter(label));
    await wait(900);
  }

  /// Pops what lies on top: a page, photo or sheet presented over the tabs
  /// first, then a page pushed inside a tab.
  Future<void> back() async {
    final navigators = _elements()
        .whereType<StatefulElement>()
        .map((e) => e.state)
        .whereType<NavigatorState>();
    final top = _root.canPop()
        ? _root
        : navigators.lastWhere((n) => n.canPop(), orElse: () => _root);
    await top.maybePop();
  }

  void _send(PointerEvent event) =>
      GestureBinding.instance.handlePointerEvent(event);

  Duration get _now => _elapsed();

  static const _sample = 8;

  Future<void> tap(Offset at) async {
    final pointer = _pointer++;
    _send(PointerDownEvent(pointer: pointer, position: at, timeStamp: _now));
    await wait(60);
    _send(PointerUpEvent(pointer: pointer, position: at, timeStamp: _now));
    await wait(16);
  }

  Future<void> drag(Offset from, Offset to, int ms) =>
      _move(from, to, ms, Curves.easeInOut);

  Future<void> fling(Offset from, Offset to, int ms) =>
      _move(from, to, ms, Curves.linear);

  Future<void> _move(Offset from, Offset to, int ms, Curve curve) async {
    final pointer = _pointer++;
    _send(PointerDownEvent(pointer: pointer, position: from, timeStamp: _now));
    await _glide(pointer, from, to, ms, curve);
    _send(PointerUpEvent(pointer: pointer, position: to, timeStamp: _now));
  }

  /// Holds one finger down at [down] and carries it through [legs] and
  /// round again, each leg over [ms], until [open] says the window closed;
  /// it lifts back at [down], still, so what it held settles where it was.
  Future<void> hold(
    Offset down,
    List<Offset> legs,
    bool Function() open, {
    int ms = 900,
  }) async {
    if (!open()) return;
    final pointer = _pointer++;
    var at = down;
    _send(PointerDownEvent(pointer: pointer, position: down, timeStamp: _now));
    try {
      for (var leg = 0; leg == 0 || open(); leg++) {
        final to = legs[leg % legs.length];
        await _glide(pointer, at, to, ms, Curves.easeInOut);
        at = to;
      }
      await _glide(pointer, at, down, ms, Curves.easeInOut);
      at = down;
    } finally {
      _send(PointerUpEvent(pointer: pointer, position: at, timeStamp: _now));
    }
  }

  // A sample of the finger every [_sample] ms of the glide, whatever the
  // frames: a fling coasts as far as its samples say, so a step scrolls as
  // far on a phone that drops frames as on one that does not.
  Future<void> _glide(
    int pointer,
    Offset from,
    Offset to,
    int ms,
    Curve curve,
  ) async {
    final start = _now;
    final samples = (ms / _sample).ceil();
    var last = from;
    var sent = 0;
    while (sent < samples) {
      await SchedulerBinding.instance.endOfFrame;
      final due = math.min(
        samples,
        (_now - start).inMicroseconds ~/ (_sample * 1000),
      );
      while (sent < due) {
        sent++;
        final t = math.min<double>(1, sent * _sample / ms);
        final at = Offset.lerp(from, to, curve.transform(t))!;
        _send(
          PointerMoveEvent(
            pointer: pointer,
            position: at,
            delta: at - last,
            timeStamp: start + Duration(microseconds: (t * ms * 1000).round()),
          ),
        );
        last = at;
      }
    }
  }

  /// Flings the page up and back down, with a pause to let it coast, until
  /// [open] says the window closed.
  Future<void> scrolling(bool Function() open) async {
    final x = screen.width * 0.5;
    final top = screen.height * 0.35;
    final bottom = screen.height * 0.7;
    while (open()) {
      await fling(Offset(x, bottom), Offset(x, top), 180);
      await wait(1300);
      await fling(Offset(x, top), Offset(x, bottom), 180);
      await wait(1300);
    }
  }

  /// Takes the app back to its tabs, whatever a step before left over them.
  Future<void> home() async {
    _root.popUntil((route) => route.isFirst);
    await wait(1200);
  }

  /// Takes the app back to its tabs, on Present at every commit a pair
  /// compares, and pushes [page] over them.
  Future<void> stand(Widget page) async {
    await home();
    await tapTab('Present');
    await push(page);
  }

  /// Pushes [page] over whatever shows.
  Future<void> push(Widget page) async {
    unawaited(_root.push(GlassPageRoute<void>(builder: (context) => page)));
    await wait(1500);
  }

  /// Drags the page on top by its edge most of the way off and back, until
  /// [open] says the window closed.
  Future<void> holdPage(bool Function() open) async {
    final y = screen.height * 0.5;
    await hold(Offset(6, y), [
      Offset(screen.width * 0.6, y),
      Offset(screen.width * 0.15, y),
    ], open);
  }

  /// Opens the gallery over the app and in it the page of the component its
  /// catalog lists as [title].
  Future<void> openComponent(String title) async {
    await stand(const GalleryHome());
    await scrollToText(title);
    await tap(center(findText(title)));
    await wait(1500);
    find<BenchPage>();
  }

  /// The parameters on a component's page, as tall as the sheet they fill.
  Element get panel =>
      _elements().lastWhere((e) => e.widget.key == BenchPage.panelKey);

  /// Drags the sheet of a component's page by its top edge to [y] and lets it
  /// rest at the detent it lands on.
  Future<void> dragPanel(double y) async {
    final from = rect(panel).topCenter.translate(0, 10);
    await drag(from, Offset(from.dx, y), 600);
    await wait(1200);
  }

  /// Holds the thumb of the slider on a component's page and carries it along
  /// the track, until [open] says the window closed.
  Future<void> holdSlider(bool Function() open) async {
    final element = find<GlassSlider>();
    final slider = element.widget as GlassSlider;
    final track = rect(element);
    Offset at(double part) =>
        Offset(track.left + track.width * part, track.center.dy);
    await hold(at(slider.value), [at(0.9), at(0.15)], open);
    if (find<GlassSlider>().widget case GlassSlider(:final value)
        when (value - slider.value).abs() > 0.1) {
      throw StateError('app bench: the slider came back to $value');
    }
  }

  /// Where a tap on the island's page sends the island into the capsule or
  /// back: clear of both.
  Offset get islandTap => Offset(screen.width * 0.5, screen.height * 0.7);

  /// Opens a floating sheet of [_ListSheet] over the tabs and scrolls its
  /// list a way down, so rows lie under its bar.
  Future<void> listSheet({required bool band, bool ownRows = false}) async {
    unawaited(
      showGlassSheet<void>(
        context: _root.overlay!.context,
        detents: const [GlassSheetDetent.medium],
        scrollingExpandsSheet: false,
        builder: (context) => _ListSheet(band: band, ownRows: ownRows),
      ),
    );
    await wait(1500);
    Scrollable.of(findText('Track 3')).position.jumpTo(320);
    await wait(500);
  }

  /// Drags the sheet's list up and back down, eased so it never coasts to
  /// its top, until [open] says the window closed.
  Future<void> sheetScrolling(bool Function() open) async {
    final sheet = rect(find<_ListSheet>());
    final x = sheet.center.dx;
    final top = sheet.top + sheet.height * 0.35;
    final bottom = sheet.top + sheet.height * 0.75;
    while (open()) {
      await drag(Offset(x, bottom), Offset(x, top), 900);
      await drag(Offset(x, top), Offset(x, bottom), 900);
    }
  }

  Future<void> scrollTo<T extends Widget>() =>
      _scrollUntil((w) => w is T, '$T');

  Future<void> scrollToText(String text) =>
      _scrollUntil((w) => w is Text && w.data == text, '"$text"');

  /// Brings the first [T] on screen, then jumps its page so its top stands
  /// at [y]: the same scene in every launch.
  Future<void> placeAt<T extends Widget>(double y) async {
    await scrollTo<T>();
    final position = _page().position;
    position.jumpTo(
      (position.pixels + rect(find<T>()).top - y).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
    await wait(500);
    final top = rect(find<T>()).top;
    if ((top - y).abs() > 1) {
      throw StateError('app bench: $T stands at $top, not $y');
    }
  }

  /// Moves the page's own scroll position, not a finger: getting to a
  /// control is not what a step measures. It looks from the top of the
  /// page down, wherever the step before left it.
  Future<void> _scrollUntil(bool Function(Widget) test, String what) async {
    final from = _page().position;
    from.jumpTo(from.minScrollExtent);
    await wait(300);
    for (var i = 0; i < 30; i++) {
      final found = _elements().where((e) => test(e.widget)).where((e) {
        final box = e.findRenderObject();
        return box is RenderBox && box.attached && box.hasSize;
      });
      for (final element in found) {
        if (_onScreen(element) && rect(element).bottom < screen.height * 0.75) {
          return;
        }
      }
      if (found.isNotEmpty) {
        await Scrollable.ensureVisible(
          found.first,
          alignment: 0.4,
          duration: const Duration(milliseconds: 300),
        );
        await wait(500);
        if (_onScreen(found.first)) return;
      }
      final position = _page().position;
      await position.animateTo(
        math.min(
          position.maxScrollExtent,
          position.pixels + screen.height * 0.4,
        ),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      await wait(300);
    }
    throw StateError('app bench: no $what after scrolling');
  }

  ScrollableState _page() {
    final pages = _elements()
        .whereType<StatefulElement>()
        .map((e) => e.state)
        .whereType<ScrollableState>()
        .where(
          (s) =>
              s.position.axis == Axis.vertical &&
              _onScreen(s.context as Element),
        )
        .toList();
    if (pages.isEmpty) throw StateError('app bench: no page scrolls');
    pages.sort(
      (a, b) => rect(b.context as Element).height.compareTo(
        rect(a.context as Element).height,
      ),
    );
    return pages.first;
  }
}
