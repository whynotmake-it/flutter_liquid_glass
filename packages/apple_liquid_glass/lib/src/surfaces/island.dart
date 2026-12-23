import 'dart:ui' as ui;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/island_motion.dart'
    show
        GlassBodyPart,
        GlassContainerMotion,
        GlassHandOver,
        GlassIslandMotionInternal,
        GlassMemberLeavesMotion,
        GlassUnionMotion;
import 'package:apple_liquid_glass/src/motion_laws/island_pulse_blur.dart';
import 'package:apple_liquid_glass/src/surfaces/body_content.dart';
import 'package:apple_liquid_glass/src/surfaces/clip.dart';
import 'package:apple_liquid_glass/src/surfaces/container_slot.dart';
import 'package:apple_liquid_glass/src/surfaces/group.dart';
import 'package:apple_liquid_glass/src/surfaces/surface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show Glass;
export 'package:apple_liquid_glass/motion/animation.dart' show MotionAnimation;
export 'package:apple_liquid_glass/motion/input.dart' show PointerFollower;
export 'package:apple_liquid_glass/motion/widgets.dart' show MotionNamespace;
export 'package:apple_liquid_glass/motion_laws.dart'
    show GlassContainerVariant, GlassIslandTransition;
export 'package:apple_liquid_glass/src/surfaces/container_slot.dart'
    show GlassContainerSlot;

/// Glass islands that belong together: they read what lies behind them
/// once, fuse where they come within [spacing] of each other, and morph
/// into each other by id.
///
/// UIKit: `UIGlassContainerEffect`. SwiftUI: `GlassEffectContainer`.
///
/// Put [GlassIsland]s anywhere below it. An island's id is the
/// container's own unless the island names a namespace: an island never
/// morphs into one of another container under the same id, as on iOS, but
/// where the two take turns in one [slot].
/// The islands a container shows in its first frame stand in place; later
/// ones come and go by their transition, each on its own, as
/// [GlassIslandLaw] decides, however many come or go at once. Under the
/// container's own animation, an island that others grew out of or shrank
/// into in a change swells once, toward a single one and about its center
/// for more, and is pushed toward those that came in. An island present
/// before and after a change that layout moved or resized slides there
/// from where it was drawn, its content riding its glass, with no swell
/// (iOS: a reused island just moves); a union's body follows its members.
///
/// A change made inside [withGlassContainerAnimation] runs the container's
/// own animation: the [variant]'s spring (iOS 27's default container
/// animation, response 0.5 and damping 0.7, for
/// [GlassContainerVariant.standard]), with the swell, the push and the
/// stagger. So does a change with no animation of its own, a bare
/// `setState`, for islands that come, go and move alike: this package's
/// reading, which makes one `setState` animate the glass, where SwiftUI
/// cuts. A change made inside `withSpring` moves the islands on that spring
/// alone, with no swell and no stagger, and one inside `withoutAnimation`
/// cuts. Under Reduce Motion the container's spring is critically damped,
/// nothing swells, an island slides from its neighbour at full size and
/// materializes by its opacity alone.
///
/// Layout that moves an island frame after frame with no transaction, as an
/// implicit animation does, carries it along after the first frame rather
/// than sliding it again, and a scroll view inside the container moves no
/// island by its scroll. A container moved whole carries its islands, and
/// slides none of them: by a scroll view it is in, a parent's layout or a
/// keyboard inset. One that grows or shrinks around its islands, as a
/// container wrapping a column bottom-aligned in it grows upward as the
/// column does, reads them where they stood on screen, or in the content of
/// a scroll view it is in: an island that stays where it stood does not
/// move, one coming in grows out of a neighbour where that one stands, and
/// one the change moves slides from where it stood. Where such a container
/// is also moved whole in the same change, the part of the move its two
/// edges share carries it.
///
/// ```dart
/// GlassContainer(
///   spacing: 12,
///   child: Row(
///     children: [
///       GlassIsland(id: #edit, child: editButton),
///       if (selecting) GlassIsland(id: #share, child: shareButton),
///     ],
///   ),
/// )
/// ```
///
/// Elsewhere, as the selection starts:
///
/// ```dart
/// withGlassContainerAnimation(() => setState(() => selecting = true));
/// ```
///
/// A leaving island's content leaves with its glass, faded and clipped
/// with it. An island whose presence owner keeps it built while it goes, a
/// [MotionLayout] or [SliverMotionList] item of its own between it and the
/// container, leaves on its own glass with its content live, and its union
/// lets it go at once. Any other leaves as an image of how its content last
/// drew, which no longer changes, or would draw where its glass never
/// showed: an island turned to leave while it holds its appearance for the
/// stagger snaps to its full state, content included, then leaves (islands
/// passport, interruption). An island that joins or leaves a union,
/// or leaves the container from one, moves the union's body to its new
/// bounds and swells it; one split off grows out of the union, one merged
/// in shrinks its glass into it, and a member that comes into the container
/// or leaves it has no glass of its own. Such a member's content grows from
/// a fifth of its size, sharpening from a blur and held for the stagger as
/// an island's appearance is, and shrinks back into the union as it leaves,
/// live or as an image as an island's does. A union whose members all come
/// in one change comes in as one body, growing out of a neighbour or
/// materializing, and one whose last members leave goes as one body, their
/// content with it (islands passport: a union is one element).
///
/// A materializing island draws as a group of its own, fused with none of
/// its neighbours, until it is fully there, and blurs with its content by
/// iOS's 10 (1 - p) points, none under Reduce Motion. Under the container's
/// own animation, the island another grows out of or shrinks into blurs its
/// content for about half a second as it pulses, its glass fused in its
/// group, none under Reduce Motion.
///
/// Islands closer than the spacing fuse into one body only on liquid glass:
/// fake glass and the flat renderer draw each island on its own.
///
/// Fidelity. On liquid glass the blur is drawn where the glass reads a copy
/// of what lies under it, as the composer this package installs has it do
/// wherever full glass draws; glass that reads its backdrop, over a platform
/// view or under `flutter test` by default, materializes sharp. An island
/// its presence owner keeps built draws apart, and blurs, from the second
/// frame of its leave, a frame later than on iOS. The pulse blurs the
/// partner's content; whether iOS also blurs its glass is not separated in
/// the captures. A union member's content grows and shrinks about its own
/// place by the appearance a match holds (content scale 0.2 to 1, blur 10
/// to 0); how iOS moves a member's content is not captured.
class const GlassContainer({
  /// The subtree holding the islands.
  required final Widget child,

  /// How close islands come before they fuse and how far an island looks
  /// for a neighbour to grow out of, in points; null fuses none and grows
  /// no island out of a neighbour, so each one materializes.
  final double? spacing,

  /// The animation the islands run where a change asks for the container's
  /// own: a bare `setState`, or [withGlassContainerAnimation] with a change
  /// that names no variant.
  ///
  /// UIKit: [GlassContainerVariant.toolbar] and
  /// [GlassContainerVariant.search] are what its bars and search field
  /// run; an app's container runs [GlassContainerVariant.standard].
  final GlassContainerVariant variant = GlassContainerVariant.standard,

  /// Runs this container's changes apart from the frame's, as its owner
  /// asks; null leaves them to the frame's transaction.
  final GlassContainerController? controller,

  /// The place on screen the container takes in turns with others, or null
  /// for a place of its own.
  ///
  /// As it takes the slot its islands go on from the glass of the container it
  /// takes it from, each from the island with its id there, or else from the
  /// nearest one, and only those too many come or go
  /// ([GlassContainerSlot]). The ids are of one namespace, which the slot's
  /// containers share. The container of a page that takes a slot as the page
  /// comes in stands still, in the place the page brings it to, while the page
  /// slides.
  final GlassContainerSlot? slot,
  super.key,
}) extends StatefulWidget {
  /// Groups the islands in [child].
  this;

  /// The glass bodies [context]'s container draws now, as they draw:
  /// [GlassContainerDrawing.none] in release builds, as Flutter's members
  /// for tests answer nothing there.
  ///
  /// For tests: a read of what a container draws, which
  /// `apple_liquid_glass_test` builds its island probe on. [context] is the
  /// container's own or one under it.
  static GlassContainerDrawing debugDrawn(BuildContext context) {
    if (kReleaseMode) return GlassContainerDrawing.none;
    final own = context is StatefulElement ? context.state : null;
    final state = own is _GlassContainerState
        ? own
        : context.findAncestorStateOfType<_GlassContainerState>();
    if (state == null) {
      throw FlutterError('No GlassContainer is at or above $context.');
    }
    return GlassContainerDrawing(
      box: state._host,
      islands: {
        for (final island in {...state._islands, ...state._liveLeaving})
          if (island.mounted && island._unionSlot == null)
            island.context: island._drawn.value,
      },
      unions: [for (final slot in state._builtUnions) slot.frame.value],
      leaving: [
        for (final slot in state._slots)
          if (slot.hasGlass && slot.motion.isActive) slot.frame.value,
      ],
    );
  }

  @override
  State<GlassContainer> createState() => _GlassContainerState();
}

/// The glass bodies a [GlassContainer] draws at one moment, as
/// [GlassContainer.debugDrawn] reads them for tests: an island draws a body
/// of its own, the islands of a union draw one together, and an island that
/// left draws its body out where it was.
@immutable
final class const GlassContainerDrawing({
  /// The box whose coordinates are the container's, or null before it is in
  /// the tree: a container of a page that took a slot draws where the page
  /// brings it to, not where the page has it as it slides.
  required final RenderBox? box,

  /// The frame of each island that draws a body of its own, by the island's
  /// context: its rect in the island's coordinates, or null for the
  /// island's box.
  required final Map<BuildContext, GlassFrame> islands,

  /// The frame of each union's body, in the container's coordinates, in the
  /// order they are drawn.
  required final List<GlassFrame> unions,

  /// The frame of each body of an island leaving, in the container's
  /// coordinates, in the order they are drawn, faded out or not.
  required final List<GlassFrame> leaving,
}) {
  /// Describes what a container draws.
  this;

  /// A container that draws nothing.
  static const none = GlassContainerDrawing(
    box: null,
    islands: {},
    unions: [],
    leaving: [],
  );
}

/// What one change asks of the glass containers it reaches: which variant's
/// animation runs, whether islands that come and go grow out of neighbours,
/// and when it starts.
///
/// SwiftUI: the transaction of a change to a `GlassEffectContainer` that
/// asks for the default animation; UIKit sets the toolbar and search
/// variants on it for its bars and search field.
///
/// ```dart
/// // A page that cross-fades: every island that comes or goes materializes.
/// withGlassContainerAnimation(
///   () => setState(() => page = next),
///   change: const GlassContainerChange(matches: false),
/// );
/// ```
///
/// See also:
///
///  * [withGlassContainerAnimation], which runs changes with one.
///  * [GlassContainerVariant], the animations a change can ask for.
@immutable
final class const GlassContainerChange({
  /// The variant whose animation runs, or null for each container's own
  /// ([GlassContainer.variant]).
  ///
  /// Its spring is also the one layout follows, a `MotionLayout`'s
  /// children included; with none named that is the standard variant's, so
  /// a host whose content must move with the glass of a container of
  /// another variant, as a bar's does, names that variant here.
  final GlassContainerVariant? variant,

  /// Whether an island that comes or goes with no island handing it its
  /// identity grows out of a neighbour or shrinks into one; false
  /// materializes every one, as a page that cross-fades does. An identity
  /// that one island hands another flies either way.
  final bool matches = true,

  /// Whether an island that comes in with no neighbour to grow out of
  /// appears at once instead of materializing, as a toolbar's items do
  /// when a pop brings them back; one that grows out of a neighbour still
  /// does, and an island that leaves is not affected. With [matches] false
  /// no island grows out of a neighbour, so every one that comes in
  /// appears at once.
  final bool cutsUnmatchedInserts = false,

  /// Seconds from the call until the change starts: the islands, the
  /// values the changes set and the layout they cause all keep their
  /// course until then.
  final double delay = 0,
}) {
  /// Creates a change; by default each container runs its own variant,
  /// islands match their neighbours, and the change starts at once.
  this : assert(delay >= 0, 'A change starts now or later.');

  @override
  bool operator ==(Object other) =>
      other is GlassContainerChange &&
      other.variant == variant &&
      other.matches == matches &&
      other.cutsUnmatchedInserts == cutsUnmatchedInserts &&
      other.delay == delay;

  @override
  int get hashCode =>
      Object.hash(variant, matches, cutsUnmatchedInserts, delay);

  @override
  String toString() =>
      'GlassContainerChange(variant: $variant, matches: $matches, '
      'cutsUnmatchedInserts: $cutsUnmatchedInserts, delay: $delay)';
}

/// How many times containers have recorded where their islands stood after
/// a frame: a test's check that a frame at rest records nothing.
@visibleForTesting
int debugIslandRecords = 0;

/// How many times containers have read where an island is laid out: a
/// test's check of what a frame at rest reads.
@visibleForTesting
int debugIslandPlaceReads = 0;

/// How many times containers have resolved a frame: a test's check that a
/// frame at rest resolves nothing.
@visibleForTesting
int debugIslandResolves = 0;

/// Whether containers record where their islands stood after every frame,
/// not only after a frame that may have moved one, and assert that a frame
/// that marked no change would leave the record as it was: a test's check
/// that every change marks its frame.
@visibleForTesting
bool debugCheckIslandRecords = false;

final _changeKey = MotionTransactionKey<GlassContainerChange?>(
  null,
  debugLabel: 'GlassContainerChange',
);

/// Runs [changes] on the glass containers' own animation, as [change] asks:
/// the islands of every container they change move on its variant's
/// spring, an island that grows out of a neighbour holds its appearance for
/// the stagger, and the neighbour swells and is pushed.
///
/// SwiftUI: `withAnimation(.default)` around changes to a
/// `GlassEffectContainer`.
///
/// It is also a `withSpring` on the variant's spring, after the change's
/// [GlassContainerChange.delay]: the values the changes set, and the
/// children a `MotionLayout` lays out, move with the glass. A container of
/// a variant the change does not name moves its glass on its own
/// variant's spring while layout follows the standard one, so name the
/// variant where content must keep to the glass of such a container.
///
/// Inside an enclosing `withoutAnimation` everything cuts. Inside an
/// enclosing `withSpring` the containers still run their own animation,
/// while layout follows the enclosing spring and starts when it does: the
/// change's delay then holds back only the values set inside it.
///
/// An island that layout moves in the change slides on the spring layout
/// follows, so it stays with the content around it.
///
/// ```dart
/// withGlassContainerAnimation(() => setState(() => open = !open));
/// ```
///
/// See also:
///
///  * [GlassContainer], whose islands it animates.
///  * [GlassContainerChange], what one change can ask.
///  * `withSpring`, which moves the islands on an app's spring instead.
void withGlassContainerAnimation(
  VoidCallback changes, {
  GlassContainerChange change = const GlassContainerChange(),
}) => withSpring(
  (change.variant ?? GlassContainerVariant.standard).spring,
  () => withTransaction(_changeKey, change, changes),
  delay: change.delay,
);

/// Runs the changes of one [GlassContainer] apart from the frame's, for an
/// owner whose changes come out of its own layout, as a bar's capsules do:
/// a transaction opened there ([withGlassContainerAnimation],
/// `withoutAnimation`) would move every other container, layout and value
/// of the frame on it, and replace the one the app's change gave them.
///
/// What it asks holds for the changes the builds of the container's
/// subtree make until the frame that lands them has drawn, whatever
/// transaction that frame has; a later call replaces it.
///
/// SwiftUI: `.animation(_:value:)` on the container, which animates its
/// changes alone.
///
/// See also:
///
///  * [GlassContainer.controller], the container it runs.
final class GlassContainerController() {
  /// Creates a controller that asks nothing until it is called.
  this;

  ({
    GlassContainerChange? change,
    MotionAnimation? animation,
    Map<Object, Rect> unionOrigins,
  })?
  _asked;
  Offset _carried = Offset.zero;

  /// The ids ([GlassIsland.id]) of islands that leave at once, whatever the
  /// frame's change asks: islands whose glass a presentation draws in its
  /// own place while it holds them, as a page that zooms out of a bar's
  /// capsule draws the capsule.
  Set<Object> leavesAtOnce = const {};

  /// Moves the glass of every island in the container, and of the unions
  /// they draw, by [offset] in this frame with their places, on their
  /// courses, mid-change or at rest: for layout that moves them all by
  /// [offset], as a bar riding on the keyboard does. Whatever moves beyond
  /// it runs as the frame's change; bodies on their way out stay where
  /// they are. Calls in one frame add up.
  void carry(Offset offset) {
    if (_carried == Offset.zero) {
      // After the frame: a carry no resolve of the frame took, a flag reset.
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => _carried = Offset.zero,
        debugLabel: 'GlassContainerController.carried',
      );
    }
    _carried += offset;
  }

  // See [GlassContainerControllerInternal].
  bool _ownsWidth = false;
  bool _ownsChanges = false;
  Offset Function(Object union)? _unionsCarried;

  // What [GlassContainerControllerInternal.carryUnions] asked, once, as
  // [_takeCarried].
  Offset Function(Object union)? _takeUnionsCarried() {
    final carried = _unionsCarried;
    _unionsCarried = null;
    return carried;
  }

  // What [carry] asked, once: the frame's resolve phase may run again.
  Offset _takeCarried() {
    final carried = _carried;
    _carried = Offset.zero;
    return carried;
  }

  /// Runs the changes as [change] asks: on the container's own animation,
  /// as [withGlassContainerAnimation] would for this container alone, or on
  /// [animation], on which the islands move, come and go with no stagger,
  /// swell or push, as a bar's do as its page cross-fades.
  ///
  /// A union that comes in whole with the changes and materializes, whose
  /// [GlassIsland.union] is a key of [unionOrigins], comes from that rect
  /// in the container's box: its body materializes there and moves to its
  /// place on the change's animation, its members' content with it, as a
  /// bar's item comes from its slot in the bar it replaces (search
  /// passport, arriving items).
  void animate({
    GlassContainerChange change = const GlassContainerChange(),
    MotionAnimation? animation,
    Map<Object, Rect> unionOrigins = const {},
  }) => _ask(change, animation, unionOrigins);

  /// Cuts the changes: the islands stand at their new places, come in and
  /// leave at once.
  void cut() => _ask(null, null, const {});

  void _ask(
    GlassContainerChange? change,
    MotionAnimation? animation,
    Map<Object, Rect> unionOrigins,
  ) {
    final asked = (
      change: change,
      animation: animation,
      unionOrigins: unionOrigins,
    );
    _asked = asked;
    // After the frame: the frame that lands the changes has taken the ask,
    // a flag reset.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (identical(_asked, asked)) _asked = null;
    }, debugLabel: 'GlassContainerController.asked');
  }
}

/// A container whose owner moves the islands across a new width itself, where
/// the container would keep each where it stood on screen: a bar, whose
/// capsules each go with the end of the bar they stand at.
@internal
extension GlassContainerControllerInternal on GlassContainerController {
  /// Leaves a new width of the container to [carryUnions].
  void ownWidth() => _ownsWidth = true;

  /// Leaves every change of the container's own to its owner, which moves
  /// the islands and shows them itself: they stand at once where layout has
  /// them, and none fuses with another. Only a turn of the container's slot
  /// animates them, and there they fuse.
  void ownChanges() => _ownsChanges = true;

  /// Moves the glass of the islands of each union, those leaving too, in this
  /// frame with their places by what [offsetOf] gives its [GlassIsland.union],
  /// as [GlassContainerController.carry] moves them all.
  void carryUnions(Offset Function(Object union) offsetOf) {
    _unionsCarried = offsetOf;
    // After the frame: a carry no resolve of the frame took, a flag reset.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (identical(_unionsCarried, offsetOf)) _unionsCarried = null;
    }, debugLabel: 'GlassContainerController.unionsCarried');
  }
}

/// What the frame's change asks of one container, read from the
/// transaction it was made in.
final class const _FrameChange({
  // The animation the glass moves on, or null for a cut.
  required final RectAnimation? animation,
  // The variant whose law runs: its stagger and its partner's swell.
  required final GlassContainerVariant variant,
  // The animation an island that layout moved slides on, the layout's own as
  // a MotionLayout's children take them, or null for a cut.
  final RectAnimation? moveAnimation,
  // Whether the change runs the container's own animation, with its swell,
  // push and stagger.
  final bool byContainer = false,
  final bool matches = true,
  final bool cutsUnmatchedInserts = false,
  // Seconds from now until the change starts.
  final double wait = 0,
}) {
  // What an island does in this change where the law gives it [plan] as it
  // comes in ([inserted]) or leaves: a change that matches nothing
  // materializes an island that would grow out of a neighbour or shrink
  // into one, and one that cuts unmatched inserts shows at once an island
  // that would materialize in.
  GlassIslandPlan planOf(GlassIslandPlan plan, {required bool inserted}) {
    final matched = plan is GlassIslandMatches && !matches
        ? const GlassIslandMaterializes()
        : plan;
    return matched is GlassIslandMaterializes &&
            inserted &&
            cutsUnmatchedInserts
        ? const GlassIslandCut()
        : matched;
  }
}

/// Where one island's glass is drawn as it leaves: a body the container
/// builds in the frame the island first leaves, in the island's glass, and
/// keeps for its later leaves until the island has gone.
///
/// Where the glass goes on as another island's it draws the content alone,
/// inside the rect that glass takes.
final class _LeaveSlot(
  GlassContainerMotion owner,
  var Glass glass, {
  final GlassRole role = GlassRole.control,
  final bool hasGlass = true,
}) {
  this : motion = owner.take(GlassIslandLeaveMotion());

  final GlassIslandLeaveMotion motion;
  late final MotionSelection<GlassFrame> frame = motion.select(
    (motion) => motion.frame,
  );
  // The island's content as it last drew, where it drew it, while it
  // leaves.
  final content = ValueNotifier<_LeavingContent?>(null);
  // Where that content draws in the rect it drew in, as the body shrinks
  // into a neighbour.
  late final MotionSelection<GlassFrame> contentFrame = motion.select(
    (motion) => switch (content.value) {
      _LeavingContent(:final stood?) => motion.standingContentIn(stood),
      final content => motion.contentIn(content?.size ?? Size.zero),
    },
  );

  void showContent(_LeavingContent? next) {
    content.value?.image.dispose();
    content.value = next;
  }

  // The identity it draws leaving and the time it started, so an identity
  // taken in that frame stops it.
  (MotionNamespace, Object)? identity;
  double startedAt = double.nan;

  // What it draws leaving, for a container that takes the slot of this one
  // before it has gone; null for glass that merged into a union.
  _Departure? departure;

  // The content it draws, which its taker draws from now on, on a body that
  // leaves from where this one is at [t].
  _LeavingContent? takeContent(double t) {
    final taken = content.value;
    content.value = null;
    return switch (taken) {
      _LeavingContent(:final image, :final stood?) => _LeavingContent.standing(
        image,
        motion.stoodAt(t, stood),
      ),
      _ => taken,
    };
  }

  // Its island has gone: it goes once it rests.
  bool retired = false;
}

/// Where a body draws in its glass group, by its frame: apart from its
/// neighbours, and on a layer of its own while it blurs.
typedef _Placement = ({bool apart, bool blurred});

_Placement _placementOf(GlassFrame frame) =>
    (apart: frame.apart, blurred: frame.blur > 0);

/// A leaving island's content: an image of it as it last drew, and the size
/// it drew at. The body it lies on has its place, unless it [stood] in one
/// of its own: its box, from the top left of the body it leaves with.
final class const _LeavingContent._(
  final ui.Image image,
  final Size size,
  final Rect? stood,
) {
  const _LeavingContent(ui.Image image, Size size) : this._(image, size, null);

  _LeavingContent.standing(ui.Image image, Rect stood)
    : this._(image, stood.size, stood);
}

/// A union in a container: its namespace, its id and whether its glass is
/// clear.
typedef _UnionKey = (MotionNamespace, Object, bool);

/// The one glass body of the islands of a union: drawn by the container
/// under their content, over their bounding box, in its first member's
/// shape and glass.
final class _UnionSlot(final _GlassContainerState _container, var Glass glass) {
  this : motion = _container._motions.take(GlassUnionMotion());

  final members = <_GlassIslandState>[];
  final GlassUnionMotion motion;
  late final press = _BodyPress(motion.press, _place);

  // The members it was drawn over in the last resolve, where they stood in
  // the container: a member that joins or leaves since moves the body.
  Map<_GlassIslandState, Rect> shown = const {};
  final frame = ValueNotifier<GlassFrame>(
    const GlassFrame(rect: Rect.zero, opacity: 0),
  );
  // Where its body drew as the container last built it.
  _Placement? builtAs;

  // The shape of its first member, which the body keeps while it leaves.
  LiquidShape shape = LiquidRoundedSuperellipse.capsule;

  // Whether its last members left the container in one change and its body
  // leaves: the container keeps it until the body has gone, and a member
  // that comes back turns it around.
  bool leaving = false;

  // When its last members left, and their identities: one taken elsewhere
  // in that frame takes the body with it.
  ({double at, Set<(MotionNamespace, Object)> identities})? left;

  // From the screen into the body's box as its bounds stand now, and the
  // box's size.
  (Matrix4, Size)? _place() {
    final host = _container._host;
    final bounds = motion.boundsAt(_container._clock.now);
    if (host == null || !host.attached || bounds == null) return null;
    final toHost = Matrix4.tryInvert(host.getTransformTo(null));
    if (toHost == null) return null;
    final body = GlassIslandLaw.unionRect(shape, bounds);
    return (
      Matrix4.translationValues(-body.left, -body.top, 0)..multiply(toHost),
      body.size,
    );
  }

  Rect? bodyRect() {
    final host = _container._host;
    final frame = this.frame.value;
    if (host == null || !host.attached || !host.hasSize || frame.opacity <= 0) {
      return null;
    }
    return MatrixUtils.transformRect(
      host.getTransformTo(null),
      GlassBody.of(frame, host.size).drawnRect,
    );
  }
}

/// An island leaving while it owned its identity, as its container sees it
/// until the frame's resolve phase decides what to draw.
final class _Departure({
  // Null for one that another container of its slot takes over.
  required final _GlassIslandState? island,
  required final (MotionNamespace, Object) identity,
  required final SourceGeometry presented,
  required final RectAnimation? animation,
  required final GlassIslandTransition transition,
  required final LiquidShape shape,
  required final GlassRole role,
  required final Glass glass,
  required final bool hasId,
  required final _LeavingContent? Function(Size size) content,
  required final Color? tint,
  // The union whose body drew the island's glass, if any: while the union
  // keeps another member, the island leaves no glass of its own.
  required final _UnionSlot? union,
  // Whether the island still held its appearance as it turned to leave: it
  // leaves from where it stood as the last frame ended, at its full size and
  // presence, not from where it was presented.
  required final bool holds,
  // How the island came in as it turned to leave, if a leave picks it up,
  // its velocity in global coordinates.
  required final GlassIslandMomentum? momentum,
  // Where the island's box stood and its body was drawn as the last frame
  // ended, in the container, unless its identity flew: [presented] is read
  // in the build, where a scroll since the last layout has not moved the
  // screen's coordinates yet, and these are read so that it moves neither.
  // The container moves them as it re-anchors what it keeps.
  var Rect? box,
  var Rect? drawn,
  // The island itself, where its presence owner keeps it built as it
  // leaves: it draws its own leave, with its content live.
  final _GlassIslandState? live,
  // The part of the island's box its body takes.
  final GlassBodyPart part = GlassBodyPart.whole,
  // The size the glass rested at, where it already left another container
  // of its slot and is not at it, or null for the size it leaves from.
  final Size? resting,
  // How the glass and the content in it go on where the container that takes
  // the slot has a body for it, or null for glass that does not go on.
  final ({GlassHandOver glass, GlassIslandMomentum content})? onward,
  // The body its glass goes on as, where its content alone leaves in it.
  final _Successor? successor,
}) {
  // Where the island was drawn, on screen through [toGlobal].
  Rect shownThrough(Matrix4 toGlobal) => switch (drawn) {
    final drawn? => MatrixUtils.transformRect(toGlobal, drawn),
    null => presented.rect,
  };

  // The departure as another container of the slot draws it, which knows the
  // island by its glass alone.
  _Departure handedOver({
    required RectAnimation? animation,
    required _UnionSlot? union,
    required GlassIslandMomentum? momentum,
    SourceGeometry? presented,
    _LeavingContent? Function(Size size)? content,
    Size? resting,
    _Successor? successor,
  }) => _Departure(
    island: null,
    identity: identity,
    presented: presented ?? this.presented,
    animation: animation,
    transition: transition,
    shape: shape,
    role: role,
    glass: glass,
    hasId: hasId,
    content: content ?? this.content,
    tint: tint,
    union: union,
    holds: false,
    momentum: momentum,
    resting: resting ?? this.resting,
    onward: onward,
    successor: successor ?? this.successor,
  );
}

/// The body of a union of the container that had the slot: where it stood and
/// how fast it moved on screen.
typedef _UnionOnScreen = ({
  Rect rect,
  RectVelocity velocity,
  GlassHandOver from,
});

/// The body that glass of the container that had the slot goes on as: its
/// identity, a union's its slot, and where it comes to rest, on screen.
typedef _Successor = ({(MotionNamespace, Object) identity, Rect rest});

/// The glass of an island, or of a union, of the container that had the slot,
/// as a body of the one that takes it goes on from it: where it stood on
/// screen, and how it moved and showed.
final class const _Given({
  required final (MotionNamespace, Object) identity,
  required final Rect rect,
  required final RectVelocity velocity,
  required final GlassHandOver from,
  required final bool isClear,
  // The island, or the union's members, whose contents leave in it.
  required final List<_Departure> contents,
}) {}

/// What an island did to the partner of a [_Match].
enum _Meeting() {
  /// It grew out of the partner.
  came,

  /// It shrank into the partner.
  left,

  /// It is the partner, whose glass other content came into.
  turned,
}

/// An island that met a partner in a change under the container's own
/// animation, as the partner reacts to it: an island's state or a union's
/// slot, [rect] the partner as the law read it, [center] the island's, where
/// it rests or was last presented.
final class const _Match(
  final Object partner,
  final Rect rect,
  final Offset center,
  final _Meeting meeting,
);

class _GlassContainerState()
    extends State<GlassContainer>
    implements SlotMember {
  final _ownNamespace = MotionNamespace(debugLabel: 'GlassContainer');
  MotionNamespace get _namespace => _slot?.turns.namespace ?? _ownNamespace;
  final _islands = <_GlassIslandState>{};
  final _slots = <_LeaveSlot>[];
  final _unions = <_UnionKey, _UnionSlot>{};
  final _departures = <_Departure>[];
  late final MotionClock _clock = MotionClockScope.of(context);
  late final _motions = GlassContainerMotion(clock: _clock);
  // Changes in each frame any glass of the container moves in.
  late final MotionSelection<double> _stepped = _motions.select(
    (motions) => motions.now,
  );
  _RenderIslandHost? _host;
  bool _settled = false;
  // The two layers of bodies: the unions' and the content of members that
  // left, under the islands, and the leave slots over them; whether each is
  // to be built again in the frame's resolve phase; and the unions the last
  // build made.
  _RenderBodies? _under;
  _RenderBodies? _over;
  bool _underDirty = false;
  bool _overDirty = false;
  List<_UnionSlot> _builtUnions = const [];
  // Where each island stood in the container as the last frame ended: an
  // island coming in finds its neighbours where they were before the
  // change, as iOS reads them. In the container's own coordinates, so a
  // move that carries the container whole keeps them true, re-anchored
  // where it grew or shrank around them ([_anchor]).
  Map<_GlassIslandState, Rect> _before = const {};
  // Where the container stood as the last frame ended, in the content of
  // the scroll views above it, and the size it was laid out at; and whether
  // what the last frame recorded was re-anchored to the size since.
  ({Rect rect, Size size})? _stood;
  bool _anchored = false;
  // What the last resolve read of where the container stands and of where
  // each island is laid out in it and stands as the scroll views between
  // have it at their start; whether the container's motion moved since, or
  // had not come to rest as that resolve ended; and whether a resolve ran in
  // this frame.
  ({Rect standing, Size size})? _seenHost;
  final _seenPlaces = <_GlassIslandState, ({Rect? rect, Rect? laidOut})>{};
  bool _motionMoved = false;
  bool _restless = false;
  bool _resolvedInFrame = false;
  // Where the islands that left in this frame were last drawn, by
  // identity, on screen or in the container: an island coming in grows out
  // of one, as that one shrinks into it. One read in the build stands in the
  // container, which a scroll since the last layout does not move.
  final _gone = <(MotionNamespace, Object), ({Rect rect, bool inContainer})>{};
  // Where each island was laid out in the container when last seen, as a
  // scroll view inside the container has it at its start: one that layout
  // moved since slides from there.
  final _laidOut = <_GlassIslandState, Rect>{};
  // The islands layout moved in the frame before this one, and in this one:
  // one that moves frame after frame with no transaction, as under a layout
  // that animates by itself, is carried along rather than slid again.
  Set<_GlassIslandState> _moving = const {};
  final _movedNow = <_GlassIslandState>{};
  // The islands that slid in this frame, which a union of theirs follows.
  final _slid = <_GlassIslandState>{};
  // Whether this frame may have changed what the records above hold, and
  // whether the record after it is asked for. A frame marks itself where
  // their inputs change: which islands there are, where one is as the
  // resolve phase finds it or as it paints again after a later round, where
  // the container stands, and each write to them.
  bool _recordWanted = false;
  bool _recordArmed = false;
  // Islands whose presence owner keeps them built as they leave, which draw
  // their own leave; those that turned to leave in this frame, and those
  // that came back while they left.
  final _liveLeaving = <_GlassIslandState>{};
  final _toLeave = <_GlassIslandState>{};
  final _toReturn = <_GlassIslandState>{};
  // The MotionLayout item the container itself is in, if any, which an
  // island of the container leaves to its layout.
  ValueListenable<LayoutItem>? _outerItem;
  // The contents of union members that left with no presence owner.
  late final _leavingMembers = _motions.take(
    GlassMemberLeavesMotion<ui.Image>(onGone: (image) => image.dispose()),
  );
  late final MotionSelection<List<(ui.Image, Rect, GlassFrame)>> _leavingDrawn =
      _leavingMembers.select(
        (motion) => motion.drawn,
        equals: listEquals,
      );

  @override
  void initState() {
    super.initState();
    _standInPlace();
    _recordAfterFrame();
  }

  // The slot the container takes turns in, its route and whether it shows
  // there; whether another has the slot, and the islands that wait for this
  // one to take it.
  GlassContainerSlot? _slot;
  ModalRoute<Object?>? _route;
  bool _onStage = true;
  bool _yielded = false;
  // When the container took the islands of another over.
  double _tookAt = double.nan;
  final _waiting = <_GlassIslandState>{};
  final _bodyKey = GlobalKey(debugLabel: 'GlassContainer.body');
  final _standKey = GlobalKey(debugLabel: 'GlassContainer.stand');
  // From the container to the screen as the last frame ended.
  Matrix4? _stoodOnScreen;
  // Where the glass of islands of this container stands that another
  // container of the slot drew leaving when this one took the slot back in
  // this frame: each grows again from there.
  final _returned =
      <(MotionNamespace, Object), (Rect rect, GlassIslandMomentum momentum)>{};
  // The glass of the container that had the slot which islands of this one go
  // on from in this frame, and how far the content of an island had gone
  // where it comes back into that glass.
  final _successions = <_GlassIslandState, _Given>{};
  final _contentsBack = <(MotionNamespace, Object), GlassIslandMomentum>{};

  @override
  GlassContainerSlot? get slot => _slot;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _takeTurns();
  }

  @override
  void didUpdateWidget(GlassContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.slot, oldWidget.slot)) _takeTurns();
  }

  void _takeTurns() {
    final slot = widget.slot;
    if (!identical(slot, _slot)) {
      _slot?.turns.leave(this);
      if (_yielded) takeSlot(null, opacity: 0);
      _slot = slot;
      slot?.turns.join(this);
      // Its islands go by other names in another slot, and none of them moves
      // for it.
      if (_settled) _standInPlace();
    }
    final route = slot == null ? null : ModalRoute.of(context);
    if (!identical(route, _route)) {
      _route?.animation?.removeStatusListener(_routeMoved);
      _route = route;
      route?.animation?.addStatusListener(_routeMoved);
    }
    _onStage = slot == null || Visibility.of(context) && followsMotion(context);
    _stir();
  }

  // A pop leaves the popped page's build alone, so the container hears it
  // from its route's animation, as its islands do.
  void _routeMoved(AnimationStatus _) => _stir();

  void _stir() => _slot?.turns.stir();

  @override
  bool get isSeen => _onStage && (_host?.attached ?? _stoodOnScreen != null);

  @override
  bool get canHold {
    final host = _host;
    return host != null &&
        host.attached &&
        host.hasSize &&
        _onStage &&
        !routeLeaves(_route) &&
        (_islands.isNotEmpty || _waiting.isNotEmpty);
  }

  @override
  void scheduleTurn() => _host?.scheduleResolve();

  // Every island leaves the container as though the tree let it go, and
  // waits, unseen, for the container to take the slot again. What they and
  // the islands already shrinking into others leave behind is given back for
  // the container that takes the slot to draw; islands that materialize out,
  // and those their presence owner keeps built, go on leaving here.
  ({List<_Departure> departures, List<_Departure> ghosts}) _giveUp() {
    final toScreen = switch (_host) {
      final host? when host.attached => host.getTransformTo(null),
      _ => _stoodOnScreen,
    };
    final now = _clock.now;
    for (final island in _islands) {
      island._participant.away = true;
    }
    final departures = List.of(_departures);
    _departures.clear();
    final ghosts = <_Departure>[];
    for (final slot in _slots) {
      final departure = slot.departure;
      final momentum = slot.motion.momentumAt(now);
      if (departure == null || momentum == null || toScreen == null) continue;
      final content = slot.takeContent(now);
      ghosts.add(
        departure.handedOver(
          animation: departure.animation,
          union: null,
          momentum: GlassIslandMomentum(
            presence: momentum.presence,
            presenceVelocity: momentum.presenceVelocity,
            velocity: momentum.velocity.transformed(toScreen),
          ),
          presented: SourceGeometry(
            rect: MatrixUtils.transformRect(toScreen, slot.motion.rectAt(now)),
          ),
          content: (_) => content,
          resting: slot.frame.value.restingSize,
        ),
      );
      slot.motion.stop();
    }
    final given = [
      for (final departure in departures)
        departure.handedOver(
          animation: departure.animation,
          union: departure.union,
          momentum: departure.momentum,
          presented: SourceGeometry(
            rect: toScreen == null
                ? departure.presented.rect
                : departure.shownThrough(toScreen),
            velocity: departure.presented.velocity,
          ),
        ),
    ];
    return (departures: given, ghosts: ghosts);
  }

  @override
  void yieldSlot() {
    if (_yielded) return;
    _giveUp();
    _standAside();
  }

  void _standAside() {
    for (final island in [..._islands]) {
      _unite(island, null, from: island._union);
      _islands.remove(island);
      _waiting.add(island);
      island._motion.vanish();
    }
    _yielded = true;
    _stand?.holds = false;
    _gone.clear();
    _before = const {};
    _laidOut.clear();
    _moving = const {};
    _movedNow.clear();
    _slid.clear();
    _recordAfterFrame();
    _host?.scheduleResolve();
  }

  RenderSlotStand? get _stand => _host == null
      ? null
      : _standKey.currentContext?.findRenderObject() as RenderSlotStand?;

  @override
  void takeSlot(SlotMember? holder, {required double opacity}) {
    final from = holder is _GlassContainerState && !holder._yielded
        ? holder
        : null;
    _stand?.holds = true;
    if (from != null) {
      final unions = from._unionsOnScreen();
      final given = from._giveUp();
      _settled = true;
      _tookAt = _clock.now;
      _stand?.stand();
      _comeIn();
      _adopt(given.departures, given.ghosts, unions, opacity: opacity);
      from._standAside();
    } else {
      if (_yielded) _standInPlace();
      _comeIn();
    }
    _host?.scheduleResolve();
  }

  // The islands that come into the container in this frame stand in place at
  // once, as in its first.
  void _standInPlace() {
    _settled = false;
    // After the frame: the islands stood in place in it, a flag reset.
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _settled = true,
      debugLabel: 'GlassContainer.settled',
    );
  }

  // The islands that waited come into the container, as new ones do.
  void _comeIn() {
    if (!_yielded) return;
    _yielded = false;
    final waiting = List.of(_waiting);
    _waiting.clear();
    _islands.addAll(waiting);
    for (final island in waiting) {
      island._stepIn();
    }
    _recordAfterFrame();
  }

  // Each union's body on screen, before its members go.
  Map<_UnionSlot, _UnionOnScreen> _unionsOnScreen() {
    final host = _host;
    final toScreen = host != null && host.attached
        ? host.getTransformTo(null)
        : _stoodOnScreen;
    final now = _clock.now;
    final onScreen = <_UnionSlot, _UnionOnScreen>{};
    if (toScreen == null) return onScreen;
    for (final slot in _unions.values) {
      final bounds = slot.motion.boundsAt(now);
      if (bounds == null || slot.shown.isEmpty) continue;
      final from = slot.motion.handOverAt(now, slot.shape);
      onScreen[slot] = (
        rect: MatrixUtils.transformRect(toScreen, bounds),
        velocity: from.momentum.velocity.transformed(toScreen),
        from: from,
      );
    }
    return onScreen;
  }

  bool _holds((MotionNamespace, Object) identity) =>
      _islands.any((island) => island._identity == identity);

  // The islands of the container that had the slot, [departures], hand their
  // glass to the bodies of this one ([_succeed]), and what is left leaves
  // here, as does what was still leaving there, [ghosts]: one of an island
  // here turns back instead. They showed with [opacity].
  void _adopt(
    List<_Departure> departures,
    List<_Departure> ghosts,
    Map<_UnionSlot, _UnionOnScreen> unions, {
    required double opacity,
  }) {
    final host = _host;
    final toHost = host == null || !host.attached
        ? null
        : Matrix4.tryInvert(host.getTransformTo(null));
    final animation = _change().animation;
    if (toHost == null) return;
    _anchor();
    _recordAfterFrame();
    final now = _clock.now;
    _Departure own(
      _Departure departure, {
      _UnionSlot? union,
      _Successor? successor,
    }) => departure.handedOver(
      animation: animation,
      union: union,
      momentum: departure.momentum?.under(opacity),
      successor: successor,
    );

    final matches = animation != null && !_motions.traits.prefersCrossFade;
    final contents = <_Departure>[];
    for (final ghost in ghosts) {
      final momentum = ghost.momentum;
      if (ghost.successor != null) {
        contents.add(ghost);
      } else if (matches && momentum != null && _holds(ghost.identity)) {
        ghost.content(Size.zero)?.image.dispose();
        _returned[ghost.identity] = (ghost.presented.rect, momentum);
      } else {
        _departures.add(own(ghost));
      }
    }

    final given = matches
        ? _givenBy(departures, unions, opacity)
        : const <_Given>[];
    if (matches) {
      for (final departure in departures) {
        _keep(departure, opacity, toHost, animation);
      }
    }
    final successors = _succeed(given, contents, toHost, {
      for (final departure in departures) departure.identity,
    });
    for (final content in contents) {
      final momentum = content.momentum;
      final next = switch (content.successor) {
        final was? when matches =>
          successors[was.identity] ?? _restOf(was.identity),
        _ => null,
      };
      if (next == null || momentum == null || _holds(content.identity)) {
        content.content(Size.zero)?.image.dispose();
        if (momentum != null) _contentsBack[content.identity] = momentum;
      } else {
        _departures.add(own(content, successor: next));
      }
    }
    final gone = <_Departure>{};
    for (final body in given) {
      final next = successors[body.identity];
      if (next == null) continue;
      gone.addAll(body.contents);
      _departures.addAll([
        for (final content in body.contents)
          _contentOf(content, body, next, animation!),
      ]);
    }

    final adopted = <_UnionSlot, _UnionSlot>{};
    _UnionSlot? adopt(_UnionSlot? union) {
      final body = unions[union];
      if (union == null || body == null || animation == null) return null;
      return adopted.putIfAbsent(union, () {
        final slot = _UnionSlot(this, union.glass)..shape = union.shape;
        slot.motion.goOnFrom(
          now,
          body.from,
          bounds: MatrixUtils.transformRect(toHost, body.rect),
          velocity: body.velocity.transformed(toHost),
        );
        _unions[(_namespace, slot, union.glass.isClear)] = slot;
        _underDirty = true;
        return slot;
      });
    }

    for (final departure in departures) {
      if (gone.contains(departure)) continue;
      _depart(own(departure, union: adopt(departure.union)));
    }
  }

  // An island here with the identity of [departure] flies from it as islands
  // in one container do: its glass goes on from that one's, its content as it
  // showed there.
  void _keep(
    _Departure departure,
    double opacity,
    Matrix4 toHost,
    RectAnimation animation,
  ) {
    final onward = departure.onward;
    if (onward == null || departure.union != null) return;
    for (final island in _islands) {
      if (island._identity != departure.identity || !island._matches) continue;
      if (island._unionSlot != null) return;
      final from = MatrixUtils.transformRect(toHost, departure.presented.rect);
      _before = {..._before, island: island._part.boxOf(from)};
      island._goOn(
        onward.glass.under(opacity),
        animation,
        content: onward.content,
      );
      return;
    }
  }

  // The bodies of the container that had the slot that may go on as ones
  // here: [departures] with an id that match, but for one whose identity an
  // island here takes itself, and the body in [unions] of a union of such.
  List<_Given> _givenBy(
    List<_Departure> departures,
    Map<_UnionSlot, _UnionOnScreen> unions,
    double opacity,
  ) {
    bool goesOn(_Departure departure) =>
        departure.onward != null &&
        departure.hasId &&
        departure.transition == GlassIslandTransition.matched &&
        !_holds(departure.identity);
    return [
      for (final departure in departures)
        if (departure.union == null && goesOn(departure))
          _Given(
            identity: departure.identity,
            rect: departure.presented.rect,
            velocity: departure.presented.velocity,
            from: departure.onward!.glass.under(opacity),
            isClear: departure.glass.isClear,
            contents: [departure],
          ),
      for (final MapEntry(key: union, value: body) in unions.entries)
        if ([
              for (final departure in departures)
                if (identical(departure.union, union)) departure,
            ]
            case [final first, ...] && final own when own.every(goesOn))
          _Given(
            identity: (first.identity.$1, union),
            rect: body.rect,
            velocity: body.velocity,
            from: body.from.under(opacity),
            isClear: union.glass.isClear,
            contents: own,
          ),
    ];
  }

  // Hands the glass of [given] to the bodies here it goes on as
  // ([GlassIslandLaw.successors]): an island's identity flies from it, and a
  // union's body starts there; none that keeps its own, one of [kept]. Glass
  // whose content was still leaving in it, one of [contents], goes back to the
  // body that content is from. Gives what each went on as.
  Map<(MotionNamespace, Object), _Successor> _succeed(
    List<_Given> given,
    List<_Departure> contents,
    Matrix4 toHost,
    Set<(MotionNamespace, Object)> kept,
  ) {
    if (given.isEmpty) return const {};
    bool takes(_GlassIslandState island) =>
        island._matches &&
        !_returned.containsKey(island._identity) &&
        !kept.contains(island._identity);
    final own = <({Object body, bool isClear, Rect rest})>[
      for (final island in _islands)
        if (island._unionSlot == null && takes(island))
          if (island._restRect() case final rest?)
            (body: island, isClear: island.widget.glass.isClear, rest: rest),
      for (final slot in _unions.values)
        if (slot.members.where(_islands.contains) case final members
            when members.every(takes))
          if (_boundsOf([for (final member in members) ?member._restRect()])
              case final rest?)
            (body: slot, isClear: slot.glass.isClear, rest: rest),
    ];
    int bodyOf((MotionNamespace, Object) identity) => own.indexWhere(
      (own) => switch (own.body) {
        _UnionSlot(:final members) => members.any(
          (member) => member._identity == identity,
        ),
        final body => body is _GlassIslandState && body._identity == identity,
      },
    );
    final back = <int, int>{};
    for (final content in contents) {
      final from = given.indexWhere(
        (body) => body.identity == content.successor!.identity,
      );
      final to = bodyOf(content.identity);
      if (from < 0 || to < 0 || back.containsValue(to)) continue;
      back.putIfAbsent(from, () => to);
    }
    final pairs = GlassIslandLaw.successors(
      [for (final body in given) body.rect],
      [for (final body in own) body.rest],
      given: back,
      alike: (from, to) => given[from].isClear == own[to].isClear,
    );
    final change = _change();
    return {
      for (final MapEntry(key: from, value: to) in pairs.entries)
        given[from].identity: (
          identity: _takeOver(
            own[to].body,
            given[from],
            own[to].rest,
            toHost,
            change,
          ),
          rest: own[to].rest,
        ),
    };
  }

  // [body], an island or a union's slot, goes on from [given] to [rest], where
  // it comes to rest, as though it had stood there as the last frame ended.
  // Gives its identity.
  (MotionNamespace, Object) _takeOver(
    Object body,
    _Given given,
    Rect rest,
    Matrix4 toHost,
    _FrameChange change,
  ) {
    final now = _clock.now;
    final from = MatrixUtils.transformRect(toHost, given.rect);
    if (body is _GlassIslandState) {
      _successions[body] = given;
      _before = {..._before, body: body._part.boxOf(from)};
      return body._identity;
    }
    final slot = body as _UnionSlot;
    slot.motion
      ..goOnFrom(
        now,
        given.from,
        bounds: from,
        velocity: given.velocity.transformed(toHost),
      )
      ..turnInto(
        now,
        given.from,
        shape: slot.members.first.widget.shape,
        size: rest.size,
        tint: slot.members.first._tint,
        animation: change.animation!.center,
        delay: change.wait,
      );
    final identity = (_namespace, slot);
    _gone[identity] = (rect: given.rect, inContainer: false);
    return identity;
  }

  // Where the island here that holds [identity] rests, for the content that
  // leaves in its glass.
  _Successor? _restOf((MotionNamespace, Object) identity) {
    for (final island in _islands) {
      if (island._identity != identity || island._unionSlot != null) continue;
      if (island._restRect() case final rest?) {
        return (identity: identity, rest: rest);
      }
    }
    return null;
  }

  // [content], of the island [body] was or of a member of its union, leaves
  // in that glass on its way to [successor]: a member's where it stands.
  _Departure _contentOf(
    _Departure content,
    _Given body,
    _Successor successor,
    RectAnimation animation,
  ) {
    final onward = content.onward!.content;
    final whole = content.union == null;
    final stood = content.presented.rect.shift(-body.rect.topLeft);
    return content.handedOver(
      animation: animation,
      union: null,
      momentum: GlassIslandMomentum(
        presence: onward.presence,
        presenceVelocity: onward.presenceVelocity,
        velocity: body.velocity,
      ),
      presented: SourceGeometry(rect: body.rect),
      content: whole
          ? null
          : (_) => switch (content.content(stood.size)) {
              final drawn? => _LeavingContent.standing(drawn.image, stood),
              null => null,
            },
      resting: body.rect.size,
      successor: successor,
    );
  }

  // This frame may move what the records hold: they are taken after it.
  void _recordAfterFrame() {
    _recordWanted = true;
    _armRecord();
  }

  void _armRecord() {
    if (_recordArmed) return;
    _recordArmed = true;
    // After the frame: once nothing lays out, where the islands stand, for
    // the next frame's change to find them; nothing draws from it.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _recordArmed = false;
      if (!mounted) return;
      final wanted = _recordWanted;
      _recordWanted = false;
      _record(wanted: wanted);
      if (_moving.isNotEmpty) {
        _recordAfterFrame();
      } else if (debugCheckIslandRecords) {
        _armRecord();
      }
    }, debugLabel: 'GlassContainer.before');
  }

  // After a frame that marked no change, which only
  // [debugCheckIslandRecords] records, it asserts the record stays.
  void _record({required bool wanted}) {
    if (kDebugMode) debugIslandRecords++;
    _anchor();
    _anchored = false;
    assert(
      wanted ||
          (_gone.isEmpty &&
              _slid.isEmpty &&
              _movedNow.isEmpty &&
              _moving.isEmpty),
      'A GlassContainer wrote a record in a frame that marked no change.',
    );
    _gone.clear();
    _slid.clear();
    _returned.clear();
    _successions.clear();
    _contentsBack.clear();
    final moving = {..._movedNow};
    _movedNow.clear();
    final host = _host;
    if (_slot != null && host != null && host.attached && host.hasSize) {
      _stoodOnScreen = host.getTransformTo(null);
    }
    var before = const <_GlassIslandState, Rect>{};
    final laidOut = <_GlassIslandState, Rect>{};
    ({Rect rect, Size size})? stood;
    if (host != null && host.attached && host.hasSize) {
      before = {};
      for (final island in _islands) {
        final rect = island._rectIn(host);
        if (rect == null) continue;
        before[island] = rect;
        laidOut[island] = island._laidOutFrom(rect, host);
      }
      stood = (rect: _standing(host), size: host.size);
    }
    for (final MapEntry(key: island, value: rect) in laidOut.entries) {
      final was = _laidOut[island];
      if (was != null && !_sameRect(was, rect)) moving.add(island);
    }
    assert(
      wanted || _keeps(before, laidOut, stood),
      'A GlassContainer recorded islands that moved in a frame that marked '
      'no change.',
    );
    assert(
      _resolvedInFrame || !debugCheckIslandRecords || _unionsHold(),
      'A GlassContainer left a frame unresolved in which a union moved.',
    );
    _resolvedInFrame = false;
    _before = before;
    _laidOut.addAll(laidOut);
    _stood = stood;
    _moving = moving;
  }

  // Whether a record holds what this one does. Where a container with no
  // islands stands holds nothing a change finds: the first island that
  // comes in finds it stood elsewhere and marks its frame.
  bool _keeps(
    Map<_GlassIslandState, Rect> before,
    Map<_GlassIslandState, Rect> laidOut,
    ({Rect rect, Size size})? stood,
  ) {
    bool same(Rect? a, Rect? b) =>
        a == null ? b == null : b != null && _sameRect(a, b);
    return before.length == _before.length &&
        before.entries.every(
          (entry) => same(_before[entry.key], entry.value),
        ) &&
        laidOut.entries.every(
          (entry) => same(_laidOut[entry.key], entry.value),
        ) &&
        (before.isEmpty ||
            same(stood?.rect, _stood?.rect) && stood?.size == _stood?.size);
  }

  // Whether each union's body stands over its members where they stand
  // now, as a resolve would place it: what a frame left unresolved keeps.
  bool _unionsHold() {
    final host = _host;
    if (host == null || !host.attached || !host.hasSize) return true;
    final inverse = Matrix4.tryInvert(host.getTransformTo(null));
    if (inverse == null) return true;
    final now = _clock.now;
    for (final slot in _unions.values) {
      final shown = <_GlassIslandState, Rect>{
        for (final member in slot.members)
          if (_islands.contains(member))
            if (member._shownRect() case final rect?)
              member: MatrixUtils.transformRect(inverse, rect),
      };
      if (shown.length != slot.shown.length) return false;
      for (final MapEntry(key: member, value: rect) in shown.entries) {
        final was = slot.shown[member];
        if (was == null || !_sameRect(was, rect)) return false;
      }
      final bounds = _boundsOf(shown.values);
      if (bounds == null) continue;
      final body = slot.motion.boundsAt(now);
      if (body == null || !_sameRect(body, bounds)) return false;
    }
    return true;
  }

  // Whether a finger presses a union's body, whose members ride it before
  // anything moves.
  bool _pressed() => _unions.values.any((slot) => !slot.motion.press.isAtRest);

  // Whether the container's motion may still move what a resolve places.
  bool _stirs() => !_motions.isSettled || _pressed();

  // In a round of the frame's resolve phase, whether it may find anything
  // to resolve: a change the container heard of that waits for it, a motion
  // that moved, or stirs, or did as the last resolve ended, or a place the
  // last resolve read, of the container or of an island, that is not where
  // it was. Nothing tells the container that a layout, a scroll or a
  // transform above an island moved it, so each round reads where they
  // stand, and only that.
  bool _wantsResolve(_RenderIslandHost host) {
    if (_motionMoved ||
        _restless ||
        _pressed() ||
        _underDirty ||
        _overDirty ||
        _matches.isNotEmpty ||
        _departures.isNotEmpty ||
        _toLeave.isNotEmpty ||
        _toReturn.isNotEmpty ||
        _retints.isNotEmpty ||
        (widget.controller?._carried ?? Offset.zero) != Offset.zero ||
        _liveLeaving.any(
          (island) => island._motion.leaves || island._releaseLeave != null,
        ) ||
        _slots.any((slot) => slot.motion.isActive)) {
      return true;
    }
    if (_seenPlaces.length != _islands.length) return true;
    if (_islands.isEmpty) return false;
    final seen = _seenHost;
    if (seen == null || !host.hasSize || seen.size != host.size) return true;
    for (final island in _islands) {
      final place = _seenPlaces[island];
      if (place == null) return true;
      final rect = island._rectIn(host);
      if (rect != place.rect ||
          rect != null && island._laidOutFrom(rect, host) != place.laidOut) {
        return true;
      }
    }
    return seen.standing != _standing(host);
  }

  // In the frame's resolve phase: a container that stands elsewhere, or at
  // another size, than it did as the last record was taken marks the frame.
  void _resolveStanding(_RenderIslandHost host) {
    final standing = _standing(host);
    _seenHost = (standing: standing, size: host.size);
    final stood = _stood;
    if (stood == null ||
        stood.size != host.size ||
        !_sameRect(stood.rect, standing)) {
      _recordAfterFrame();
    }
  }

  // Where [host] stands in the content of the scroll views above it, the
  // view's where there are none.
  static Rect _standing(RenderBox host) => MatrixUtils.transformRect(
    host.getTransformTo(null),
    Offset.zero & host.size,
  ).shift(scrollOffsetOf(host));

  // Whether two rects are one place, as far as anything draws.
  static bool _sameRect(Rect a, Rect b) =>
      (a.left - b.left).abs() < 1e-6 &&
      (a.top - b.top).abs() < 1e-6 &&
      (a.right - b.right).abs() < 1e-6 &&
      (a.bottom - b.bottom).abs() < 1e-6;

  // Once a frame, after its layout and before anything the last frame
  // recorded is read: a container laid out at another size than in the
  // last frame grew or shrank around its islands, which stand where they
  // stood in the content of the scroll views above it, or on screen, not
  // where they stood in the container, as a column bottom-aligned in a
  // container that wraps it stays put while the container grows upward.
  // What it keeps in its own coordinates moves back by as far as its edge
  // moved on each axis whose extent changed, less what its two edges moved
  // alike, which carries it whole, as a scroll, a parent's layout or a
  // keyboard inset does.
  void _anchor() {
    if (_anchored) return;
    final host = _host;
    final stood = _stood;
    if (host == null ||
        stood == null ||
        !host.attached ||
        !host.hasSize ||
        host.size == stood.size) {
      return;
    }
    _anchored = true;
    final toView = host.getTransformTo(null);
    final inverse = Matrix4.tryInvert(toView);
    if (inverse == null) return;
    final now = _standing(host);
    double own(double near, double far) {
      if (near.sign != far.sign) return near;
      return near.abs() > far.abs() ? near - far : 0;
    }

    final moved = Offset(
      host.size.width == stood.size.width ||
              (widget.controller?._ownsWidth ?? false)
          ? 0
          : own(now.left - stood.rect.left, now.right - stood.rect.right),
      host.size.height == stood.size.height
          ? 0
          : own(now.top - stood.rect.top, now.bottom - stood.rect.bottom),
    );
    final shift =
        MatrixUtils.transformPoint(inverse, -moved) -
        MatrixUtils.transformPoint(inverse, Offset.zero);
    if (shift.distanceSquared < 1e-12) return;
    _before = {
      for (final MapEntry(key: island, value: rect) in _before.entries)
        island: rect.shift(shift),
    };
    _laidOut.updateAll((_, rect) => rect.shift(shift));
    _gone.updateAll(
      (_, gone) => gone.inContainer
          ? (rect: gone.rect.shift(shift), inContainer: true)
          : gone,
    );
    for (final departure in _departures) {
      departure
        ..box = departure.box?.shift(shift)
        ..drawn = departure.drawn?.shift(shift);
    }
    for (final slot in _unions.values) {
      slot.shown = {
        for (final MapEntry(key: member, value: rect) in slot.shown.entries)
          member: rect.shift(shift),
      };
      slot.motion.carry(shift);
    }
    for (final slot in _slots) {
      slot.motion.carry(shift);
    }
    _leavingMembers.carry(shift);
  }

  // What the last frame recorded of the islands of unions, and the unions'
  // bodies, moved as [GlassContainerControllerInternal.carryUnions] asks.
  void _carryUnions(Offset Function(Object union)? offsetOf) {
    if (offsetOf == null) return;
    Offset of(_GlassIslandState? island) => switch (island?.widget.union) {
      final union? => offsetOf(union),
      null => Offset.zero,
    };
    _before = {
      for (final MapEntry(key: island, value: rect) in _before.entries)
        island: rect.shift(of(island)),
    };
    _laidOut.updateAll((island, rect) => rect.shift(of(island)));
    for (final departure in _departures) {
      final offset = of(departure.island);
      departure
        ..box = departure.box?.shift(offset)
        ..drawn = departure.drawn?.shift(offset);
      if (_gone[departure.identity] case (:final rect, inContainer: true)) {
        _gone[departure.identity] = (
          rect: rect.shift(offset),
          inContainer: true,
        );
      }
    }
    for (final MapEntry(:key, value: slot) in _unions.entries) {
      final offset = offsetOf(key.$2);
      slot.shown = {
        for (final MapEntry(key: member, value: rect) in slot.shown.entries)
          member: rect.shift(offset),
      };
      slot.motion.carry(offset);
    }
  }

  // The union whose body drew [island]'s glass in the last frame, if any:
  // that union, one element over its members' bounds, is a partner, not
  // the member (islands passport, union).
  _UnionSlot? _drawingUnion(_GlassIslandState island) {
    for (final slot in _unions.values) {
      if (slot.shown.containsKey(island)) return slot;
    }
    return null;
  }

  static Rect? _boundsOf(Iterable<Rect> rects) {
    Rect? bounds;
    for (final rect in rects) {
      bounds = bounds?.expandToInclude(rect) ?? rect;
    }
    return bounds;
  }

  // What an island coming in now may grow out of: the other islands and the
  // unions where they stood before the change, and the islands that left in
  // it with no island holding their identity, which are also [gone]; and the
  // islands that came in with it, where they are now, which it reaches a
  // partner through. [owners] names the island or union of each source.
  ({
    List<Rect> sources,
    List<Rect> joining,
    List<Rect> gone,
    Map<Rect, Object> owners,
  })
  _partnersOf(_GlassIslandState island) => _partnersBeside({island});

  // What the islands of [own], coming in as one body (a union born with
  // [union] its slot), may grow out of, as [_partnersOf] has it for one.
  ({
    List<Rect> sources,
    List<Rect> joining,
    List<Rect> gone,
    Map<Rect, Object> owners,
  })
  _partnersBeside(Set<_GlassIslandState> own, {_UnionSlot? union}) {
    _anchor();
    final sources = <Rect>[];
    final owners = <Rect, Object>{};
    final joining = <Rect>[];
    final gone = <Rect>[];
    final host = _host;
    final toGlobal = host == null || !host.attached
        ? null
        : host.getTransformTo(null);
    for (final other in _islands) {
      if (own.contains(other) || _drawingUnion(other) != null) continue;
      final before = _before[other];
      if (before != null && toGlobal != null) {
        final rect = other._part.bodyIn(
          MatrixUtils.transformRect(toGlobal, before),
        );
        sources.add(rect);
        owners[rect] = other;
      } else if (other._restRect() case final rect?) {
        joining.add(rect);
      }
    }
    if (toGlobal != null) {
      for (final slot in _unions.values) {
        if (identical(slot, union)) continue;
        final bounds = _boundsOf([
          for (final member in slot.shown.keys) ?_before[member],
        ]);
        if (bounds == null) continue;
        final rect = MatrixUtils.transformRect(toGlobal, bounds);
        sources.add(rect);
        owners[rect] = slot;
      }
    }
    for (final MapEntry(key: identity, value: (:rect, :inContainer))
        in _gone.entries) {
      if (_islands.any((other) => other._identity == identity)) continue;
      final shown = switch ((inContainer, toGlobal)) {
        (false, _) => rect,
        (true, final toGlobal?) => MatrixUtils.transformRect(toGlobal, rect),
        (true, null) => null,
      };
      if (shown == null) continue;
      sources.add(shown);
      gone.add(shown);
    }
    return (sources: sources, joining: joining, gone: gone, owners: owners);
  }

  // The islands that grew out of a partner or shrank into one in this
  // frame: each partner reacts once to all of its own in the container's
  // next resolve round, when every island of the change has found its own.
  final _matches = <_Match>[];

  void _matched(_Match match) {
    _matches.add(match);
    _host?.scheduleResolve();
  }

  List<_Match> _takeMatches() {
    final matches = List.of(_matches);
    _matches.clear();
    return matches;
  }

  // Each partner swells once for the islands that grew out of it or shrank
  // into it in the change, about its center for two or more, and is pushed
  // toward the islands that came in. Glass other content came into swells the
  // same way about its center (bars passport, item transitions: a capsule
  // swells as its items change), its contents blurred by their turn alone.
  void _react(List<_Match> matches) {
    if (matches.isEmpty) return;
    final byPartner = <Object, List<_Match>>{};
    for (final match in matches) {
      (byPartner[match.partner] ??= []).add(match);
    }
    final now = _clock.now;
    final change = _change();
    final style = change.variant.partner;
    for (final MapEntry(key: partner, value: own) in byPartner.entries) {
      final rect = own.first.rect;
      final anchor = GlassIslandLaw.pulseAnchor(rect, [
        for (final match in own) match.center,
      ]);
      final kick = GlassIslandLaw.kickOf(rect, [
        for (final match in own)
          if (match.meeting == .came) match.center,
      ], style.kickFactor);
      switch (partner) {
        case _UnionSlot(:final motion):
          motion.react(
            now,
            box: rect.size,
            anchor: anchor,
            kick: kick,
            style: style,
            delay: change.wait,
          );
        case _GlassIslandState(:final mounted) when mounted:
          final box = partner.context.findRenderObject();
          if (box is! RenderBox || !box.hasSize) continue;
          partner._motion.react(
            now,
            box: box.size,
            body: partner._part.bodyIn(Offset.zero & box.size),
            anchor: anchor,
            kick: kick,
            variant: change.variant,
            delay: change.wait,
          );
          if (!partner._motion.traits.reduceMotion &&
              !own.every((match) => match.meeting == .turned)) {
            partner._pulse.pulse(now, delay: change.wait);
          }
      }
    }
  }

  // The slot [island] leaves in, made as it first leaves: built in this
  // frame's resolve phase.
  _LeaveSlot _slotOf(_GlassIslandState island) =>
      island._slot ??= _newSlot(island.widget.glass, island.widget.role);

  _LeaveSlot _newSlot(Glass glass, GlassRole role, {bool hasGlass = true}) {
    final slot = _LeaveSlot(_motions, glass, role: role, hasGlass: hasGlass);
    _slots.add(slot);
    _overDirty = true;
    return slot;
  }

  void _letGo(_UnionSlot union) {
    _motions.letGo(union.motion);
    union.frame.dispose();
  }

  // Puts [island] in the union [key], or in none, where it was in [from].
  void _unite(
    _GlassIslandState island,
    _UnionKey? key, {
    _UnionKey? from,
  }) {
    if (from == key || _yielded) return;
    if (from != null) {
      final left = _unions[from];
      left?.members.remove(island);
      if (left != null && left.members.isEmpty && !left.leaving) {
        _unions.remove(from);
        _letGo(left);
        _underDirty = true;
      }
    }
    if (key != null) {
      final slot = _unions.putIfAbsent(key, () {
        _underDirty = true;
        return _UnionSlot(this, island.widget.glass);
      });
      if (!slot.members.contains(island)) slot.members.add(island);
    }
    _host?.scheduleResolve();
  }

  // What the frame's change asks of the container: a change inside
  // withGlassContainerAnimation, or with no animation of its own, runs the
  // container's own animation on its variant, the one the change names
  // first; one inside withAnimation or withSpring moves the glass on that
  // animation alone; and one inside withoutAnimation cuts. Under Reduce
  // Motion the container's own animation runs critically damped, with no
  // swell and no stagger. An island that layout moved slides as layout
  // does, on the animation of the enclosing transaction, or on the
  // container's own with none.
  _FrameChange _change() {
    if ((widget.controller?._ownsChanges ?? false) && _tookAt != _clock.now) {
      return _FrameChange(animation: null, variant: widget.variant);
    }
    if (widget.controller?._asked case (
      :final change,
      :final animation,
      unionOrigins: _,
    )) {
      if (change == null) {
        return _FrameChange(animation: null, variant: widget.variant);
      }
      if (animation == null) {
        return _changeOf(
          change,
          (change.variant ?? widget.variant).spring,
          change.delay,
        );
      }
      if (animation
          .resolve(reduceMotion: _motions.traits.reduceMotion)
          .isImmediate) {
        return _FrameChange(animation: null, variant: widget.variant);
      }
      final own = RectAnimation.all(animation);
      return _FrameChange(
        animation: own,
        moveAnimation: own,
        variant: change.variant ?? widget.variant,
        matches: change.matches,
        cutsUnmatchedInserts: change.cutsUnmatchedInserts,
        wait: change.delay,
      );
    }
    return _changeOf(
      MotionTransaction.layoutValue(_changeKey),
      MotionTransaction.layoutAnimation,
      MotionTransaction.layoutWait(_clock),
    );
  }

  // The change [asked] makes where layout moves on [given], [wait] seconds
  // from now.
  _FrameChange _changeOf(
    GlassContainerChange? asked,
    MotionAnimation? given,
    double wait,
  ) {
    if (given
            ?.resolve(reduceMotion: _motions.traits.reduceMotion)
            .isImmediate ??
        false) {
      return _FrameChange(animation: null, variant: widget.variant);
    }
    final layout = given == null ? null : RectAnimation.all(given);
    if (asked == null && layout != null) {
      return _FrameChange(
        animation: layout,
        moveAnimation: layout,
        variant: widget.variant,
        wait: wait,
      );
    }
    final variant = asked?.variant ?? widget.variant;
    final own = RectAnimation.all(variant.spring);
    return _FrameChange(
      animation: own,
      moveAnimation: layout ?? own,
      variant: variant,
      byContainer: !_motions.traits.reduceMotion,
      matches: asked?.matches ?? true,
      cutsUnmatchedInserts: asked?.cutsUnmatchedInserts ?? false,
      wait: wait,
    );
  }

  // Each union's body over its members' boxes, as they are laid out now.
  // Where islands joined or left it, a union whose body stood before moves
  // to its new bounds on the change's animation and swells as their partner
  // (islands passport, split and merge): an island split off grows out of
  // it and pushes it, an island merged into it shrinks its own glass into
  // it, an island that came into the container with it shows its content
  // from a fifth of its size, and one that left the container shrinks its
  // content into it, with no glass of its own. A union whose members all
  // came into the container in the change comes in as one body; one whose
  // last members left it leaves as one, until its body has gone. Otherwise
  // the body follows the layout. A press on an interactive member lifts
  // the body, the members' content with it.
  void _resolveUnions(_RenderIslandHost host) {
    if (_unions.isEmpty) return;
    final inverse = Matrix4.tryInvert(host.getTransformTo(null));
    if (inverse == null) return;
    Rect local(Rect global) => MatrixUtils.transformRect(inverse, global);
    final now = _clock.now;
    final wasInUnion = {for (final slot in _unions.values) ...slot.shown.keys};
    final carried = _carriedNow;
    late final appearance = _change().variant.appearance.under(
      _motions.traits,
    );
    final gone = <_UnionKey>[];
    for (final MapEntry(key: key, value: slot) in _unions.entries) {
      final shown = <_GlassIslandState, Rect>{
        for (final member in slot.members)
          if (_islands.contains(member))
            if (member._shownRect() case final rect?) member: local(rect),
      };
      final previous = slot.shown;
      slot.shown = shown;
      if (shown.isEmpty) {
        if (slot.leaving && slot.motion.leaves) {
          slot.frame.value = slot.motion.frameAt(now, slot.shape);
          continue;
        }
        if (slot.leaving) gone.add(key);
        slot.frame.value = const GlassFrame(rect: Rect.zero, opacity: 0);
        continue;
      }
      final first = shown.keys.first;
      slot.shape = first.widget.shape;
      if (!_drawsAlike(first.widget.glass, slot.glass)) {
        slot.glass = first.widget.glass;
        _underDirty = true;
      }
      final bounds = shown.values.reduce(
        (bounds, rect) => bounds.expandToInclude(rect),
      );
      slot.motion.tintTo(now, first._tint);
      var before = slot.motion.boundsAt(now);
      if (before == null) {
        _bear(
          slot,
          bounds,
          host,
          appearance,
          origin: widget.controller?._asked?.unionOrigins[key.$2],
        );
        slot.frame.value = slot.motion.frameAt(now, slot.shape);
        _liftMembers(slot, now);
        continue;
      }
      if (carried != Offset.zero) {
        slot.motion.carry(carried);
        before = before.shift(carried);
      }
      final joined = [
        for (final member in shown.keys)
          if (!previous.containsKey(member)) member,
      ];
      final left = [
        for (final member in previous.keys)
          if (!shown.containsKey(member)) member,
      ];
      if (slot.leaving) {
        slot.leaving = false;
        final change = _change();
        slot.motion.comeBack(
          now,
          appearance: appearance,
          animation: change.animation,
          delay: change.wait,
        );
      }
      final reshaped = joined.isNotEmpty || left.isNotEmpty;
      final moved = !reshaped && shown.keys.any(_slid.contains);
      final change = !(reshaped || moved) ? null : _change();
      final animation = moved ? change?.moveAnimation : change?.animation;
      slot.motion.follow(
        now,
        bounds,
        animation: animation,
        delay: change?.wait ?? 0,
      );
      if (reshaped && change != null && animation != null) {
        final split = [
          for (final island in left)
            if (_islands.contains(island) && island._union == null) island,
        ];
        for (final island in split) {
          _splitOff(island, before, animation, change, appearance);
        }
        for (final island in joined) {
          if (wasInUnion.contains(island)) continue;
          if (_before.containsKey(island)) {
            _mergeInto(island, bounds, animation, change, appearance);
          } else {
            _showMember(island, shown[island]!, before, change, appearance);
          }
        }
        if (change.byContainer) {
          final style = change.variant.partner;
          slot.motion.react(
            now,
            box: before.size,
            anchor: GlassIslandLaw.pulseAnchor(before, [
              for (final island in joined) shown[island]!.center,
              for (final island in left) previous[island]!.center,
            ]),
            kick: GlassIslandLaw.kickOf(before, [
              for (final island in split) previous[island]!.center,
            ], style.kickFactor),
            style: style,
            delay: change.wait,
          );
        }
      }
      slot.frame.value = slot.motion.frameAt(now, slot.shape);
      _liftMembers(slot, now);
    }
    if (gone.isEmpty) return;
    for (final key in gone) {
      if (_unions.remove(key) case final slot?) {
        slot.members.clear();
        _letGo(slot);
      }
    }
    _underDirty = true;
  }

  // A union seen for the first time, its members laid out at [bounds]. One
  // whose members all came into the container in the frame's change comes
  // in as one body, as an island does (islands passport, per-change
  // resolution: a union is one element): it grows out of the neighbour the
  // law gives its bounds, which swells and is pushed, or materializes, from
  // [origin] where the change gives one; its members' content comes in with
  // it, held as it is. Any other stands at once.
  void _bear(
    _UnionSlot slot,
    Rect bounds,
    _RenderIslandHost host,
    GlassIslandAppearance appearance, {
    Rect? origin,
  }) {
    final now = _clock.now;
    final members = slot.shown;
    final whole =
        _settled &&
        members.keys.every(
          (member) => !_before.containsKey(member) && !member._motion.flies,
        );
    final change = whole ? _change() : null;
    final animation = change?.animation;
    final toGlobal = host.getTransformTo(null);
    final inverse = Matrix4.tryInvert(toGlobal);
    if (change == null || animation == null || inverse == null) {
      slot.motion.follow(now, bounds);
      return;
    }
    final first = members.keys.first;
    final global = MatrixUtils.transformRect(toGlobal, bounds);
    final partners = _partnersBeside(members.keys.toSet(), union: slot);
    final plan = _planInsert(
      global,
      first,
      change: change,
      partners: partners,
      traits: _motions.traits,
    );
    if (plan case GlassIslandMatches(:final partner?) when change.byContainer) {
      if (partners.owners[partner] case final owner?) {
        _matched(_Match(owner, partner, global.center, .came));
      }
    }
    slot.motion.appear(
      now,
      bounds,
      plan: switch (plan) {
        GlassIslandMatches(:final partnerEnd, :final delay) =>
          GlassIslandMatches(
            MatrixUtils.transformRect(inverse, partnerEnd),
            delay: delay,
          ),
        _ => plan,
      },
      from: origin,
      animation: animation,
      appearance: appearance,
      delay: change.wait,
    );
    final materializes = plan is GlassIslandMaterializes;
    if (!materializes && plan is! GlassIslandMatches) return;
    final comes = materializes && origin != null
        ? origin.center - bounds.center
        : Offset.zero;
    final hold = plan is GlassIslandMatches ? plan.delay : 0.0;
    final grown = Size(
      appearance.materializeScale(bounds.width, 0),
      appearance.materializeScale(bounds.height, 0),
    );
    for (final MapEntry(key: member, value: rest) in members.entries) {
      member._motion
        ..size = rest.size
        ..showContent(
          now,
          from: materializes
              ? _scaledAbout(
                  rest,
                  bounds.center,
                  grown,
                ).shift(comes - rest.topLeft)
              : appearance.grownFrom(rest, rest).shift(-rest.topLeft),
          animation: animation.center,
          fades: materializes || appearance.fadesMatches,
          blur: appearance.blur,
          delay: change.wait + hold,
        );
    }
  }

  // The partners of an island at [rect] in the order the law reads them. The
  // islands of two containers of a slot have no order between them, and lie
  // over each other: there the one with the nearest center comes first.
  Iterable<Rect> _nearestFirst(Rect rect, Iterable<Rect> partners) {
    if (_tookAt != _clock.now) return partners;
    double away(Rect partner) => (partner.center - rect.center).distanceSquared;
    return partners.toList()..sort((a, b) => away(a).compareTo(away(b)));
  }

  // What [island], or a union born whole with [island] first, does as it
  // comes in at [rest], in global coordinates, in [change]: the law's plan
  // for it beside [partners], as the change has it.
  GlassIslandPlan _planInsert(
    Rect rest,
    _GlassIslandState island, {
    required _FrameChange change,
    required ({
      List<Rect> sources,
      List<Rect> joining,
      List<Rect> gone,
      Map<Rect, Object> owners,
    })
    partners,
    required MotionTraits traits,
  }) {
    final host = _host;
    return change.planOf(
      GlassIslandLaw.insertion(
        rest,
        transition: island.widget.transition,
        hasId: island.widget.id != null,
        others: _nearestFirst(rest, partners.sources),
        joining: partners.joining,
        changing: partners.gone,
        spacing: widget.spacing ?? 0,
        animates: true,
        traits: traits,
        staggers: change.byContainer,
        container: host != null && host.hasSize ? host.size : Size.zero,
        variant: change.variant,
      ),
      inserted: true,
    );
  }

  // [rect] scaled about [center] by [scale] on each axis.
  static Rect _scaledAbout(Rect rect, Offset center, Size scale) =>
      Rect.fromLTRB(
        center.dx + (rect.left - center.dx) * scale.width,
        center.dy + (rect.top - center.dy) * scale.height,
        center.dx + (rect.right - center.dx) * scale.width,
        center.dy + (rect.bottom - center.dy) * scale.height,
      );

  // [rect] inside [from] moved to where it stands inside [to] as [from]
  // turns into [to].
  static Rect _carried(Rect rect, Rect from, Rect to) {
    double x(double at) => from.width > 0
        ? to.left + (at - from.left) * to.width / from.width
        : to.center.dx;
    double y(double at) => from.height > 0
        ? to.top + (at - from.top) * to.height / from.height
        : to.center.dy;
    return Rect.fromLTRB(
      x(rect.left),
      y(rect.top),
      x(rect.right),
      y(rect.bottom),
    );
  }

  // [island] came into the container in the change as a member of a union
  // whose body stood at [union]: it has no glass of its own, and its content
  // grows from a fifth of its size where it would grow out of the union, its
  // appearance held for the stagger under the container's own animation
  // (islands passport, timing: what a match holds is its appearance, content
  // scale 0.2 to 1 and blur 10 to 0). A change that matches nothing
  // materializes it in place, and one that also cuts unmatched islands shows
  // it at once.
  void _showMember(
    _GlassIslandState island,
    Rect rest,
    Rect union,
    _FrameChange change,
    GlassIslandAppearance appearance,
  ) {
    final animation = change.animation;
    if (animation == null) return;
    final host = _host;
    final grows = GlassIslandMatches(
      appearance.grownFrom(rest, union),
      partner: union,
      delay: change.byContainer && host != null
          ? change.variant.stagger(
              GlassIslandLaw.matchOffset(rest, union),
              host.size,
            )
          : 0,
    );
    final (from, hold, fades) = switch (change.planOf(grows, inserted: true)) {
      GlassIslandMatches(:final partnerEnd, :final delay) => (
        partnerEnd,
        delay,
        appearance.fadesMatches,
      ),
      GlassIslandMaterializes() => (
        _scaledAbout(
          rest,
          rest.center,
          Size(
            appearance.materializeScale(rest.width, 0),
            appearance.materializeScale(rest.height, 0),
          ),
        ),
        0.0,
        true,
      ),
      _ => (null, 0.0, false),
    };
    if (from == null) return;
    final back = _contentsBack.remove(island._identity);
    island._motion
      ..size = rest.size
      ..showContent(
        _clock.now,
        from: from.shift(-rest.topLeft),
        animation: animation.center,
        fades: fades,
        blur: appearance.blur,
        delay: back == null ? change.wait + hold : 0,
        start: back,
      );
  }

  // Each member of [slot] draws its content lifted with the union's body by
  // a press on it, about the body's center.
  void _liftMembers(_UnionSlot slot, double now) {
    final press = slot.motion.press;
    final bounds = slot.motion.boundsAt(now);
    final center = bounds == null
        ? null
        : GlassIslandLaw.unionRect(slot.shape, bounds).center;
    for (final MapEntry(key: member, value: rect) in slot.shown.entries) {
      member._liftBy(
        press.isAtRest || center == null
            ? null
            : (
                anchor: center - rect.topLeft,
                box: rect.size,
                scaleX: press.scaleX,
                scaleY: press.scaleY,
                lean: press.lean,
              ),
      );
    }
  }

  // [island] left the union whose body stood at [union], in the container's
  // coordinates, and stays in the container: its glass grows out of the
  // union as one coming in grows out of its partner, holding its
  // appearance for the stagger under the container's own animation.
  void _splitOff(
    _GlassIslandState island,
    Rect union,
    RectAnimation animation,
    _FrameChange change,
    GlassIslandAppearance appearance,
  ) {
    final host = _host;
    final box = island.context.findRenderObject();
    if (host == null || box is! RenderBox || !box.hasSize) return;
    final rest = island._rectIn(host);
    if (rest == null) return;
    final start = appearance.grownFrom(rest, union);
    final now = _clock.now;
    island._motion
      ..size = box.size
      ..growFrom(
        now,
        start.shift(-rest.topLeft),
        animation,
        delay: change.wait,
      );
    if (appearance.fadesMatches) {
      final hold = change.byContainer
          ? change.variant.stagger(
              GlassIslandLaw.matchOffset(rest, union),
              host.size,
            )
          : 0.0;
      island._motion.fadeIn(
        now,
        animation.center,
        appearance: appearance,
        delay: change.wait + hold,
      );
    }
  }

  // [island] stood on its own in the last frame and joined a union whose
  // body now spans [union]: its own glass shrinks into the union, in its
  // leave slot, while its content stays with it.
  void _mergeInto(
    _GlassIslandState island,
    Rect union,
    RectAnimation animation,
    _FrameChange change,
    GlassIslandAppearance appearance,
  ) {
    final was = _before[island];
    if (was == null) return;
    final now = _clock.now;
    _slotOf(island)
      ..identity = null
      ..departure = null
      ..startedAt = now
      ..showContent(null)
      ..motion.leave(
        now,
        from: was,
        plan: GlassIslandMatches(appearance.grownFrom(was, union)),
        shape: island.widget.shape,
        animation: animation,
        appearance: appearance,
        tint: island._tint,
        delay: change.wait,
      );
  }

  void _restyle(_LeaveSlot slot, Glass glass) {
    if (slot.glass == glass) return;
    slot.glass = glass;
    _overDirty = true;
    _host?.scheduleResolve();
  }

  // An island has gone for good: its slot goes once nothing leaves in it.
  void _release(_LeaveSlot slot) {
    slot.retired = true;
    _dropRetired();
  }

  // A slot whose body has come to rest lets its content go, and the slot of
  // an island that has gone goes; an island leaving on its own body hides
  // it once it rests and ends its leave, which lets its presence owner let
  // it go, as does one that leaves with nothing to draw.
  void _settle() {
    final now = _clock.now;
    for (final slot in _slots) {
      slot.motion.hideAtRest(now);
      if (!slot.motion.isActive) slot.showContent(null);
    }
    for (final island in _liveLeaving) {
      island._motion.hideLeaveAtRest(now);
      if (!island._motion.leaves) island._endLeave();
    }
    _dropRetired();
  }

  // [island]'s presence owner lets it go and keeps it built while it leaves:
  // it is no longer one of the container's islands, its union drops it at
  // once, and in the frame's resolve phase it leaves by the law on its own
  // body, its content live.
  void _leaveLive(_GlassIslandState island) {
    _dismiss(island);
    if (_yielded) {
      _liveLeaving.add(island);
      _host?.scheduleResolve();
      return;
    }
    // The owner moved the island to keep it, which its identity heard as a
    // departure.
    _departures.removeWhere(
      (departure) => identical(departure.island, island),
    );
    _liveLeaving.add(island);
    _toReturn.remove(island);
    _toLeave.add(island);
    final before = _before[island];
    if (before != null) {
      _gone[island._identity] = (rect: before, inContainer: true);
      _recordAfterFrame();
    }
    _host?.scheduleResolve();
  }

  // [island]'s presence owner takes it back while it leaves: it turns back
  // from where its leave has it in the frame's resolve phase.
  void _comeBack(_GlassIslandState island) {
    if (!_liveLeaving.remove(island)) return;
    _admit(island);
    if (_yielded) return;
    _gone.remove(island._identity);
    final union = island._union;
    if (union != null && !identical(_unions[union], island._unionSlot)) {
      _unite(island, union);
      island._unionSlot = _unions[union];
    }
    if (_toLeave.remove(island)) return;
    _toReturn.add(island);
    _host?.scheduleResolve();
  }

  // [island] moved with a global key and came back in the same build: what
  // its identity heard as a departure when it was taken out is none.
  void _moved(_GlassIslandState island) {
    final count = _departures.length;
    _departures.removeWhere((departure) => identical(departure.island, island));
    if (_departures.length != count) _gone.remove(island._identity);
  }

  void _admit(_GlassIslandState island) {
    if (_yielded) {
      if (!_waiting.add(island)) return;
      island._motion.vanish();
      island._participant.away = true;
    } else {
      if (!_islands.add(island)) return;
      _recordAfterFrame();
    }
    if (_islands.length + _waiting.length == 1) _stir();
  }

  void _dismiss(_GlassIslandState island) {
    if (!_waiting.remove(island)) {
      if (!_islands.remove(island)) return;
      _recordAfterFrame();
    }
    if (_islands.isEmpty && _waiting.isEmpty) _stir();
  }

  void _forget(_GlassIslandState island) {
    _liveLeaving.remove(island);
    _toLeave.remove(island);
    _toReturn.remove(island);
    _laidOut.remove(island);
    _movedNow.remove(island);
    _slid.remove(island);
  }

  // In the frame's resolve phase: each island that came back while it left
  // turns back from where its leave has it, as its box now stands. One
  // that grows again out of the neighbour it shrank into under the
  // container's own animation makes that neighbour swell and push once
  // more (islands passport, interruption).
  void _resolveReturns(_RenderIslandHost host) {
    if (_toReturn.isEmpty) return;
    final returning = List.of(_toReturn);
    _toReturn.clear();
    final change = _change();
    final now = _clock.now;
    for (final island in returning) {
      if (!island.mounted) continue;
      final appearance = change.variant.appearance.under(
        island._motion.traits,
      );
      final was = _laidOut[island];
      final laidOut = island._laidOutIn(host);
      if (laidOut != null) _laidOut[island] = laidOut;
      final regrows = island._motion.comeBack(
        now,
        appearance: appearance,
        offset: was == null || laidOut == null
            ? Offset.zero
            : was.topLeft - laidOut.topLeft,
        animation: change.animation,
        delay: change.wait,
      );
      if (regrows && change.byContainer) _rematch(island, change);
    }
  }

  // [island] grows again out of the neighbour the law gives it now: that
  // neighbour reacts as to an island coming in.
  void _rematch(_GlassIslandState island, _FrameChange change) {
    final rest = island._restRect();
    if (rest == null) return;
    final partners = _partnersOf(island);
    final plan = _planInsert(
      rest,
      island,
      change: change,
      partners: partners,
      traits: island._motion.traits,
    );
    if (plan case GlassIslandMatches(:final partner?)) {
      if (partners.owners[partner] case final owner?) {
        _matched(_Match(owner, partner, rest.center, .came));
      }
    }
  }

  // How far [GlassContainerController.carry] moved the islands in this
  // frame.
  Offset _carriedNow = Offset.zero;

  // In the frame's resolve phase: each island present before and after the
  // change whose place layout moved slides from where it was drawn to its
  // new place, on the frame's move animation, with no swell (islands
  // passport: a reused island just moves). One that moved in the frame
  // before too, with no transaction, follows the layout as it goes; one
  // whose identity flies is moved by its flight. A carry is no move.
  void _resolveMoves(_RenderIslandHost host) {
    _seenPlaces.clear();
    if (!_settled) return;
    _FrameChange? change;
    final now = _clock.now;
    final transaction =
        MotionTransaction.layoutAnimation != null ||
        widget.controller?._asked != null;
    final carried = _carriedNow;
    for (final island in _islands) {
      final rect = island._rectIn(host);
      if (rect == null) {
        _seenPlaces[island] = (rect: null, laidOut: null);
        continue;
      }
      final before = _before[island];
      if (before == null || !_sameRect(before, rect)) _recordAfterFrame();
      final laidOut = island._laidOutFrom(rect, host);
      _seenPlaces[island] = (rect: rect, laidOut: laidOut);
      final was = _laidOut[island]?.shift(carried);
      _laidOut[island] = laidOut;
      if (was == null || _sameRect(was, laidOut)) continue;
      _movedNow.add(island);
      _recordAfterFrame();
      if (island._motion.flies) continue;
      if (!transaction && _moving.contains(island)) continue;
      change ??= _change();
      final animation = change.moveAnimation;
      island._motion.slide(
        now,
        from: was,
        to: laidOut,
        animation: animation,
        delay: change.wait,
      );
      if (animation != null) _slid.add(island);
    }
  }

  void _dropRetired() {
    _slots.removeWhere((slot) {
      if (!slot.retired || slot.motion.isActive) return false;
      _motions.letGo(slot.motion);
      _overDirty = true;
      return true;
    });
  }

  @override
  void dispose() {
    _slot?.turns.leave(this);
    _route?.animation?.removeStatusListener(_routeMoved);
    for (final slot in _slots) {
      slot.showContent(null);
    }
    for (final union in _unions.values) {
      union.frame.dispose();
    }
    _leavingMembers.clear();
    super.dispose();
  }

  // In the frame's resolve phase, once it has written this frame's frames:
  // a layer whose unions or slots changed is built again in this frame's
  // layout, and so are the unions' bodies when one this phase moved turns
  // apart or blurred, so a body stands, and stands where it draws, in the
  // frame that decides it. A frame the clock writes reaches a body before
  // the build, where the body places itself.
  void _buildBodies() {
    if (_under case final under?
        when _underDirty ||
            _builtUnions.any(
              (slot) => slot.builtAs != _placementOf(slot.frame.value),
            )) {
      _underDirty = false;
      under.rebuild();
    }
    if (_over case final over? when _overDirty) {
      _overDirty = false;
      over.rebuild();
    }
  }

  Widget _buildUnder() {
    _builtUnions = [..._unions.values];
    for (final slot in _builtUnions) {
      slot.builtAs = _placementOf(slot.frame.value);
    }
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        for (final slot in _builtUnions)
          GlassSurface.written(
            key: ObjectKey(slot),
            frame: slot.frame,
            glass: slot.glass,
            child: const SizedBox.expand(),
          ),
        _MemberLeavesView(_leavingDrawn),
      ],
    );
  }

  Widget _buildOver() => Stack(
    clipBehavior: Clip.none,
    fit: StackFit.expand,
    children: [
      for (final slot in _slots)
        if (slot.hasGlass)
          GlassSurface.live(
            key: ObjectKey(slot),
            frame: slot.frame,
            role: slot.role,
            glass: slot.glass,
            child: _LeavingContentImage(slot.content, slot.contentFrame),
          )
        else
          GlassClip.live(
            key: ObjectKey(slot),
            frame: slot.frame,
            child: _LeavingContentImage(
              slot.content,
              slot.contentFrame,
              body: slot.frame,
            ),
          ),
    ],
  );

  // Islands whose tint changed alone in this frame, which mix to it on the
  // change's spring in the frame's resolve phase.
  final _retints = <_GlassIslandState>{};

  void _retint(_GlassIslandState island) {
    _retints.add(island);
    _host?.scheduleResolve();
  }

  // In the frame's resolve phase, before the unions draw: each tint that
  // changed alone mixes on the change's spring, the container's where the
  // change has none, and so does the body of the union it was first of.
  void _resolveTints() {
    if (_retints.isEmpty) return;
    final change = _change();
    final animation = change.animation?.center;
    final now = _clock.now;
    for (final island in _retints) {
      if (!island.mounted) continue;
      island._motion.tintTo(
        now,
        island._tint,
        animation: animation,
        delay: change.wait,
      );
      if (island._unionSlot case final slot?
          when slot.shown.keys.firstOrNull == island) {
        slot.motion.tintTo(
          now,
          island._tint,
          animation: animation,
          delay: change.wait,
        );
      }
    }
    _retints.clear();
  }

  // Whether a union's body drawn in [a] looks as one in [b] once its frame
  // carries the tint ([GlassUnionMotion.tintTo]): the flat renderer rims a
  // tinted body apart from an untinted one.
  static bool _drawsAlike(Glass a, Glass b) =>
      a.isClear == b.isClear && (a.tint == null) == (b.tint == null);

  // The slot whose body still leaves as [identity] from an earlier change,
  // if any: one that left in this change leaves beside the island.
  _LeaveSlot? _leavingAs((MotionNamespace, Object) identity) {
    final now = _clock.now;
    for (final slot in _slots) {
      if (slot.identity == identity &&
          slot.hasGlass &&
          slot.startedAt < now &&
          slot.motion.isActive) {
        return slot;
      }
    }
    return null;
  }

  // Stops the body of [identity] still leaving from an earlier change, and
  // gives where it stands on screen and how it moves there, or null where it
  // does not turn back.
  (Rect, GlassIslandMomentum)? _turnBack((MotionNamespace, Object) identity) {
    if (_returned.remove(identity) case final returned?) return returned;
    final ghost = _leavingAs(identity);
    if (ghost == null) return null;
    final now = _clock.now;
    final momentum = ghost.motion.momentumAt(now);
    final rect = ghost.motion.rectAt(now);
    ghost.motion.stop();
    final host = _host;
    if (momentum == null || host == null) return null;
    final toGlobal = host.getTransformTo(null);
    return (
      MatrixUtils.transformRect(toGlobal, rect),
      GlassIslandMomentum(
        presence: momentum.presence,
        presenceVelocity: momentum.presenceVelocity,
        velocity: momentum.velocity.transformed(toGlobal),
      ),
    );
  }

  void _depart(_Departure departure) {
    _departures.add(departure);
    if (departure.animation != null) {
      _gone[departure.identity] = switch (departure.drawn) {
        final drawn? => (rect: drawn, inContainer: true),
        null => (rect: departure.presented.rect, inContainer: false),
      };
      _recordAfterFrame();
    }
    _host?.scheduleResolve();
  }

  // A participant elsewhere, such as a bar's capsule, took the identity of
  // an island that left in this frame or leaves still built: the glass
  // flies there, so the container draws none of it leaving, whichever of
  // the two resolved first. A body of the same identity from an earlier
  // frame keeps leaving.
  void _taken((MotionNamespace, Object) identity) {
    final now = _clock.now;
    _departures.removeWhere((departure) => departure.identity == identity);
    for (final island in _liveLeaving) {
      if (island._identity == identity) island._motion.vanish();
    }
    _gone.remove(identity);
    for (final slot in _slots) {
      if (slot.identity == identity && slot.startedAt == now) {
        slot.motion.stop();
      }
    }
    for (final union in _unions.values) {
      if (union.left case (:final at, :final identities)
          when at == now && identities.contains(identity)) {
        _gone.remove((_namespace, union));
        union.motion.vanish();
      }
    }
  }

  // In the frame's resolve phase: an island that left with no island of
  // the container taking its identity leaves as the law says, in its slot,
  // or on its own body where its presence owner keeps it built. A member of
  // a union that keeps others leaves no glass of its own: its content
  // shrinks into the union. The last members of a union leave as one body,
  // their content with it.
  void _resolve(_RenderIslandHost host) {
    if (_departures.isEmpty && _toLeave.isEmpty) return;
    final departures = List.of(_departures);
    _departures.clear();
    final now = _clock.now;
    final change = _change();
    final toGlobal = host.getTransformTo(null);
    for (final island in _toLeave) {
      if (island._liveDeparture(host, toGlobal, change.animation)
          case final departure?) {
        departures.add(departure);
      } else {
        island._motion.vanish();
      }
    }
    _toLeave.clear();
    final inverse = Matrix4.tryInvert(toGlobal);
    if (!_settled || inverse == null) {
      for (final departure in departures) {
        departure.live?._motion.vanish();
      }
      return;
    }
    Rect local(Rect global) => MatrixUtils.transformRect(inverse, global);
    // An island of the container that holds the identity now takes the
    // glass over, unless Prefer Cross-Fade refuses the match: then the one
    // that left still leaves.
    bool reused(_Departure departure) =>
        !_motions.traits.prefersCrossFade &&
        _islands.any((island) => island._identity == departure.identity);
    final islands = <_Departure>[];
    final contents = <_Departure>[];
    final members = <_Departure>[];
    final wholes = <_UnionSlot, List<_Departure>>{};
    // A participant elsewhere took the identity from an island that still
    // showed it, as a page's island takes a bar's capsule before the bar
    // lets the capsule go: the glass flew there, unless Prefer Cross-Fade
    // refused the match.
    bool flownAway(_Departure departure) =>
        !_motions.traits.prefersCrossFade &&
        (departure.live?._participant.membership?.hidden ?? false) &&
        !_islands.any((island) => island._identity == departure.identity);
    for (final departure in departures) {
      final union = departure.union;
      if (departure.animation == null ||
          flownAway(departure) ||
          (widget.controller?.leavesAtOnce.contains(departure.identity.$2) ??
              false)) {
        departure.live?._motion.vanish();
      } else if (departure.successor != null) {
        contents.add(departure);
      } else if (union == null) {
        islands.add(departure);
      } else if (reused(departure)) {
        departure.live?._motion.vanish();
      } else if (union.members.any(_islands.contains)) {
        members.add(departure);
      } else {
        (wholes[union] ??= []).add(departure);
      }
    }
    final bodies = {
      for (final MapEntry(key: union, value: own) in wholes.entries)
        union: switch (union.motion.boundsAt(now)) {
          final bounds? => MatrixUtils.transformRect(toGlobal, bounds),
          null => _boundsOf([
            for (final departure in own) departure.shownThrough(toGlobal),
          ])!,
        },
    };
    // A member is no element of its own: an island coming in grows out of
    // the body of a union that left whole, not out of its members.
    for (final departure in [
      ...members,
      ...wholes.values.expand((own) => own),
    ]) {
      _gone.remove(departure.identity);
    }
    for (final MapEntry(key: union, value: body) in bodies.entries) {
      _gone[(_namespace, union)] = (rect: body, inContainer: false);
      _recordAfterFrame();
    }
    final leaving = <(Object, Rect)>[
      for (final departure in islands)
        if (!reused(departure)) (departure, departure.shownThrough(toGlobal)),
      for (final MapEntry(key: union, value: body) in bodies.entries)
        (union, body),
    ];
    // What stands after the change: each island of no union, and each union
    // with a member left as one body, one born in the change included.
    final survivors = <Rect, Object>{
      for (final island in _islands)
        if (island._unionSlot == null)
          if (island._restRect() case final rect?) rect: island,
    };
    for (final slot in _unions.values) {
      final bounds = _boundsOf([
        for (final member in slot.members)
          if (_islands.contains(member)) ?member._restRect(),
      ]);
      if (bounds != null) survivors[bounds] = slot;
    }
    final appearance = change.variant.appearance.under(_motions.traits);
    GlassIslandPlan removal(
      Object leaver,
      Rect presented, {
      required GlassIslandTransition transition,
      required bool hasId,
      bool reused = false,
    }) => change.planOf(
      GlassIslandLaw.removal(
        presented,
        transition: transition,
        hasId: hasId,
        others: _nearestFirst(presented, survivors.keys),
        leaving: [
          for (final (other, rect) in leaving)
            if (!identical(other, leaver)) rect,
        ],
        spacing: widget.spacing ?? 0,
        animates: true,
        traits: _motions.traits,
        reused: reused,
        variant: change.variant,
      ),
      inserted: false,
    );
    void react(GlassIslandPlan plan, Rect presented) {
      if (plan case GlassIslandMatches(:final partner?)
          when change.byContainer) {
        if (survivors[partner] case final owner?) {
          _matched(_Match(owner, partner, presented.center, .left));
        }
      }
    }

    GlassIslandPlan inside(GlassIslandPlan plan) => switch (plan) {
      GlassIslandMatches(:final partnerEnd) => GlassIslandMatches(
        local(partnerEnd),
      ),
      _ => plan,
    };
    GlassIslandMomentum? inHost(GlassIslandMomentum? momentum) =>
        momentum == null
        ? null
        : GlassIslandMomentum(
            presence: momentum.presence,
            presenceVelocity: momentum.presenceVelocity,
            velocity: momentum.velocity.transformed(inverse),
          );
    for (final departure in contents) {
      final from = local(departure.presented.rect);
      final content = departure.content(from.size);
      if (content == null) continue;
      _newSlot(departure.glass, departure.role, hasGlass: false)
        ..retired = true
        ..identity = departure.identity
        ..departure = departure
        ..startedAt = now
        ..showContent(content)
        ..motion.leave(
          now,
          from: from,
          resting: departure.resting,
          plan: GlassIslandMatches(local(departure.successor!.rest)),
          shape: departure.shape,
          animation: departure.animation!,
          appearance: appearance.ofContent(content.size),
          momentum: inHost(departure.momentum),
          delay: change.wait,
        );
    }
    for (final departure in islands) {
      final animation = departure.animation!;
      final live = departure.live;
      final momentum = inHost(departure.momentum);
      final shown = departure.shownThrough(toGlobal);
      final plan = removal(
        departure,
        shown,
        transition: departure.transition,
        hasId: departure.hasId,
        reused: reused(departure),
      );
      if (plan is GlassIslandStays || plan is GlassIslandCut) {
        live?._motion.vanish();
        continue;
      }
      react(plan, shown);
      final island = departure.island;
      final rest = switch (_before[island]) {
        final box? when departure.holds => departure.part.bodyIn(box),
        _ => null,
      };
      final from = rest ?? departure.drawn ?? local(shown);
      final localPlan = inside(plan);
      final box = live?._rectIn(host);
      if (live != null && box != null) {
        final part = departure.part;
        Rect inBox(Rect body) => part.boxOf(body).shift(-box.topLeft);
        live._motion.leave(
          now,
          from: inBox(from),
          plan: switch (localPlan) {
            GlassIslandMatches(:final partnerEnd) => GlassIslandMatches(
              inBox(partnerEnd),
            ),
            _ => localPlan,
          },
          animation: animation,
          appearance: appearance,
          tint: departure.tint,
          momentum: momentum == null
              ? null
              : GlassIslandMomentum(
                  presence: momentum.presence,
                  presenceVelocity: momentum.presenceVelocity,
                  velocity: part.boxVelocity(momentum.velocity),
                ),
          delay: change.wait,
        );
        continue;
      }
      live?._motion.vanish();
      final slot = island == null
          ? (_newSlot(departure.glass, departure.role)..retired = true)
          : _slotOf(island);
      slot
        ..identity = departure.identity
        ..departure = departure
        ..startedAt = now
        ..showContent(departure.content(from.size))
        ..motion.leave(
          now,
          from: from,
          resting: departure.resting,
          plan: localPlan,
          shape: departure.shape,
          animation: animation,
          appearance: appearance,
          tint: departure.tint,
          momentum: momentum,
          delay: change.wait,
        );
    }
    for (final departure in members) {
      final union = departure.union!;
      final rest = _boundsOf([
        for (final member in union.members)
          if (_islands.contains(member)) ?member._restRect(),
      ]);
      final rect = _memberBox(departure, host, local);
      if (rest == null) {
        departure.live?._motion.vanish();
        continue;
      }
      _leaveContent(
        departure,
        rect,
        to: appearance.grownFrom(rect, local(rest)),
        animation: departure.animation!.center,
        fades: appearance.fadesMatches,
        blur: appearance.blur,
        delay: change.wait,
      );
    }
    for (final MapEntry(key: union, value: own) in wholes.entries) {
      final body = bodies[union]!;
      final first = own.firstWhere(
        (departure) => identical(departure.island, union.members.firstOrNull),
        orElse: () => own.first,
      );
      final plan = removal(
        union,
        body,
        transition: first.transition,
        hasId: first.hasId,
      );
      final animation = first.animation!;
      final localPlan = inside(plan);
      final bounds = local(body);
      union
        ..leaving = true
        ..left = (
          at: now,
          identities: {for (final departure in own) departure.identity},
        )
        ..motion.leave(
          now,
          plan: localPlan,
          animation: animation,
          appearance: appearance,
          delay: change.wait,
        );
      if (localPlan is! GlassIslandMatches &&
          localPlan is! GlassIslandMaterializes) {
        for (final departure in own) {
          departure.live?._motion.vanish();
        }
        continue;
      }
      react(plan, body);
      final end = switch (localPlan) {
        GlassIslandMatches(:final partnerEnd) => partnerEnd,
        _ => _scaledAbout(
          bounds,
          bounds.center,
          Size(
            appearance.materializeScale(bounds.width, 0),
            appearance.materializeScale(bounds.height, 0),
          ),
        ),
      };
      for (final departure in own) {
        final rect = _memberBox(departure, host, local);
        _leaveContent(
          departure,
          rect,
          to: _carried(rect, bounds, end),
          animation: animation.center,
          fades:
              localPlan is GlassIslandMaterializes || appearance.fadesMatches,
          blur: appearance.blur,
          delay: change.wait,
        );
      }
    }
  }

  // Where the box of the member [departure] left stood, in the container's
  // coordinates through [local] from the screen's.
  static Rect _memberBox(
    _Departure departure,
    _RenderIslandHost host,
    Rect Function(Rect global) local,
  ) =>
      departure.live?._rectIn(host) ??
      departure.box ??
      local(departure.presented.rect);

  // The content of a member of a union that left from [rect] shrinks into
  // [to], both in the container's coordinates: live where its presence
  // owner keeps it built, from an image of it otherwise.
  void _leaveContent(
    _Departure departure,
    Rect rect, {
    required Rect to,
    required MotionAnimation animation,
    required bool fades,
    required double blur,
    double delay = 0,
  }) {
    final now = _clock.now;
    final inBox = to.shift(-rect.topLeft);
    final live = departure.live;
    if (live != null && live.mounted) {
      live._motion
        ..size = rect.size
        ..leaveContent(
          now,
          to: inBox,
          animation: animation,
          fades: fades,
          blur: blur,
          delay: delay,
        );
      return;
    }
    final content = departure.content(rect.size);
    if (content == null) return;
    _leavingMembers.leave(
      content.image,
      rect,
      now,
      to: inBox,
      animation: animation,
      fades: fades,
      blur: blur,
      delay: delay,
    );
  }

  @override
  Widget build(BuildContext context) {
    _outerItem = MotionLayout.maybeItemOf(context);
    final spacing = widget.spacing;
    final slot = _slot;
    final body = MotionScope(
      key: _bodyKey,
      motion: _motions,
      child: GlassGroup(
        merge: spacing == null
            ? const GlassMerge.none()
            : GlassMerge.spacing(spacing),
        child: MotionNamespaceScope(
          namespace: _namespace,
          child: _ContainerScope(
            state: this,
            variant: widget.variant,
            child: _IslandHost(
              state: this,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: _Bodies(state: this, over: false),
                    ),
                  ),
                  widget.child,
                  Positioned.fill(
                    child: IgnorePointer(
                      child: _Bodies(state: this, over: true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (slot == null || !slot.isOfPage) return body;
    return SlotStand(
      key: _standKey,
      turns: slot.turns,
      route: _route,
      child: RepaintBoundary(child: body),
    );
  }
}

class const _ContainerScope({
  required final _GlassContainerState state,
  // The islands fly their identities on its match policy.
  required final GlassContainerVariant variant,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_ContainerScope oldWidget) =>
      !identical(state, oldWidget.state) || variant != oldWidget.variant;
}

class const _IslandHost({
  required final _GlassContainerState state,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderIslandHost(state)..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderIslandHost renderObject,
  ) {
    renderObject.following = followsMotion(context);
  }
}

class _RenderIslandHost(final _GlassContainerState _state)
    extends RenderProxyBox
    with MotionResolveHost, RenderMotionFollowMixin {
  this {
    motionFollow.hear([(_state._stepped, _resolveInFrame)]);
  }

  // A union's body that its motion alone moves, as a press lifts it, is
  // placed by the resolve of the frame it moves in, on any clock.
  void _resolveInFrame() {
    _state._motionMoved = true;
    owner?.requestVisualUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _state
      .._host = this
      .._stir();
  }

  @override
  void detach() {
    if (identical(_state._host, this)) {
      _state
        .._host = null
        .._stir();
    }
    super.detach();
  }

  // In each round that may move one of its islands or bodies, or let an
  // island leaving on its own glass go.
  @override
  bool get resolvesEveryFrame => _state._wantsResolve(this);

  @override
  void resolve() {
    if (kDebugMode) debugIslandResolves++;
    _state._slot?.turns.settle();
    _state
      .._motionMoved = false
      .._resolvedInFrame = true;
    final matches = _state._takeMatches();
    _state
      .._carriedNow = _state.widget.controller?._takeCarried() ?? Offset.zero
      .._anchor()
      .._carryUnions(_state.widget.controller?._takeUnionsCarried())
      .._resolveReturns(this)
      .._resolve(this)
      .._resolveMoves(this)
      .._resolveStanding(this)
      .._resolveTints()
      .._resolveUnions(this)
      .._react(matches)
      .._settle()
      .._buildBodies()
      .._restless = _state._stirs();
  }
}

/// One layer of a container's bodies, built in layout from the container's
/// state: in its first layout, then only when the container's resolve phase
/// asks for it ([_RenderBodies.rebuild]).
class const _Bodies({
  required final _GlassContainerState state,
  // The leave slots over the islands, or the unions' bodies under them.
  required final bool over,
}) extends AbstractLayoutBuilder<int> {
  @override
  Widget Function(BuildContext context, int revision) get builder =>
      (context, _) => over ? state._buildOver() : state._buildUnder();

  @override
  bool updateShouldRebuild(_Bodies oldWidget) => false;

  @override
  _RenderBodies createRenderObject(BuildContext context) =>
      _RenderBodies(state, over: over);
}

/// Lays out a layer of bodies over the container's box. It answers as the
/// overlay it is, whatever it holds: dry, its size is the constraints', it
/// has no baseline and no intrinsic size.
class _RenderBodies(
  final _GlassContainerState _state, {
  required final bool over,
}) extends RenderBox
    with
        RenderObjectWithChildMixin<RenderBox>,
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<int, RenderBox> {
  int _revision = 0;

  /// Builds the layer again in the next layout.
  void rebuild() {
    _revision++;
    scheduleLayoutCallback();
  }

  @override
  int get layoutInfo => _revision;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (over) {
      _state._over = this;
    } else {
      _state._under = this;
    }
  }

  @override
  void detach() {
    if (identical(_state._over, this)) _state._over = null;
    if (identical(_state._under, this)) _state._under = null;
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  void performLayout() {
    runLayoutCallback();
    child?.layout(constraints);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child case final child?) context.paintChild(child, offset);
  }
}

/// Paints the contents of union members that left with no presence owner,
/// each from its image where its motion has it.
class const _MemberLeavesView(
  final ValueListenable<List<(ui.Image, Rect, GlassFrame)>> drawn,
) extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMemberLeaves(drawn)..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMemberLeaves renderObject,
  ) {
    renderObject.following = followsMotion(context);
  }
}

class _RenderMemberLeaves(
  final ValueListenable<List<(ui.Image, Rect, GlassFrame)>> _drawn,
) extends RenderBox with RenderMotionFollowMixin {
  this {
    motionFollow.hear([(_drawn, markNeedsPaint)]);
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final (image, rect, frame) in _drawn.value) {
      final opacity = frame.drawnOpacity;
      if (opacity <= 0) continue;
      // Asked for only here: a canvas asked for records a picture.
      final canvas = context.canvas;
      final box = rect.shift(offset);
      final blur = GlassFrame.visibleBlur(frame.contentBlur);
      final layer = Paint()..color = Color.fromRGBO(0, 0, 0, opacity);
      if (blur > 0) {
        layer.imageFilter = ui.ImageFilter.blur(
          sigmaX: blur,
          sigmaY: blur,
          tileMode: TileMode.decal,
        );
      }
      canvas
        ..save()
        ..translate(box.left, box.top);
      if (GlassBody.of(frame, box.size).childToBox case final toBox?) {
        canvas.transform(toBox.storage);
      }
      canvas.saveLayer(null, layer);
      paintImage(
        canvas: canvas,
        rect: Offset.zero & box.size,
        image: image,
        fit: BoxFit.fill,
      );
      canvas
        ..restore()
        ..restore();
    }
  }
}

/// Paints a leaving island's content where it drew, placed in that rect by
/// [frame].
class const _LeavingContentImage(
  final ValueListenable<_LeavingContent?> content,
  final ValueListenable<GlassFrame> frame, {
  // The body it lies on where that is another island's glass, which places it
  // and by whose presence it shows; null where the body does both itself.
  final ValueListenable<GlassFrame>? body,
}) extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLeavingContent(content, frame, body);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLeavingContent renderObject,
  ) {
    renderObject
      ..content = content
      ..frame = frame
      ..body = body;
  }
}

class _RenderLeavingContent(
  var ValueListenable<_LeavingContent?> _content,
  var ValueListenable<GlassFrame> _frame,
  var ValueListenable<GlassFrame>? _body,
) extends RenderBox {
  ValueListenable<_LeavingContent?> get content => _content;
  set content(ValueListenable<_LeavingContent?> value) {
    if (identical(value, _content)) return;
    if (attached) {
      _content.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _content = value;
    markNeedsPaint();
  }

  ValueListenable<GlassFrame> get frame => _frame;
  set frame(ValueListenable<GlassFrame> value) {
    if (identical(value, _frame)) return;
    if (attached) {
      _frame.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _frame = value;
    markNeedsPaint();
  }

  ValueListenable<GlassFrame>? get body => _body;
  set body(ValueListenable<GlassFrame>? value) {
    if (identical(value, _body)) return;
    if (attached) {
      _body?.removeListener(markNeedsPaint);
      value?.addListener(markNeedsPaint);
    }
    _body = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _content.addListener(markNeedsPaint);
    _frame.addListener(markNeedsPaint);
    _body?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _content.removeListener(markNeedsPaint);
    _frame.removeListener(markNeedsPaint);
    _body?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    final content = _content.value;
    if (content == null) return;
    final body = _body?.value;
    final opacity = body?.drawnOpacity ?? 1;
    if (opacity <= 0) return;
    // A glass body centers its child on itself, wherever it stands.
    final box = switch (body?.rect) {
      final rect? => Rect.fromCenter(
        center: rect.shift(offset).center,
        width: content.size.width,
        height: content.size.height,
      ),
      null => Alignment.center.inscribe(content.size, offset & size),
    };
    final frame = _frame.value;
    final toBox = GlassBody.of(frame, box.size).childToBox;
    final blur = GlassFrame.visibleBlur(frame.contentBlur);
    final canvas = context.canvas;
    if (toBox == null && blur <= 0 && opacity >= 1) {
      paintImage(
        canvas: canvas,
        rect: box,
        image: content.image,
        fit: BoxFit.fill,
      );
      return;
    }
    canvas
      ..save()
      ..translate(box.left, box.top);
    if (toBox != null) canvas.transform(toBox.storage);
    final layered = blur > 0 || opacity < 1;
    if (layered) {
      final layer = Paint()..color = Color.fromRGBO(0, 0, 0, opacity);
      if (blur > 0) layer.imageFilter = GlassContentLayers.blurOf(blur);
      canvas.saveLayer(null, layer);
    }
    paintImage(
      canvas: canvas,
      rect: Offset.zero & box.size,
      image: content.image,
      fit: BoxFit.fill,
    );
    if (layered) canvas.restore();
    canvas.restore();
  }
}

/// How many images of leaving content islands have taken: a test's check
/// that an island its presence owner keeps built leaves with its content
/// live.
int debugGlassIslandSnapshots = 0;

/// A glass body with an identity: in a [GlassContainer] it fuses with its
/// neighbours, and when it comes, goes or takes the identity from another
/// island its glass morphs instead of cutting.
///
/// UIKit: a `UIVisualEffectView` with a `UIGlassEffect` in a
/// `UIGlassContainerEffect`. SwiftUI: `glassEffect(_:in:)` with
/// `glassEffectID(_:in:)` and `glassEffectTransition(_:)`.
///
/// When an island with the same [id] leaves in the build this one comes
/// in, the glass flies from where that one was to here, shape and size
/// included, and this island's content rides it there, clipped to the
/// glass, as it rides a slide; the content of the island that left
/// disappears at once. Content that should stay at its own place while the
/// glass comes to it and goes, as a message field, is not carried
/// ([carriesChild]); content that should show wherever the glass is, as a
/// chip's label under a selection pill, is drawn over the island rather than
/// as its [child]. An island that comes or goes alone follows [transition],
/// and one that layout moves slides as its [GlassContainer] says.
///
/// Inside a [MotionLayout] item, or a [SliverMotionList] row, within its
/// container the island draws the item itself ([MotionLayout.adoptItemOf]):
/// its own slides, entries and leaves stand in for the layout's, so what
/// else that item draws beside the island moves as layout puts it. As the
/// layout lets the item go and keeps it built, the island leaves by
/// [GlassIslandLaw] on its own glass, its content live, holding the item's
/// leave ([MotionLayout.holdLeaveOf]) until its own ends, on its own
/// spring, however soon the layout's would; it turns back if the layout
/// takes the item back before it has gone.
///
/// An [interactive] island lifts under a touch as
/// `GlassSurface.interactive` does, in place, through a flight and while it
/// materializes, and alone, its neighbours unmoved; a member of a [union]
/// lifts the union's whole body. A [controller] lets any region of the app's
/// feed that press, and reads where the body stands.
///
/// Fidelity. iOS 27.2 cuts where one id moves from one view to another
/// (islands passport): the glass and the content stand at the new place at
/// once. The flight is this package's. The glass keeps this island's
/// [shape] through it, its corners following the size rather than turning
/// from the other island's.
class const GlassIsland._({
  /// The content drawn over the glass.
  required final Widget child,

  /// The identity the island morphs by, equal by `==`, or null for none.
  final Object? id,

  /// The space of [id], or null for the container's.
  final MotionNamespace? namespace,

  /// The union the island joins, equal by `==` in [namespace], or null for
  /// none: the islands of one union in a container draw one glass body
  /// over their bounding box ([GlassIslandLaw.unionRect]), however far
  /// apart, in the shape, corner curve and glass of the union's first
  /// island, and each draws only its content. The first island is the
  /// earliest to join; a clear and a regular island are never one union.
  ///
  /// A touch on an [interactive] member lifts the union's whole body, as a
  /// press on a glass surface of the body's size does, the members' content
  /// with it, as a bar's capsule lifts; an island of no union lifts alone,
  /// its neighbours unmoved (as observed on iOS 27: a press on one
  /// button of a capsule lifts the capsule, and a button in a capsule of
  /// its own lifts alone; the islands passport's "a press changes only the
  /// pressed member" is about separate islands).
  ///
  /// SwiftUI: `glassEffectUnion(id:namespace:)`.
  final Object? union,

  /// The outline of the glass.
  final LiquidShape shape = LiquidRoundedSuperellipse.capsule,

  /// The glass it is made of.
  final Glass glass = const Glass.regular(),

  /// How the island comes and goes when no island hands it its identity.
  final GlassIslandTransition transition = GlassIslandTransition.matched,

  /// Whether a touch lifts the glass: it grows, stretches and leans after a
  /// finger and glows under it, and the content takes the touch.
  ///
  /// Put what answers a tap, such as a [GestureDetector], inside [child]: one
  /// around the island never hears it.
  ///
  /// SwiftUI: `.glassEffect(.regular.interactive())`.
  final bool interactive = false,

  /// Drives the island's press from outside and reads where its body
  /// stands, or null for the island's own.
  final GlassIslandController? controller,

  /// The body as its owner moves it, in the island's box, or null for a body
  /// that fills the box: a control's, whose press, drag or size is a motion
  /// of its own.
  ///
  /// The island comes, goes and slides with that body as it stands: it grows
  /// out of a neighbour into it, and shrinks from it.
  final MotionSelection<GlassFrame>? frame,

  /// What the body is, as `GlassSurface.role` has it.
  final GlassRole role = GlassRole.control,

  /// The states the body of a control shows, as `GlassSurface.states` has
  /// them, or null for none.
  final ValueListenable<Set<WidgetState>>? states,

  /// Whether the glass carries [child] as it moves, as a button's label
  /// rides its glass, kept at the center of it.
  ///
  /// False leaves [child] where it is laid out, for a page of text or a
  /// message field that grows by a line: the glass uncovers it as it grows
  /// and covers it as it shrinks, and [child] fades in and out with the
  /// glass, and blurs as a carried one does while another island grows out of
  /// this one or shrinks into it. On a body with a [frame] of its own, [child]
  /// lies over the body whole, as the items of a selector that move by
  /// themselves. An island of a [union] always carries its child.
  final bool carriesChild = true,
  super.key,
}) extends StatefulWidget {
  /// Draws [child] on a glass island.
  const GlassIsland({
    required Widget child,
    Object? id,
    MotionNamespace? namespace,
    Object? union,
    LiquidShape shape = LiquidRoundedSuperellipse.capsule,
    Glass glass = const Glass.regular(),
    GlassIslandTransition transition = GlassIslandTransition.matched,
    bool interactive = false,
    bool carriesChild = true,
    GlassIslandController? controller,
    Key? key,
  }) : this._(
         child: child,
         id: id,
         namespace: namespace,
         union: union,
         shape: shape,
         glass: glass,
         transition: transition,
         interactive: interactive,
         carriesChild: carriesChild,
         controller: controller,
         key: key,
       );

  /// Draws [child] on the glass body of a control, which follows [frame], as
  /// an island: at rest it is the `GlassSurface.live` the control would draw.
  ///
  /// ```dart
  /// RawGlassButton(
  ///   onPressed: compose,
  ///   semanticLabel: 'Compose',
  ///   builder: (context, details) => GlassIsland.live(
  ///     id: #compose,
  ///     frame: details.body,
  ///     states: details.statesListenable,
  ///     child: details.label,
  ///   ),
  ///   child: const Icon(CupertinoIcons.square_pencil),
  /// )
  /// ```
  const GlassIsland.live({
    required MotionSelection<GlassFrame> frame,
    required Widget child,
    Object? id,
    MotionNamespace? namespace,
    GlassRole role = GlassRole.control,
    Glass glass = const Glass.regular(),
    ValueListenable<Set<WidgetState>>? states,
    bool carriesChild = true,
    GlassIslandTransition transition = GlassIslandTransition.matched,
    Key? key,
  }) : this._(
         frame: frame,
         child: child,
         id: id,
         namespace: namespace,
         role: role,
         glass: glass,
         states: states,
         carriesChild: carriesChild,
         transition: transition,
         key: key,
       );

  @override
  State<GlassIsland> createState() => _GlassIslandState();
}

class _GlassIslandState() extends State<GlassIsland> {
  late final MotionClock _clock = MotionClockScope.of(context);
  late final _motion = GlassIslandMotion(shape: widget.shape, clock: _clock);
  late final MotionSelection<GlassFrame> _frame = _motion.select(
    (motion) => motion.frame,
  );
  // The blur over the content while the island pulses for a neighbour that
  // grows out of it or shrinks into it, and the frame it draws with.
  late final _pulse = GlassIslandPulseBlur(clock: _clock);
  late final MotionSelection<double> _pulseBlur = _pulse.select(
    (pulse) => pulse.blur,
  );
  late final MotionSelection<GlassFrame> _drawn = MotionSelection(() {
    final frame = _frame.value;
    final blur = _pulseBlur.value;
    final own = blur > 0 ? frame.copyWith(contentBlur: blur) : frame;
    final body = _driver.value?.value;
    if (body == null) return own;
    final container = _container?.widget.controller;
    return _drive(
      body,
      own,
      _motion.size,
      shape: _motion.turningShape,
      apart: (container?._ownsChanges ?? false) && own.rect == null,
    );
  }, clock: _clock);
  // [GlassIsland.frame], as last built.
  late final _driver = MotionSignal(widget.frame, clock: _clock);
  // Where content that its owner's body does not carry draws, as the island
  // comes, goes or slides.
  late final MotionSelection<GlassFrame> _overFrame = MotionSelection(() {
    final frame = _frame.value;
    final content = _bodyContent.value;
    return GlassFrame(
      shape: frame.shape,
      rect: frame.rect,
      scaleX: frame.scaleX * content.scaleX,
      scaleY: frame.scaleY * content.scaleY,
      opacity: frame.opacity * content.opacity,
      contentBlur: frame.blur + content.contentBlur + _pulseBlur.value,
    );
  }, clock: _clock);

  // Content that stands where it is laid out while the glass uncovers it.
  late final MotionSelection<GlassFrame> _standing = MotionSelection(() {
    final frame = _frame.value;
    final content = _bodyContent.value;
    return GlassFrame(
      shape: frame.shape,
      opacity: frame.opacity * content.opacity,
      contentBlur: frame.blur + content.contentBlur + _pulseBlur.value,
    );
  }, clock: _clock);

  // [body], as its owner moves it in a box of [size], where the island has it
  // by [frame].
  static GlassFrame _drive(
    GlassFrame body,
    GlassFrame frame,
    Size size, {
    required LiquidShape? shape,
    required bool apart,
  }) {
    final box = Offset.zero & size;
    final rect = frame.rect;
    return body.copyWith(
      shape: shape,
      rect: rect == null || size.isEmpty
          ? null
          : _GlassContainerState._carried(body.rect ?? box, box, rect),
      scaleX: body.scaleX * frame.scaleX,
      scaleY: body.scaleY * frame.scaleY,
      tint: frame.tint,
      opacity: body.opacity * frame.opacity,
      apart: apart || body.apart || frame.apart,
      blur: body.blur + frame.blur,
      contentBlur: body.contentBlur + frame.contentBlur,
    );
  }

  // The part of the island's box its body takes.
  GlassBodyPart get _part {
    final frame = widget.frame?.value;
    final size = _motion.size;
    if (frame == null || size.isEmpty) return GlassBodyPart.whole;
    return GlassBodyPart.of(GlassBody.of(frame, size).drawnRect, size);
  }

  // Where a member of a union draws its content, lifted with the union's
  // body by a press on it.
  late final MotionSelection<GlassFrame> _contentFrame = _motion.select(
    (motion) => motion.contentFrame,
  );
  // Where the island draws its content on its own body.
  late final MotionSelection<GlassFrame> _bodyContent = _motion.select(
    (motion) => motion.bodyContent,
  );
  late final _lift = MotionSignal<_Lift?>(null, clock: _clock);
  // The lift as the controller publishes it: the map of the island's box.
  late final MotionSelection<Matrix4?> _liftMap = MotionSelection(
    () => switch (_lift.value) {
      null => null,
      (:final anchor, :final lean, :final scaleX, :final scaleY, box: _) =>
        Matrix4.translationValues(anchor.dx + lean.dx, anchor.dy + lean.dy, 0)
          ..scaleByDouble(scaleX, scaleY, 1, 1)
          ..translateByDouble(-anchor.dx, -anchor.dy, 0, 1),
    },
    clock: _clock,
  );
  late final MotionSelection<GlassFrame> _memberFrame = MotionSelection(() {
    final frame = _contentFrame.value;
    final lift = _lift.value;
    if (lift == null) return frame;
    final rect = frame.rect ?? Offset.zero & lift.box;
    final anchor = lift.anchor;
    final center =
        anchor +
        Offset(
          (rect.center.dx - anchor.dx) * lift.scaleX,
          (rect.center.dy - anchor.dy) * lift.scaleY,
        ) +
        lift.lean;
    return frame.copyWith(
      rect: Rect.fromCenter(
        center: center,
        width: rect.width,
        height: rect.height,
      ),
      scaleX: frame.scaleX * lift.scaleX,
      scaleY: frame.scaleY * lift.scaleY,
    );
  }, clock: _clock);
  // The frame as the controller publishes it.
  late final MotionSelection<GlassFrame> _shown = MotionSelection(
    () => _isMember ? _memberFrame.value : _drawn.value,
    clock: _clock,
  );
  GlassIslandController? _ownController;
  GlassIslandController get _controller =>
      widget.controller ?? (_ownController ??= GlassIslandController());
  late var _follow = [FollowInteraction(_controller.press)];
  late final _ownPress = _BodyPress(_motion.press, _place);

  void _liftBy(_Lift? lift) {
    if (lift == _lift.value) return;
    _lift.write(_clock.now, lift);
  }

  _BodyPress get _bodyPress =>
      _container?._drawingUnion(this)?.press ?? _ownPress;

  // From the screen into the island's box, and the box's size.
  (Matrix4, Size)? _place() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final toBox = Matrix4.tryInvert(box.getTransformTo(null));
    return toBox == null ? null : (toBox, box.size);
  }

  Rect? _bodyRect() {
    if (!mounted) return null;
    if (_container?._drawingUnion(this) case final slot?) {
      return slot.bodyRect();
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      GlassBody.of(_drawn.value, box.size).drawnRect,
    );
  }

  _GlassContainerState? _container;
  _LeaveSlot? _slot;
  late (MotionNamespace, Object) _identity;
  _UnionKey? _union;

  // Glass of one kind joins a union: a clear island and a regular one under
  // one union id are two unions.
  _UnionKey? _unionNow() => switch (widget.union) {
    final union? => (
      widget.namespace ?? MotionNamespaceScope.of(context),
      union,
      widget.glass.isClear,
    ),
    null => null,
  };
  final _content = _ContentHandle();
  double _pixelRatio = 1;
  // Whether the MotionLayout item the island draws, between it and its
  // container, is leaving.
  bool _leaving = false;
  // The glass's tint as last built, resolved, and whether a change of it
  // mixes, until the build that takes it.
  Color? _tint;
  bool _tintMixes = false;

  (MotionNamespace, Object) _identityNow() =>
      (widget.namespace ?? MotionNamespaceScope.of(context), widget.id ?? this);

  @override
  void initState() {
    super.initState();
    _controller._attach(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final container = context
        .dependOnInheritedWidgetOfExactType<_ContainerScope>()
        ?.state;
    if (!identical(container, _container)) {
      _leaveContainer();
      _container = container;
      container?._admit(this);
      _union = null;
    }
    _identity = _identityNow();
    _reunite();
    final item = MotionLayout.maybeItemOf(context);
    final owned =
        item != null &&
        container != null &&
        !identical(item, container._outerItem);
    if (owned) MotionLayout.adoptItemOf(context);
    _hearLeaving(owned && MotionLayout.leavingOf(context));
  }

  // The presence owner let the island go and keeps it built while it
  // leaves, or took it back. The island holds the leave, so the owner keeps
  // it until the island's own leave ends, however long that takes; one
  // taken back keeps holding for its next leave.
  void _hearLeaving(bool leaving) {
    if (leaving == _leaving) return;
    _leaving = leaving;
    final container = _container;
    if (container == null) return;
    if (leaving) {
      _releaseLeave = MotionLayout.holdLeaveOf(context);
      container._leaveLive(this);
    } else {
      container._comeBack(this);
    }
  }

  VoidCallback? _releaseLeave;

  // The island's own leave is over: its presence owner may let it go.
  void _endLeave() {
    _releaseLeave?.call();
    _releaseLeave = null;
  }

  // Its container took its slot again: the island comes in as a new one.
  void _stepIn() {
    _motion.comeBack(
      _clock.now,
      appearance: GlassIslandAppearance.standard,
    );
    _participant.away = false;
    final union = _union;
    if (union == null) return;
    _container?._unite(this, union);
    _unionSlot = _container?._unions[union];
  }

  // Whether the island draws its content alone, over a union's body.
  bool get _isMember => _union != null && _container != null;

  void _reunite() {
    final next = _unionNow();
    _container?._unite(this, next, from: _union);
    _union = next;
    _unionSlot = next == null ? null : _container?._unions[next];
  }

  // The union whose body the container draws under this island's content.
  _UnionSlot? _unionSlot;

  @override
  void didUpdateWidget(GlassIsland oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A tint that changes with the glass turning clear or regular snaps;
    // alone it mixes on the change's spring, which the container reads.
    _tintMixes =
        oldWidget.glass.tint != widget.glass.tint &&
        oldWidget.glass.isClear == widget.glass.isClear;
    _motion.shape = widget.shape;
    if (!identical(widget.frame, _driver.value)) {
      _driver.write(_clock.now, widget.frame);
    }
    _identity = _identityNow();
    _reunite();
    if (_slot case final slot?) _container?._restyle(slot, widget.glass);
    // A union's body takes its first member's shape and glass in the
    // container's resolve.
    if (_unionSlot != null &&
        (widget.shape != oldWidget.shape || widget.glass != oldWidget.glass)) {
      _container?._host?.scheduleResolve();
    }
    if (widget.controller != oldWidget.controller) {
      (oldWidget.controller ?? _ownController)?._detach(this);
      _controller._attach(this);
      _follow = [FollowInteraction(_controller.press)];
    }
  }

  // An island taken out of the tree leaves its container's islands in that
  // build, not when it is disposed after the frame; one moved with a global
  // key comes back in the same build.
  @override
  void deactivate() {
    _container?._dismiss(this);
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _container?._moved(this);
    if (!_leaving) _container?._admit(this);
  }

  @override
  void dispose() {
    _controller._detach(this);
    _leaveContainer();
    super.dispose();
  }

  void _leaveContainer() {
    final container = _container;
    if (container == null) return;
    _leaving = false;
    container
      .._dismiss(this)
      .._forget(this);
    container._unite(this, null, from: _union);
    _union = null;
    _unionSlot = null;
    if (_slot case final slot?) container._release(slot);
    _slot = null;
    // An island disposed after its frame's layout: the next frame builds
    // its container's bodies without it.
    if (container._underDirty || container._overDirty) {
      container._host?.scheduleResolve();
      SchedulerBinding.instance.scheduleFrame();
    }
  }

  // Where the island's body rests in global coordinates.
  Rect? _restRect() => switch (_rectIn(null)) {
    final box? => _part.bodyIn(box),
    null => null,
  };

  // Where the island's glass stands in global coordinates: where its
  // identity's flight draws it, or its box as laid out.
  Rect? _shownRect() {
    if (_participant.membership?.hidden ?? false) return null;
    final flown = _motion.flies ? _motion.placed : null;
    final box = context.findRenderObject();
    if (flown == null || box is! RenderBox || !box.attached) {
      return _restRect();
    }
    return MatrixUtils.transformRect(box.getTransformTo(null), flown);
  }

  // Where the island's box is laid out in [host]'s coordinates as the scroll
  // views between them have it at their start: a scroll inside the
  // container moves no island.
  Rect? _laidOutIn(RenderObject host) => switch (_rectIn(host)) {
    final rect? => _laidOutFrom(rect, host),
    null => null,
  };

  // [rect], where the island's box is in [host]'s coordinates now, as the
  // scroll views between them have it at their start.
  Rect _laidOutFrom(Rect rect, RenderObject host) => rect.shift(
    scrollOffsetOf(context.findRenderObject()!, ancestor: host),
  );

  // Where the island's box is laid out in [ancestor]'s coordinates, the
  // screen's when null.
  Rect? _rectIn(RenderObject? ancestor) {
    if (kDebugMode) debugIslandPlaceReads++;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(ancestor),
      Offset.zero & box.size,
    );
  }

  SourceGeometry? _appear(SourceGeometry rest, RectAnimation? animation) {
    final container = _container;
    if (container == null || !container._settled || animation == null) {
      return null;
    }
    final part = _part;
    final body = part.bodyIn(rest.rect);
    // An island coming into a union has no glass of its own: the union's
    // body moves to take it in, or comes in with it.
    if (_unionSlot != null) return null;
    if (container._successions.remove(this) case final given?) {
      return _goOnFrom(given, rest, animation);
    }
    final traits = _motion.traits;
    final partners = container._partnersOf(this);
    final change = container._change();
    final appearance = change.variant.appearance.under(traits);
    final plan = container._planInsert(
      body,
      this,
      change: change,
      partners: partners,
      traits: traits,
    );
    final now = _clock.now;
    // The body of this identity still leaving: a match shrinking into a
    // neighbour turns back from where it stands, with no hold; a
    // materialize does not turn back, its body dropped as this one starts
    // over (islands passport, interruption).
    final back = container._turnBack(_identity);
    switch (plan) {
      case GlassIslandStays() || GlassIslandCut():
        return null;
      case GlassIslandMaterializes():
        _motion.materialize(
          now,
          animation.center,
          appearance: appearance,
          delay: change.wait,
        );
        return null;
      case GlassIslandMatches(:final partnerEnd, :final delay, :final partner):
        if (partners.owners[partner] case final owner?
            when change.byContainer) {
          container._matched(
            _Match(owner, partner!, body.center, .came),
          );
        }
        if (back case (final rect, final momentum)?) {
          _motion.fadeInFrom(
            now,
            animation.center,
            momentum,
            appearance: appearance,
            delay: change.wait,
          );
          return SourceGeometry(
            rect: part.boxOf(rect),
            borderRadius: rest.borderRadius,
            velocity: part.boxVelocity(momentum.velocity),
          );
        }
        if (appearance.fadesMatches) {
          _motion.fadeIn(
            now,
            animation.center,
            appearance: appearance,
            delay: change.wait + delay,
          );
        }
        return SourceGeometry(
          rect: part.boxOf(partnerEnd),
          borderRadius: rest.borderRadius,
        );
    }
  }

  // Whether the glass goes on as an island's of another container of its slot,
  // or from one: an island that matches, where it draws any.
  bool get _matches =>
      widget.id != null &&
      widget.transition == GlassIslandTransition.matched &&
      (widget.frame?.value.drawnOpacity ?? 1) > 0;

  // Where the identity flies from as the island goes on from [given].
  SourceGeometry _goOnFrom(
    _Given given,
    SourceGeometry rest,
    RectAnimation animation,
  ) {
    _goOn(
      given.from,
      animation,
      content: _container!._contentsBack.remove(_identity),
    );
    if (_container!._change().byContainer) {
      _container!._matched(
        _Match(this, given.rect, given.rect.center, .turned),
      );
    }
    final part = _part;
    return SourceGeometry(
      rect: part.boxOf(given.rect),
      borderRadius: rest.borderRadius,
      velocity: part.boxVelocity(given.velocity),
    );
  }

  void _goOn(
    GlassHandOver glass,
    RectAnimation animation, {
    required GlassIslandMomentum? content,
  }) {
    final change = _container!._change();
    _motion.goOn(
      _clock.now,
      animation.center,
      glass: glass,
      part: _part,
      content: content,
      appearance: change.variant.appearance.under(_motion.traits),
      delay: change.wait,
    );
  }

  void _departed(SourceGeometry presented, RectAnimation? animation) {
    final container = _container;
    if (container == null || _leaving) return;
    final now = _clock.now;
    final holds = _motion.holdsAt(now);
    final box = _motion.flies ? null : container._before[this];
    final part = _part;
    final velocity = part.bodyVelocity(presented.velocity);
    final stood = _stands
        ? (Offset.zero & _motion.size).shift(
            holds ? Offset.zero : -(_motion.placed?.topLeft ?? Offset.zero),
          )
        : null;
    container._depart(
      _Departure(
        island: this,
        identity: _identity,
        presented: SourceGeometry(
          rect: part.bodyIn(presented.rect),
          borderRadius: presented.borderRadius,
          velocity: velocity,
        ),
        animation: animation,
        transition: widget.transition,
        shape: _shape,
        role: widget.role,
        glass: widget.glass,
        hasId: widget.id != null,
        content: (size) => _snapshot(size, stood: stood),
        tint: _tint,
        union: _unionSlot,
        holds: holds,
        momentum: _motion.momentumAt(now, velocity: velocity),
        onward: switch (_motion.handOverAt(now, velocity: velocity)) {
          final glass? when _matches => (
            glass: glass,
            content: _motion.contentMomentumAt(now),
          ),
          _ => null,
        },
        part: part,
        box: box,
        drawn: box == null
            ? null
            : part.bodyIn(
                holds ? box : _motion.placed?.shift(box.topLeft) ?? box,
              ),
      ),
    );
  }

  // Where the island leaves from as its presence owner lets it go, in
  // global coordinates through [toGlobal] from [host]'s: where its body is
  // drawn, or its box while it holds its appearance.
  _Departure? _liveDeparture(
    RenderObject host,
    Matrix4 toGlobal,
    RectAnimation? animation,
  ) {
    final box = mounted ? _rectIn(host) : null;
    if (box == null) return null;
    final now = _clock.now;
    final holds = _motion.holdsAt(now);
    final part = _part;
    final drawn = part.bodyIn(
      holds ? box : _motion.placed?.shift(box.topLeft) ?? box,
    );
    final velocity = part.bodyVelocity(
      _participant.membership?.presented?.velocity ?? RectVelocity.zero,
    );
    return _Departure(
      island: this,
      identity: _identity,
      presented: SourceGeometry(
        rect: MatrixUtils.transformRect(toGlobal, drawn),
        velocity: velocity,
      ),
      animation: animation,
      transition: widget.transition,
      shape: _shape,
      role: widget.role,
      glass: widget.glass,
      hasId: widget.id != null,
      content: _snapshot,
      tint: _tint,
      union: _unionSlot,
      holds: holds,
      momentum: _motion.momentumAt(now, velocity: velocity),
      part: part,
      live: this,
    );
  }

  // Whether the content stands where it is laid out as the glass moves.
  bool get _stands =>
      !widget.carriesChild && widget.frame == null && !_isMember;

  // An image of the content as it last drew, at [size] or where it [stood],
  // taken only for an island that draws leaving: the content's layer lives
  // until the frame ends.
  _LeavingContent? _snapshot(Size size, {Rect? stood}) {
    assert(() {
      debugGlassIslandSnapshots++;
      return true;
    }(), 'counts snapshots in debug only');
    final body = widget.carriesChild
        ? null
        : _part.bodyIn(Offset.zero & _motion.size);
    final image = _content.box?.snapshot(_pixelRatio, of: body);
    if (image == null) return null;
    return stood == null
        ? _LeavingContent(image, size)
        : _LeavingContent.standing(image, stood);
  }

  late final _participant = _IslandParticipant(this);

  LiquidShape get _shape =>
      _motion.turningShape ?? widget.frame?.value.shape ?? widget.shape;

  Widget _body(Widget child) => GlassSurface.live(
    frame: _drawn,
    role: widget.role,
    glass: widget.glass,
    states: widget.states,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    _pixelRatio = GlassTraits.of(context).viewPixelRatio;
    final tint = widget.glass.tint;
    final was = _tint;
    _tint = tint == null ? null : GlassDynamicColor.resolve(tint, context);
    final container = _container;
    // A union's body takes its first member's tint in the container's
    // resolve.
    if (_isMember && _tint != was) container?._host?.scheduleResolve();
    if (_tintMixes && container != null) {
      container._retint(this);
    } else {
      _motion.tintTo(_clock.now, _tint);
    }
    _tintMixes = false;
    final content = _IslandContent(handle: _content, child: widget.child);
    // A member of a union draws its content alone, over the body its
    // container draws for the union.
    final surface = _isMember
        ? _PlacedContent(frame: _memberFrame, child: content)
        : widget.carriesChild
        ? _body(_PlacedContent(frame: _bodyContent, child: content))
        : Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: _body(const SizedBox.expand())),
              if (_stands)
                GlassClip.live(
                  frame: _drawn,
                  child: _PlacedContent(frame: _standing, child: content),
                )
              else
                _PlacedContent(frame: _overFrame, child: content),
            ],
          );
    return _PaintMark(
      container: container,
      motion: _motion,
      child: Matched(
        id: _identity.$2,
        namespace: _identity.$1,
        policy: (container?.widget.variant ?? GlassContainerVariant.standard)
            .matchPolicy,
        participant: _participant,
        child: MotionScope(
          motion: _motion,
          child: widget.interactive
              ? InputRegion(interactions: _follow, child: surface)
              : surface,
        ),
      ),
    );
  }
}

/// Marks its container's frame on each paint: an island painted again may
/// have moved after its container resolved, in a later round of the frame.
class const _PaintMark({
  required final _GlassContainerState? container,
  required final GlassIslandMotion motion,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderPaintMark createRenderObject(BuildContext context) =>
      _RenderPaintMark(container, motion);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPaintMark renderObject,
  ) => renderObject.container = container;
}

class _RenderPaintMark(
  var _GlassContainerState? container,
  final GlassIslandMotion _motion,
) extends RenderProxyBox {
  @override
  void performLayout() {
    super.performLayout();
    _motion.size = size;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    container?._recordAfterFrame();
    super.paint(context, offset);
  }
}

/// An island as a participant of its identity: it draws the identity's
/// flight as its glass body, grows out of a neighbour or materializes as an
/// identity no participant held, and hands its container its last shape as
/// it leaves.
final class _IslandParticipant(final _GlassIslandState _island)
    extends MatchedParticipant {
  @override
  bool get drawsFlight => true;

  @override
  bool get fades => false;

  // An identity flies to the island on its container's animation, as the
  // frame's change asks it.
  @override
  RectAnimation? flightAnimation() => switch (_island._container) {
    final container? => container._change().animation,
    null => super.flightAnimation(),
  };

  // A member of a union moves the union's body, which its container places
  // in its resolve.
  @override
  void presentedChanged(SourceGeometry? local) {
    _island._motion.place(local?.rect);
    if (_island._unionSlot != null) {
      _island._container?._host?.scheduleResolve();
    }
  }

  // A member of a union that took or lost its identity joins or leaves the
  // union's body in the frame's next round: the container resolved before
  // the identity's owner was decided.
  @override
  void ownerChanged() {
    super.ownerChanged();
    if (_island._unionSlot != null) {
      _island._container?._host?.scheduleResolve();
    }
  }

  @override
  SourceGeometry? appearFrom(SourceGeometry rest, RectAnimation? animation) =>
      _island._appear(rest, animation);

  @override
  void departed(SourceGeometry presented, RectAnimation? animation) =>
      _island._departed(presented, animation);

  // Heard in the resolve phase, after the island's state may have gone.
  @override
  void taken() => _island._container?._taken(_island._identity);
}

/// How a press on a union's body moves a member's content with it: about
/// its anchor, in the member's box, by its scales, then by its lean.
typedef _Lift = ({
  Offset anchor,
  Size box,
  double scaleX,
  double scaleY,
  Offset lean,
});

/// Drives one island's glass from outside: a press any region of the app's
/// own feeds, where the body the island draws stands and moves, and how a
/// press carries what lies on it.
///
/// An island left without one makes its own. A controller drives one
/// island at a time: an island that takes it from another takes it over,
/// as an item of a page that cross-fades in takes the controller of its
/// item on the page that goes, and the one it left must be leaving by the
/// end of that frame.
///
/// See also:
///
///  * [GlassIsland.controller], the island it drives.
///  * [FollowInteraction], which feeds [press] from a region.
final class GlassIslandController() {
  /// Creates a controller that drives no island until one takes it.
  this;

  // What follows the controller hears it move to another island, on the clock
  // of the one that took it or gave it up last.
  final _driven = MotionSignal<_GlassIslandState?>(null);
  _GlassIslandState? get _island => _driven.value;
  void _drive(_GlassIslandState? island) {
    if (island != null) _driven.clock = island._clock;
    _driven.write(_driven.clock.now, island);
  }

  late final _press = _IslandPress(this);

  /// Feeds a touch to the body the island draws: its own, or its union's
  /// ([GlassIsland.union]).
  ///
  /// Positions are read from each input's global position, so a region
  /// anywhere may feed it (`FollowInteraction(controller.press)`). The body
  /// follows one pointer at a time, whichever region it came through: a
  /// second finger is not heard until the first lifts, as one region hears
  /// one ([FollowInteraction]).
  PointerFollower get press => _press;

  /// Where the body the island draws stands now, in global coordinates, as
  /// it is drawn (pressed, swollen or in flight), or null while the island
  /// draws none or is not laid out.
  Rect? bodyRect() => _island?._bodyRect();

  /// How a press on the body of the island's union carries what lies on the
  /// island, as the island's own content rides it: a map of the island's
  /// box, the body's lean and scale about the union's center, or null while
  /// nothing presses the union.
  ///
  /// For content drawn over the island rather than as its child, such as a
  /// bar's glyph above its capsule: drawn through this map, it moves with
  /// the pressed body. It notifies in the frame the press moves, in time for
  /// a render object that hears it through `RenderListening` to paint that
  /// frame. An island in no union draws its content on its own body, which
  /// a press lifts in place, and its [lift] stays null.
  ValueListenable<Matrix4?> get lift => _lift;
  late final _lift = _ControllerValue(
    this,
    of: (island) => island._liftMap,
    idle: null,
  );

  /// The glass the island draws, in the island's box, as it slides, grows and
  /// fades, or a body with no opacity while the controller drives no island.
  /// In a union, whose one body its container draws, it is where the island
  /// draws its content.
  ///
  /// For what the app moves by the glass itself, such as a handle that rides
  /// the upper edge of a panel as the panel grows:
  ///
  /// ```dart
  /// final rise = MotionSelection(() => panel.frame.value.rect?.top ?? 0);
  ///
  /// final view = GlassContainer(
  ///   child: Stack(
  ///     children: [
  ///       GlassIsland(controller: panel, carriesChild: false, child: rows),
  ///       MotionTransition(translateY: rise, child: handle),
  ///     ],
  ///   ),
  /// );
  /// ```
  ///
  /// It notifies in the frame the body moves, in time for a render object
  /// that hears it through `RenderListening` to paint that frame.
  ValueListenable<GlassFrame> get frame => _frame;
  late final _frame = _ControllerValue(
    this,
    of: (island) => island._shown,
    idle: const GlassFrame(opacity: 0),
  );

  void _attach(_GlassIslandState island) {
    if (identical(_island, island)) return;
    final left = _island;
    if (kDebugMode && left != null) {
      // After the frame: the island it left hears its leave in a later
      // build of the frame than the one that takes it; a report.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (left.mounted && !left._leaving && identical(_island, island)) {
          throw FlutterError(
            'A GlassIslandController drives one island at a time: an island '
            'took it from another that stays.',
          );
        }
      }, debugLabel: 'GlassIslandController.handOver');
    }
    _lift._move(island);
    _frame._move(island);
    _drive(island);
  }

  void _detach(_GlassIslandState island) {
    if (!identical(_island, island)) return;
    _lift._move(null);
    _frame._move(null);
    _drive(null);
  }
}

// What a controller reads [of] the island it drives, or [idle], which never
// moves, while it drives none; its listeners move with the controller from
// island to island and hear it move.
final class _ControllerValue<T>(
  final GlassIslandController _controller, {
  required final MotionSelection<T> Function(_GlassIslandState island) of,
  required final T idle,
}) implements ValueListenable<T>, RenderListenable {
  final _listeners = <VoidCallback>[];
  final _renderListeners = <VoidCallback>[];
  late final _idle = MotionSelection<T>(() => idle);

  MotionSelection<T> _sourceOf(_GlassIslandState? island) =>
      island == null ? _idle : of(island);

  MotionSelection<T> get _source => _sourceOf(_controller._island);

  @override
  T get value => _source.value;

  @override
  MotionClock get clock => _source.clock;

  @override
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
    _source.addListener(listener);
    _controller._driven.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    if (!_listeners.remove(listener)) return;
    _source.removeListener(listener);
    _controller._driven.removeListener(listener);
  }

  @override
  void addRenderListener(VoidCallback listener) {
    _renderListeners.add(listener);
    _source.addRenderListener(listener);
    _controller._driven.addRenderListener(listener);
  }

  @override
  void removeRenderListener(VoidCallback listener) {
    if (!_renderListeners.remove(listener)) return;
    _source.removeRenderListener(listener);
    _controller._driven.removeRenderListener(listener);
  }

  // Called before the controller takes [island], or gives up its own.
  void _move(_GlassIslandState? island) {
    final from = _source;
    final to = _sourceOf(island);
    for (final listener in _listeners) {
      from.removeListener(listener);
      to.addListener(listener);
    }
    for (final listener in _renderListeners) {
      from.removeRenderListener(listener);
      to.addRenderListener(listener);
    }
  }
}

// A controller's door: each pointer goes to the body its island draws as
// the pointer touches down.
final class _IslandPress(final GlassIslandController _controller)
    extends PointerFollower {
  final _bodies = <int, _BodyPress>{};

  @override
  void down(PointerDownInput input) {
    final body = _controller._island?._bodyPress;
    if (body == null) return;
    _bodies[input.pointer] = body;
    body.down(input);
  }

  @override
  void move(PointerMoveInput input) => _bodies[input.pointer]?.move(input);

  @override
  void up(PointerUpInput input) => _bodies.remove(input.pointer)?.up(input);

  @override
  void cancel(PointerCancelInput input) =>
      _bodies.remove(input.pointer)?.cancel(input);
}

// The press of one body, which every region that touches the body feeds:
// it follows one pointer at a time, FollowInteraction's rule where regions
// merge, the touch moved from the screen into the box [_place] gives as the
// pointer touches down.
final class _BodyPress(
  final GlassPressMotion _press,
  final (Matrix4, Size)? Function() _place,
) extends PointerFollower {
  int? _pointer;
  late Matrix4 _toBox;

  Offset _at(Offset global) => MatrixUtils.transformPoint(_toBox, global);

  @override
  void down(PointerDownInput input) {
    if (_pointer != null) return;
    final place = _place();
    if (place == null) return;
    final (toBox, size) = place;
    _pointer = input.pointer;
    _toBox = toBox;
    _press
      ..size = size
      ..pointerDown(input.time, _at(input.globalPosition));
  }

  @override
  void move(PointerMoveInput input) {
    if (input.pointer != _pointer) return;
    _press.pointerMove(input.time, _at(input.globalPosition));
  }

  @override
  void up(PointerUpInput input) {
    if (input.pointer != _pointer) return;
    _pointer = null;
    _press.pointerUp(input.time, _at(input.globalPosition));
  }

  @override
  void cancel(PointerCancelInput input) {
    if (input.pointer != _pointer) return;
    _pointer = null;
    _press.pointerCancel(input.time);
  }
}

/// An island's content drawn where [frame] places it in the island's box:
/// a union member's, which has no body of its own, or one on its own body
/// as it grows out of a neighbour or shrinks into one.
class const _PlacedContent({
  required final ValueListenable<GlassFrame> frame,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPlacedContent(frame)..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPlacedContent renderObject,
  ) {
    renderObject
      ..frame = frame
      ..following = followsMotion(context);
  }
}

class _RenderPlacedContent(var ValueListenable<GlassFrame> _frame)
    extends RenderProxyBox
    with RenderMotionFollowMixin, RenderGlassBodyContent {
  this {
    _hear();
  }

  ValueListenable<GlassFrame> get frame => _frame;
  set frame(ValueListenable<GlassFrame> value) {
    if (identical(value, _frame)) return;
    _frame = value;
    _hear();
    _framed();
  }

  @override
  GlassFrame get bodyFrame => _frame.value;

  void _hear() => motionFollow.hear([(_frame, _framed)]);

  void _framed() {
    markNeedsPaint();
    bodyFramed();
  }

  late final _content = GlassContentLayers(this);
  late final PaintingContextCallback _movedPainter = _paintMoved;
  late final PaintingContextCallback _childPainter = _paintChild;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) => _content.paintFaded(
    context,
    offset,
    _frame.value.opacity,
    _movedPainter,
  );

  // The content blurs as it comes into its union or leaves it.
  void _paintMoved(PaintingContext context, Offset offset) =>
      _content.paintContent(
        context,
        offset,
        GlassBody.of(_frame.value, size),
        _childPainter,
      );

  void _paintChild(PaintingContext context, Offset offset) {
    if (child case final child?) context.paintChild(child, offset);
  }
}

/// An island's content, drawn in a layer of its own so the island can keep
/// an image of it as it leaves.
class const _IslandContent({
  required final _ContentHandle handle,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      handle.box = _RenderIslandContent();
}

// Holds the island's content box past the build it left the tree in.
final class _ContentHandle() {
  _RenderIslandContent? box;
}

class _RenderIslandContent() extends RenderProxyBox {
  @override
  bool get isRepaintBoundary => true;

  // The layer of its last paint, which outlives the island until the
  // frame it left in ends; or, for content its glass never showed, as an
  // island held for its stagger from its first frame, the content painted
  // now, as it would show at full presence.
  // Only what it draws in [of], where its body stands, if given.
  ui.Image? snapshot(double pixelRatio, {Rect? of}) {
    if (!hasSize || size.isEmpty) return null;
    final bounds = of ?? Offset.zero & size;
    if (bounds.isEmpty) return null;
    final drawn = layer;
    final child = this.child;
    final OffsetLayer source;
    if (drawn is OffsetLayer) {
      source = drawn;
    } else if (child != null) {
      source = OffsetLayer();
      _ContentPainting(source, bounds).paintAll(child);
    } else {
      return null;
    }
    // Reads past the renderer: a leaving island keeps an image of its own
    // content's layer, not the backdrop, once as it leaves.
    final image = source.toImageSync(bounds, pixelRatio: pixelRatio);
    if (!identical(source, drawn)) source.dispose();
    return image;
  }
}

// Paints content that never painted into a layer of its own.
class _ContentPainting(super.containerLayer, super.estimatedBounds)
    extends PaintingContext {
  void paintAll(RenderObject child) {
    paintChild(child, Offset.zero);
    stopRecordingIfNeeded();
  }
}
