// Every conformance entry under every Dynamic Type size and every trait
// GlassTraitsOverrideData carries (the kit's GlassAccessibilitySettings.all):
// it builds without an error or an overflow, presents what it presents, and
// keeps its tap targets and labels. Reduce Transparency runs on liquid glass
// and on flat glass, the two renderers that draw it; the rest on flat glass.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'conformance/harness.dart';
import 'conformance/registry.dart';

void main() {
  // A reference control that fails checks on purpose proves the checks,
  // not the settings.
  for (final entry in registry.where((entry) => entry.fails.isEmpty)) {
    for (final setting in GlassAccessibilitySettings.all) {
      final renderers = setting.traits.reduceTransparency ?? false
          ? const [
              ('', LiquidGlassRenderer()),
              (' on flat glass', FlatGlassRenderer()),
            ]
          : const [('', FlatGlassRenderer())];
      for (final (on, renderer) in renderers) {
        final key = '${entry.id} @ ${setting.name}$on';
        testWidgets(key, (tester) async {
          final reason = await guarded(
            tester,
            () => _check(tester, entry, setting, renderer),
          );
          if (reason != null) fail(reason);
        });
      }
    }
  }
}

Future<void> _check(
  WidgetTester tester,
  Entry entry,
  GlassAccessibilitySetting setting,
  GlassRenderer renderer,
) async {
  final transparency = setting.traits.reduceTransparency ?? false;
  final probe = await pumpEntry(
    tester,
    entry,
    wrap: setting.wrap,
    renderer: renderer,
  );
  final context = tester.element(subject);
  final traits = GlassTraits.of(context);
  if (MediaQuery.textScalerOf(context) !=
          TextScaler.linear(setting.textScale) ||
      Directionality.of(context) != setting.direction ||
      traits.brightness != (setting.traits.brightness ?? Brightness.light) ||
      traits.highContrast != (setting.traits.highContrast ?? false) ||
      traits.reduceTransparency != transparency) {
    throw TestFailure('the entry is not under ${setting.name}');
  }
  if (entry.presents) await present(tester, entry, probe);
  for (final guideline in [labeledTapTargetGuideline, iOSTapTargetGuideline]) {
    final result = await guideline.evaluate(tester);
    if (!result.passed) throw TestFailure(result.reason!.split('\n').first);
  }
}
