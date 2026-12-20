import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:meta/meta.dart';

export 'package:liquid_glass_renderer/painting.dart'
    show
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape;

/// What a presentation that grows out of a control carries of it: the
/// outline of its body, its tint, and its name.
///
/// A control publishes it with a [GlassSource] around its body.
///
/// See also:
///
///  * [GlassSource], which publishes it.
///  * `GlassMenuAnchor`, whose menu grows out of what it describes.
@immutable
final class const GlassSourceDescription({
  /// The outline of the control's body.
  final LiquidShape shape = LiquidRoundedSuperellipse.capsule,

  /// The color of the control's glass at rest, or null for untinted glass.
  final Color? tint,

  /// What accessibility calls the control, which names the presentation;
  /// null for the presentation's own name.
  final String? semanticLabel,
}) {
  /// Describes a body of [shape], tinted [tint], named [semanticLabel].
  this;
}

/// The body of a control that a presentation around it, such as the menu
/// of a `GlassMenuAnchor`, grows out of: the presentation grows out of
/// [child]'s box and reads [description] when it opens.
///
/// A control puts it around its body and keeps its own input, focus,
/// states and semantics. Outside such a presentation it is [child] alone,
/// and inside another [GlassSource] it is [child] too: the outer one
/// describes the control. `GlassButton` and `RawGlassButton` describe
/// their glass this way; a control of your own does the same, with a
/// [GlassSourceContent] around what it draws on its glass.
///
/// A body with glass in it hands the presentation its glass, and its
/// [GlassSourceContent] rides the presentation's glass. A control with no
/// glass in its body, or no [GlassSource] at all, is drawn whole as the
/// presentation grows out of the box of everything it wraps, while the
/// presentation's glass takes over from the control's own look.
///
/// See also:
///
///  * [GlassSourceContent], what rides the presentation's glass.
///  * [GlassSourceScope], which puts a presentation's source above it.
///  * `GlassMenuAnchor`, a presentation that grows out of it.
class const GlassSource({
  /// What the presentation carries of [child].
  required final GlassSourceDescription description,

  /// The control's body.
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  /// Describes [child] as [description].
  this;

  /// Whether a presentation above [context] grows out of the control
  /// there: a control then describes its body with a [GlassSource].
  static bool isSourceAt(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSourceScope>() != null;

  /// Whether that presentation also presses the control as it measures, as
  /// a `GlassMenuAnchor`'s menu does ([GlassSourceScope.presses]): a
  /// control then draws its body at rest, as `RawGlassButton` does.
  static bool isPressedAt(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSourceScope>()?.presses ??
      false;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<GlassSourceScope>();
    if (scope == null ||
        context.getInheritedWidgetOfExactType<_Described>() != null) {
      return child;
    }
    _described[scope.source] = context as Element;
    return _Described(
      child: MotionSourceBox(source: scope.source, child: child),
    );
  }
}

/// The part of a glass control's body that a presentation growing out of
/// the control, such as the menu of a `GlassMenuAnchor`, draws in the
/// control's place while it hides the control: what the control draws on
/// its glass, such as a button's label, which rides the presentation's
/// glass as the control's glass hands over to it.
///
/// The presentation draws [child] as it is in every frame, so a label that
/// changes while the presentation shows, such as a pop-up button's title
/// taking the chosen item, rides the presentation with its new look.
/// `RawGlassButton` puts one around its label; a glass control of your own
/// puts one around the content of its [GlassSource]. Outside such a
/// presentation it is [child] alone.
///
/// See also:
///
///  * [GlassSource], the body it stands in.
///  * `GlassMenuAnchor`, whose menu carries it.
class const GlassSourceContent({
  /// What the control draws on its glass.
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  /// Marks [child] as the content of the glass around it.
  this;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<GlassSourceScope>();
    if (scope == null) return child;
    _contents[scope.source] = context as Element;
    return RepaintBoundary(child: child);
  }
}

/// Marks the body a [GlassSource] above already describes.
class const _Described({required super.child}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_Described oldWidget) => false;
}

/// Puts the [source] a presentation grows out of above [child], for a
/// [GlassSource] in it to show; a `GlassMenuAnchor` puts one around its
/// control, and a `GlassZoomSource` around what a sheet zooms out of.
///
/// See also:
///
///  * [GlassSource], which shows the source.
///  * `GlassMenuAnchor`, which puts a scope around its control.
class const GlassSourceScope({
  /// The source a [GlassSource] below shows.
  required final MotionSource source,
  required super.child,

  /// Whether the presentation presses the control as it measures, as a
  /// menu does, so the control keeps its body at rest
  /// ([GlassSource.isPressedAt]); a sheet that zooms out of a button leaves
  /// the button its own press.
  final bool presses = true,
  super.key,
}) extends InheritedWidget {
  /// Puts [source] above [child].
  this;

  @override
  bool updateShouldNotify(GlassSourceScope oldWidget) =>
      !identical(source, oldWidget.source) || presses != oldWidget.presses;
}

// The [GlassSource] and the [GlassSourceContent] last built under each
// scope's source.
final _described = Expando<Element>('GlassSource');
final _contents = Expando<Element>('GlassSourceContent');

/// The [GlassSource] last built under the [GlassSourceScope] of [source],
/// while it stays in the tree; null if none was. A build may read it,
/// where it may not walk the tree ([elementBelow]).
@internal
Element? describedUnder(MotionSource source) =>
    _stillIn(_described[source], (widget) => widget is GlassSource);

/// The [GlassSourceContent] last built under the [GlassSourceScope] of
/// [source], as [describedUnder] reads its [GlassSource].
@internal
Element? contentUnder(MotionSource source) =>
    _stillIn(_contents[source], (widget) => widget is GlassSourceContent);

Element? _stillIn(Element? element, bool Function(Widget widget) test) =>
    element != null && element.mounted && test(element.widget) ? element : null;

/// The first element below [root] whose widget passes [test], depth first;
/// read, never written.
@internal
Element? elementBelow(Element root, bool Function(Widget widget) test) {
  Element? found;
  void visit(Element element) {
    if (found != null) return;
    if (test(element.widget)) {
      found = element;
      return;
    }
    element.visitChildElements(visit);
  }

  root.visitChildElements(visit);
  return found;
}
