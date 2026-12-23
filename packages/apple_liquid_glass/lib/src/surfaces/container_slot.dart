import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// A place on screen that glass containers take in turns: the glass of the one
/// that had it goes on as the glass of the one that takes it, as the islands a
/// `GlassContainer` keeps in a change move to where they stand after it.
///
/// Each body goes on as the one nearest to it, whole: it moves to its new
/// place, its outline and tint turn into the new ones, and it swells and
/// springs back while the old content in it gives way to the new, as a
/// toolbar's capsule does whose items change. Where the two have a different
/// number, the ones too many shrink into those that stay or are born out of
/// them.
///
/// The place of a floating tab bar is one (`GlassTabBar.maybeSlotOf`): a page
/// that hides the bar turns it into a line of its own, and back as it pops,
/// by giving its container the bar's slot.
///
/// ```dart
/// GlassPageScaffold(
///   hidesTabBar: true,
///   child: GlassKeyboardBar(
///     bar: GlassContainer(
///       slot: GlassTabBar.maybeSlotOf(context),
///       spacing: TabBarLayout.circleGap,
///       child: Row(
///         children: [
///           Expanded(child: GlassIsland(id: 'field', child: messageField)),
///           const SizedBox(width: TabBarLayout.circleGap),
///           GlassIsland(id: 'send', interactive: true, child: sendButton),
///         ],
///       ),
///     ),
///     child: messages,
///   ),
/// )
/// ```
///
/// Here the tabs become the field and the circle beside them the button. An
/// island with the id of one in the other container goes on from that one,
/// wherever it stands. An island without an id, one whose transition is not
/// `GlassIslandTransition.matched`, and clear glass where the other is regular
/// come and go by themselves.
///
/// One container has the slot at a time: the latest to come of those on
/// stage with an island in them, a container of a route that is popping left
/// out. The others draw nothing, take no touch and are not read. A tab bar
/// has it back as it shows again.
///
/// See also:
///
///  * `GlassContainer.slot`, the container that takes a turn.
final class GlassContainerSlot._(
  final SlotTurns _turns, {
  required final bool _ofPages,
}) {}

/// What a [GlassContainerSlot] gives the container that takes it.
@internal
extension GlassContainerSlotInternal on GlassContainerSlot {
  /// The turns the container takes.
  SlotTurns get turns => _turns;

  /// Whether the container is a page's, over which the slot stands still,
  /// not the slot's own.
  bool get isOfPage => _ofPages;
}

/// Whether the page of [route] is on its way out: popped, removed or gone.
@internal
bool routeLeaves(ModalRoute<Object?>? route) =>
    route != null &&
    (!route.isActive || route.animation?.status == AnimationStatus.reverse);

/// A container that takes its turn in a slot.
@internal
abstract interface class SlotMember() {
  /// The slot it takes.
  GlassContainerSlot? get slot;

  /// Whether it can have the slot now: on stage, laid out, its route not
  /// leaving, with an island in it.
  bool get canHold;

  /// Whether what it draws is on stage, or was in the last frame.
  bool get isSeen;

  /// Asks for the frame's resolve phase, where the turns are settled.
  void scheduleTurn();

  /// Takes the slot from [holder], whose islands leave into its own, or, with
  /// none, stands in place at once. The islands of [holder] show with
  /// [opacity].
  void takeSlot(SlotMember? holder, {required double opacity});

  /// Draws nothing until it takes the slot.
  void yieldSlot();
}

/// The turns containers take in one place, and the place itself: made by
/// what stands there of its own, such as a floating tab bar.
@internal
final class SlotTurns({
  required final MotionClock clock,

  /// How far what stands in the slot of its own shows, from 0 to 1, where
  /// nothing takes its place.
  required final ValueListenable<double> _shown,
}) {
  /// Creates the turns of a slot whose own container shows.
  this;

  /// The space of the ids of every island in the slot: an island of one
  /// container takes the glass of the island with its id in another.
  final namespace = MotionNamespace(debugLabel: 'GlassContainerSlot');

  /// The slot for the container that stands there of its own.
  late final GlassContainerSlot own = GlassContainerSlot._(
    this,
    ofPages: false,
  );

  /// The slot for the containers of the pages over it.
  late final GlassContainerSlot ofPages = GlassContainerSlot._(
    this,
    ofPages: true,
  );

  final _members = <SlotMember>[];
  SlotMember? _holder;
  bool _ownShows = true;

  RenderSlotStage? _stage;

  // How far the slot's own shows where its container shows whole, or 0 while
  // its islands turn into a page's or back: they come and go by themselves.
  late final _whole = MotionSignal<double>(1, clock: clock);

  /// How far what stands in the slot of its own shows as a whole: it fades
  /// where no page's container takes its place, and its islands turn where
  /// one does.
  late final MotionSelection<double> opacity = MotionSelection(() {
    final whole = _whole.value;
    return whole == 0 ? 1 : math.min(1, _shown.value / whole);
  }, clock: clock);

  /// How far what stands beside the islands of the slot's own container
  /// shows on top of [opacity]: it fades either way.
  late final MotionSelection<double> besideOpacity = MotionSelection(() {
    final whole = opacity.value;
    return whole <= 0 ? 1 : _shown.value / whole;
  }, clock: clock);

  /// Shows the slot's own container or hides it: hidden it leaves the slot,
  /// and shown again it is the latest to come.
  void showOwn({required bool shown}) {
    if (shown == _ownShows) return;
    _ownShows = shown;
    if (shown) {
      final own = [..._members.where(_isOwn)];
      _members
        ..removeWhere(_isOwn)
        ..addAll(own);
    }
    stir();
  }

  static bool _isOwn(SlotMember member) => !(member.slot?._ofPages ?? true);

  /// [member] comes to the slot.
  void join(SlotMember member) {
    _members.add(member);
    stir();
  }

  /// [member] has gone.
  void leave(SlotMember member) {
    _members.remove(member);
    if (identical(_holder, member)) _holder = null;
    if (_isOwn(member)) _showWhole();
    stir();
  }

  // The slot's own container shows whole again from as far as it shows now:
  // its islands no longer come and go in turns.
  void _showWhole() {
    if (_whole.value != 0) return;
    _whole.write(clock.now, math.max(_shown.value, 0.01));
  }

  /// Whether a member can have the slot may have changed.
  void stir() {
    for (final member in _members) {
      member.scheduleTurn();
    }
  }

  /// In the frame's resolve phase, before any member resolves: the slot goes
  /// to who has it now.
  void settle() {
    final holder = _holder;
    SlotMember? next;
    for (final member in _members) {
      if (member.canHold && (_ownShows || !_isOwn(member))) next = member;
    }
    if (next == null) {
      if (!_ownShows && holder != null && _isOwn(holder)) _showWhole();
      return;
    }
    if (!identical(next, holder)) {
      final opacity = switch (holder) {
        final holder? when holder.isSeen =>
          _isOwn(holder) ? this.opacity.value : 1.0,
        _ => 0.0,
      };
      _holder = next;
      final turns = holder != null && opacity > 0;
      next.takeSlot(turns ? holder : null, opacity: opacity);
      if (_isOwn(next) || holder != null && _isOwn(holder)) {
        _whole.write(clock.now, turns ? 0 : 1);
      }
    }
    for (final member in _members) {
      if (!identical(member, next)) member.yieldSlot();
    }
  }
}

/// Where the containers of pages that take a slot stand still while their
/// page comes or goes: over the pages and under the slot's own container.
@internal
class const SlotStage({
  required final SlotTurns turns,
  super.key,
}) extends LeafRenderObjectWidget {
  /// Creates the stage of the slot of [turns].
  this;

  @override
  RenderSlotStage createRenderObject(BuildContext context) =>
      RenderSlotStage(turns);

  @override
  void updateRenderObject(BuildContext context, RenderSlotStage renderObject) =>
      renderObject.turns = turns;
}

/// The render object of a [SlotStage].
@internal
class RenderSlotStage(var SlotTurns _turns)
    extends RenderBox
    with MotionResolveHost {
  final _stands = <RenderSlotStand>{};

  /// The turns of the slot it is the stage of.
  SlotTurns get turns => _turns;
  set turns(SlotTurns value) {
    if (identical(value, _turns)) return;
    if (attached) _leaveTurns();
    _turns = value;
    if (attached) _turns._stage = this;
  }

  void _leaveTurns() {
    for (final stand in [..._stands]) {
      stand.release();
    }
    if (identical(_turns._stage, this)) _turns._stage = null;
  }

  void _add(RenderSlotStand stand) {
    _stands.add(stand);
    markNeedsPaint();
  }

  void _remove(RenderSlotStand stand) {
    _stands.remove(stand);
    if (attached) markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _turns._stage = this;
  }

  @override
  void detach() {
    _leaveTurns();
    super.detach();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get resolvesEveryFrame => _stands.isNotEmpty;

  @override
  void resolve() {
    for (final stand in [..._stands]) {
      stand._rest();
    }
    if (_stands.any((stand) => stand._moved)) markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final stand in _stands) {
      final child = stand.child;
      final place = stand._drawnAt = stand._placeOnStage();
      if (child == null || place == null) continue;
      if (MatrixUtils.getAsTranslation(place) case final at?) {
        context.paintChild(child, offset + at);
      } else {
        context.pushTransform(
          true,
          offset,
          place,
          (context, offset) => context.paintChild(child, offset),
        );
      }
    }
  }
}

/// A page as its route shows it at rest, for a route that moves the page in
/// its own content rather than in its transitions: what stands on a
/// [SlotStage] leaves out the way from here to the navigator.
@internal
class const SlotPage({required super.child, super.key})
    extends SingleChildRenderObjectWidget {
  /// Marks [child] as the page.
  this;

  @override
  RenderSlotPage createRenderObject(BuildContext context) => RenderSlotPage();
}

/// The render object of a [SlotPage], on a layer of its own.
@internal
class RenderSlotPage() extends RenderRepaintBoundary {}

/// Lets a container of a page stand still over the pages while its page
/// slides, once it takes a slot: [child] is laid out in its page and drawn on
/// the slot's [SlotStage], where the page brings it to rest.
///
/// Its child is a repaint boundary, whose layer the stage draws.
@internal
class const SlotStand({
  required final SlotTurns turns,
  required final ModalRoute<Object?>? route,
  required RepaintBoundary super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Stands [child] still on the stage of [turns].
  this;

  @override
  RenderSlotStand createRenderObject(BuildContext context) =>
      RenderSlotStand(turns, route);

  @override
  void updateRenderObject(BuildContext context, RenderSlotStand renderObject) =>
      renderObject
        ..turns = turns
        ..route = route;
}

/// The render object of a [SlotStand].
@internal
class RenderSlotStand(
  var SlotTurns _turns,
  var ModalRoute<Object?>? _route,
) extends RenderProxyBox {
  RenderSlotStage? _stage;
  Matrix4? _drawnAt;
  Matrix4? _pageAt;
  int _still = 0;
  bool _holds = false;

  /// Whether the container has the slot: while it has, it stands still as its
  /// page comes, goes or follows a finger back.
  bool get holds => _holds;
  set holds(bool value) {
    if (value == _holds) return;
    _holds = value;
    if (!value) release();
  }

  /// The turns of the slot.
  SlotTurns get turns => _turns;
  set turns(SlotTurns value) {
    if (identical(value, _turns)) return;
    release();
    _turns = value;
  }

  /// The page's route, whose transition it leaves out.
  ModalRoute<Object?>? get route => _route;
  set route(ModalRoute<Object?>? value) {
    if (identical(value, _route)) return;
    release();
    if (attached) _listen(false);
    _route = value;
    if (attached) _listen(true);
  }

  void _listen(bool on) {
    final animation = _route?.animation;
    if (on) {
      animation?.addStatusListener(_routeMoved);
    } else {
      animation?.removeStatusListener(_routeMoved);
    }
  }

  void _routeMoved(AnimationStatus _) {
    if (_comesOrGoes) stand();
  }

  // How many frames in a row a page stands in one place to be at rest: one
  // that settles by a pixel may stand between two for a frame or two.
  static const _framesAtRest = 3;

  // Goes with the page again once the page is at rest, or as another comes
  // over it. The route's animation is complete as the page gets to its place,
  // and a spring that a finger let go with some speed carries the page past
  // it and back; the way out from under a page that goes is not in it at all.
  void _rest() {
    if (_comesOrGoes) {
      _pageAt = null;
      return;
    }
    final pages = _pages;
    if (pages == null || !(_route?.isCurrent ?? false)) return release();
    final at = pages.$1.getTransformTo(pages.$2);
    _still = at == _pageAt ? _still + 1 : 0;
    if (_still == _framesAtRest) return release();
    _pageAt = at;
    SchedulerBinding.instance.scheduleFrame();
  }

  bool get _comesOrGoes {
    final route = _route;
    return route != null &&
        (route.offstage || (route.animation?.isAnimating ?? false));
  }

  /// Stands still until the page is at rest.
  void stand() {
    final stage = _turns._stage;
    if (!_holds || _stage != null || stage == null) return;
    if (_pages == null) return;
    _stage = stage;
    stage._add(this);
    _placeChanged();
  }

  /// Goes with its page again.
  void release() {
    final stage = _stage;
    if (stage == null) return;
    _stage = null;
    _drawnAt = null;
    _pageAt = null;
    stage._remove(this);
    if (attached) _placeChanged();
  }

  void _placeChanged() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  // The page as laid out, and the pages it comes in over: between them is
  // the route's transition.
  (RenderObject, RenderObject)? get _pages {
    var page = _route?.subtreeContext?.findRenderObject();
    final pages = _route?.navigator?.overlay?.context.findRenderObject();
    if (page == null || pages == null || !page.attached || !pages.attached) {
      return null;
    }
    for (var at = parent; at != null && at != page; at = at.parent) {
      if (at is RenderSlotPage) {
        page = at;
        break;
      }
    }
    return (page!, pages);
  }

  Matrix4? _placeOnStage() {
    final stage = _stage;
    final pages = _pages;
    if (stage == null || pages == null || !attached) return null;
    final toStage = Matrix4.tryInvert(stage.getTransformTo(null));
    return toStage
      ?..multiply(pages.$2.getTransformTo(null))
      ..multiply(getTransformTo(pages.$1));
  }

  bool get _moved => _placeOnStage() != _drawnAt;

  // From where the box stands in its moving page to where the stage draws
  // it, in the box's coordinates.
  Matrix4? get _back {
    final pages = _stage == null ? null : _pages;
    if (pages == null) return null;
    return Matrix4.tryInvert(getTransformTo(pages.$2))
      ?..multiply(getTransformTo(pages.$1));
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _listen(true);
  }

  @override
  void detach() {
    release();
    _listen(false);
    super.detach();
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    if (_back case final back?) transform.multiply(back);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      switch (_back) {
        null => super.hitTestChildren(result, position: position),
        final back => result.addWithPaintTransform(
          transform: back,
          position: position,
          hitTest: (result, position) =>
              super.hitTestChildren(result, position: position),
        ),
      };

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_stage == null) super.paint(context, offset);
  }
}
