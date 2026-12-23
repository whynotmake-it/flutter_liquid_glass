import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(MotionClock.debugReset);

  testWidgets('a tap on the switch turns the setting on', (tester) async {
    var on = false;
    await tester.pumpWidget(
      GlassTestApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => GlassSwitch(
              value: on,
              onChanged: (value) => setState(() => on = value),
            ),
          ),
        ),
      ),
    );
    await tester.toggleGlassSwitch(find.byType(GlassSwitch));
    expect(on, isTrue);
  });
}
