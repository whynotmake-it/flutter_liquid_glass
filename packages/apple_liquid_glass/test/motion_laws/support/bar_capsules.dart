import 'dart:ui';

import 'package:apple_liquid_glass/src/motion_laws/bar_frames.dart';

/// The segment of a bar's leading groups.
const leading = 'leading';

/// The segment of a bar's trailing groups.
const trailing = 'trailing';

/// A capsule [w] x [h] centered at ([cx], [cy]) in [segment], its [items]
/// side by side in equal parts.
GlassBarCapsuleLayout capsule(
  Object id,
  String segment,
  double cx,
  double w,
  double cy,
  List<String> items, {
  double h = 44,
  bool anonymous = false,
}) {
  final rect = Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);
  final step = w / items.length;
  return GlassBarCapsuleLayout(
    id,
    rect,
    items: [
      for (var k = 0; k < items.length; k++)
        GlassBarItemLayout(
          items[k],
          Rect.fromLTWH(rect.left + k * step, rect.top, step, rect.height),
        ),
    ],
    segment: segment,
    anonymous: anonymous,
  );
}
