import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/sidebar.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 1.2,
  steps: [
    Tap(0.5, find.byType(ToolPanel), at: const Alignment(-0.6, -0.8)),
    Tap(2.4, find.byType(ToolPanel), at: const Alignment(-0.6, -0.8)),
  ],
);
