import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_photos.dart';

final script = Script(
  seconds: 6,
  still: 1.6,
  fade: 0.5,
  before: loadGalleryPhotos,
  steps: [
    Drag(
      0.4,
      1.7,
      find.byIcon(CupertinoIcons.move),
      by: const Offset(150, -12),
      lift: 0.2,
    ),
    Drag(
      2.8,
      5.2,
      find.byType(GlassSlider),
      at: const Alignment(-0.88, 0),
      by: const Offset(190, 0),
      lift: 0.2,
      curve: Curves.linear,
    ),
  ],
);
