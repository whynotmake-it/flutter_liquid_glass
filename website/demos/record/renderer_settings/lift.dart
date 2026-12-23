import 'package:glass_docs_demos/demos/renderer_settings/lift.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 1.6,
  steps: [Press(0.6, 2.2, find.byType(LiftedLens))],
);
