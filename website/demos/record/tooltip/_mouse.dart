import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart' show TestGesture;
import 'package:glass_docs_demos/script.dart';

/// A mouse that glides through [stops], each a time to arrive by, a target
/// and a point in it, and leaves by the last.
List<Step> mouse(List<(double, Finder, Offset)> stops) {
  TestGesture? pointer;
  var from = Offset.zero;
  const travel = 0.35;
  const frames = 21;
  return [
    for (final (i, (arrives, target, at)) in stops.indexed)
      for (var frame = 0; frame <= (i == 0 ? 0 : frames); frame++)
        Do(
          i == 0 ? arrives : arrives - travel * (1 - frame / frames),
          (tester) async {
            final to = tester.getTopLeft(target.first) + at;
            if (i == 0) {
              pointer = await tester.createGesture(
                kind: PointerDeviceKind.mouse,
              );
              await pointer!.addPointer(location: to);
              await pointer!.moveTo(to);
              from = to;
              return;
            }
            final share = Curves.easeInOut.transform(frame / frames);
            await pointer!.moveTo(Offset.lerp(from, to, share)!);
            if (frame == frames) from = to;
          },
        ),
  ];
}
