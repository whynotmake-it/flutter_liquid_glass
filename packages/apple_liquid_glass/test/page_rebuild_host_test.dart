// Run with `flutter test --enable-impeller --enable-flutter-gpu`: without
// Impeller there is no glass to read.
//
// A page builds again for any setState of its own, declaring its bar and
// building its scroll view again as it was. What it declares the same must
// not move the bar, and a scroll view built the same must keep its
// position: else each tap in the page re-records the bar or the content
// around the tap, and every read over them is bought again.

import 'dart:ui' show Picture;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/capturing_view.dart';
import 'support/glass_reads.dart';

const _size = Size(402, 874);
const _dpr = 2.0;

final _content = GlobalKey(debugLabel: 'content');

Widget _toggle(bool on, ValueChanged<bool> onChanged) => RepaintBoundary(
  key: _content,
  child: SizedBox(
    height: 220,
    child: Center(
      child: GlassSwitch(value: on, onChanged: onChanged),
    ),
  ),
);

typedef _PageBuilder = Widget Function(bool on, ValueChanged<bool> onChanged);

final _pages = <String, _PageBuilder>{
  // The large title gives the scroll view its own physics.
  'scroll view under a large title': (on, onChanged) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Page')),
    child: GlassContentScroll(
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: ColoredBox(
              color: Color(0xFF3366CC),
              child: SizedBox(height: 120),
            ),
          ),
          SliverToBoxAdapter(child: _toggle(on, onChanged)),
          const SliverToBoxAdapter(child: SizedBox(height: 2000)),
        ],
      ),
    ),
  ),
  // Each build declares a new item with a new callback.
  'bar with an item': (on, onChanged) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Page'),
      trailing: [
        GlassBarButton(
          icon: const SizedBox.square(dimension: 20),
          semanticLabel: 'Settings',
          onPressed: () => onChanged(on),
        ),
      ],
    ),
    child: Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 140),
        child: _toggle(on, onChanged),
      ),
    ),
  ),
};

class const _Page(final _PageBuilder build) extends StatefulWidget {
  @override
  State<_Page> createState() => _PageState();
}

class _PageState() extends State<_Page> {
  bool _on = false;

  @override
  Widget build(BuildContext context) =>
      widget.build(_on, (value) => setState(() => _on = value));
}

void main() {
  setUp(() {
    final copies = debugLiquidGlassReadsCopies;
    debugLiquidGlassReadsCopies = true;
    addTearDown(() => debugLiquidGlassReadsCopies = copies);
  });

  for (final MapEntry(key: name, value: page) in _pages.entries) {
    testWidgets('a tap that builds a page with a $name again re-records no '
        'picture outside the tapped control', (tester) async {
      tester.view
        ..physicalSize = _size * _dpr
        ..devicePixelRatio = _dpr
        ..padding = const FakeViewPadding(top: 62 * _dpr, bottom: 34 * _dpr);
      addTearDown(tester.view.reset);
      final reads = GlassReadsProbe();
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFFFFFFFF),
          pageRouteBuilder: <T>(settings, builder) =>
              GlassPageRoute<T>(builder: builder, settings: settings),
          home: _Page(page),
          builder: (context, child) =>
              GlassScope(renderer: const LiquidGlassRenderer(), child: child!),
        ),
      );
      await loadGlass(tester);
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
      final where = {
        for (final layer in kept.keys) layer: '${layer.canvasBounds}',
      };

      final was = tester.widget<GlassSwitch>(toggle).value;
      await tester.tap(toggle);
      await pacedFrame(tester, glassPumpStep);

      expect(tester.widget<GlassSwitch>(toggle).value, isNot(was));
      final after = outside();
      kept.forEach((layer, picture) {
        expect(
          identical(after[layer], picture),
          isTrue,
          reason: 'the picture at ${where[layer]} was recorded again',
        );
      });
      expect(reads.last.reads, isNotEmpty);
    }, skip: skipWithoutCopies);
  }

  testWidgets('a bar item pressed after its page built again calls what the '
      'page declared last', (tester) async {
    bool? reported;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        home: _Page(
          (on, onChanged) => GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Page'),
              trailing: [
                GlassBarButton(
                  icon: const SizedBox.square(
                    key: Key('report'),
                    dimension: 20,
                  ),
                  semanticLabel: 'Report',
                  onPressed: () => reported = on,
                ),
              ],
            ),
            child: Center(child: _toggle(on, onChanged)),
          ),
        ),
        builder: (context, child) =>
            GlassScope(renderer: const LiquidGlassRenderer(), child: child!),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(GlassSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report')));
    await tester.pumpAndSettle();

    expect(reported, isTrue);
  });
}
