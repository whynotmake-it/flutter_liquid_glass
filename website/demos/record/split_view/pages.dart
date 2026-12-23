import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 3.1,
  before: (tester) async {
    await tester.tap(find.widgetWithText(GlassListRow, 'Low Tide'));
  },
  steps: [
    Tap(0.6, find.widgetWithText(GlassListRow, 'Night Bus')),
    Tap(1.6, find.widgetWithText(GlassListRow, 'Neon')),
    Tap(3.4, find.backButton()),
    Tap(4.4, find.widgetWithText(GlassListRow, 'Low Tide')),
  ],
);
