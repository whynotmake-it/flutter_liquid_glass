import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/tab_bar_minimize_behavior.dart';
import 'package:apple_liquid_glass/src/motion_laws/glass_press_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/liquid_morph_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/tab_bar_layout.dart';
import 'package:meta/meta.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassTabBarMinimizeBehavior;

/// The measured tuning of a minimizing tab bar and its bottom accessory.
///
/// The bar turns into the circle, matched to the search tab's circle (48
/// points, 28 from the side and the bottom), in one liquid morph of its
/// shape and content ([morphSpring]); the four collapse and expand springs
/// move only the bottom accessory, one axis after the other. The bar's
/// content goes in the morph as [TabBarMinimizeMotion.contentBlur] says.
///
/// Fidelity: a value from another source than the two below says so on
/// itself.
///
/// Measured: the thresholds, the springs and the hint scale (tab-bar-minimize
/// passport, "Spec - trigger" and "Spec - motion"). Measured on an iPhone 16
/// Pro: the circle (the same passport, "Spec - geometry").
@internal
abstract final class TabBarMinimizeTuning() {
  /// The scroll in the minimizing direction, in points, before the bar
  /// starts to respond: UIKit's activation threshold, 0.
  static const double activationDistance = 0;

  /// The scroll, in points, past [activationDistance] that takes the bar
  /// from expanded to minimized: UIKit's active distance, 64.
  static const double activeDistance = 64;

  /// The scrollable range a content needs, as a multiple of
  /// [activationDistance] + [activeDistance], before the bar minimizes over it:
  /// 1.5 (96 pt).
  static const double minimumRangeFactor = 1.5;

  /// The least progress of a scroll that has started to minimize the bar, so a
  /// scroll that turns back mid-way does not read as one that expanded it: iOS
  /// clamps it between 0.01 and 1.
  static const double minimumProgress = 0.01;

  /// How much smaller the bar draws at the end of a scroll's progress, before
  /// it minimizes: the bar's glass group scales by 1 - 0.05 x progress about
  /// its center.
  static const double hintScale = 0.05;

  /// The spring of the hint while a finger drags the content: damping 0.8,
  /// response 0.1.
  static const hintTrackingSpring = Spring.response(0.1, dampingRatio: 0.8);

  /// The spring of the hint while the content decelerates on its own:
  /// damping 0.8, response 0.5.
  static const hintSpring = Spring.response(0.5, dampingRatio: 0.8);

  /// The spring the hint returns to full size on when the bar minimizes,
  /// expands or the scroll ends short of it: damping 0.8, response 0.3.
  static const hintResetSpring = Spring.response(0.3, dampingRatio: 0.8);

  /// The spring of the liquid morph between the bar and the circle, every
  /// channel of the shapes and their content, both ways, without a delay:
  /// [LiquidMorphTuning.morph].
  static const morphSpring = LiquidMorphTuning.morph;

  /// The spring the bottom accessory's horizontal position and width move
  /// on as the bar minimizes: damping 0.72, response 0.36.
  static const accessoryCollapseSpring = Spring.response(
    0.36,
    dampingRatio: 0.72,
  );

  /// The spring its vertical position and height follow on,
  /// [accessoryFollowDelay] later: damping 0.76, response 0.42.
  static const accessoryCollapseFollowSpring = Spring.response(
    0.42,
    dampingRatio: 0.76,
  );

  /// The spring the bottom accessory's vertical position and height move
  /// on as the bar expands: damping 0.72, response 0.3.
  static const accessoryExpandSpring = Spring.response(0.3, dampingRatio: 0.72);

  /// The spring its horizontal position and width follow on,
  /// [accessoryFollowDelay] later: damping 0.72, response 0.36.
  static const accessoryExpandFollowSpring = Spring.response(
    0.36,
    dampingRatio: 0.72,
  );

  /// The delay of the accessory's second axis, both ways (0.05 s).
  static const double accessoryFollowDelay = 0.05;

  /// How far a finger on the minimized bar moves along the bar, in points,
  /// before the bar expands and the touch becomes the bar's selection drag.
  ///
  /// A finger that only rests does nothing more: it leaves the circle lifted
  /// until the lift.
  ///
  /// Measured on an iPhone 16 Pro (tab-bar-minimize passport, "Spec - a
  /// finger on the circle").
  static const double dragHysteresis = 4;

  /// The spring of that lift: damping 0.625, response 0.262.
  ///
  /// Fitted to an iPhone 16 Pro's layer rows (tab-bar-minimize passport,
  /// "Spec - a finger on the circle").
  static const pressSpring = Spring.response(0.262, dampingRatio: 0.625);

  /// The time from the touch to the start of that lift, in seconds.
  ///
  /// Fitted to an iPhone 16 Pro's layer rows (tab-bar-minimize passport,
  /// "Spec - a finger on the circle").
  static const double pressLag = 0.032;

  /// How a finger lifts the minimized bar's circle, fitted on the circle
  /// itself rather than taken from its size: it never stretches, lifts
  /// [pressLag] after the touch on [pressSpring] and settles back on
  /// [morphSpring], with the bar's expansion.
  static final press = FlexLawInternal.fitted(
    stretches: false,
    activationDelay: pressLag,
    spring: morphSpring.copyWith(tracking: pressSpring),
  );
}

/// The scroll-away interaction of a minimizing tab bar: how far a user's
/// scroll has carried the bar toward minimizing, as iOS 27's floating tab
/// bar has it.
///
/// Offsets are along the content's scroll axis, growing as the content moves
/// toward its end (Flutter's `pixels` on a downward list, UIKit's
/// `contentOffset.y`); `min` and `max` are the offsets of the content's two
/// ends. Only a user's scroll counts: a drag, and the deceleration after it,
/// which a host gives as where the content will stop, so a fling's progress
/// lands at once, and as where it is now, which is what reaches an end. A
/// programmatic scroll is only recorded ([last]).
///
/// - A drag starts a fresh accumulation ([beginDrag]).
/// - Past an end, only motion further past it counts (a rubber band's
///   return does not).
/// - Motion in the minimizing direction starts the interaction once it
///   passes the activation distance (0 points), if the content's range is
///   at least 1.5 x (activation + active distance, 96 points); from then
///   on [progress] grows by the scroll over the active distance (64
///   points), clamped to 0.01 - 1; at 1 the bar minimizes and the
///   interaction rests until the next drag.
/// - The end of a drag that does not decelerate, and the end of a
///   deceleration, floor [progress]: a scroll that stopped short returns
///   to 0.
/// - Pushing further past the far end while the bar is minimized expands
///   it, as does reaching the near end while the interaction runs.
/// - A deceleration that carries the content to the near end expands a
///   minimized bar in the frame the content arrives, whatever the drag
///   before it did; a drag held at or past the near end does not.
/// - A scroll to the top ([scrollToTop]) expands it.
/// - A drag in the expanding direction in the middle of the content does
///   not expand a minimized bar, although the SDK header says the bar
///   expands when the content scrolls back.
///
/// Measured (tab-bar-minimize passport, "Spec - trigger"); the last rule is
/// also measured on the iOS 27 simulator and an iPhone 16 Pro.
///
/// See also:
///
///  * [TabBarMinimizeMotion], which turns its progress into motion.
///  * [GlassTabBarMinimizeBehavior], which picks its direction.
class ScrollAway({
  /// Whether scrolling toward the content's start minimizes the bar.
  var bool minimizesOnScrollUp = false,
}) {
  /// Creates the interaction; [minimizesOnScrollUp] reverses the
  /// minimizing direction (UIKit `onScrollUp`).
  this;

  /// How far the bar has gone toward minimizing: 0 expanded, 1 minimized.
  double get progress => _progress;
  double _progress = 0;

  /// Called with the new [progress] and whether a finger drags the
  /// content, whenever [progress] changes.
  void Function(double progress, {required bool tracking})? onProgress;

  _State _state = _State.idle;
  double _accumulated = 0;
  double _startProgress = 0;

  /// The content's offset when it last moved; set it to record a scroll the
  /// user did not drive, without reacting to it.
  double? last;
  bool _tracking = false;

  /// Starts a fresh accumulation: a finger began to drag the content.
  void beginDrag() {
    _state = _State.accumulating;
    _accumulated = 0;
    _tracking = true;
  }

  /// Puts [progress] at [value] without reporting it: the bar was
  /// minimized or expanded by other means (a tap, the app).
  void reset(double value) {
    _state = _State.idle;
    _progress = value;
  }

  /// Reacts to the content scrolled to [offset] by a user (dragging when
  /// [tracking], else decelerating), its ends at [min] and [max].
  ///
  /// While the content decelerates, [offset] is where it will stop and
  /// [position] where it is now; a null [position] puts it at [offset].
  void scroll(
    double offset, {
    required double min,
    required double max,
    required bool tracking,
    double? position,
  }) {
    _tracking = tracking;
    final previous = last;
    last = offset;
    final at = position ?? offset;
    final atNearEdge = minimizesOnScrollUp ? at >= max : at <= min;
    if (atNearEdge && !tracking && _progress == 1) {
      _state = _State.idle;
      _set(0);
      return;
    }
    if (previous == null || _state == _State.idle) return;
    var delta = offset - previous;
    if (offset > max && delta < 0) delta = 0;
    if (offset < min && delta > 0) delta = 0;
    final signed = minimizesOnScrollUp ? -delta : delta;
    var excess = 0.0;
    if (_state == _State.accumulating) {
      final same = (signed < 0) == (_accumulated < 0);
      final acc = same ? _accumulated + signed : signed;
      _accumulated = acc;
      const threshold = TabBarMinimizeTuning.activationDistance;
      if (acc.abs() < threshold) return;
      final atFarEdge = minimizesOnScrollUp ? offset <= min : offset >= max;
      if (atFarEdge && signed > 0 && _progress != 0) {
        _state = _State.idle;
        _set(0);
        return;
      }
      const range =
          TabBarMinimizeTuning.minimumRangeFactor *
          (threshold + TabBarMinimizeTuning.activeDistance);
      if (acc <= threshold || max - min < range) return;
      _state = _State.active;
      _startProgress = _progress;
      excess = acc - threshold > 0 ? acc - threshold : 0;
    } else {
      excess = signed;
    }
    if (atNearEdge && excess < 0 && _startProgress != 0 && !tracking) {
      _state = _State.idle;
      _set(0);
      return;
    }
    if (_progress == 1) return;
    final next = (_progress + excess / TabBarMinimizeTuning.activeDistance)
        .clamp(TabBarMinimizeTuning.minimumProgress, 1.0);
    if (next == _progress) return;
    if (next == 1) _state = _State.idle;
    _set(next);
  }

  /// The finger lifted; [decelerates] when the content goes on moving.
  void endDrag({required bool decelerates}) {
    _tracking = false;
    if (decelerates) return;
    _end();
  }

  /// The content stopped after a deceleration.
  void endDeceleration() => _end();

  /// The content is scrolled to its top: the bar expands.
  void scrollToTop() {
    _state = _State.idle;
    _set(0);
  }

  void _end() {
    _state = _State.idle;
    _tracking = false;
    _set(_progress.floorToDouble());
  }

  void _set(double value) {
    if (value == _progress) return;
    _progress = value;
    onProgress?.call(value, tracking: _tracking);
  }
}

enum _State() {
  accumulating,
  active,
  idle,
}

/// The motion of a minimizing tab bar: the scroll-away interaction
/// ([ScrollAway]), the hint scale it drives and the morph between the
/// expanded bar and its minimized circle.
///
/// While a scroll carries the bar toward minimizing, the whole bar group
/// draws smaller by [TabBarMinimizeTuning.hintScale] x progress on
/// the tracking spring (a finger down) or the progress spring
/// (decelerating), and returns to full size on the reset spring when it
/// minimizes, expands or the scroll stops short. Minimizing or expanding
/// runs the liquid morph of the bar ([morph]) on one spring, and moves the
/// bottom accessory along the bar ([accessoryX]) and up it ([accessoryY])
/// one after the other. A change in the middle of another turns it around
/// with its velocity.
///
/// Every spring rests within a visible scale step of a bar group [extent]
/// points wide ([MotionRest.scale]).
///
/// Times are seconds on the motion's timeline.
///
/// See also:
///
///  * [ScrollAway], the scroll-away interaction it drives.
///  * [GlassTabBarMinimizeBehavior], when it minimizes.
///  * `GlassTabBar`, the widget that runs it.
final class TabBarMinimizeMotion({
  var GlassTabBarMinimizeBehavior _behavior =
      GlassTabBarMinimizeBehavior.onScrollDown,
  super.clock,
}) extends Motion {
  /// Creates the motion of a bar that minimizes as [behavior] says.
  this {
    scrollAway.minimizesOnScrollUp =
        _behavior == GlassTabBarMinimizeBehavior.onScrollUp;
    scrollAway.onProgress = _progressChanged;
  }

  /// How far a finger lifts the circle: from 48 to 64 points; a wide bar's
  /// 44 point circle grows as far (not measured).
  ///
  /// Measured on an iPhone 16 Pro (tab-bar-minimize passport, "Spec - a
  /// finger on the circle").
  static const double pressGrowth = 8;

  /// The morph's progress at which the lens has gone: it goes within two
  /// frames of the start and comes back as late.
  ///
  /// Fitted to films of an iPhone 16 Pro (tab-bar-minimize passport, "Spec -
  /// content during the morph").
  static const double lensGoneAt = 0.1;

  /// The blur, in points, the bar's content reaches as the bar turns into its
  /// circle.
  ///
  /// UIKit morphs a snapshot of the bar's tabs, titles and unselected glyphs
  /// with the glass: its top left edge on the shape's, scaled from 1 to the
  /// circle's height over the bar's (clipped by the shape), its opacity 1 - p
  /// and its blur radius this times p at the morph's progress p, and back the
  /// same way; the selected glyph travels on its own.
  ///
  /// NEAR: UIKit flies the selected glyph and its badge as two copies, the
  /// circle's fading in by min(p / 0.65, 1) and the slot's glyph fading out by
  /// min((1 - p) / 0.65, 1) while the slot's badge stays; here one copy of
  /// each travels. The copies are the same glyph, so the two differ only in
  /// the alpha of their overlap. UIKit also fades the circle's own content
  /// (its lens and the glyph's backdrop) in by p from a blur of 4 (1 - p);
  /// here the circle draws only the travelling glyph.
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar-minimize passport, "Spec -
  /// content during the morph").
  static const double contentBlur = 4;

  /// The scroll-away interaction; feed it the content's scrolls after
  /// [advance] to their time.
  final ScrollAway scrollAway = ScrollAway();

  /// The width of the bar group, which sets how closely the springs rest.
  double extent = 400;

  double _rest() => MotionRest.scale(extent);

  late final _hint = own(
    MotionValue<double>(
      1,
      spring: TabBarMinimizeTuning.hintResetSpring,
      restDistance: _rest,
    ),
  );
  late final _morph = own(
    MotionValue<double>(
      0,
      spring: TabBarMinimizeTuning.morphSpring,
      restDistance: _rest,
    ),
  );
  late final _accessoryX = own(
    MotionValue<double>(
      0,
      spring: TabBarMinimizeTuning.accessoryCollapseSpring,
      restDistance: _rest,
    ),
  );
  late final _accessoryY = own(
    MotionValue<double>(
      0,
      spring: TabBarMinimizeTuning.accessoryExpandSpring,
      restDistance: _rest,
    ),
  );
  late final _press = own(
    GlassPressMotion(
      size: Size.square(GlassTabBarMetrics.compact.minimizedSize),
      law: TabBarMinimizeTuning.press,
    ),
  );

  static const _follow = #follow;

  /// The behavior; a bar that no longer minimizes expands.
  GlassTabBarMinimizeBehavior get behavior => _behavior;

  /// Changes the behavior at time [t].
  void setBehavior(double t, GlassTabBarMinimizeBehavior value) {
    advance(t);
    if (value == _behavior) return;
    _behavior = value;
    scrollAway.minimizesOnScrollUp =
        value == GlassTabBarMinimizeBehavior.onScrollUp;
    scrollAway.reset(0);
    _hint.retarget(t, 1, spring: TabBarMinimizeTuning.hintResetSpring);
    if (!value.minimizes) _setMinimized(t, minimized: false);
  }

  /// How much the bottom accessory shows, 0 to 1: it materializes, its glass
  /// and its content, over 0.3 s, easing in and out, when the app sets one, and
  /// dematerializes so when the app takes it away, as UIKit's
  /// `setBottomAccessory(_:animated:)` runs.
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar-minimize passport, "Bottom
  /// accessory insert and remove, from UIKit's animations").
  double get accessoryShown => _accessoryShown.valueAt(now).clamp(0.0, 1.0);
  late final _accessoryShown = own(
    MotionValue<double>(1, converter: MotionConverter.opacity),
  );
  static const _accessoryFade = TimingCurve(duration: 0.3);

  /// Whether a bottom accessory the app took away has gone.
  bool get accessoryGone =>
      _accessoryShown.target == 0 && _accessoryShown.restsAt(now);

  /// The app sets a bottom accessory, or takes it away, at time [t]: over
  /// 0.3 s when [animated].
  void showAccessory(double t, {required bool shown, required bool animated}) {
    advance(t);
    final target = shown ? 1.0 : 0.0;
    if (!animated) return _accessoryShown.snap(t, target);
    if (shown && _accessoryShown.target == 0 && accessoryGone) {
      _accessoryShown.snap(t, 0);
    }
    _accessoryShown.animate(t, target, animation: _accessoryFade);
  }

  /// Whether the bottom accessory takes its new place at once as the bar
  /// minimizes or expands, as UIKit's does under Prefer Cross-Fade Transitions
  /// ([MotionTraits.prefersCrossFade] of its traits).
  ///
  /// The bar morphs on the Reduce Motion spring, as the setting counts only
  /// with Reduce Motion on; whether UIKit replaces that morph there is not
  /// read.
  bool get crossFades => traits.prefersCrossFade;

  /// Whether the bar is minimized or heading there.
  bool get minimized => _minimized;
  bool _minimized = false;

  /// Whether the bar is collapsed by an open search tab.
  bool get searching => _searching;
  bool _searching = false;

  bool _searchCircleTracksMorph = false;

  /// Whether the bar is collapsed into its leading circle, by scroll or by
  /// search.
  bool get collapsed => _minimized || _searching;

  /// Updates whether an open search tab holds the bar collapsed at time [t].
  void setSearching(
    double t, {
    required bool searching,
    bool animated = true,
  }) {
    advance(t);
    if (searching == _searching) return;
    final wasCollapsed = collapsed;
    _searching = searching;
    if (searching) {
      if (!_minimized) _searchCircleTracksMorph = false;
      scrollAway.reset(_minimized ? 1 : 0);
      if (_hint.target != 1) {
        _hint.retarget(t, 1, spring: TabBarMinimizeTuning.hintResetSpring);
      }
    }
    _updateMorph(t, wasCollapsed: wasCollapsed, animated: animated);
  }

  /// Minimizes or expands the bar at time [t].
  void setMinimized(double t, {required bool minimized}) {
    advance(t);
    _setMinimized(t, minimized: minimized);
  }

  void _setMinimized(double t, {required bool minimized}) {
    scrollAway.reset(minimized ? 1 : 0);
    if (_hint.target != 1) {
      _hint.retarget(t, 1, spring: TabBarMinimizeTuning.hintResetSpring);
    }
    _transition(t, minimized: minimized);
  }

  void _updateMorph(
    double t, {
    required bool wasCollapsed,
    bool animated = true,
  }) {
    if (collapsed == wasCollapsed) return;
    final target = collapsed ? 1.0 : 0.0;
    if (!animated) {
      _morph.snap(t, target);
      return;
    }
    _morph.retarget(t, target, spring: TabBarMinimizeTuning.morphSpring);
  }

  void _progressChanged(double progress, {required bool tracking}) {
    final t = now;
    if (progress > 0 && progress < 1) {
      _hint.retarget(
        t,
        1 - progress * TabBarMinimizeTuning.hintScale,
        spring: tracking
            ? TabBarMinimizeTuning.hintTrackingSpring
            : TabBarMinimizeTuning.hintSpring,
      );
    } else {
      _hint.retarget(t, 1, spring: TabBarMinimizeTuning.hintResetSpring);
    }
    if (progress == 0 && _minimized) _transition(t, minimized: false);
    if (progress == 1 && !_minimized && _behavior.minimizes) {
      _transition(t, minimized: true);
    }
  }

  void _transition(double t, {required bool minimized}) {
    if (minimized == _minimized) return;
    final wasCollapsed = collapsed;
    _minimized = minimized;
    _searchCircleTracksMorph = true;
    _updateMorph(t, wasCollapsed: wasCollapsed);
    final target = minimized ? 1.0 : 0.0;
    if (crossFades) {
      unschedule(_follow);
      _accessoryX.snap(t, target);
      _accessoryY.snap(t, target);
      return;
    }
    // Collapsing, the accessory moves along first and up after; expanding,
    // up first and along after: an L, not a straight path.
    final first = minimized ? _accessoryX : _accessoryY;
    final second = minimized ? _accessoryY : _accessoryX;
    first.retarget(
      t,
      target,
      spring: minimized
          ? TabBarMinimizeTuning.accessoryCollapseSpring
          : TabBarMinimizeTuning.accessoryExpandSpring,
    );
    at(
      t + TabBarMinimizeTuning.accessoryFollowDelay,
      (s) => second.retarget(
        s,
        target,
        spring: minimized
            ? TabBarMinimizeTuning.accessoryCollapseFollowSpring
            : TabBarMinimizeTuning.accessoryExpandFollowSpring,
      ),
      slot: _follow,
    );
  }

  double? _pressX;

  /// Whether a finger that went down on the minimized bar is still on it.
  bool get pressed => _pressX != null;

  /// A finger went down at [x] along the collapsed bar at time [t]; the circle
  /// lifts under it.
  ///
  /// Nothing happens on a bar that is not collapsed.
  void pressDown(double t, double x) {
    advance(t);
    if (!collapsed) return;
    _pressX = x;
    _press.pointerDown(t, Offset(x, 0));
  }

  /// The finger moved to [x] along the bar at time [t]; true on the move
  /// that makes it the bar's selection drag: the bar expands, for good.
  bool pressMove(double t, double x) {
    advance(t);
    final from = _pressX;
    if (from == null) return false;
    if ((x - from).abs() < TabBarMinimizeTuning.dragHysteresis) return false;
    _endPress(t);
    if (_minimized) _setMinimized(t, minimized: false);
    return true;
  }

  /// The finger lifted at time [t] without having moved along the bar: the
  /// bar expands and stays expanded, and selects nothing, however long the
  /// finger rested.
  ///
  /// Measured on an iPhone 16 Pro (tab-bar-minimize passport, "Spec - a
  /// finger on the circle").
  void pressUp(double t) {
    advance(t);
    if (_pressX == null) return;
    _endPress(t);
    if (_minimized) _setMinimized(t, minimized: false);
  }

  /// The touch was taken away at time [t]: the circle settles back.
  void pressCancel(double t) {
    advance(t);
    if (_pressX == null) return;
    _endPress(t);
  }

  void _endPress(double t) {
    _pressX = null;
    _press.release(t);
  }

  /// How far a finger has lifted the circle, 0 to 1: its press
  /// ([TabBarMinimizeTuning.press]), which holds still under Reduce Motion
  /// as every flex does.
  double get press => (_press.scale - 1) / (_press.liftedScale - 1);

  /// The scale of the bar group: 1, or less while a scroll
  /// hints at minimizing.
  double get hint => _hint.valueAt(now);

  /// The morph's way from the expanded bar (0) to the minimized circle
  /// (1): of the glass's shape and of the content.
  double get morph => _morph.valueAt(now);

  /// How far a companion search circle has shrunk from its resting size (0)
  /// to its minimized circle (1) under scroll-away.
  double get searchCircleMorph => _searchCircleTracksMorph ? morph : 0;

  /// The bottom accessory's way from above the bar (0) to beside the
  /// circle (1) along the bar: its horizontal position and width.
  double get accessoryX => _accessoryX.valueAt(now);

  /// The bottom accessory's way from above the bar (0) to beside the
  /// circle (1) up the screen: its vertical position and height.
  double get accessoryY => _accessoryY.valueAt(now);
}
