import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_docs_demos/script.dart';

/// Ahead of the clip, makes the demo an iPhone's.
Future<void> asIos(WidgetTester tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);
}

/// [steps], and the focus given up at [leaves].
List<Step> onIos(List<Step> steps, {required double leaves}) => [
  ...steps,
  Do(leaves, (tester) => primaryFocus?.unfocus()),
  Do(leaves + 0.4, (tester) => debugDefaultTargetPlatformOverride = null),
];
