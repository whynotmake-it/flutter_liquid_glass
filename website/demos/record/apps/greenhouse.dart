import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/greenhouse/greenhouse_page.dart';
import 'package:apple_liquid_glass_example/greenhouse/pour_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 8,
  still: 3.4,
  fade: 0.4,
  before: (tester) async {
    final context = tester.element(find.byType(GreenhousePage));
    await tester.runAsync(
      () => precacheImage(Wallpaper.bloom.image, context),
    );
  },
  steps: [
    Press(0.5, 1.7, find.byType(PourButton)),
    Tap(2.5, find.byIcon(CupertinoIcons.sun_max_fill)),
    Tap(3.7, find.byType(GlassSwitch)),
    Tap(5.3, find.byType(GlassSwitch)),
    Tap(6.5, find.byIcon(CupertinoIcons.chevron_down)),
  ],
);
