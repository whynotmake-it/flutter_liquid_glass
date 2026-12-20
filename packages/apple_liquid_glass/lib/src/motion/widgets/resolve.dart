import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/animation/transaction.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:meta/meta.dart';

/// A render object that places its presentation from this frame's layout,
/// in the frame's resolve phase: after the whole view is laid out, before
/// paint.
///
/// [resolve] may retarget values and mark paint, composited layers and
/// layout. Values it changes, on any clock, publish at once, so what draws
/// them shows this frame's
/// presentation, never the previous one. What it and the values' render
/// listeners mark for layout is laid out again in the same frame, and the
/// hosts that this layout schedules resolve again, a few rounds at most: a
/// value that one subtree's layout computes reaches another subtree's
/// layout in the frame that computed it.
///
/// A host's [resolve] runs in a frame for one of three reasons: its layout
/// in this frame called [scheduleResolve]; it answers [resolvesEveryFrame]
/// at its turn in a round, as a layout a round lays out again, or the
/// resolve of a shallower host, may move what it follows; or a resolve
/// round marked it for layout and that layout called [scheduleResolve]
/// again, which runs it in the next round of the same frame. A round
/// resolves its hosts from the shallowest down; after a bounded number of
/// rounds the rest waits for the next frame.
///
/// ```text
/// build -> layout (hosts call scheduleResolve)
///   -> resolve phase, one round after another:
///        from the shallowest host down: resolve it if it was scheduled
///        or answers resolvesEveryFrame; values publish
///        lay out again what the round marked
///        (scheduleResolve here schedules the next round)
///   -> compositing bits -> paint
/// ```
///
/// A render object that animates its own layout reads the app's
/// `withAnimation`, `withSpring`, `withoutAnimation` and `withTransaction`
/// around a change through `MotionTransaction.layoutAnimation`,
/// `MotionTransaction.layoutWait` and `MotionTransaction.layoutValue`.
///
/// See also:
///
///  * `MotionClock`, whose frame has the resolve phase.
///  * `RenderMotionFollowMixin`, for a render object that only hears values.
mixin MotionResolveHost on RenderObject {
  /// Places the presentation from this frame's layout.
  void resolve();

  /// Whether [resolve] runs in this round of the frame's resolve phase, not
  /// only after [scheduleResolve]: for what follows something that moves
  /// without laying the host out, such as a source under a scroll, under a
  /// layout a later round lays out again, or under a shallower host's
  /// resolve.
  ///
  /// It is asked in each round at the host's turn, once the view is laid
  /// out and the round's shallower hosts have resolved, so a host may answer
  /// from where what it follows stands then. It asks for no frames.
  bool get resolvesEveryFrame => false;

  /// Asks for [resolve] in this frame's resolve phase; call it from layout.
  void scheduleResolve() {
    final owner = this.owner;
    if (owner != null) _ResolveOwner.of(owner)._schedule(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _ResolveOwner.of(owner)._hosts.add(this);
  }

  @override
  void detach() {
    final owner = this.owner;
    if (owner != null) _ResolveOwner._release(owner, this);
    super.detach();
  }
}

/// A render object that reads the frame's transaction
/// (`MotionTransaction.layoutAnimation`) where its content changes, without
/// resolving anything: while one is attached, what a transaction gives the
/// frame is kept until the frame has drawn, as it is for a
/// [MotionResolveHost].
@internal
mixin MotionTransactionReader on RenderObject {
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _keepTransactions();
  }

  @override
  void detach() {
    _releaseTransactions();
    super.detach();
  }
}

int _transactionKeepers = 0;

void _keepTransactions() {
  if (_transactionKeepers++ == 0) {
    onLayoutTransaction = _ResolveOwner._clearAfterFrame;
  }
}

void _releaseTransactions() {
  if (--_transactionKeepers == 0) onLayoutTransaction = null;
}

/// How many rounds a frame's resolve phase runs before what is still
/// scheduled waits for the next frame: layouts that keep scheduling each
/// other's resolve finish there.
@internal
const int resolveRounds = 8;

/// The resolve phase of one view: a child of the view's pipeline owner,
/// which Flutter flushes after the view's own phases. It resolves with the
/// view's compositing bits, when the view's layout, its child owners'
/// included, has finished and marking layout is allowed again, and lays
/// out again what the resolve marked.
///
/// It stays adopted while hosts are attached to the view and drops and
/// disposes itself with the last one, so the view's owner has no children
/// when it is disposed, and the semantics owner Flutter made for it once
/// semantics turned on goes with it.
final class _ResolveOwner._(final PipelineOwner _view) extends PipelineOwner {
  factory _ResolveOwner.of(PipelineOwner view) {
    final existing = _owners[view];
    if (existing != null) return existing;
    final owner = _ResolveOwner._(view);
    _owners[view] = owner;
    _keepTransactions();
    view.adoptChild(owner);
    return owner;
  }

  // It owns no render objects, so it never has semantics to send; Flutter
  // still asks for the callback once semantics turn on.
  this : super(onSemanticsUpdate: (_) {});

  static final Expando<_ResolveOwner> _owners = Expando<_ResolveOwner>();

  final Set<MotionResolveHost> _hosts = {};
  final Set<MotionResolveHost> _scheduled = {};

  static void _release(PipelineOwner view, MotionResolveHost host) {
    final owner = _owners[view];
    if (owner == null) return;
    owner._hosts.remove(host);
    owner._scheduled.remove(host);
    if (owner._hosts.isNotEmpty) return;
    _owners[view] = null;
    view.dropChild(owner);
    owner.dispose();
    _releaseTransactions();
  }

  static bool _clearing = false;

  // The transaction belongs to the layout of every view in the frame, and
  // each view resolves on its own after its layout.
  static void _clearAfterFrame() {
    if (_clearing) return;
    _clearing = true;
    final scheduler = SchedulerBinding.instance;
    // After the frame: only its end comes after the last view's layout.
    scheduler.addPostFrameCallback((_) {
      _clearing = false;
      clearLayoutTransaction();
    }, debugLabel: 'clearLayoutTransaction');
    scheduler.scheduleFrame();
  }

  void _schedule(MotionResolveHost host) => _scheduled.add(host);

  bool _resolving = false;

  @override
  void flushCompositingBits() {
    // The view's flush below calls back into this owner.
    if (_resolving) return;
    _resolving = true;
    try {
      _resolveRounds();
    } finally {
      _resolving = false;
    }
    super.flushCompositingBits();
  }

  void _resolveRounds() {
    for (var round = 0; round == 0 || _scheduled.isNotEmpty; round++) {
      if (round == resolveRounds) {
        SchedulerBinding.instance.scheduleFrame();
        break;
      }
      final scheduled = Set<MotionResolveHost>.of(_scheduled);
      _scheduled.clear();
      bool inView(MotionResolveHost host) =>
          host.attached && identical(host.owner, _view);
      bool asks(MotionResolveHost host) =>
          scheduled.contains(host) || host.resolvesEveryFrame;
      final hosts = [
        for (final host in _hosts)
          if (inView(host)) host,
      ]..sort((a, b) => a.depth - b.depth);
      final first = hosts.indexWhere(asks);
      if (first < 0) {
        if (round == 0) return;
        break;
      }
      runResolvePhase([
        hosts[first].resolve,
        for (final host in hosts.skip(first + 1))
          () {
            if (inView(host) && asks(host)) host.resolve();
          },
      ], 'while resolving a layout motion');
      _view.flushLayout();
    }
    _view.flushCompositingBits();
  }
}
