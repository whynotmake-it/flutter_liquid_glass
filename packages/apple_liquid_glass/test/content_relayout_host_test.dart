// Run with `flutter test --enable-impeller --enable-flutter-gpu`: without
// Impeller there is no glass to read.
//
// A setState in content a host lays out under a LayoutBuilder relays the
// builder out, which repaints up to the nearest repaint boundary: what the
// host paints itself there must lie outside that boundary, or each tap in
// the content re-records it and every read over it is bought again.

import 'dart:ui' show Picture;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart'
    show
        LiquidGlass,
        LiquidGlassColorModel,
        LiquidGlassLayer,
        LiquidGlassSettings,
        LiquidRoundedSuperellipse;

import 'support/capturing_view.dart';
import 'support/glass_reads.dart';

const _size = Size(402, 874);
const _dpr = 2.0;
const _farGlass = Rect.fromLTWH(250, 690, 120, 60);

final _content = GlobalKey(debugLabel: 'content');
final _navigator = GlobalKey<NavigatorState>();

class const _Toggle() extends StatefulWidget {
  @override
  State<_Toggle> createState() => _ToggleState();
}

class _ToggleState() extends State<_Toggle> {
  bool _on = false;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: _content,
    child: SizedBox(
      height: 220,
      child: Center(
        child: GlassSwitch(
          value: _on,
          onChanged: (value) => setState(() => _on = value),
        ),
      ),
    ),
  );
}

Widget _page() => const Align(
  alignment: Alignment.topCenter,
  child: Padding(padding: EdgeInsets.only(top: 140), child: _Toggle()),
);

Widget _bar(String title) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(title: Text(title)),
  child: _page(),
);

typedef _Host = ({Widget home, void Function(BuildContext context)? open});

final _hosts = <String, _Host>{
  'tab scaffold': (
    home: GlassTabScaffold(
      tabs: [
        for (final name in ['One', 'Two'])
          GlassTab(
            id: name,
            icon: const SizedBox.square(dimension: 24),
            label: Text(name),
            builder: (context) =>
                name == 'One' ? _page() : const SizedBox.expand(),
          ),
      ],
    ),
    open: null,
  ),
  'navigation page': (home: _bar('Page'), open: null),
  'pushed page': (
    home: const GlassPageScaffold(child: SizedBox.expand()),
    open: (context) => _navigator.currentState!.push(
      GlassPageRoute<void>(builder: (context) => _bar('Pushed')),
    ),
  ),
  'sheet': (
    home: const GlassPageScaffold(child: SizedBox.expand()),
    open: (context) => showGlassSheet<void>(
      context: context,
      builder: (context) => _page(),
    ),
  ),
  'split view': (
    home: GlassSplitView(
      mode: GlassSplitViewMode.beside,
      primary: const GlassPageScaffold(child: SizedBox.expand()),
      secondary: _bar('Detail'),
    ),
    open: null,
  ),
  'page view': (
    home: GlassPageView(
      pageSpacing: 8,
      children: [_page(), const SizedBox.expand()],
    ),
    open: null,
  ),
  'islands': (
    home: const Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.only(top: 140),
        child: GlassContainer(
          child: GlassIsland(
            child: SizedBox(width: 300, child: _Toggle()),
          ),
        ),
      ),
    ),
    open: null,
  ),
};

Widget _app(_Host host) => WidgetsApp(
  navigatorKey: _navigator,
  color: const Color(0xFFFFFFFF),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  home: host.home,
  builder: (context, child) => GlassScope(
    renderer: const LiquidGlassRenderer(),
    child: Stack(
      children: [
        Positioned.fill(child: child!),
        Positioned.fromRect(
          rect: _farGlass,
          child: const LiquidGlassLayer(
            settings: LiquidGlassSettings.custom(
              colorModel: LiquidGlassColorModel.ios27Regular(),
            ),
            child: LiquidGlass(
              shape: LiquidRoundedSuperellipse(radius: 20),
              child: SizedBox.expand(),
            ),
          ),
        ),
      ],
    ),
  ),
);

void main() {
  setUp(() {
    final copies = debugLiquidGlassReadsCopies;
    debugLiquidGlassReadsCopies = true;
    addTearDown(() => debugLiquidGlassReadsCopies = copies);
  });

  for (final MapEntry(key: name, value: host) in _hosts.entries) {
    testWidgets('a tap in content a $name holds re-records no picture '
        'outside the content', (tester) async {
      tester.view
        ..physicalSize = _size * _dpr
        ..devicePixelRatio = _dpr
        ..padding = const FakeViewPadding(top: 62 * _dpr, bottom: 34 * _dpr);
      addTearDown(tester.view.reset);
      final reads = GlassReadsProbe();
      await tester.pumpWidget(_app(host));
      await loadGlass(tester);
      if (host.open case final open?) {
        open(_navigator.currentContext!);
      }
      await reads.pumpFrames(tester, 90);

      final toggle = find.byType(GlassSwitch);
      final content = tester.renderObject(find.byKey(_content)).debugLayer!;
      bool inContent(Layer layer) {
        for (Layer? at = layer; at != null; at = at.parent) {
          if (identical(at, content)) return true;
        }
        return false;
      }

      Map<PictureLayer, Picture?> outside() => {
        for (final layer in tester.layers)
          if (layer is PictureLayer && !inContent(layer)) layer: layer.picture,
      };
      final idle = outside();
      await reads.pumpFrames(tester, 1);
      final kept = outside()
        ..removeWhere((layer, picture) => !identical(idle[layer], picture));
      expect(kept, isNotEmpty);

      final was = tester.widget<GlassSwitch>(toggle).value;
      await tester.tap(toggle);
      await pacedFrame(tester, glassPumpStep);

      expect(tester.widget<GlassSwitch>(toggle).value, isNot(was));
      final after = outside();
      kept.forEach((layer, picture) {
        expect(
          identical(after[layer], picture),
          isTrue,
          reason: '${layer.parent} re-recorded a picture outside the content',
        );
      });
      expect(reads.last.reads, isNotEmpty);
    }, skip: skipWithoutCopies);
  }
}
