import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/glass_press_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_event.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_flex.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_fusion.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_layout.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_outline_math.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_placed.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_values.dart';
import 'package:apple_liquid_glass/src/motion_laws/outline_boxes.dart';
import 'package:apple_liquid_glass/src/motion_laws/touch_glow.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

part 'package:apple_liquid_glass/src/motion_laws/menu_card_stack.dart';
part 'package:apple_liquid_glass/src/motion_laws/menu_motion_state.dart';
part 'package:apple_liquid_glass/src/motion_laws/menu_shapes.dart';
part 'package:apple_liquid_glass/src/motion_laws/menu_hits.dart';
part 'package:apple_liquid_glass/src/motion_laws/menu_content_motion.dart';
part 'package:apple_liquid_glass/src/motion_laws/menu_morph.dart';
part 'package:apple_liquid_glass/src/motion_laws/menu_commands.dart';

/// The motion of a glass button turning into its menu and back: a pure
/// function of the touches it is fed and the time it is advanced to.
///
/// One progress drives two shapes. The menu shape grows out of the button: a
/// square of the menu's width scaled down to half the button's height that
/// stretches to the menu's height while it scales up, rides from the button's
/// center to the menu's center and dips past it on a vertical kick. The button
/// shape shrinks to a quarter and slides a quarter of the way toward the menu.
/// The two are drawn as one body: fused, neck included, while a turn's fusion
/// runs ([fusionRadius]), their plain union otherwise. The button's glyph rides
/// the button shape, widening as it blurs out early; the menu content rides the
/// menu shape at the shape's scale, swelling a little with its kick, and fades
/// in with the progress, so the menu unfolds out of the drop.
///
/// A context menu grows out of the held view's center: its shape turns from
/// the held view's size into its own while the whole scales up
/// ([MenuAttachment.originSize], [MenuAttachment.originScale]). Its content
/// fills the shape from the top left corner and fades on the progress
/// squared; its glass comes in last and goes first, on the progress cubed
/// ([glassOpacity]), so a closing menu clears over the held view instead of
/// shrinking onto it as a pale blob. The finger that holds it open neither
/// stretches nor lights it: it pulls the preview a little ([previewPull]).
///
/// Fidelity of a context menu's morph.
///
/// Measured on the iOS 27.2 simulator (context-menu passport, "The morph
/// under the finger"): the shape and the content's place, within 0.05 points;
/// the content's presence and blur, fitted to its frames; the preview's pull,
/// fitted within 0.2 points. NEAR: the glass goes within 0.05 of the measured
/// presence.
///
/// The kicks are a second degree of freedom per shape, driven by the
/// progress spring: while the menu opens, the menu shape's kick chases
/// the velocity of the opening spring, played from the moment the menu
/// started opening, on [MenuTuning.openKickSpring]; a close strikes
/// it away from the button ([MenuTuning.closeKickImpulse]) and it
/// rings out on [MenuTuning.closeKickSpring], and the button
/// shape's kick chases the velocity of the closing spring. Each kick steps
/// on its own fixed grid ([MenuTuning.kickIntegrationStep]), so it carries
/// through every reversal.
///
/// The content is a [MenuLayout]: uniform rows for a plain item count, or
/// whatever the `layout` builder lays out. A submenu
/// target opens a card that grows out of its row over the menu
/// ([MenuTuning.submenuSpring]), the cards under it shrink to
/// [MenuTuning.parentScale] and dim, and the menu grows to cover the
/// card; a card's header, or a touch beside it, sends it back. Content
/// that changes while the menu is open ([updateLayout]) resizes the menu
/// on [MenuTuning.growSpring] or [MenuTuning.shrinkSpring].
/// Content taller than [GlassMenuMetrics.maxHeight] or the safe area is
/// cut to it and scrolls by [scrollOffset].
///
/// Feed the finger the host follows in the coordinate space the menu is placed
/// in with its timestamps, call [advance] with the frame time, then read
/// [menuBlob], [buttonBlob] and the crossfade values. The finger stretches and
/// lights the menu; what a touch decides comes as commands from the host,
/// which recognizes it, such as a tap's opening ([openAfterTap]), a hold's
/// ([holdOpen]), a row's choice ([select]), a close or a card sent back after
/// a release off the rows ([closeAfterRelease], [backAfterRelease]) and the
/// release of a touch from before the opening ([releaseBeforeOpen]).
///
/// What a host acts on comes out as [MenuEvent]s ([drainEvents]).
///
/// Under Reduce Motion ([MenuTuning.reduced]) the menu stands at its own
/// frame at full size and fades there ([fadesInPlace]), with no kick, no
/// fusion, no blur and no growth: a menu out of a source fades in while
/// the source, at its own frame, fades out, and the other way as it
/// closes, as the iOS 27.2 simulator draws a bar item's and a button's
/// menu; a context menu keeps its open morph and fades and slides toward
/// its preview as it closes, leaving the held view in place
/// ([hidesSource]). The preference is taken from [traits] as the menu
/// opens and kept until it has gone; a host that opens the menu before its
/// presentation holds it sets [traits] from its own place first. A context
/// menu closed before its open morph has run in full closes by the same
/// morph, so it never jumps to the faded frame.
///
/// Fidelity under Reduce Motion.
///
/// Measured on the iOS 27.2 simulator (context-menu passport, "Reduce
/// Motion and large Dynamic Type, button menu"). NEAR: the open of a bar
/// item's menu fits a slower spring than its close (0.46 - 0.50 s against
/// 0.4 s) with its first frames unsampled, and the menu fades on the
/// close's; the dim of a context menu rises without its overshoot on iOS,
/// its spring unmeasured, and keeps the dim's. Not measured under Reduce
/// Motion and kept as without it: the context menu's preview, the submenu
/// cards, the flex and glow under a finger. A hold's menu lands on a bar
/// capsule's edges as a tap's does, unmeasured.
///
/// See also:
///
///  * [MenuTuning], the springs and delays it runs on.
///  * [MenuLayout], the content it lays its rows out with.
///  * [MenuEvent], what a host acts on.
///  * `GlassMenuAnchor` and `GlassContextMenu`, the widgets that run it.
final class MenuMotion._({
  required var MenuSource _source,
  required var Size _bounds,
  final int _itemCount = 0,
  MenuLayout Function({required bool reversed})? layout,
  var EdgeInsets _padding = EdgeInsets.zero,
  var GlassMenuMetrics _metrics = GlassMenuMetrics.standard,
  final MenuTuning _tuning = MenuTuning.standard,
  var MenuAttachment? _attachment,
  super.clock,
}) extends Motion with Presented, Sourced {
  /// Creates the motion of the source `source` whose menu is `layout` (uniform
  /// rows of `itemCount` when null), inside `bounds` minus the safe-area
  /// `padding`.
  ///
  /// `metrics` are the ones `layout` lays out with.
  ///
  /// `layout` is asked for the content in the order it shows: reversed when the
  /// menu opens upward.
  ///
  /// With an [attachment] the menu is a context menu: it stands beside the
  /// attachment's preview and grows out of the held view's center
  /// ([MenuAttachment.originSize]) instead of out of the source, and no
  /// source shape is drawn ([drawsSource]). The source is then the
  /// held view's frame, which a finger holding the menu open leaves to
  /// choose.
  MenuMotion({
    required MenuSource source,
    required Size bounds,
    int itemCount = 0,
    MenuLayout Function({required bool reversed})? layout,
    EdgeInsets padding = EdgeInsets.zero,
    GlassMenuMetrics metrics = GlassMenuMetrics.standard,
    MenuAttachment? attachment,
    MotionClock? clock,
  }) : this._(
         source: source,
         bounds: bounds,
         itemCount: itemCount,
         layout: layout,
         padding: padding,
         metrics: metrics,
         attachment: attachment,
         clock: clock,
       );

  /// Creates a menu motion; the package's menus build one.
  this : _layoutFor = layout {
    _radius = own(
      MotionValue<double>(
        0,
        spring: _tuning.openSpring,
        restDistance: () => _progressRest,
      ),
    );
    _kicks = own(_KickLoop(_tuning));
    _root = _build(reversed: false);
    _rootHeight = own(
      MotionValue<double>(
        _visibleRoot(_root),
        spring: _tuning.growSpring,
        converter: MotionConverter.length,
      ),
    );
    _cardContainer = own(
      MotionValue<double>(
        1,
        spring: _tuning.cardContainerSpring,
        restDistance: () => _cardContainerActive ? _cardRest : double.infinity,
      ),
    );
    _place(1);
  }

  /// Creates the motion of an iOS 27 context menu: the menu of the default
  /// constructor on the context menu's morph, dimming the page under it,
  /// beside the preview of [attachment].
  MenuMotion.context({
    required MenuSource source,
    required Size bounds,
    required MenuAttachment attachment,
    MenuLayout Function({required bool reversed})? layout,
    EdgeInsets padding = EdgeInsets.zero,
    GlassMenuMetrics metrics = GlassMenuMetrics.standard,
    MotionClock? clock,
  }) : this._(
         source: source,
         bounds: bounds,
         layout: layout,
         padding: padding,
         metrics: metrics,
         tuning: MenuTuning.context,
         attachment: attachment,
         clock: clock,
       );

  /// Seconds a held finger needs to open the menu without a release, as
  /// measured: the host's hold recognizes it after this, or after the hold
  /// delay its style sets, and calls [holdOpen].
  static double get holdDuration => MenuTuning.standard.holdDuration;

  // UIKit's link for the open and the close asks for 48 - 120 Hz and the
  // device's rows step at 120 Hz [device, menu-button.md]: at 60 the morph
  // reads as stuttering beside everything else on a 120 Hz screen.
  @override
  bool get needsFullFrameRate => true;

  /// The layout of the inside of the menu, which its content is laid out
  /// with.
  GlassMenuMetrics get metrics => _metrics;

  /// The width of the open menu.
  double get menuWidth => _metrics.width;

  /// The height of one row.
  double get rowHeight => _metrics.rowHeight;

  /// The corner radius of the open menu.
  double get cornerRadius => _tuning.cornerRadius;

  late final MotionValue<double> _progress = own(
    MotionValue<double>(
      0,
      spring: _tuning.openSpring,
      restDistance: () => _progressRest,
    ),
  );
  final MenuLayout Function({required bool reversed})? _layoutFor;

  // How far an open morph has run when a close under Reduce Motion fades
  // in place: the morph and the faded frame meet there within a pixel.
  static const double _openedProgress = 0.999;

  // The Reduce Motion preference the menu opened with, and whether it
  // stands at its frame and fades there, both kept until the next open.
  bool _reduced = false;
  bool _fading = false;

  // The reduced law ignores an app's springs: where it keeps the morph, the
  // morph runs on the measured ones.
  Spring get _openSpring =>
      _reduced ? _tuning.measuredOpenSpring : _tuning.openSpring;
  Spring get _closeSpring =>
      _reduced ? _tuning.measuredCloseSpring : _tuning.closeSpring;

  Offset _shift = Offset.zero;
  late final MotionValue<double> _radius;
  late final GlassPressMotion _press = own(
    GlassPressMotion(
      size: _source.shape.size,
      law: FlexLaw(stretches: false, activationDelay: _tuning.pressDelay),
    ),
  );
  late final MenuFlex _flex = _flexOf(() => menuRect);
  late final MotionValue<double> _rootHeight;
  late final MotionValue<double> _cardContainer;
  bool _cardContainerActive = false;

  late MenuLayout _root;
  bool _reversed = false;
  late final _CardStack _stack = _CardStack(this);
  Ramp _cardFade = const Ramp(from: 1);
  double _resizeTo = 0;
  bool _resizeGrows = false;

  static const _resizeSlot = #resize;
  static const _cardSlot = #card;
  static const _radiusSlot = #radius;
  static const _containerSlot = #container;
  static const _closeKickSlot = #closeKick;
  static const _closeSlot = #close;

  late final _KickLoop _kicks;
  late final FusionTurns _fusions = FusionTurns(_tuning);
  final MenuFusion _fusion = MenuFusion();

  _Phase _phase = _Phase.idle;
  double _sourceScale = 1;
  double _left = 0;
  double _anchor = 0;
  bool _down = true;
  double _radiusFrom = 0;
  double _closeRadius = 0;
  double _closeProgress = 1;
  double _closeStart = 0;
  double _closeSource = 1;
  double _closeLive = 1;
  Ramp _contentFade = const Ramp();
  bool _openPending = false;
  bool _returned = false;
  ({double t, Offset position})? _earlyRelease;
  _Pointer? _pointer;
  int? _highlighted;
  int _highlightCard = 0;
  late final TouchGlowMotion _touchGlow = own(_tuning.touchGlow());

  late final MotionValue<double> _dim = own(
    MotionValue<double>(0, converter: MotionConverter.opacity),
  );

  // How far the finger on a context menu's preview pulls it.
  late final MotionValue<Offset> _pull = own(
    MotionValue<Offset>(Offset.zero),
  );

  /// How far the page under the menu is dimmed, 0 clear to 1 fully dimmed;
  /// 0 without a [MenuTuning.dim].
  double get dim => _dim.valueAt(now).clamp(0.0, 1.0);

  /// How present the menu's glass is, 0 gone to 1 there: whole for a menu
  /// that grows out of its button, [progress] while the menu [fadesInPlace],
  /// and the progress cubed for a context menu, whose glass has nothing to
  /// melt into over the held view.
  double get glassOpacity {
    if (fadesInPlace) return progress.clamp(0.0, 1.0);
    return drawsSource ? 1 : _clearing(progress);
  }

  static double _clearing(double p) {
    final shown = p.clamp(0.0, 1.0);
    return shown * shown * shown;
  }

  /// Lays out the card opened by a submenu target; no card opens while
  /// it is null or returns null.
  MenuLayout? Function(MenuTarget target)? submenuLayout;

  /// Whether choosing a target closes the menu: null leaves it to the
  /// target ([MenuTarget.keepsOpen]), true always closes, false
  /// never does (SwiftUI's `menuActionDismissBehavior`).
  bool? dismissOnSelect;

  /// How far the root list is scrolled, in points.
  ///
  /// Only content taller than the menu scrolls; the host keeps this in
  /// step with its scroll view so touches find the rows under them.
  double get scrollOffset => _scrollOffset;
  set scrollOffset(double value) {
    _scrollOffset = value;
    _frameMemo = null;
  }

  double _scrollOffset = 0;

  MenuFlex _flexOf(Rect Function() frame) => own(
    MenuFlex(
      _tuning,
      frame: frame,
      side: () => _side,
      active: () => _phase == _Phase.opening,
    ),
  );

  double get _side => _down ? 1.0 : -1.0;

  double? _prefetchedFrom;

  /// Where a context menu stands, or null for a menu that grows out of its
  /// button.
  MenuAttachment? get attachment => _attachment;

  /// How far a context menu moved its preview to fit the menu inside the
  /// safe area; zero for a menu without an [attachment].
  Offset get previewShift => _shift;

  /// How far a finger pulls a context menu's preview off its place: the one
  /// that holds the menu open, or one that landed on the open preview.
  ///
  /// The preview follows it across and away from the menu on a rubber band
  /// ([MenuTuning.previewBand]), never toward the menu, and springs back when
  /// the finger lifts. A closing menu takes the pull down with its [progress].
  Offset get previewPull => _pull.valueAt(now) * progress.clamp(0.0, 1.0);

  /// Whether [position] is on the open preview of a context menu, where a
  /// finger pulls it ([previewPull]).
  bool onPreview(Offset position) =>
      _phase == _Phase.opening &&
      _attachment != null &&
      _holdArea.shift(previewPull).contains(position);

  /// Whether the menu draws a source shape it grows out of: the button
  /// shape, which a context menu has none of.
  bool get drawsSource => _attachment == null;

  /// Whether the menu stands at its frame and fades there, as under
  /// Reduce Motion: [menuBlob] at the menu's frame and [buttonBlob] at the
  /// source's, the menu's glass and content as present as [progress] and
  /// the source as [buttonLookOpacity], drawn on glass of its own rather
  /// than in [rootBody]. It holds until the next open, so a menu that has
  /// faded out stays so while its presentation waits for the rest of its
  /// parts to settle.
  bool get fadesInPlace => _fading;

  /// A menu hides its source while it shows, and draws it; a context menu
  /// under Reduce Motion leaves the held view in place under its preview,
  /// as iOS 27.2 does, and one at a point holds nothing.
  @override
  bool get hidesSource =>
      !(_reduced && _attachment != null) && !_source.shape.isEmpty;

  /// The content of the root list, in the order it shows.
  MenuLayout get layout => _root;

  /// The height of the menu's visible root list.
  double get visibleRootHeight => _rootHeight.valueAt(now);

  MenuLayout _build({required bool reversed}) {
    final builder = _layoutFor;
    if (builder != null) {
      final layout = builder(reversed: reversed);
      assert(
        layout.width == _metrics.width,
        'The content of a menu is laid out with the metrics of its motion.',
      );
      return layout;
    }
    return MenuLayout.uniform(
      _itemCount,
      width: _metrics.width,
      rowHeight: _metrics.rowHeight,
      inset: _metrics.topInset,
      reversed: reversed,
    );
  }

  double get _cap => math.max(
    _metrics.rowHeight + 2 * _metrics.topInset,
    math.min(
      _metrics.maxHeight,
      _bounds.height - _padding.top - _padding.bottom,
    ),
  );

  double _visibleRoot(MenuLayout layout) => math.min(layout.height, _cap);

  /// What the menu grows out of.
  MenuSource get source => _source;

  /// Updates the geometry, and the [metrics] when given; ignored while the
  /// menu is shown, where [sourceMoved] carries the source along.
  void relayout({
    required MenuSource source,
    required Size bounds,
    EdgeInsets padding = EdgeInsets.zero,
    GlassMenuMetrics? metrics,
    MenuAttachment? attachment,
  }) {
    if (_phase != _Phase.idle) return;
    if (metrics != null) _metrics = metrics;
    _attachment = attachment;
    _source = source;
    _sourceAt = null;
    _bounds = bounds;
    _padding = padding;
    _press.size = source.shape.size;
    _root = _build(reversed: _reversed);
    _rootHeight.snap(now, _visibleRoot(_root));
    _place(_press.scaleAt(now));
  }

  /// Where the overlay the menu is laid out in stands on the screen: the
  /// source is told in the screen's coordinates.
  Offset origin = Offset.zero;

  // Where what shows the source stood, in the overlay's coordinates, when
  // the menu last took the source: null until it is told after a layout.
  Rect? _sourceAt;

  /// What shows the source is at [geometry] at time [t]: while the menu is
  /// shown, it carries [source] along as that moves and scales from where
  /// it stood when the menu took the source, so that the button shape closes
  /// into the control where it stands now, as into a pop-up button whose
  /// title took the chosen item, while the menu stays where it was placed.
  /// One gone keeps its last place.
  ///
  /// Ignored while idle, where [relayout] places the menu.
  @override
  void sourceMoved(double t, SourceGeometry? geometry) {
    if (geometry == null) return;
    final at = geometry.rect.shift(-origin);
    final from = _sourceAt;
    _sourceAt = at;
    if (from == null || from == at || _phase == _Phase.idle) return;
    advance(t);
    _source = _source.carried(from, at);
    _press.size = _source.shape.size;
    _prefetchedFrom = null;
    _frameMemo = null;
    changed();
  }

  /// Lays the content out again at time [t], as after a change of the
  /// entries while the menu is open.
  ///
  /// With [animate] the menu grows on [MenuTuning.growSpring] or
  /// shrinks on [MenuTuning.shrinkSpring] after their delays, the
  /// way an open UIKit menu takes `updateVisibleMenu`; otherwise the new
  /// height applies at once. A change in the same direction while a
  /// resize waits for its delay joins it: the resize takes the latest
  /// height, so content that changes every frame still resizes the menu.
  /// Open cards are laid out again from the targets that opened them; a
  /// card whose target is gone closes.
  void updateLayout(double t, {bool animate = true}) {
    _take(t);
    _root = _build(reversed: _reversed);
    if (_stack.relayout() != null) _setHighlight(null, 0);
    _frameMemo = null;
    if (_highlighted != null) {
      final targets = _stack.layoutOf(_highlightCard).targets;
      if (_highlighted! >= targets.length) _setHighlight(null, 0);
    }
    final height = _visibleRoot(_root);
    if (_phase == _Phase.idle || !animate) {
      unschedule(_resizeSlot);
      _rootHeight.snap(t, height);
      _frameMemo = null;
      if (_phase == _Phase.idle) _place(_press.scaleAt(t));
      return;
    }
    final unchanged = (height - _rootHeight.target).abs() < 1e-6;
    final grow = height > _rootHeight.target;
    if (isScheduled(_resizeSlot)) {
      if (unchanged) {
        unschedule(_resizeSlot);
        return;
      }
      if (grow == _resizeGrows) {
        _resizeTo = height;
        return;
      }
    }
    if (unchanged) return;
    _resizeTo = height;
    _resizeGrows = grow;
    at(
      t + (grow ? _tuning.growDelay : _tuning.shrinkDelay),
      (double s) => _rootHeight.retarget(
        s,
        _resizeTo,
        spring: grow ? _tuning.growSpring : _tuning.shrinkSpring,
      ),
      slot: _resizeSlot,
    );
  }

  /// The progress of the morph at the time the motion was last advanced
  /// to: 0 is the button, 1 the menu.
  ///
  /// The opening spring overshoots, so the value briefly exceeds 1, and
  /// the closing one briefly dips below 0.
  double get progress => _progress.valueAt(now);

  /// Whether the menu is on screen, opening, open or closing.
  bool get isPresented => _phase != _Phase.idle;

  /// Whether the menu is opening or open.
  bool get isOpen => _phase == _Phase.opening;

  /// Whether the menu is closing.
  bool get isClosing => _phase == _Phase.closing;

  /// Whether the menu is about to close: a row was chosen or a tap fell
  /// outside, and it still stands for the moment before its close starts.
  bool get isAboutToClose => isOpen && isScheduled(_closeSlot);

  /// Whether closing cards use the carrier's matched glass copy: from the
  /// close's kick on, the card's own glass leaves and its rows and the
  /// matched copy shrink with the carrier.
  bool get cardGlassTransferred =>
      !_fading &&
      isClosing &&
      _stack.isNotEmpty &&
      now >= _closeStart + _tuning.closeKickDelay;

  /// Visibility of the matched card material during a whole-stack close: it
  /// follows the carrier spring, a context menu's as its [glassOpacity]
  /// follows the progress.
  ///
  /// A menu that [fadesInPlace] fades its cards' glass with its own.
  double get cardMaterialOpacity {
    if (fadesInPlace) return glassOpacity;
    if (!cardGlassTransferred) return 1;
    final carried = _cardContainer.valueAt(now);
    return drawsSource ? carried.clamp(0.0, 1.0) : _clearing(carried);
  }

  /// Whether a tap's release has scheduled the opening and the menu is
  /// not on its way yet.
  ///
  /// A touch that lands anywhere in this window belongs to the menu, as
  /// on iOS: the menu follows it from its opening, and a release that came
  /// before then counts at the opening ([releaseBeforeOpen]).
  bool get isOpenPending => _openPending;

  /// Whether the menu is not shown yet but a touch may open it: a finger
  /// held on the button, or a tap's opening pending.
  bool get isArming =>
      _phase == _Phase.idle &&
      (_openPending || (_pointer?.fromButton ?? false));

  /// The frame of the open menu at the time the motion was last advanced
  /// to; its height follows resizes and submenu cards.
  Rect get menuRect => _frame.rect;

  _MenuFrame? _frameMemo;

  // The frame at [now], made once and kept until a write drops it.
  _MenuFrame get _frame {
    if (_resting) return _MenuFrame(this, now);
    final memo = _frameMemo;
    if (memo != null && memo.time == now) return memo;
    return _frameMemo = _MenuFrame(this, now);
  }

  /// Declares the parts at rest from [t] as [Motion.restFrom] does; a
  /// part at rest answers its target from then on, so no frame is kept
  /// while they come to rest or after.
  @override
  void restFrom(double t) {
    _resting = true;
    try {
      super.restFrom(t);
    } finally {
      _resting = false;
      _frameMemo = null;
    }
  }

  // Parts come to rest one after another while the flex reads the frame.
  bool _resting = false;

  /// Runs every reaction of the law with the frame dropped before and
  /// after it: a reaction writes, and the reactions of the law's parts at
  /// the same time read what it wrote.
  @override
  VoidCallback at(double t, void Function(double t) action, {Object? slot}) =>
      super.at(t, (double s) {
        _frameMemo = null;
        action(s);
        _frameMemo = null;
      }, slot: slot);

  /// The swing at which a card's progress and the card container rest.
  /// NEAR: a card lands by up to 0.001 of its travel (0.25 pt on a 250 pt
  /// menu), looser than [MotionRest.length]; resting at 0.1 pt costs about
  /// five more frames of captured glass.
  static const double _cardRest = 1e-3;

  /// The visible rest ([MotionRest], NEAR) of the progresses that grow the
  /// menu, its corners and its cards out of the button: a swing below it
  /// moves no edge of the open menu by [MotionRest.length] and changes no
  /// fade by [MotionRest.opacity].
  double get _progressRest => math.min(
    MotionRest.opacity,
    MotionRest.scale(math.max(menuWidth, _rootHeight.target)),
  );

  Rect _frameAt(double t) {
    final h = _rootHeight.valueAt(t) + _stack.extra(t);
    var top = _down ? _anchor : _anchor - h;
    final maxBottom = _bounds.height - _padding.bottom;
    top = math.max(_padding.top, math.min(top, maxBottom - h));
    return Rect.fromLTWH(_left, top, menuWidth, h);
  }

  MotionValue<double> _ownCardProgress(Spring spring) => own(
    MotionValue<double>(0, spring: spring, restDistance: () => _cardRest),
  );

  void _disownCard(_Card card) {
    disown(card.progress);
    disown(card.flex);
    _frameMemo = null;
  }

  double _cardFadeProgress(double t) => _phase == _Phase.idle
      ? 1
      : _progress.valueAt(_fading ? t : t + _tuning.fadeLead);

  /// The cards of the menu, the root list first.
  List<MenuCard> get cards => _frame.cards;

  /// The scale of the button's press growth.
  double get pressScale => _press.scaleAt(now);

  /// The highlighted target of [highlightedCard] - under the finger, or
  /// the chosen one while the menu closes.
  int? get highlighted => _highlighted;

  /// Whether the held button's finger is sliding through the menu.
  bool get isSliding => _pointer?.openedByHold ?? false;

  /// The card [highlighted] belongs to, 0 for the root list.
  int get highlightedCard => _highlightCard;

  /// The glow under a finger on the menu, centered in the motion's
  /// coordinates, or null while it does not show.
  GlassTouchGlow? get touchGlow => _touchGlow.glow;

  /// [touchGlow] on the root list: while a card is on top, the finger lights
  /// the card.
  GlassTouchGlow? get rootGlow => topCard == 0 ? touchGlow : null;

  /// [touchGlow] on card [index], in the card's own coordinates, while it is
  /// the top card.
  GlassTouchGlow? cardGlow(int index) {
    final glow = touchGlow;
    if (glow == null || index == 0 || index != topCard) return null;
    return GlassTouchGlow(
      wash: glow.wash,
      center:
          _unflexed(glow.center) -
          _stack.frame(_stack.all[index - 1], menuRect).topLeft,
      sigma: glow.sigma,
      spot: glow.spot,
    );
  }

  /// The flex of card [index] under a finger: the shift of its center and the
  /// growth of its width and height.
  ///
  /// Its content rides it 1:1.
  MenuFlexShape cardFlex(int index) => _stack.flex(index, menuRect, now);

  final List<MenuEvent> _events = [];

  void _emit(MenuEvent event) => _events.add(event);

  /// The events raised since the last call, oldest first.
  List<MenuEvent> drainEvents() {
    if (_events.isEmpty) return const [];
    final drained = List<MenuEvent>.of(_events);
    _events.clear();
    return drained;
  }

  /// The opacity of the menu content.
  double get contentOpacity => _contentOpacityAt(now);

  /// The blur radius of the menu content, in logical pixels on screen;
  /// none while the menu [fadesInPlace]. A context menu's shrinks with its
  /// content.
  double get contentBlur => fadesInPlace
      ? 0
      : math.max(
          0,
          _tuning.contentBlur *
                  (1 - progress) *
                  (_fillsShape ? contentScale : 1) +
              _tuning.contentKickBlur * _relativeKick,
        );

  /// The scale of the menu content relative to its final size.
  ///
  /// Closing cards use their measured container; a context menu's content
  /// covers the menu's shape; other content follows the shape's scale plus its
  /// kick.
  ///
  /// The content is placed by [contentRect] at this scale, times
  /// [contentStretch] along each axis. Root rows clip to [menuBlob];
  /// each submenu clips its rows independently.
  double get contentScale {
    if (!_cardContainerActive) return _contentScale(_frame.unflexedBlob);
    final end = (_tuning.cardContainerEndWidth / menuWidth).clamp(
      0.0,
      1.0,
    );
    return end + (1 - end) * _cardContainer.valueAt(now);
  }

  /// The frame of the menu content at [contentScale].
  ///
  /// Closing cards contract about the button's center; other content rides
  /// [menuBlob], a context menu's from the shape's top left corner.
  ///
  /// A menu taller than it is wide keeps its first row on the shape's top
  /// edge, like a list scrolled to its start, and grows below it; a menu
  /// as wide as it is tall or wider is centered on the shape.
  ///
  /// While a finger flexes the open menu, the frame is stretched with the
  /// shape by [contentStretch].
  Rect get contentRect {
    final rect = _contentRectUnflexed;
    final stretch = _stretch;
    if (stretch == null) return rect;
    return stretchRect(rect, stretch);
  }

  /// The opacity of the button's look inside the button shape; of the
  /// source, glass and look, while the menu [fadesInPlace].
  double get buttonLookOpacity {
    if (fadesInPlace) return 1 - progress.clamp(0.0, 1.0);
    return 1 -
        Ramp.fraction(
          _leadingProgress,
          _tuning.lookFadeStart,
          _tuning.lookFadeEnd,
        );
  }

  /// The blur radius of the button's look.
  double get buttonLookBlur =>
      fadesInPlace ? 0 : _tuning.crossfadeBlur * progress.clamp(0.0, 1.0);

  /// The horizontal stretch of the button's look relative to the button
  /// shape's scale.
  double get buttonLookStretch =>
      fadesInPlace ? 1 : 1 + _tuning.lookStretch * progress.clamp(0.0, 1.0);

  double get _relativeKick {
    final height = menuRect.height;
    return height > 0 && !_fading ? menuKick / height : 0;
  }

  /// The end a fade that closes from progress [p] lands at: [end], or
  /// nothing left when [p] is already within a twentieth of it.
  static double _closeEnd(double p, double end) => p > end + 0.05 ? end : 0;

  /// The fusion radius: the standard deviation, in pixels, of the
  /// Gaussian blur UIKit applies to the distance field of [menuBlob] and
  /// [buttonBlob] to fuse them into one silhouette; 0 when they are
  /// drawn as their plain union.
  ///
  /// Every open and every close starts its own envelope
  /// ([MenuTuning.fusionEnvelope]); the radius is the largest of the
  /// envelopes still running, limited to
  /// [MenuTuning.fusionRadius], so a reversal never makes it jump.
  double get fusionRadius => _fusions.radiusAt(now);

  /// The silhouette of [rootBlob] and [buttonBlob] fused at [fusionRadius]
  /// ([MenuFusion.silhouette]), in the motion's coordinates.
  ///
  /// Below 1 pixel it is the exact plain union of the two; null only while
  /// idle. Its field is computed when a renderer first reads it.
  GlassOutline? get silhouette {
    if (_phase == _Phase.idle) return null;
    if (!drawsSource) return unionOutline([rootBlob.rrect]);
    return _fusion.silhouette(rootBlob.rrect, buttonBlob.rrect, fusionRadius);
  }

  /// Whether the menu and its source draw as one [silhouette] this frame:
  /// [fusionRadius] blurs them enough to move an edge.
  bool get fused => fusionRadius >= MenuFusion.minimumRadius;

  /// The glass body of the root menu this frame, in the motion's
  /// coordinates: the [silhouette] while [fused]; else the rounded rect
  /// `shape` of [rootBlob] alone (a null `outline`) when no source is
  /// drawn, the menu covers it or the two fade in place
  /// ([fadesInPlace]); else the plain union of the menu and [buttonBlob]
  /// as the `outline`.
  MenuBody get rootBody {
    final root = rootBlob.rrect;
    if (fused) return MenuBody(shape: root, outline: silhouette);
    final source = drawsSource && !fadesInPlace ? buttonBlob.rrect : null;
    if (source == null || encloses(root, source)) {
      return MenuBody(shape: root);
    }
    return MenuBody(shape: root, outline: unionOutline([root, source]));
  }

  /// The vertical kick of the menu shape, positive toward the side the
  /// menu opens to.
  double get menuKick => _kicks.menu.value;

  /// The vertical kick of the button shape, positive toward the side the
  /// menu opens to.
  double get buttonKick => _kicks.button.value;

  /// The menu shape: grows out of the button into the menu; stands at the
  /// menu's frame while it [fadesInPlace].
  MenuBlob get menuBlob => _frame.menuBlob;

  /// The menu shape without the flex (`from`) and with it (`to`), or null
  /// while nothing flexes it. The content and the hit testing follow the
  /// one affine map that takes `from` onto `to`.
  MenuStretch? get _stretch => _frame.stretch;

  /// How much the flex of the open menu stretches its content along each axis
  /// on top of [contentScale]: the content fills the flexed [menuBlob] as it
  /// fills the shape without the flex, the one stretch, about the same anchor
  /// and with the same shift as the shape's, so rows, icons, the highlight,
  /// headers and submenu cards ride the shape 1:1 while a finger stretches and
  /// pulses it.
  ///
  /// (1, 1) while nothing flexes the menu.
  ///
  /// The flex keeps the shape a rectangle, so the map is exact for its
  /// frame; the corners keep their radius while the content in them
  /// stretches by at most a few percent (NEAR).
  Offset get contentStretch => stretchScale(_stretch);

  /// The top submenu card without the flex (`from`) and with it (`to`), or
  /// null while no card is on top or nothing flexes it.
  MenuStretch? get _cardStretch => _frame.cardStretch;

  /// The root list's glass shape, scaled about its top center by
  /// [MenuTuning.parentScale] per open card, independently of the vessel
  /// that holds the whole stack; [menuBlob] while no card is open.
  MenuBlob get rootBlob => _frame.rootBlob;

  /// The button shape: shrinks into the menu; stands at the source's
  /// frame while the menu [fadesInPlace].
  MenuBlob get buttonBlob => _buttonBlobOf(_frame);

  /// Whether something besides the parts keeps the motion awake: a close
  /// under way, or the fusion of the open menu still turning.
  ///
  /// A finger resting on the menu or its button does not keep it awake once
  /// the glow under it has faded in: its next move or release wakes it.
  @override
  bool get holds => switch (_phase) {
    _Phase.closing => true,
    _Phase.opening => !_fusionAtRest(now),
    _Phase.idle => false,
  };

  /// The motion time of the next pending event while a finger rests and
  /// nothing else moves, or null otherwise.
  ///
  /// Until that time every frame shows the same picture, so the clock
  /// driving the motion may doze until then instead of advancing it. The
  /// reactions to a release come due within a few frames, which keep
  /// coming, so a test's `pumpAndSettle` still sees them through.
  @override
  double? get wakeTime => _pointer != null ? super.wakeTime : null;

  /// The target at [position] on the top card, or null.
  ///
  /// [position] is where the target shows: the hit testing follows the
  /// content through the flex ([contentStretch]).
  int? rowAt(Offset position) => _hitAt(position).target;

  /// Where target [index] of the top card shows, through the root list's scroll
  /// and the flex: the box a finger at any point of it hits ([rowAt]), for the
  /// keyboard focus, the mouse and accessibility.
  ///
  /// Null while the menu is not open or the top card has no such target.
  Rect? targetRect(int index) {
    if (_phase != _Phase.opening) return null;
    final top = topCard;
    final targets = _stack.layoutOf(top).targets;
    if (index < 0 || index >= targets.length) return null;
    final frame = menuRect;
    final origin = top == 0
        ? frame.topLeft - Offset(0, scrollOffset)
        : frame.topLeft + cards[top].rect.topLeft;
    final rect = targets[index].rect.shift(origin);
    return Rect.fromPoints(_flexed(rect.topLeft), _flexed(rect.bottomRight));
  }

  /// Where [position], where it shows through the flex, lies on the open
  /// menu, or null while the menu is not open.
  MenuArea? areaAt(Offset position) {
    if (_phase != _Phase.opening) return null;
    if (_onWidgetRow(position)) return MenuArea.widgetRow;
    if (_hitAt(position).beside) return MenuArea.beside;
    return _onMenu(position) ? MenuArea.list : MenuArea.off;
  }

  ({int? target, bool beside}) _hitAt(Offset shown) {
    final position = _unflexed(shown);
    if (_phase == _Phase.idle) return (target: null, beside: false);
    final frame = menuRect;
    if (!frame.contains(position)) return (target: null, beside: false);
    final local = position - frame.topLeft;
    final top = topCard;
    if (top > 0) {
      final card = cards[top];
      if (!card.rect.contains(local)) return (target: null, beside: true);
      return (
        target: card.layout.targetAt(local - card.rect.topLeft),
        beside: false,
      );
    }
    return (
      target: _root.targetAt(local + Offset(0, scrollOffset)),
      beside: false,
    );
  }

  /// Opens the menu at time [t].
  ///
  /// [sourceScale] is the button's scale at that moment, which sizes the
  /// frame the menu aligns to; it defaults to the current press scale.
  @override
  void open(double t, {double? sourceScale}) {
    _take(t);
    _open(t, sourceScale: sourceScale);
  }

  /// Where the menu stands: shown once its open has come to rest, leaving
  /// from its close until the source's shape is back
  /// ([MenuTuning.sourceReturnTolerance]), or, for a menu without a source
  /// shape, until nothing of it moves.
  @override
  PresenceStatus get presence => switch (_phase) {
    _Phase.opening => PresenceStatus.of(
      shown: true,
      settled: _progress.restsAt(now),
    ),
    _Phase.closing => PresenceStatus.leaving,
    _Phase.idle => PresenceStatus.of(
      shown: false,
      settled: _returned || isSettled,
    ),
  };

  /// Closes the menu at time [t]; a menu already on its way out keeps
  /// going.
  @override
  bool leave(double t) {
    if (_phase == _Phase.opening) close(t);
    return presence != PresenceStatus.hidden;
  }

  /// Closes the menu at time [t].
  void close(double t) {
    changed();
    _openPending = false;
    unscheduleAll();
    _press.unscheduleAll();
    _flex.unscheduleAll();
    for (final card in _stack.all) {
      card.flex.unscheduleAll();
    }
    _pointer = null;
    advance(t);
    _close(t);
  }

  /// Chooses target [index] of the top card at time [t] as a release on
  /// it would.
  void select(double t, int index) {
    _take(t);
    if (_phase != _Phase.opening) return;
    final card = topCard;
    if (index < 0 || index >= _stack.layoutOf(card).targets.length) return;
    _select(t, card, index);
  }

  /// Highlights target [index] of the top card at time [t], as a finger
  /// or the keyboard would; null clears the highlight.
  void highlight(double t, int? index) {
    _take(t);
    if (_phase != _Phase.opening) return;
    _setHighlight(index, topCard);
  }

  /// Sends the top submenu card back into its row at time [t]; returns
  /// whether there was one.
  bool back(double t) {
    _take(t);
    if (_phase != _Phase.opening || topCard == 0) return false;
    _back(t);
    return true;
  }

  /// Opens the card of submenu target [index] of the top card at time [t],
  /// as a finger resting on its row does.
  void openCard(double t, int index) {
    _take(t);
    if (_phase != _Phase.opening) return;
    _openCard(t, topCard, index);
  }

  /// Opens the menu at time [t] under the finger that has held its source and
  /// rests at [position]: the one the motion follows from its touch on the
  /// source, or, when it follows none (a context menu's view, which it does not
  /// press), a new one.
  ///
  /// The finger then slides onto a row and chooses it on release, and a release
  /// before it left the source keeps the menu open. Under a context menu it
  /// pulls the preview wherever it goes ([previewPull]) and leaves the menu
  /// still.
  void holdOpen(double t, Offset position) {
    _take(t);
    if (_phase == _Phase.opening) return;
    final pointer = _pointer ??= _sourcePointer(position);
    if (!pointer.fromButton) return;
    pointer.position = position;
    pointer.openedByHold = true;
    _open(t);
  }

  /// A finger touched down at [position].
  void pointerDown(double t, Offset position) {
    _take(t);
    if (_pointer != null) return;
    if (areaAt(position) case final area?) {
      final pointer = _pointer = _Pointer(
        fromButton: false,
        position: position,
        touchesTopList: area == MenuArea.list,
        pullsPreview: area == MenuArea.off && onPreview(position),
      );
      if (!pointer.touchesTopList) return;
      _touchGlow.pointerDown(t, position);
      final flex = pointer.flex = _topFlex;
      flex.down(t, position);
      return;
    }
    if (_openPending) {
      _pointer = _Pointer(
        fromButton: false,
        position: position,
      );
      return;
    }
    if (!_tuning.reach.hitRect(_source.body).contains(position)) return;
    _pointer = _sourcePointer(position);
    _press.pointerDown(t, position - _source.shape.topLeft);
  }

  // A finger on the held view of a context menu rests beside the list, not on
  // it: it pulls the preview and leaves the menu alone.
  _Pointer _sourcePointer(Offset position) => _Pointer(
    fromButton: true,
    position: position,
    touchesTopList: drawsSource,
    pullsPreview: !drawsSource,
  );

  /// The finger moved to [position].
  void pointerMove(double t, Offset position) {
    _take(t);
    final pointer = _pointer;
    if (pointer == null) return;
    final previous = pointer.position;
    pointer.position = position;
    if (pointer.fromButton && !_holdArea.contains(position)) {
      pointer.leftButton = true;
    }
    if (_phase != _Phase.opening) return;
    if (pointer.pullTo(position) case final travel?) {
      _pull.retarget(
        t,
        MenuTuning.previewPull(travel, side: _side),
        spring: MenuTuning.previewFollowSpring,
      );
    }
    if (!pointer.touchesTopList) return;
    // A finger that held the menu open lights it once it moves (device:
    // none under a still hold).
    if (_touchGlow.isDown) {
      _touchGlow.pointerMove(t, position);
    } else {
      _touchGlow.pointerDown(t, position);
    }
    final flex = pointer.flex ??= _topFlex;
    if (!flex.isTouched) flex.down(t, previous);
    flex.move(t, position);
    _frameMemo = null;
  }

  /// The finger lifted.
  void pointerUp(double t) {
    _take(t);
    final pointer = _pointer;
    _pointer = null;
    if (pointer == null) return;
    _relax(t);
    if (pointer.fromButton) _press.release(t);
  }

  /// Closes the menu as a finger lifted off it at time [t] does: after
  /// [MenuTuning.dismissDelay].
  void closeAfterRelease(double t) {
    _take(t);
    _closeAt(t + _tuning.dismissDelay);
  }

  /// Sends the top submenu card back into its row as a finger lifted on
  /// the list beside it at time [t] does: after [MenuTuning.backDelay].
  void backAfterRelease(double t) {
    _take(t);
    at(t + _tuning.backDelay, _back);
  }

  /// Keeps the release, at time [t] and [position], of a touch made while
  /// the menu waits to open ([isOpenPending]) for the opening, where it
  /// counts as on iOS: on an action row it chooses that row
  /// [MenuTuning.actionDelay] after the opening, and closes the menu
  /// [MenuTuning.earlyCloseDelay] after it; off the menu it only closes it.
  void releaseBeforeOpen(double t, Offset position) {
    _take(t);
    if (_openPending) _earlyRelease = (t: t, position: position);
  }

  /// Opens the menu as a tap released on the source at [t] does: after
  /// [MenuTuning.tapOpenDelay], and [MenuTuning.barItemTapLag] more from a bar
  /// item.
  ///
  /// For a host whose source's tap opens the menu, which the source's own
  /// control decides.
  void openAfterTap(double t) {
    _take(t);
    if (_phase == _Phase.opening || _openPending) return;
    _openPending = true;
    at(t + _tapOpenDelay, _open);
  }

  /// The touch was cancelled.
  void pointerCancel(double t) {
    _take(t);
    final pointer = _pointer;
    _pointer = null;
    if (pointer == null) return;
    _relax(t);
    if (_phase == _Phase.opening) _setHighlight(null, _highlightCard);
    if (pointer.fromButton) _press.release(t);
  }

  // A command advances to its time and tells the selections it may have
  // changed what they read, the flags of the layout and the highlight
  // included.
  void _take(double t) {
    advance(t);
    _frameMemo = null;
    changed();
  }

  @override
  void didAdvance(double t) {
    _frameMemo = null;
    _stack.dropGone(t);
    // A menu opened again on its way out carries its cards until they are
    // back in their rows; then it is a menu of its root list again.
    if (_phase == _Phase.opening &&
        _cardContainerActive &&
        _stack.isEmpty &&
        _cardContainer.restsAt(t)) {
      _cardContainerActive = false;
    }
    final returned = _phase == _Phase.closing && _sourceReturned(t);
    if (returned) {
      _returned = true;
      _fusions.clear();
      _fusion.settle();
      _progress.snap(t, 0);
    }
    if (returned ||
        (_phase == _Phase.closing &&
            _progress.restsAt(t) &&
            _kicks.isAtRest &&
            _fusionAtRest(t))) {
      _phase = _Phase.idle;
      _setHighlight(null, 0);
      _stack.drop(0);
      _cardContainerActive = false;
      scrollOffset = 0;
      _kicks.rest();
      _pull.snap(t, Offset.zero);
    }
    _frameMemo = null;
    if (_phase != _Phase.idle && drawsSource && !_fading) {
      _prefetchSilhouette();
    }
  }

  /// The final frame of a menu of [size] opened from a button whose frame
  /// at its current scale is [button], inside [bounds] minus [padding].
  ///
  /// The menu opens downward with its top on the button's top when the
  /// button's center is in the upper half of the safe area, and upward with its
  /// bottom on the button's bottom otherwise. It is centered on the button
  /// when that keeps [edgeMargin] from the safe area's sides, and aligns
  /// with the button's nearer edge otherwise; the result is then clamped
  /// into the safe area.
  static MenuPlacement place({
    required Rect button,
    required Size size,
    required Size bounds,
    EdgeInsets padding = EdgeInsets.zero,
    double edgeMargin = MenuTuning.defaultEdgeMargin,
  }) {
    final down =
        button.center.dy <= (padding.top + bounds.height - padding.bottom) / 2;
    final minLeft = padding.left;
    final maxRight = bounds.width - padding.right;
    var left = button.center.dx - size.width / 2;
    if (left < minLeft + edgeMargin ||
        left + size.width > maxRight - edgeMargin) {
      left = button.center.dx < bounds.width / 2
          ? button.left
          : button.right - size.width;
    }
    left = math.max(minLeft, math.min(left, maxRight - size.width));
    var top = down ? button.top : button.bottom - size.height;
    final maxBottom = bounds.height - padding.bottom;
    top = math.max(padding.top, math.min(top, maxBottom - size.height));
    return MenuPlacement(
      rect: Rect.fromLTWH(left, top, size.width, size.height),
      down: down,
    );
  }

  /// The final frame of a context menu of [size] attached to
  /// [attachment] inside [bounds] minus [padding], whether it stands below
  /// the preview, and how far the preview moves with it.
  ///
  /// The menu stands [MenuAttachment.gap] below the preview when the
  /// preview, its accessory and the menu fit inside the safe area minus
  /// [MenuAttachment.margin] that way, above it when they fit that
  /// way, and below it otherwise, the preview and the menu then shifting
  /// together. If their whole column cannot fit, the preview stays inside
  /// the safe top and the menu overlaps it at the safe bottom. Across, the menu
  /// centers on the preview when that keeps [edgeMargin] from the safe
  /// area and aligns with the preview's nearer edge otherwise; a preview
  /// that leaves the safe area moves back into it.
  static MenuPlacement placeAttached({
    required MenuAttachment attachment,
    required Size size,
    required Size bounds,
    EdgeInsets padding = EdgeInsets.zero,
    double edgeMargin = MenuTuning.defaultEdgeMargin,
  }) {
    final preview = attachment.preview;
    final gap = attachment.gap;
    final margin = attachment.margin;
    final top = padding.top + margin;
    final bottom = bounds.height - padding.bottom - margin;
    final left = padding.left + margin;
    final right = bounds.width - padding.right - margin;
    final columnTop = preview.top - attachment.accessory;
    final below = preview.bottom + gap + size.height;
    final above = columnTop - gap - size.height;
    var down = true;
    var dy = 0.0;
    if (columnTop >= top && below <= bottom) {
      down = true;
    } else if (above >= top && preview.bottom <= bottom) {
      down = false;
    } else {
      dy = math.min(0, bottom - below);
      if (columnTop + dy < top) dy = top - columnTop;
    }
    var dx = 0.0;
    if (preview.right > right) dx = right - preview.right;
    if (preview.left + dx < left) dx = left - preview.left;
    final shifted = preview.shift(Offset(dx, dy));
    var x = shifted.center.dx - size.width / 2;
    final minLeft = padding.left + edgeMargin;
    final maxRight = bounds.width - padding.right - edgeMargin;
    if (x < minLeft || x + size.width > maxRight) {
      x = shifted.center.dx < bounds.width / 2
          ? shifted.left
          : shifted.right - size.width;
    }
    x = math.max(left, math.min(x, right - size.width));
    final y = down
        ? math.min(shifted.bottom + gap, bottom - size.height)
        : shifted.top - attachment.accessory - gap - size.height;
    return MenuPlacement(
      rect: Rect.fromLTWH(x, y, size.width, size.height),
      down: down,
      shift: Offset(dx, dy),
    );
  }

  void _open(double t, {double? sourceScale}) {
    _openPending = false;
    _returned = false;
    if (_phase == _Phase.opening) return;
    final fresh = _phase == _Phase.idle;
    final opacity = fresh ? 0.0 : _contentOpacityAt(t);
    if (fresh) {
      _reduced = traits.reduceMotion;
      _fading = _reduced && _tuning.reduced.open != null;
      _place(sourceScale ?? _press.scaleAt(t));
      _radiusFrom = _tuning.openingRadius;
    } else {
      _sourceScale = sourceScale ?? _sourceScaleAt(t);
      _radiusFrom = _closingRadius(_progress.valueAt(t));
      // A menu opened again on its way out opens on its root list: its
      // submenu cards go back into their rows.
      while (_stack.back(t) != null) {}
      _setHighlight(null, 0);
    }
    _phase = _Phase.opening;
    if (_tuning.dim case final dim?) {
      _dim.retarget(t, 1, spring: dim.openSpring, delay: dim.openDelay);
    }
    if (fresh) {
      _cardContainerActive = false;
      _cardContainer.snap(t, 1);
    } else if (_cardContainerActive) {
      _cardContainer.retarget(t, 1, spring: _openSpring);
    }
    final p = _cardFadeProgress(t);
    _cardFade = Ramp(from: fresh ? 1 : _cardFade.at(p), start: p);
    unschedule(_containerSlot);
    unschedule(_closeKickSlot);
    if (_fading) {
      _progress.retarget(
        t,
        1,
        spring: _tuning.reduced.open ?? _tuning.openSpring,
      );
      _radius.snap(t, 1);
      unschedule(_radiusSlot);
    } else {
      if (_tuning.morph.fuses && drawsSource) {
        _fusions.start(t, opening: true);
      }
      _kicks.open(t);
      _progress.retarget(t, 1, spring: _openSpring);
      _fadeIn(t, from: opacity, fresh: fresh);
      _radius.snap(t, 0);
      at(
        t + _tuning.radiusDelay,
        (double s) => _radius.retarget(s, 1, spring: _openSpring),
        slot: _radiusSlot,
      );
    }
    _frameMemo = null;
    _takeEarlyTouch(t);
  }

  void _closeAt(double t) {
    if (!isScheduled(_closeSlot)) at(t, _close, slot: _closeSlot);
  }

  void _close(double t) {
    if (_phase != _Phase.opening) return;
    final opacity = _contentOpacityAt(t);
    _closeRadius = _openingRadius(t);
    _closeProgress = _progress.valueAt(t);
    _closeStart = t;
    _closeSource = _sourceScale;
    _closeLive = _press.scaleAt(t);
    unschedule(_radiusSlot);
    unschedule(_resizeSlot);
    unschedule(_cardSlot);
    _phase = _Phase.closing;
    if (_tuning.dim case final dim?) {
      _dim.retarget(t, 0, spring: dim.closeSpring, delay: dim.closeDelay);
    }
    // Both ways out let the finger go only once the progress has left its rest:
    // the release advances the motion, which would find the close over.
    // A morph that has not run in full closes as it opened: the faded frame
    // stands at full size, where the morph would jump to it.
    if (_reduced && (_fading || _progress.valueAt(t) >= _openedProgress)) {
      _fading = true;
      final p = _cardFadeProgress(t);
      _cardFade = Ramp(from: _cardFade.at(p), to: 0, start: p, end: 0);
      _progress.retarget(t, 0, spring: _tuning.reduced.close);
      _relax(t);
      _frameMemo = null;
      return;
    }
    if (_tuning.morph.fuses && drawsSource) {
      _fusions.start(t, opening: false);
    }
    _kicks.close(t);
    final p = _cardFadeProgress(t);
    _cardFade = Ramp(
      from: _cardFade.at(p),
      to: 0,
      start: p,
      end: _closeEnd(p, _tuning.cardCloseFadeEnd),
    );
    _progress.retarget(t, 0, spring: _closeSpring);
    _relax(t);
    _fadeOut(t, from: opacity);
    if (_stack.isNotEmpty && !_cardContainerActive) {
      _cardContainerActive = true;
      _cardContainer.snap(t, 1);
    }
    if (_cardContainerActive) {
      at(
        t + _tuning.cardContainerDelay,
        (double s) =>
            _cardContainer.retarget(s, 0, spring: _tuning.cardContainerSpring),
        slot: _containerSlot,
      );
    }
    _frameMemo = null;
    if (!_tuning.morph.kicks) return;
    at(t + _tuning.closeKickDelay, _kicks.strike, slot: _closeKickSlot);
  }
}

/// Package-internal members of [MenuMotion].
@internal
extension MenuMotionInternal on MenuMotion {
  /// Creates the motion of a menu on [tuning]; the other parameters are
  /// those of [MenuMotion.new].
  static MenuMotion create({
    required MenuSource source,
    required Size bounds,
    required MenuTuning tuning,
    int itemCount = 0,
    MenuLayout Function({required bool reversed})? layout,
    EdgeInsets padding = EdgeInsets.zero,
    GlassMenuMetrics metrics = GlassMenuMetrics.standard,
    MenuAttachment? attachment,
    MotionClock? clock,
  }) => MenuMotion._(
    source: source,
    bounds: bounds,
    itemCount: itemCount,
    layout: layout,
    padding: padding,
    metrics: metrics,
    tuning: tuning,
    attachment: attachment,
    clock: clock,
  );

  /// Whether the menu opens below the button; otherwise it opens above it
  /// and its content is reversed.
  bool get opensDown => _down;

  /// What the flex's pulse channel ([MenuTuning.flexPulseSpring])
  /// last published: its value and its velocity per second of its own
  /// clock.
  ({double value, double velocity}) get flexPulse => _flex.pulse;

  /// [MenuMotion.menuRect] flexed by the finger on the menu, without the
  /// morph from the button: the frame the native menu's list takes.
  Rect get flexedMenuRect => flexedRect(menuRect, _frame.flex);

  /// How far, in points, a finger that touched off the open menu travels
  /// before the menu closes under it ([MenuTuning.outsideMoveClose]): the
  /// host recognizes it and calls [close].
  static double get outsideMoveClose => MenuTuning.outsideMoveClose;

  /// How far, in points, a finger on a context menu's preview travels before
  /// it pulls the preview ([MenuTuning.previewPullSlop]) and no longer taps it.
  static double get previewPullSlop => MenuTuning.previewPullSlop;

  /// Whether the finger that held the menu open has not left the source,
  /// or a context menu's preview, since: until it does, it chooses
  /// nothing.
  bool get holdsInPlace {
    final pointer = _pointer;
    return pointer != null && pointer.openedByHold && !pointer.leftButton;
  }

  /// The index in [cards] of the card that takes the highlight and the
  /// choice: the newest one that is not on its way back.
  int get topCard => _stack.top;

  /// The measured behavior this motion reproduces.
  MenuTuning get tuning => _tuning;
}
