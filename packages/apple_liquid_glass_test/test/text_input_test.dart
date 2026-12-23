import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => GlassTestApp(
  home: Center(child: SizedBox(width: 300, child: child)),
);

void main() {
  testWidgets('submitGlassText enters the text and sends the keyboard '
      "action, a text field's and a search field's", (tester) async {
    final submitted = <String>[];
    await tester.pumpWidget(
      _app(GlassTextField(onSubmitted: (text) => submitted.add('field $text'))),
    );
    await tester.submitGlassText(find.byType(GlassTextField), 'Moss');
    expect(submitted, ['field Moss']);
    await tester.pumpWidget(
      _app(
        GlassSearchField(onSubmitted: (text) => submitted.add('search $text')),
      ),
    );
    await tester.submitGlassText(find.byType(GlassSearchField), 'fern');
    expect(submitted, ['field Moss', 'search fern']);
  });

  for (final (name, field)
      in <(String, Widget Function(TextEditingController))>[
        ('text field', (text) => GlassTextField(controller: text)),
        ('search field', (text) => GlassSearchField(controller: text)),
      ]) {
    testWidgets(
      'raiseGlassLoupe holds a long press on the text of a $name '
      'with the loupe up',
      (tester) async {
        final controller = TextEditingController(text: 'Hello wide world');
        addTearDown(controller.dispose);
        final shown = field(controller);
        await tester.pumpWidget(_app(shown));
        expect(find.byType(GlassTextLoupe), findsNothing);
        final finger = await tester.raiseGlassLoupe(find.byWidget(shown));
        expect(find.byType(GlassTextLoupe), findsOneWidget);
        await finger.up();
        await tester.settleMotion();
        expect(find.byType(GlassTextLoupe), findsNothing);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }

  testWidgets('enterGlassText types into a text field', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(GlassTextField(controller: controller, placeholder: 'Name')),
    );
    await tester.enterGlassText(find.byType(GlassTextField), 'Moss');
    expect(controller.text, 'Moss');
  });
}
