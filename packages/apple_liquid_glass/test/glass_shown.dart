import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The widgets of [type] that show ([isShown]). A lens's lifted glass stays
/// built at rest and shows only while the lens is lifted.
Finder findShown(Type type) => find.byElementPredicate(
  (element) => element.widget.runtimeType == type && isShown(element),
  description: 'shown $type',
);

/// Whether [element] shows: no hidden [MotionVisibility] lies above it.
bool isShown(Element element) {
  var shown = true;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is MotionVisibility && !widget.visible.value) shown = false;
    return shown;
  });
  return shown;
}
