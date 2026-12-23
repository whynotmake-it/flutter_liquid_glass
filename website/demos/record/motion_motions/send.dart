import 'package:glass_docs_demos/demos/motion_motions/send.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 1.4,
  steps: [Tap(0.6, find.byType(SendButton))],
);
