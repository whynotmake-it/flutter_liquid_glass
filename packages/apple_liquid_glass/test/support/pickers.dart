import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows [child] centred on flat glass in a WidgetsApp with no navigator,
/// so the picker's focus is the only focus: under `GlassTestApp` the page
/// route takes part in focus and Tab, and a picker holds focus where these
/// tests read none.
Widget pickerApp(Widget child) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassTestScope(child: Center(child: child)),
);

/// Waits out a wheel's scroll or an overlay's motion with `pumpAndSettle`,
/// failing past 10 s rather than after its default 10 minutes.
Future<void> settlePicker(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 10),
);

/// Draws keyboard focus in each test of the enclosing group as after a key,
/// whatever input came last, and restores the automatic strategy after it.
void useKeyboardFocusHighlight() {
  setUp(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional,
  );
  tearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );
}
