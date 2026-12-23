import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_photos.dart';

final script = Script(
  seconds: 6.6,
  still: 1.5,
  fade: 0.4,
  before: loadGalleryPhotos,
  steps: [
    Tap(0.4, find.text('Peek').first),
    Drag(
      1.6,
      2.5,
      find.text('Drag me down to close.'),
      by: const Offset(0, 210),
      lift: 0.1,
    ),
    Drag(
      3.4,
      5.6,
      find.text('Hold to react'),
      by: const Offset(96, -56),
      lift: 0.9,
    ),
  ],
);
