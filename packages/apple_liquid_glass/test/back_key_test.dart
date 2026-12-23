import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _platforms = TargetPlatformVariant({
  TargetPlatform.macOS,
  TargetPlatform.iOS,
  TargetPlatform.windows,
  TargetPlatform.linux,
});

Future<void> _back(WidgetTester tester) async {
  final apple = switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.macOS => true,
    _ => false,
  };
  final modifier = apple
      ? LogicalKeyboardKey.metaLeft
      : LogicalKeyboardKey.altLeft;
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(
    apple ? LogicalKeyboardKey.bracketLeft : LogicalKeyboardKey.arrowLeft,
  );
  await tester.sendKeyUpEvent(modifier);
  await tester.settleMotion();
}

Widget _page(String name, {Widget? extra}) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(title: Text('$name bar')),
  child: Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name),
        Builder(
          builder: (context) => GestureDetector(
            onTap: () => Navigator.of(context).push(
              GlassPageRoute<void>(builder: (context) => _page('$name.next')),
            ),
            child: Text('route $name'),
          ),
        ),
        ?extra,
      ],
    ),
  ),
);

void main() {
  testWidgets('the back key pops a pushed page and does nothing on the root '
      'page', (tester) async {
    await tester.pumpWidget(GlassTestApp(home: _page('Home')));
    await _back(tester);
    expect(find.text('Home'), findsOneWidget);
    await tester.tap(find.text('route Home'));
    await tester.settleMotion();
    expect(find.text('Home.next'), findsOneWidget);
    await _back(tester);
    expect(find.text('Home.next'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    await _back(tester);
    expect(find.text('Home'), findsOneWidget);
  }, variant: _platforms);

  testWidgets("the back key pops a tab's own stack, then does nothing", (
    tester,
  ) async {
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTabScaffold(
          tabs: [
            GlassTab(
              id: 'one',
              icon: const SizedBox.square(dimension: 24),
              label: const Text('One'),
              builder: (context) => GlassPageScaffold(
                navigationBar: const GlassNavigationBar(title: Text('Root')),
                child: Center(
                  child: GestureDetector(
                    onTap: () => GlassTabStack.of(
                      context,
                    ).push(GlassPage(child: _page('Pushed'))),
                    child: const Text('push'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('push'));
    await tester.settleMotion();
    expect(find.text('Pushed'), findsOneWidget);
    await _back(tester);
    expect(find.text('Pushed'), findsNothing);
    expect(find.text('push'), findsOneWidget);
    await _back(tester);
    expect(find.text('push'), findsOneWidget);
  }, variant: _platforms);

  testWidgets('a page that will not pop stays', (tester) async {
    await tester.pumpWidget(
      GlassTestApp(
        home: _page(
          'Home',
          extra: Builder(
            builder: (context) => GestureDetector(
              onTap: () => Navigator.of(context).push(
                GlassPageRoute<void>(
                  builder: (context) =>
                      PopScope<void>(canPop: false, child: _page('Kept')),
                ),
              ),
              child: const Text('keep'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('keep'));
    await tester.settleMotion();
    await _back(tester);
    expect(find.text('Kept'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a text field keeps the key', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _page(
          'Home',
          extra: Builder(
            builder: (context) => GestureDetector(
              onTap: () => Navigator.of(context).push(
                GlassPageRoute<void>(
                  builder: (context) => _page(
                    'Typing',
                    extra: SizedBox(
                      width: 200,
                      child: GlassTextField(focusNode: focus),
                    ),
                  ),
                ),
              ),
              child: const Text('type'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('type'));
    await tester.settleMotion();
    focus.requestFocus();
    await tester.pump();
    await _back(tester);
    expect(find.text('Typing'), findsOneWidget);
    expect(focus.hasFocus, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
