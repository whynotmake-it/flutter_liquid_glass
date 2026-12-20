import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/raw/selector.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassLensContent;
export 'package:apple_liquid_glass/motion/animation.dart' show MotionSelection;

/// What turns a tab bar selector into a circle and back: the same bar
/// throughout, its glass and content following [morph], whatever asks for
/// it (a scroll, a search).
///
/// See also:
///
///  * `RawGlassSelector`, which takes one.
///  * `GlassTabBar`, which collapses its selector as the page scrolls.
abstract interface class GlassSelectorCollapse() {
  /// The way from the bar (0) to the circle (1); a spring may overshoot both.
  MotionSelection<double> get morph;

  /// How far a finger has lifted the circle, 0 to 1, or null if it never
  /// does.
  MotionSelection<double>? get press;

  /// The circle in the bar's box of [size].
  Rect circleIn(Size size);

  /// Whether a finger on the bar now means the circle, not a tab: the
  /// selector then hits and reads one item, the selected one, at the circle.
  bool get takesFinger;

  /// Notifies when [takesFinger] changes, so the selector's targets and their
  /// semantics move with it.
  Listenable get takesFingerChanges;

  /// A finger went down on the circle at [x] along the bar, at time [t].
  void pressDown(double t, double x);

  /// The finger moved to [x]; true on the move that hands it to the bar's
  /// selection drag.
  bool pressMove(double t, double x);

  /// The finger lifted without having moved along the bar.
  void pressUp(double t);

  /// The touch was taken away.
  void pressCancel(double t);

  /// A key or a screen reader activated the circle.
  void activate();
}

/// Builds an item of a [RawGlassSelector] from its details: its index and
/// its own states, which include [WidgetState.selected] for the selected
/// item, [WidgetState.disabled] for an item that cannot be selected, and
/// the pressed, hovered and focused states of the item's own target: a
/// touch presses the item it lands on until the finger moves and the lens
/// takes it.
///
/// Every item is built twice: without [WidgetState.selected] for the row
/// under the lens, and with it for the copy the lens shows wherever it is,
/// as UIKit masks a selected copy of every tab by the lens.
typedef GlassSelectorItemBuilder = Widget Function(
  BuildContext context,
  GlassSelectorItemDetails details,
);

/// What a [GlassSelectorItemBuilder] builds an item from.
///
/// See also:
///
///  * `RawGlassSelector`, which describes its items with these.
///  * [GlassSelectorItemBuilder], which builds from them.
@immutable
final class const GlassSelectorItemDetails({
  /// Which item this is, from 0.
  required final int index,

  /// The item's own states: [WidgetState.selected] for the selected item's
  /// copy under the lens, [WidgetState.disabled] for one that cannot be
  /// selected, and the pressed, hovered and focused states of its target.
  required final Set<WidgetState> states,
}) {
  /// Describes item [index] in [states].
  this;
}

/// {@template apple_liquid_glass.raw_builder}
/// The builder runs when its core builds with new details (its states, or
/// an input that changes what it draws) and again when something it reads
/// from its context changes; never on a frame of the core's motion, which
/// reaches the look through the details' selections. A core may skip a run
/// when nothing it hands the builder changed.
/// {@endtemplate}
///
/// A selector's builder runs again when its states, selection or items
/// change.
typedef GlassSelectorBuilder = Widget Function(
  BuildContext context,
  GlassSelectorDetails details,
);

/// What a [GlassSelectorBuilder] builds a selector from.
///
/// See also:
///
///  * `RawGlassSelector`, which describes its look with these.
///  * `GlassSelectorBody` and `GlassSelectorLens`, the iOS parts a builder
///    may keep.
@immutable
final class const GlassSelectorDetails({
  /// The frames of the track or bar, which fills the selector: the glow a
  /// finger raises on a tab bar.
  required final MotionSelection<GlassFrame> body,

  /// The frames of the lens in the selector's box: where it sits, how it
  /// stretches, and how far a finger has lifted it into glass.
  required final MotionSelection<GlassFrame> lens,
  required final Widget Function(Widget? lens) _items,

  /// The selected item, or null when none is and the lens is hidden.
  required final int? selectedIndex,

  /// The states the selector is in.
  required final Set<WidgetState> states,

  /// Where the renderer of the lens given to [items] reports how its lens
  /// shows the selected copies the selector draws over it, or null where
  /// the selector draws them as they are.
  ///
  /// A lens hands it to its surface (`GlassSurface.live(lensContent:)`), as
  /// `GlassSelectorLens` does: the renderer then bends the copies the way it
  /// bends what it shows through the lens.
  final ValueNotifier<GlassLensContent?>? lensContent,
}) {
  /// Describes a selector.
  this;

  /// The items laid out in their slots, with [lens] filling the selector
  /// over their regular look. Their selected look shows only inside the
  /// lens and over it, as in UIKit: a lifted lens bends it at its rim the
  /// way its renderer shows content ([GlassLensContent]), and its glass
  /// bends the items around it. The builder places this once, over the
  /// body: it gives the selector its size.
  ///
  /// A segmented selector with no item selected shows no lens, whatever
  /// [lens] is; a tab bar's lens fades in and out on its own.
  Widget items({Widget? lens}) => _items(lens);
}
