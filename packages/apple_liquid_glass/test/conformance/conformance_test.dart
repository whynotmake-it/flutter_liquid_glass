import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import 'checks.dart';
import 'harness.dart';
import 'known.dart';
import 'registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final entry in registry) {
    for (final check in checks) {
      if (!check.applies(entry)) continue;
      final key = pairKey(entry.id, check.name);
      testWidgets(key, (tester) async {
        final reason = await guarded(tester, () => check.run(tester, entry));
        observed[key] = reason;
        judge(entry, check.name, reason);
      }, experimentalLeakTesting: LeakTesting.settings.withIgnoredAll());
    }
    testWidgets(pairKey(leakCheck, entry.id), (tester) async {
      leakSubjects.add(entry.id);
      await guarded(tester, () => _exercise(tester, entry), semantics: false);
    });
  }
}

Future<void> _exercise(WidgetTester tester, Entry entry) async {
  final probe = await pumpEntry(tester, entry);
  if (entry.presents) {
    await present(tester, entry, probe);
    await close(tester, entry);
  } else {
    await tester.tap(entry.part ?? subject, warnIfMissed: false);
    await tester.pumpMotionFrames(entryFrames);
  }
}
