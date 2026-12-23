import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _more = find.byWidgetPredicate(
  (widget) => '${widget.runtimeType}' == '_MoreGlyph',
);

final script = Script(
  seconds: 5.8,
  still: 2.8,
  steps: [
    Tap(0.5, find.text('Edit')),
    Tap(1.8, _more),
    Tap(3.6, find.byType(ListView), at: const Alignment(-0.7, 0.9)),
    Tap(4.7, find.byIcon(CupertinoIcons.checkmark)),
  ],
);
