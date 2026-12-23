import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/animation/match.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/rect.dart';
import 'package:apple_liquid_glass/src/motion/animation/source_geometry.dart';
import 'package:apple_liquid_glass/src/motion/animation/traits.dart';
import 'package:apple_liquid_glass/src/motion/animation/transaction.dart';
import 'package:apple_liquid_glass/src/motion/widgets/layout.dart'
    show MotionLayout;
import 'package:apple_liquid_glass/src/motion/widgets/scroll.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

export 'package:apple_liquid_glass/motion/animation.dart'
    show MatchPolicy, MotionClock, MotionTraits, RectAnimation, SourceGeometry;

/// A space of identities for `Matched`: the same id in two namespaces is
/// two identities.
///
/// SwiftUI: `Namespace`. Flutter: the tag space of `Hero`s, which is one
/// per navigator.
///
/// Make one per group of views that match each other, such as a screen and
/// the pages it pushes, and keep it in a `State`; [global] is the one a
/// `Matched` uses where no [MotionNamespaceScope] gives another.
///
/// See also:
///
///  * `Matched`, which gives a widget an identity.
///  * [MotionNamespaceScope], which gives a subtree its own namespace.
final class MotionNamespace({
  /// A name for debugging.
  final String? debugLabel,
}) {
  /// Creates a namespace.
  this;

  /// The namespace of every `Matched` outside a [MotionNamespaceScope].
  static final MotionNamespace global = MotionNamespace(debugLabel: 'global');

  @override
  String toString() => 'MotionNamespace(${debugLabel ?? ''})';
}

/// Gives the `Matched` widgets below it a [namespace] of their own.
///
/// A presentation shown from under it (`showPresentation`) is in the same
/// namespace, so an identity flies between it and the content it covers.
///
/// See also:
///
///  * [MotionNamespace], what it gives.
///  * `Matched`, which reads it.
class const MotionNamespaceScope({
  /// The namespace.
  required final MotionNamespace namespace,
  required super.child,
  super.key,
}) extends InheritedTheme {
  /// Puts [child] in [namespace].
  this;

  /// The namespace around [context], [MotionNamespace.global] outside a
  /// scope.
  static MotionNamespace of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<MotionNamespaceScope>()
          ?.namespace ??
      MotionNamespace.global;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      MotionNamespaceScope(namespace: namespace, child: child);

  @override
  bool updateShouldNotify(MotionNamespaceScope oldWidget) =>
      !identical(namespace, oldWidget.namespace);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<MotionNamespace>('namespace', namespace),
    );
  }
}

/// What a `Matched` does with its identity.
enum MatchRole() {
  /// Owns the identity while it is the latest owner attached: a new owner
  /// takes it and flies from where the identity was, and the one it took
  /// it from paints nothing until the identity comes back to it.
  automatic,

  /// Owns the identity ahead of [automatic] participants.
  ///
  /// Two sources of one identity attached at once is an error.
  source,

  /// Paints its child at the identity's geometry, wherever its owner is or
  /// flies, and never owns it.
  follower,
}

/// A participant of a matched identity that is no box of its own, such as
/// one shape among those a render object draws: it says where it is and
/// draws the identity where its [MatchMembership] presents it.
///
/// It joins the registry of its view with [MatchMembership.join] once laid
/// out where it paints, and in each frame's resolve phase in which it is
/// stirred ([scheduleDecision]) it asks its membership to decide and reads
/// [MatchMembership.presented].
///
/// See also:
///
///  * `Matched`, the participant that draws its child, and
///    `MatchedParticipant`, what a `Matched` takes part as.
///  * [MatchMembership], its place in an identity.
abstract class MatchParticipant() {
  /// Creates a participant.
  this;

  /// The space of [id].
  MotionNamespace get namespace;

  /// The identity in [namespace], equal by `==`.
  ///
  /// A participant answers the same [namespace] and [id] while it takes
  /// part: to take another identity it leaves and joins again.
  Object get id;

  /// What the participant does with the identity.
  MatchRole get role => MatchRole.automatic;

  /// How the identity flies to this participant.
  MatchPolicy get policy => const MatchPolicy();

  /// The clock its flights step on.
  MotionClock get clock;

  /// The motion preferences flights to it honor, the platform's by default:
  /// [MatchPolicy] says how a flight honors Reduce Motion, and `Matched`
  /// how a match honors Prefer Cross-Fade Transitions.
  MotionTraits get traits => MotionTraits.platform();

  /// Whether it draws [MatchMembership.opacity], so the identity can
  /// cross-fade into it under Prefer Cross-Fade Transitions; one that does
  /// not shows it at once there.
  bool get fades => false;

  /// Whether it is laid out where it paints.
  bool get isLaidOut;

  /// Whether it can own the identity now; one that does not never takes it
  /// from one that does.
  bool get shows => isLaidOut;

  /// Whether it leaves while still built: with a route that is popping, or
  /// with a [MotionLayout] item that goes, so the identity flies from it as
  /// from one that left.
  bool get leaves => false;

  /// Whether it shows in a route that is coming in or going: under Prefer
  /// Cross-Fade Transitions the route's own transition then carries a
  /// refused match, and the identity does not fade of its own.
  bool get changesWithRoute => false;

  /// Participants of one group, when not null, hand the identity over in
  /// place and never fly between themselves, as shapes that one layout
  /// moves by its own law.
  Object? get handOverGroup => null;

  /// The render object a flight to it rides with: a scroll of the innermost
  /// scroll view this is in carries the flight as far as it carries this,
  /// in the frame it scrolls. Null for one whose flights move on screen.
  RenderObject? get carrier => null;

  /// Where it is laid out, in global coordinates.
  SourceGeometry restGeometry();

  /// Where it was presented in the last frame drawn, in global
  /// coordinates, or null where that is not known.
  SourceGeometry? lastPresented();

  /// Where an identity no participant held flies in from when it takes it,
  /// given where it is laid out and the animation a flight would take; null
  /// shows it in place.
  ///
  /// Under Prefer Cross-Fade Transitions an identity taken from another
  /// participant is asked here too, as a new one.
  SourceGeometry? appearFrom(SourceGeometry rest, RectAnimation? animation) =>
      null;

  /// Hears, as it leaves while it owns the identity, where it was
  /// presented and the animation the change would fly on.
  void departed(SourceGeometry presented, RectAnimation? animation) {}

  /// Hears, after it left owning the identity or as it [leaves] while still
  /// built, that another participant took it in the same frame: the
  /// identity flies on from what [departed] was told or from where this one
  /// shows as it goes.
  ///
  /// Under the new owner's Prefer Cross-Fade Transitions the match is refused
  /// and this is not called: what [departed] was told leaves.
  void taken() {}

  /// It took or lost the identity, or its flight landed: it paints again.
  void ownerChanged();

  /// Asks for this frame's resolve phase, where it decides again.
  void scheduleDecision();

  /// The animation a flight to it takes now, or null for a cut: a change
  /// made inside `withAnimation` or `withSpring` flies on that animation,
  /// one inside `withoutAnimation` cuts, else the [policy]'s. A flight
  /// already on its way here follows a change of where it rests on the
  /// answer, and lands at once on null. Under Prefer Cross-Fade
  /// Transitions the identity fades into it on the center animation, and
  /// shows at once on null.
  ///
  /// The animation is given as declared, and the flight resolves it for
  /// Reduce Motion in [traits]; a center animation that resolves to an
  /// immediate one cuts.
  RectAnimation? flightAnimation() {
    final animation = switch (MotionTransaction.layoutAnimation) {
      final given? => RectAnimation.all(given),
      null => policy.animation,
    };
    final cuts = animation.center
        .resolve(reduceMotion: traits.reduceMotion)
        .isImmediate;
    return cuts ? null : animation;
  }
}

/// A [MatchParticipant]'s place in the identity it takes part in, from
/// [MatchMembership.join] to [leave].
///
/// See also:
///
///  * [MatchParticipant], who joins.
///  * `Matched`, the widget that does it for a child.
final class MatchMembership._(
  final MatchEntry _entry,
  final MatchParticipant _participant,
) {
  /// Joins [participant] to its identity in the view of [owner]: in the
  /// order participants join, a later one taking the identity from an
  /// earlier one. One that left in this frame, as one a global key moves
  /// does, keeps its place.
  factory MatchMembership.join(
    PipelineOwner owner,
    MatchParticipant participant,
  ) {
    final entry = MatchRegistry.of(
      owner,
    ).entryOf((participant.namespace, participant.id));
    entry.join(participant);
    return MatchMembership._(entry, participant);
  }

  bool _left = false;

  /// Leaves the identity; later calls do nothing.
  void leave() {
    if (_left) return;
    _left = true;
    _entry.leave(_participant);
  }

  /// Decides the owner, in the frame's resolve phase.
  void decide() => _entry.decide();

  /// Asks every participant of the identity to decide again in this
  /// frame's resolve phase ([MatchParticipant.scheduleDecision]).
  ///
  /// Call it when an answer that picks the owner changes: whether the
  /// participant [MatchParticipant.shows] or
  /// [MatchParticipant.leaves], its [MatchParticipant.role], or
  /// where it rests without a layout of its own, as a change of its
  /// corners moves it.
  void stir() => _entry.stir();

  /// Where the identity is presented in this participant, in global
  /// coordinates, or null at its own place.
  SourceGeometry? get presented => _entry.presented(_participant);

  /// Whether another participant displaced this one: it draws nothing of
  /// the identity.
  bool get hidden => _entry.hides(_participant);

  /// Whether the identity flies to this participant now.
  bool get flies => _entry.fliesTo(_participant);

  /// Whether the identity cross-fades into or out of this participant now.
  bool get crossFades => _entry.crossFades(_participant);

  /// The clocks of the flight and the cross-fade this participant draws
  /// now.
  Iterable<MotionClock> get drawnClocks => [
    if (flies) _entry._flight!.clock,
    if (crossFades) _entry._fade!.clock,
  ];

  /// How much of the identity this participant draws, 0 to 1: 1 for its
  /// owner and a follower, 0 for one displaced, and in between while a
  /// cross-fade runs into the owner or out of the participant it left.
  double get opacity => _entry.opacityOf(_participant);
}

/// One identity of one view: its participants in the order they joined,
/// its owner and its flight.
@internal
final class MatchEntry(
  final MatchRegistry registry,
  final (MotionNamespace, Object) identity,
) {
  // In the order they joined; one that left stays in its place, away, until
  // the frame ends, so one that joins again in the same build, as one moved
  // with a global key does, keeps it.
  final List<MatchParticipant> _members = [];
  final Set<MatchParticipant> _away = {};

  // The participants that joined since the last decision: a flight starts
  // only for a participant that arrives or an owner that leaves, never for a
  // change of stage.
  final Set<MatchParticipant> _arrivals = {};

  Iterable<MatchParticipant> get participants =>
      _members.where((participant) => !_away.contains(participant));

  /// The participant that owns the identity, as last decided.
  MatchParticipant? owner;

  /// Where the owner was presented when it left, until the frame ends.
  SourceGeometry? departed;

  MatchFlight? _flight;

  // How far the content of the scroll view the owner is in has scrolled
  // during the flight while the owner moved with it: added to a place on
  // screen, it gives the place in the space the flight moves in. A scroll
  // the owner does not move with, as one pinned in a header does not, is
  // left out, and its flight stays on screen.
  Offset _carried = Offset.zero;

  // The innermost scroll view the owner is in, how far it had scrolled and
  // where the owner rested when last read, and whether the owner moved with
  // the scroll then.
  RenderViewportBase? _scrollView;
  Offset _scrolled = Offset.zero;
  Offset? _restedAt;
  bool _follows = true;

  // The flight of an owner that left with no participant behind it, off the
  // clock until the frame ends: an owner arriving in the same build takes
  // it on with its velocity.
  MatchFlight? _parked;

  // Under Prefer Cross-Fade Transitions: the fade into the owner, and the
  // participant the identity was refused from, which still draws it at its
  // own place, fading out with the fade or carried by its route's transition.
  MatchFade? _fade;
  MatchParticipant? _outgoing;

  bool get isEmpty => _members.isEmpty && _flight == null && _fade == null;

  // Participants under different clocks read a flight on its own one.
  double _timeFor(MatchParticipant participant) =>
      _flight?.clock.now ?? participant.clock.now;

  // A flight that the change starts waits as long as the frame's layout
  // changes do.
  double _waitFor(MatchFlight flight) =>
      MotionTransaction.layoutWait(flight.clock);

  /// Joins [participant]; one that comes back from leaving in this frame
  /// keeps its place.
  void join(MatchParticipant participant) {
    if (_away.remove(participant)) return;
    _members.add(participant);
    _arrivals.add(participant);
  }

  MatchParticipant? _ownerNow() {
    final shown = participants.where((participant) => participant.shows);
    return _ownerAmong(shown) ?? _ownerAmong(participants);
  }

  MatchParticipant? _ownerAmong(Iterable<MatchParticipant> candidates) {
    MatchParticipant? source;
    MatchParticipant? latest;
    for (final participant in candidates) {
      switch (participant.role) {
        case MatchRole.source:
          assert(
            source == null,
            'Two sources of ${identity.$2} in ${identity.$1} are attached.',
          );
          source = participant;
        case MatchRole.automatic:
          latest = participant;
        case MatchRole.follower:
          break;
      }
    }
    return source ?? latest;
  }

  /// Whether [participant] paints nothing, takes no touch and is not read:
  /// an owner displaced by another.
  bool hides(MatchParticipant participant) =>
      participant.role != MatchRole.follower &&
      owner != null &&
      !identical(participant, owner);

  /// Whether the identity flies to [participant] now.
  bool fliesTo(MatchParticipant participant) =>
      _flight != null && identical(participant, owner);

  /// Whether the identity cross-fades into or out of [participant] now.
  bool crossFades(MatchParticipant participant) =>
      _fade != null &&
      (identical(participant, owner) || identical(participant, _outgoing));

  /// How much of the identity [participant] draws, 0 to 1.
  double opacityOf(MatchParticipant participant) {
    if (participant.role == MatchRole.follower) return 1;
    final fade = _fade;
    final p = fade?.progressAt(fade.clock.now);
    if (identical(participant, owner)) return p ?? 1;
    if (identical(participant, _outgoing)) return 1 - (p ?? 0);
    return 0;
  }

  /// The geometry the identity shows at in [participant], or null for its
  /// own place: the flight for its owner, the owner's geometry for a
  /// follower.
  SourceGeometry? presented(MatchParticipant participant) {
    final t = _timeFor(participant);
    if (participant.role == MatchRole.follower) {
      final owner = this.owner;
      if (owner == null || !owner.isLaidOut) return null;
      return _flownAt(t) ?? owner.restGeometry();
    }
    if (!identical(participant, owner)) return null;
    return _flownAt(t);
  }

  // Where the flight is at [t], in global coordinates; [judges] as [_carry]
  // has it.
  SourceGeometry? _flownAt(double t, {bool judges = true}) {
    final flight = _flight;
    if (flight == null) return null;
    return flight.geometryAt(t).shift(-_carry(judges: judges));
  }

  // [geometry], in global coordinates, in the space the flight moves in.
  SourceGeometry _inContent(SourceGeometry geometry) =>
      geometry.shift(_carry());

  // Counts the scroll since the last read where the owner moved with it.
  // Only after layout ([judges]) is where the owner rests as far scrolled as
  // the scroll view: a read in the build, as the owner leaves, keeps the
  // last answer.
  Offset _carry({bool judges = true}) {
    final view = _scrollView;
    if (view == null || !view.attached) return _carried;
    final scrolled = scrollOffsetOf(view);
    final by = scrolled - _scrolled;
    _scrolled = scrolled;
    final owner = this.owner;
    final rest =
        judges && owner != null && owner.isLaidOut && !_away.contains(owner)
        ? owner.restGeometry().rect.topLeft
        : null;
    final was = _restedAt;
    if (by != Offset.zero && rest != null && was != null) {
      _follows = movedWithScroll(rest - was, by);
    }
    if (rest != null) _restedAt = rest;
    if (_follows) _carried += by;
    return _carried;
  }

  // The flight follows the scroll view [owner] is in from now on: a scroll
  // carries it as far as it carries the owner.
  void _carryWith(MatchParticipant owner) {
    var node = owner.carrier?.parent;
    while (node != null && node is! RenderViewportBase) {
      node = node.parent;
    }
    final view = _scrollView = node as RenderViewportBase?;
    _scrolled = view == null ? Offset.zero : scrollOffsetOf(view);
    _restedAt = owner.restGeometry().rect.topLeft;
    _follows = true;
  }

  static bool _sameRect(Rect a, Rect b) =>
      (a.left - b.left).abs() < samePlaceTolerance &&
      (a.top - b.top).abs() < samePlaceTolerance &&
      (a.right - b.right).abs() < samePlaceTolerance &&
      (a.bottom - b.bottom).abs() < samePlaceTolerance;

  /// Something about the participants changed: each resolves this frame.
  void stir() {
    for (final participant in participants) {
      participant.scheduleDecision();
    }
  }

  /// Decides the owner from the participants laid out this frame and, on a
  /// change, flies from where the identity was presented; keeps a flight
  /// headed for where its owner is now.
  void decide() {
    final next = _ownerNow();
    if (next != null && !next.isLaidOut) return;
    final previous = owner;
    final arrived = next != null && _arrivals.contains(next);
    _arrivals.clear();
    if (!identical(next, previous)) {
      // An owner that went off stage hands the identity over in place; one
      // that left, popped with its route or took another id flies from
      // where it was. Participants of one hand-over group never fly
      // between themselves.
      final group = previous?.handOverGroup;
      final handedOver =
          previous != null &&
          ((group != null && identical(group, next?.handOverGroup)) ||
              (!_away.contains(previous) && !previous.leaves && !arrived));
      final t = _timeFor(next ?? previous!);
      final from = handedOver ? null : _presentedOf(previous, t) ?? departed;
      departed = null;
      _endRefusal();
      owner = next;
      for (final changed in [?previous, ?next]) {
        changed.ownerChanged();
      }
      // SwiftUI's matching refuses a match under Prefer Cross-Fade
      // Transitions.
      final refuses =
          next != null &&
          previous != null &&
          !handedOver &&
          next.traits.prefersCrossFade;
      if (next != null &&
          previous != null &&
          (_away.contains(previous) || previous.leaves) &&
          !refuses) {
        previous.taken();
      }
      if (next == null) {
        _land();
        return;
      }
      if (refuses) {
        _land();
        _crossFade(previous, next, t);
        return;
      }
      final animation = next.flightAnimation();
      final start = handedOver ? null : from ?? _appearing(previous, next);
      if (start == null || animation == null) {
        _land();
        return;
      }
      _carryWith(next);
      final flight = _flight ??= _resume() ?? _start(_inContent(start), next);
      flight
        ..traits = next.traits
        ..fly(
          t,
          _inContent(next.restGeometry()),
          animation,
          delay: _waitFor(flight),
        );
      return;
    }
    departed = null;
    final fade = _fade;
    if (fade != null && fade.restsAt(fade.clock.now)) _endRefusal();
    final flight = _flight ??= _resume();
    if (flight == null || next == null) return;
    final t = _timeFor(next);
    final to = _inContent(next.restGeometry());
    if (!_sameRect(flight.target, to.rect)) {
      final animation = next.flightAnimation();
      if (animation == null) {
        _land();
        return;
      }
      flight.fly(t, to, animation, delay: _waitFor(flight));
    }
    if (flight.settledAt(t)) _land();
  }

  void _crossFade(
    MatchParticipant previous,
    MatchParticipant next,
    double t,
  ) {
    final rest = next.restGeometry();
    final animation = next.flightAnimation();
    final start = next.appearFrom(rest, animation);
    if (start != null && animation != null) {
      _carryWith(next);
      final flight = _flight = _start(_inContent(start), next);
      flight.fly(t, _inContent(rest), animation, delay: _waitFor(flight));
      return;
    }
    final stays =
        !_away.contains(previous) && previous.isLaidOut && previous.fades;
    // A page that comes or goes carries both views on its own transition.
    if (next.changesWithRoute || previous.changesWithRoute || previous.leaves) {
      _outgoing = stays ? previous : null;
      return;
    }
    final fade = animation?.center;
    if (!next.fades || fade == null) return;
    _outgoing = stays && previous.shows ? previous : null;
    _fade = MatchFade(clock: next.clock)
      ..traits = next.traits
      ..hold(_stepped)
      ..start(t, fade);
    _outgoing?.scheduleDecision();
    next.scheduleDecision();
  }

  void _endRefusal() {
    final fade = _fade;
    final out = _outgoing;
    if (fade == null && out == null) return;
    _fade = null;
    _outgoing = null;
    fade?.release(_stepped);
    for (final participant in [?out, ?owner]) {
      participant
        ..ownerChanged()
        ..scheduleDecision();
    }
    registry.sweepAfterFrame();
  }

  SourceGeometry? _appearing(
    MatchParticipant? previous,
    MatchParticipant next,
  ) {
    if (previous != null) return null;
    return next.appearFrom(next.restGeometry(), next.flightAnimation());
  }

  SourceGeometry? _presentedOf(MatchParticipant? participant, double t) {
    if (participant == null) return null;
    final flown = _flownAt(t);
    if (flown != null) return flown;
    if (_away.contains(participant) || !participant.isLaidOut) return null;
    return participant.restGeometry();
  }

  MatchFlight _start(SourceGeometry from, MatchParticipant to) =>
      MatchFlight(from, clock: to.clock)
        ..traits = to.traits
        ..hold(_stepped);

  // A step of the flight or the fade: the participants place it in the
  // next frame, which the binding's clock asks for itself and a driven
  // clock does not.
  void _stepped() {
    stir();
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  MatchFlight? _resume() {
    final parked = _parked;
    _parked = null;
    return parked?..hold(_stepped);
  }

  void _land() {
    final flight = _flight;
    if (flight == null) return;
    _flight = null;
    _scrollView = null;
    _restedAt = null;
    _carried = Offset.zero;
    flight.release(_stepped);
    owner?.ownerChanged();
    registry.sweepAfterFrame();
  }

  void leave(MatchParticipant participant) {
    if (identical(participant, owner)) {
      final presented =
          _flownAt(_timeFor(participant), judges: false) ??
          participant.lastPresented();
      departed = presented;
      if (presented != null) {
        participant.departed(presented, participant.flightAnimation());
      }
    }
    if (identical(participant, owner)) _endRefusal();
    if (identical(participant, _outgoing)) _outgoing = null;
    _arrivals.remove(participant);
    _away.add(participant);
    final flight = _flight;
    if (participants.isEmpty && flight != null) {
      _flight = null;
      _parked = flight..release(_stepped);
    }
    stir();
    registry.sweepAfterFrame();
  }

  // At the frame's end: the participants still away have left.
  void sweep() {
    departed = null;
    _parked = null;
    _members.removeWhere(_away.contains);
    _away.clear();
    if (owner != null && !_members.contains(owner)) owner = null;
  }
}

/// The identities of one view, which every route and overlay in it shares.
@internal
final class MatchRegistry._() {
  factory MatchRegistry.of(PipelineOwner owner) =>
      _registries[owner] ??= MatchRegistry._();

  static final Expando<MatchRegistry> _registries = Expando();

  final Map<(MotionNamespace, Object), MatchEntry> _entries = {};
  bool _sweeping = false;

  MatchEntry entryOf((MotionNamespace, Object) identity) =>
      _entries[identity] ??= MatchEntry(this, identity);

  void sweepAfterFrame() {
    if (_sweeping) return;
    _sweeping = true;
    // After the frame: a departed owner's place serves only the build it
    // left in, and an identity nothing holds is disposal.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _sweeping = false;
      _entries.removeWhere((_, entry) {
        entry.sweep();
        return entry.isEmpty;
      });
    }, debugLabel: 'Matched.sweep');
  }
}

/// Whether a box that moved by [moved] on screen while the scroll view it
/// is in scrolled its content by [scrolled] rode that scroll, as a row of a
/// list does and a header the scroll view pins does not.
@internal
bool movedWithScroll(Offset moved, Offset scrolled) =>
    (moved + scrolled).distance < _scrollRideTolerance;

const double _scrollRideTolerance = 1e-4;

/// How far apart two places of a matched identity may be, in logical pixels
/// or in entries of the transform from one to the other, and still be one
/// place.
@internal
const double samePlaceTolerance = 1e-6;

/// How many identities the view of [owner] holds: a test's leak check.
@visibleForTesting
int debugMatchedIdentities(PipelineOwner owner) =>
    MatchRegistry._registries[owner]?._entries.length ?? 0;
