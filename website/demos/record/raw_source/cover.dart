import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw_source/cover.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 1.6,
  steps: [
    Tap(0.5, find.byType(Cover).at(1)),
    Tap(2.5, find.byType(RecordShelf), at: const Alignment(-1.25, 1.6)),
  ],
);
