import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _bar = Key('bar');

final class _Content() {
  EdgeInsets padding = EdgeInsets.zero;
  EdgeInsets viewInsets = EdgeInsets.zero;
  double keyboard = -1;
  int builds = 0;

  Widget widget() => Builder(
    builder: (context) {
      builds++;
      padding = MediaQuery.paddingOf(context);
      viewInsets = MediaQuery.viewInsetsOf(context);
      keyboard = GlassKeyboard.heightOf(context);
      return const SizedBox.expand();
    },
  );
}

Widget _app(Widget child, {GlassTestKeyboard? keyboardReader}) => Builder(
  builder: (context) => MediaQuery.fromView(
    view: View.of(context),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: GlassTestScope(
        keyboardReader: keyboardReader,
        child: child,
      ),
    ),
  ),
);

Widget _keyboardBar(_Content content) => GlassKeyboardBar(
  bar: const SizedBox(key: _bar, height: 50),
  child: content.widget(),
);

Rect _barRect(WidgetTester tester) => tester.getRect(find.byKey(_bar));

const _showing = GlassKeyboard(
  phase: GlassKeyboardPhase.showing,
  restHeight: 336,
  duration: Duration(milliseconds: 250),
);

void main() {
  testWidgets('with no keyboard the bar stands on the bottom safe area, as '
      'wide as its box, and the content keeps clear of it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final content = _Content();
    await tester.pumpWidget(_app(_keyboardBar(content)));
    expect(_barRect(tester), const Rect.fromLTRB(0, 874 - 34 - 50, 402, 840));
    expect(content.padding.bottom, 34 + 50);
    expect(content.keyboard, 0);
  });

  testWidgets('where nothing announces the keyboard, the bar stands 8 '
      'points above its height in each frame and never below the safe '
      'area; the content keeps clear of the bar instead of the keyboard', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final content = _Content();
    await tester.pumpWidget(_app(_keyboardBar(content)));
    for (final (keyboard, bottom) in [
      (300.0, 308.0),
      (120.0, 128.0),
      (20.0, 34.0),
      (0.0, 34.0),
    ]) {
      tester.setGlassKeyboardInset(keyboard);
      await tester.pump();
      expect(_barRect(tester).bottom, 874 - bottom, reason: '$keyboard');
      expect(content.padding.bottom, bottom + 50, reason: '$keyboard');
      expect(content.viewInsets.bottom, 0);
      expect(content.keyboard, 0);
    }
  });

  testWidgets('as the platform announces the keyboard, the bar heads where '
      "it comes to rest on the keyboard's own spring, ahead of the view "
      'inset, never below the safe area, and the content follows it in '
      'each frame', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    final content = _Content();
    await tester.pumpWidget(
      _app(_keyboardBar(content), keyboardReader: reader),
    );
    reader.announce(_showing);
    tester.setGlassKeyboardInset(40);
    await tester.pump();
    expect(_barRect(tester).bottom, 874 - 34, reason: 'not yet moved');
    final bottoms = <double>[];
    for (var i = 0; i < 6; i++) {
      await tester.pump(glassPumpStep);
      bottoms.add(_barRect(tester).bottom);
      expect(
        content.padding.bottom,
        moreOrLessEquals(874 - _barRect(tester).top, epsilon: 1e-9),
      );
    }
    for (var i = 1; i < bottoms.length; i++) {
      expect(bottoms[i], lessThan(bottoms[i - 1]));
    }
    expect(bottoms.last, lessThan(874 - 40 - 8 - 100));
    expect(
      await tester.settleMotion(),
      lessThan(60),
      reason: 'rests within a second',
    );
    expect(_barRect(tester).bottom, 874 - 336 - 8);
    expect(content.padding.bottom, 336 + 8 + 50);
    expect(content.viewInsets.bottom, 0);

    reader.announce(
      const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 336),
    );
    tester.setGlassKeyboardInset(300);
    await tester.pump();
    expect(
      _barRect(tester).bottom,
      874 - 300 - 8,
      reason: 'at rest the view inset tells where the keyboard stands',
    );
  });

  testWidgets('riding the keyboard, the content under the bar builds once '
      'in each frame that moves the bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    final content = _Content();
    await tester.pumpWidget(
      _app(_keyboardBar(content), keyboardReader: reader),
    );
    reader.announce(_showing);
    tester.setGlassKeyboardInset(40);
    await tester.pump();
    var last = _barRect(tester).bottom;
    var moved = 0;
    for (var i = 0; i < 8; i++) {
      final before = content.builds;
      await tester.pump(glassPumpStep);
      final bottom = _barRect(tester).bottom;
      final moves = bottom != last;
      expect(content.builds - before, moves ? 1 : 0, reason: 'frame $i');
      if (moves) moved++;
      last = bottom;
    }
    expect(moved, greaterThan(5));
  });

  testWidgets('a keyboard announced to move in no time puts the bar on it '
      'at once', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    await tester.pumpWidget(
      _app(_keyboardBar(_Content()), keyboardReader: reader),
    );
    reader.announce(
      const GlassKeyboard(phase: GlassKeyboardPhase.showing, restHeight: 336),
    );
    await tester.pump();
    expect(_barRect(tester).bottom, 874 - 336 - 8);
  });

  testWidgets('a finger dragging the keyboard down moves the bar frame by '
      'frame, and it follows the keyboard until it rests', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard(
      keyboard: const GlassKeyboard(
        phase: GlassKeyboardPhase.shown,
        restHeight: 336,
      ),
    )..move([const GlassKeyboardReading(height: 336)]);
    tester.setGlassKeyboardInset(336);
    final content = _Content();
    await tester.pumpWidget(
      _app(
        GlassKeyboardDismissRegion(child: _keyboardBar(content)),
        keyboardReader: reader,
      ),
    );
    expect(_barRect(tester).bottom, 874 - 344);

    reader.move([
      const GlassKeyboardReading(
        height: 200,
        velocity: -600,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 200, interactive: true),
    ]);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(_barRect(tester).bottom, 874 - 208);
    expect(content.padding.bottom, 208 + 50);

    reader.move([
      const GlassKeyboardReading(height: 90, velocity: -3000, moving: true),
      const GlassKeyboardReading(height: 0),
    ], keyboard: GlassKeyboard.hidden);
    await tester.pump();
    expect(
      _barRect(tester).bottom,
      874 - 40 - 8,
      reason:
          'let go, the bar follows the keyboard a frame ahead, not a spring '
          'of its own',
    );
    await tester.settleMotion();
    expect(_barRect(tester).bottom, 874 - 34);
  });

  testWidgets('in a page that ends its content at the keyboard the bar '
      "stands 8 points above the page's end; in one that does not, it "
      'rides on the keyboard as announced', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    Widget page({required bool resize}) => _app(
      GlassPageScaffold(
        resizeToAvoidBottomInset: resize,
        navigationBar: const GlassNavigationBar(title: Text('Messages')),
        child: _keyboardBar(_Content()),
      ),
      keyboardReader: reader,
    );
    await tester.pumpWidget(page(resize: true));
    expect(_barRect(tester).bottom, 874 - 34);
    tester.setGlassKeyboardInset(300);
    await tester.pump();
    expect(_barRect(tester).bottom, 874 - 300 - 8);

    tester.setGlassKeyboardInset(0);
    await tester.pumpWidget(page(resize: false));
    await tester.pump();
    expect(_barRect(tester).bottom, 874 - 34);
    reader.announce(_showing);
    tester.setGlassKeyboardInset(40);
    await tester.settleMotion();
    expect(_barRect(tester).bottom, 874 - 336 - 8);
  });

  testWidgets('a list under the bar scrolls clear of it, the keyboard '
      'under it and the safe area alike', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          resizeToAvoidBottomInset: false,
          child: GlassKeyboardBar(
            bar: const SizedBox(key: _bar, height: 50),
            child: GlassContentScroll(
              child: ListView(
                controller: controller,
                children: [
                  for (var i = 0; i < 40; i++)
                    SizedBox(height: 50, child: Text('Row $i')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    for (final keyboard in [0.0, 300.0]) {
      tester.setGlassKeyboardInset(keyboard);
      await tester.pump();
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
      expect(
        tester.getBottomLeft(find.text('Row 39')).dy,
        _barRect(tester).top,
        reason: '$keyboard',
      );
    }
  });

  testWidgets('the bar reads no safe area at its top or bottom and no '
      'keyboard', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late MediaQueryData media;
    late double keyboard;
    tester.setGlassKeyboardInset(300);
    await tester.pumpWidget(
      _app(
        GlassKeyboardBar(
          bar: Builder(
            builder: (context) {
              media = MediaQuery.of(context);
              keyboard = GlassKeyboard.heightOf(context);
              return const SizedBox(key: _bar, height: 50);
            },
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    expect(media.padding.top, 0);
    expect(media.padding.bottom, 0);
    expect(media.viewInsets.bottom, 0);
    expect(keyboard, 0);
  });
}
