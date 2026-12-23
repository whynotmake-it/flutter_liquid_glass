import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart' show TestGesture;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 2.9,
  steps: [
    for (final (at, icon) in const [
      (0.3, CupertinoIcons.drop_fill),
      (1.8, CupertinoIcons.scissors),
      (3.3, CupertinoIcons.camera_fill),
    ])
      Do(at, (tester) => _mouse.over(tester, find.byIcon(icon))),
    Do(4.5, (tester) => _mouse.leave()),
  ],
);

final _mouse = _Mouse();

class _Mouse() {
  TestGesture? _pointer;

  Future<void> over(WidgetTester tester, Finder target) async {
    final at = tester.getCenter(target);
    var pointer = _pointer;
    if (pointer == null) {
      pointer = _pointer = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        pointer: 900,
      );
      await pointer.addPointer(location: at);
    }
    await pointer.moveTo(at);
  }

  Future<void> leave() async {
    await _pointer?.moveTo(Offset.zero);
    await _pointer?.removePointer();
    _pointer = null;
  }
}
