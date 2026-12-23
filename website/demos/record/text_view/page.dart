import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

const _note =
    'Rows from the window\n\n'
    '1  Tomatoes, two of each kind\n'
    '2  Basil and one marigold\n'
    '3  Peppers, once it is warm\n\n'
    'Turn the trays every other day.';

final script = Script(
  seconds: 6,
  still: 2.9,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassTextView), at: const Alignment(0, 0.6)),
    for (final (i, char) in ' Water at dusk.'.characters.indexed)
      Do(
        1 + i * 0.1,
        (tester) => tester.testTextInput.enterText(
          '$_note${' Water at dusk.'.substring(0, i)}$char',
        ),
      ),
    Tap(3.6, find.text('Done')),
    Do(
      5,
      (tester) =>
          tester
                  .widget<GlassTextView>(find.byType(GlassTextView))
                  .controller!
                  .text =
              _note,
    ),
  ], leaves: 4.4),
);
