import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

import '_photos.dart';

final script = Script(
  seconds: 4.2,
  still: 0.3,
  before: loadGalleryPhotos,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.list_bullet)),
    Tap(2.4, find.byIcon(CupertinoIcons.square_grid_2x2)),
  ],
);
