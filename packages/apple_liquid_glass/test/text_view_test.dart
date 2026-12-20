import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  GlassThemeData theme = const GlassThemeData(),
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, page) => GlassTestScope(
    theme: theme,
    child: page!,
  ),
  home: Center(child: SizedBox(width: 300, height: 100, child: child)),
);

EditableText _editable(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText));

void Function() _used(ChangeNotifier notifier) =>
    () => ChangeNotifier.debugAssertNotDisposed(notifier);

void main() {
  testWidgets('a text view fills its box with its text 8 inside the top '
      'and 5 inside the sides, and no border', (tester) async {
    final notes = TextEditingController(text: 'Water on Sundays.');
    addTearDown(notes.dispose);
    await tester.pumpWidget(_app(GlassTextView(controller: notes)));
    final view = tester.getRect(find.byType(GlassTextView));
    expect(view.size, const Size(300, 100));
    final text = tester.getRect(find.byType(EditableText));
    expect(text.top - view.top, 8);
    expect(text.left - view.left, 5);
    expect(view.bottom - text.bottom, 8);
    expect(find.byType(DecoratedBox), findsNothing);
  });

  testWidgets('text past its height scrolls within the view, under an '
      'indicator 3 wide, black at 0.35, that shows only while it scrolls', (
    tester,
  ) async {
    final notes = TextEditingController(
      text: [for (var i = 0; i < 30; i++) 'Line $i'].join('\n'),
    );
    addTearDown(notes.dispose);
    await tester.pumpWidget(_app(GlassTextView(controller: notes)));
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(GlassTextView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.maxScrollExtent, greaterThan(100));
    await tester.drag(find.byType(GlassTextView), const Offset(0, -80));
    await tester.pump(const Duration(milliseconds: 320));
    expect(scrollable.position.pixels, greaterThan(0));
    final indicator = tester.widget<RawScrollbar>(find.byType(RawScrollbar));
    expect(indicator.thickness, 3);
    expect(indicator.radius, const Radius.circular(1.5));
    expect(indicator.thumbColor!.toARGB32(), 0x59000000);
    expect(indicator.thumbVisibility, isNot(isTrue));
  });

  testWidgets('a text view restores its own text', (tester) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        restorationScopeId: 'app',
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, page) => GlassTestScope(
          child: page!,
        ),
        home: const Center(
          child: SizedBox(
            width: 300,
            height: 100,
            child: GlassTextView(restorationId: 'notes'),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'Repot in spring');
    await tester.pump();
    await tester.restartAndRestore();
    expect(find.text('Repot in spring'), findsOneWidget);
  });

  testWidgets('a text view scrolls by the scroll controller it is given, '
      'writes its states to the states controller it is given and leaves '
      'both undisposed; the scroll controller it makes is its own to '
      'dispose', (tester) async {
    final notes = TextEditingController(
      text: [for (var i = 0; i < 30; i++) 'Line $i'].join('\n'),
    );
    final scroll = ScrollController();
    final states = WidgetStatesController();
    addTearDown(notes.dispose);
    addTearDown(scroll.dispose);
    addTearDown(states.dispose);
    Widget given() => _app(
      GlassTextView(
        controller: notes,
        scrollController: scroll,
        statesController: states,
      ),
    );
    ScrollController indicated() =>
        tester.widget<RawScrollbar>(find.byType(RawScrollbar)).controller!;
    ScrollPosition position() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(GlassTextView),
            matching: find.byType(Scrollable),
          ),
        )
        .position;

    await tester.pumpWidget(given());
    expect(indicated(), same(scroll));
    scroll.jumpTo(40);
    await tester.pump();
    expect(position().pixels, 40);
    await tester.tap(find.byType(GlassTextView));
    await tester.pump();
    expect(states.value, contains(WidgetState.focused));

    await tester.pumpWidget(_app(GlassTextView(controller: notes)));
    expect(scroll.hasClients, isFalse);
    final own = indicated();
    expect(own, isNot(same(scroll)));
    expect(own.position, same(position()));

    await tester.pumpWidget(given());
    expect(indicated(), same(scroll));
    expect(scroll.position, same(position()));

    await tester.pumpWidget(const SizedBox());
    expect(_used(scroll), returnsNormally);
    expect(_used(states), returnsNormally);
    expect(_used(own), throwsFlutterError);
  });

  testWidgets("a text view's style sets the text's style, the caret, from "
      'which the selection follows, and the space around the text', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const GlassTextView()));
    expect(_editable(tester).style.fontSize, 17);

    await tester.pumpWidget(
      _app(
        const GlassTextView(
          style: GlassTextViewStyle(
            textStyle: WidgetStatePropertyAll(
              TextStyle(fontSize: 21, color: Color(0xFF00AA00)),
            ),
            cursorColor: WidgetStatePropertyAll(Color(0xFFFF383C)),
            padding: EdgeInsets.fromLTRB(11, 13, 17, 19),
          ),
        ),
      ),
    );
    final editable = _editable(tester);
    expect(editable.style.fontSize, 21);
    expect(editable.style.color, const Color(0xFF00AA00));
    expect(editable.cursorColor, const Color(0xFFFF383C));
    expect(editable.selectionColor!.toARGB32(), 0x33FF383C);
    final view = tester.getRect(find.byType(GlassTextView));
    final text = tester.getRect(find.byType(EditableText));
    expect(text.left - view.left, 11);
    expect(text.top - view.top, 13);
    expect(view.right - text.right, 17);
    expect(view.bottom - text.bottom, 19);
  });

  testWidgets("a text view's text style and caret fall through state by "
      "state from its own style to the theme's to its defaults, and text "
      'styles merge attribute by attribute', (tester) async {
    await tester.pumpWidget(_app(const GlassTextView()));
    final label = _editable(tester).style.color;
    // A fresh scope, so the theme's styles stand without a spring to them.
    await tester.pumpWidget(const SizedBox());

    await tester.pumpWidget(
      _app(
        const GlassTextView(
          style: GlassTextViewStyle(
            textStyle: WidgetStateMapper<TextStyle?>({
              WidgetState.focused: TextStyle(fontSize: 25),
            }),
            cursorColor: WidgetStateMapper<Color?>({
              WidgetState.focused: Color(0xFFFF383C),
            }),
          ),
        ),
        theme: const GlassThemeData(
          styles: [
            GlassTextViewStyle(
              textStyle: WidgetStateMapper<TextStyle?>({
                WidgetState.focused: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                ),
                WidgetState.any: TextStyle(fontWeight: FontWeight.w300),
              }),
              cursorColor: WidgetStatePropertyAll(Color(0xFF00AA00)),
            ),
          ],
        ),
      ),
    );
    var editable = _editable(tester);
    expect(editable.style.fontSize, 17);
    expect(editable.style.fontWeight, FontWeight.w300);
    expect(editable.style.color, label);
    expect(editable.cursorColor, const Color(0xFF00AA00));

    await tester.tap(find.byType(GlassTextView));
    await tester.pump();
    editable = _editable(tester);
    expect(editable.style.fontSize, 25);
    expect(editable.style.fontWeight, FontWeight.w700);
    expect(editable.style.color, label);
    expect(editable.cursorColor, const Color(0xFFFF383C));
  });
}
