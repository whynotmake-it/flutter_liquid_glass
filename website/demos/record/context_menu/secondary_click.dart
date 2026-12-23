import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Do _rightClick(double at, Alignment where) => Do(at, (tester) async {
  final box = tester.getRect(find.byType(GlassContextMenu));
  final gesture = await tester.startGesture(
    where.withinRect(box),
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryButton,
  );
  await gesture.up();
  await gesture.removePointer();
});

final script = Script(
  seconds: 5,
  still: 1.4,
  steps: [
    _rightClick(0.5, const Alignment(-0.5, -0.5)),
    Tap(1.9, find.byType(GlassContextMenu), at: const Alignment(0.9, 0.85)),
    _rightClick(2.6, const Alignment(0.35, -0.2)),
    Tap(4, find.byType(GlassContextMenu), at: const Alignment(-0.9, 0.85)),
  ],
);
