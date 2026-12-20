import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What an app puts at its root: a direction, the motion traits and a glass
/// scope, the islands top left. The scope draws with [renderer], or flat as
/// the kit's [GlassTestScope] when it is null.
Widget scenarioApp(
  Widget child, {
  bool reduceMotion = false,
  bool? prefersCrossFade,
  GlassRenderer? renderer,
}) {
  final top = Align(alignment: Alignment.topLeft, child: child);
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MotionTraitsOverride(
      reduceMotion: reduceMotion,
      prefersCrossFade: prefersCrossFade,
      child: renderer == null
          ? GlassTestScope(child: top)
          : GlassScope(renderer: renderer, child: top),
    ),
  );
}

/// The content box an item draws, keyed `content-<id>`, where it paints
/// now: a flight or a slide moves it at paint.
Rect contentOf(WidgetTester tester, String id) =>
    tester.getRect(find.byKey(ValueKey('content-$id')));

/// Whether the item's content is in the tree.
bool showsContent(String id) =>
    find.byKey(ValueKey('content-$id')).evaluate().isNotEmpty;

/// Whether the item's content, in the tree, is painted: every render object
/// above it paints its child.
bool paintsContent(WidgetTester tester, String id) {
  var child = tester.renderObject(find.byKey(ValueKey('content-$id')));
  for (var parent = child.parent; parent != null; parent = parent.parent) {
    if (!parent.paintsChild(child)) return false;
    child = parent;
  }
  return true;
}

/// The body island [id], keyed by its id, draws of its own now, however
/// opaque, or null while it draws none.
GlassContainerBody? islandOf(WidgetTester tester, String id) =>
    tester.probeGlassContainer().island(find.byKey(ValueKey(id)));
