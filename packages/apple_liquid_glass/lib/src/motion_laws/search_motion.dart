import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/bar_metrics.dart';
import 'package:apple_liquid_glass/src/motion_laws/glass_press_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/island_motion.dart'
    show GlassContainerTuning;
import 'package:apple_liquid_glass/src/motion_laws/liquid_morph_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/tab_bar_layout.dart';
import 'package:flutter/foundation.dart';
import 'package:meta/meta.dart';

/// The measured tuning and geometry of the iOS 27 search field: a
/// UISearchController placed in the bottom toolbar, and the tab bar's
/// search tab.
@internal
abstract final class SearchTuning() {
  /// The spring of the focus transition: the field widens, the toolbar's other
  /// items leave, the close button arrives.
  ///
  /// The search variant of the glass container: a duration of 0.25 and a
  /// bounce of 0.1 in SwiftUI's terms, critically damped at the same response
  /// under Reduce Motion, as every container variant.
  ///
  /// Measured (islands passport, "Timing").
  static const transitionSpring = GlassContainerTuning.search;

  /// The time from a focus change to the start of the transition; a focus
  /// that brings up the keyboard waits for it instead (see
  /// [SearchMotion.keyboardLag]).
  ///
  /// Fitted to an iPhone 16 Pro and the simulator (search passport, "Spec -
  /// bottom search toolbar").
  static const double transitionDelay = 0.067;

  /// The longest a focus waits for the keyboard before its transition
  /// starts anyway: this package's guard, not UIKit's (UIKit starts the
  /// transition when the keyboard or the active search items change, and
  /// has no timeout).
  static const double keyboardWaitLimit = 0.3;

  /// The space between the screen's sides and the focused bar.
  ///
  /// Measured (search passport, "Spec - bottom search toolbar").
  static const double focusedSideInset = 8;

  /// The height of the field, the close button and the toolbar's items.
  ///
  /// Measured (search passport, "Spec - bottom search toolbar").
  static const double fieldHeight = glassSearchFieldHeight;

  /// The space between the screen's sides and the bar at rest, and between the
  /// screen's bottom and the bar.
  ///
  /// Measured (search passport, "Spec - bottom search toolbar").
  static const double restInset = 28;

  /// The space between the keyboard (or the screen's bottom) and the
  /// focused bar.
  ///
  /// Measured (search passport, "Spec - bottom search toolbar").
  static const double keyboardGap = 10;

  /// The space between the field and its neighbours.
  ///
  /// Measured (search passport, "Spec - bottom search toolbar").
  static const double gap = 12;

  /// The space between the field and the close button of a tab bar's
  /// focused search.
  ///
  /// Measured (search-tab-bar passport, "Spec").
  static const double tabCloseGap = 8;

  /// The space between the keyboard and a tab bar's focused search (8,
  /// where the toolbar's search keeps [SearchTuning.keyboardGap]).
  ///
  /// Measured (search-tab-bar passport, "Spec").
  static const double tabKeyboardGap = 8;

  /// The spring of a tab bar turning into a search field and back: the
  /// liquid morph ([LiquidMorphTuning.morph]), its Reduce Motion form
  /// included.
  ///
  /// Measured (liquid-morph-transitions passport, "Spec").
  static const tabSpring = LiquidMorphTuning.morph;

  /// The spring a tab bar's search field rises above the keyboard on when
  /// it takes the focus, and sinks back on when it loses it: critically
  /// damped, response 0.30.
  ///
  /// Fitted to an iPhone 16 Pro (search-tab-bar passport, "Spec").
  static const tabFocusSpring = Spring.response(0.3);

  /// The time from the lift of the tap on the search tab to the field
  /// taking the focus when the tab activates search, while the tab's morph
  /// still runs.
  ///
  /// Fitted to an iPhone 16 Pro (search-tab-bar passport, "Spec").
  static const double tabActivationDelay = 0.16;

  /// The time from the keyboard's first frame to the start of a tab bar
  /// search's rise.
  ///
  /// Fitted to an iPhone 16 Pro (search-tab-bar passport, "Spec").
  static const double tabKeyboardLag = 0.07;

  /// The time from the end of a tab bar search's focus to the start of its
  /// fall, which runs on [tabFocusSpring].
  ///
  /// Fitted to an iPhone 16 Pro (search-tab-bar passport, "Spec").
  static const double tabUnfocusDelay = 0.05;

  /// The spring of a stacked search field's presentation: one spring for the
  /// page and its field moving up until the field sits under the status bar,
  /// the field narrowing, the close button arriving and the navigation bar
  /// hiding (damping 0.8, response 0.34).
  ///
  /// Fitted to an iPhone 16 Pro (search passport, "Spec - stacked lift with
  /// bar buttons").
  static const stackedSpring = Spring.response(0.34, dampingRatio: 0.8);

  /// The spring a navigation bar's large title and items fade out on while a
  /// stacked field presents, starting with the rise.
  ///
  /// UIKit fades them in time, not by how far the page has risen.
  ///
  /// Fitted to an iPhone 16 Pro (search passport, "Spec - stacked lift with
  /// bar buttons").
  static const stackedFadeOutSpring = Spring.response(0.117);

  /// The spring they fade back in on as the field ends.
  ///
  /// Fitted to an iPhone 16 Pro (search passport, "Spec - stacked lift with
  /// bar buttons").
  static const stackedFadeInSpring = Spring.response(0.25, dampingRatio: 1.47);

  /// How long the fade back in waits after the page starts to come down.
  ///
  /// Fitted to an iPhone 16 Pro (search passport, "Spec - stacked lift with
  /// bar buttons").
  static const double stackedFadeInDelay = 0.083;

  /// The spring a stacked field's plain fill turns to glass on and back:
  /// damping 1.0, response 0.32.
  ///
  /// Measured.
  static const stackedGlassSpring = Spring.response(0.32);
}

/// The geometry of a tab bar with a search tab, at rest and searching.
///
/// See also:
///
///  * [searchTabLayout], which lays it out.
///  * `GlassToolbar`, whose search the bar lays out.
@immutable
class const SearchTabGeometry({
  /// The tab bar at rest.
  required final Rect bar,

  /// The search tab's circle at rest.
  required final Rect search,

  /// The search tab's circle while the bar is minimized: the minimized
  /// bar's circle mirrored at the group's trailing end.
  required final Rect minimizedSearch,

  /// The circle the tab bar becomes while searching: the selected tab's
  /// glyph.
  required final Rect tab,

  /// The search field while searching.
  required final Rect field,

  /// The search field focused above the keyboard.
  required final Rect focusedField,

  /// The close button next to the focused field.
  required final Rect close,

  /// A bottom accessory at rest: across the group, 8 above the bar.
  required final Rect accessory,

  /// A bottom accessory beside the minimized bar: between its circle and
  /// the minimized search circle, 14 from each, as tall as they are.
  required final Rect inlineAccessory,

  /// A bottom accessory while searching: 8 above the tab circle, from its
  /// leading edge to as far inside the group's trailing end (in landscape
  /// where it rests), left for the keyboard to cover.
  ///
  /// Measured on the iOS 27.2 simulator (search-tab-bar passport, "Search
  /// with `bottomAccessory`, landscape, and iPad").
  required final Rect searchingAccessory,
}) {
  /// Creates a geometry.
  this;

  /// The bar group of a tab bar with a search tab in a box [width] wide,
  /// by [metrics]: the box less the bar's side inset at each side, at most
  /// a wide group's 640 points, at the middle.
  static TabBarGroupSpan groupIn(double width, GlassTabBarMetrics metrics) {
    final group = math.min(
      math.max<double>(0, width - 2 * metrics.sideInset),
      metrics.hostedMaximum ?? double.infinity,
    );
    return TabBarGroupSpan(left: (width - group) / 2, width: group);
  }

  /// The share of the window's width a wide bar's focused field and close
  /// button take together, at the middle.
  ///
  /// Measured on the iOS 27.2 simulator, at one width, 594.32 of 874 points
  /// (search-tab-bar passport, "Search with `bottomAccessory`, landscape, and
  /// iPad").
  static const double wideFocusedShare = 0.68;

  @override
  bool operator ==(Object other) =>
      other is SearchTabGeometry &&
      other.bar == bar &&
      other.search == search &&
      other.minimizedSearch == minimizedSearch &&
      other.tab == tab &&
      other.field == field &&
      other.focusedField == focusedField &&
      other.close == close &&
      other.accessory == accessory &&
      other.inlineAccessory == inlineAccessory &&
      other.searchingAccessory == searchingAccessory;

  @override
  int get hashCode => Object.hash(
    bar,
    search,
    minimizedSearch,
    tab,
    field,
    focusedField,
    close,
    accessory,
    inlineAccessory,
    searchingAccessory,
  );

  @override
  String toString() => 'SearchTabGeometry(bar: $bar, search: $search)';
}

/// Where a tab bar's group stands across its box.
///
/// See also:
///
///  * [SearchTabGeometry.groupIn], which answers it.
@immutable
final class const TabBarGroupSpan({
  /// The group's left edge, in points from the box's.
  required final double left,

  /// The group's width, in points.
  required final double width,
}) {
  /// Creates the span.
  this;

  @override
  bool operator ==(Object other) =>
      other is TabBarGroupSpan && other.left == left && other.width == width;

  @override
  int get hashCode => Object.hash(left, width);

  @override
  String toString() => 'TabBarGroupSpan($left, $width)';
}

/// Lays out a tab bar [barWidth] wide with a search tab in a screen of [size],
/// above a keyboard [keyboard] tall, as iOS 27 does, by [metrics].
///
/// A right-to-left [textDirection] mirrors it.
///
/// At rest the bar, [TabBarLayout.circleGap] and the search circle stand as one
/// group ([SearchTabGeometry.groupIn]) [bottomInset] above the bottom,
/// [GlassTabBarMetrics.bottomInset] by default; searching, the bar is the
/// minimized bar's circle at the group's leading end and the field stands
/// [SearchTuning.gap] after it, level with it, to the group's trailing end
/// less the circle's inset. A compact bar: bar and circle 21 from the sides
/// and bottom, the tab circle 28 from the side and bottom, the field to 28
/// from the side; focused, the field 8 from the side, the close button 8
/// after it, 8 above the keyboard. A wide bar: a 44 point circle in a group
/// at most 640 wide; focused, the field and the close button 8 after it at
/// the middle, [SearchTabGeometry.wideFocusedShare] of the width together,
/// 8 above the keyboard.
///
/// Measured on the iOS 27 simulator (search-tab-bar passport, "Spec" and
/// "Search with `bottomAccessory`, landscape, and iPad"). Not measured:
/// searching in a wide bar, which follows the compact rule.
///
/// See also:
///
///  * `GlassToolbar`, whose search the bar lays out.
SearchTabGeometry searchTabLayout({
  required Size size,
  required double barWidth,
  double keyboard = 0,
  TextDirection textDirection = TextDirection.ltr,
  GlassTabBarMetrics metrics = GlassTabBarMetrics.compact,
  double? bottomInset,
}) {
  final w = size.width;
  final circle = metrics.circleSize;
  final group = SearchTabGeometry.groupIn(w, metrics);
  final barTop =
      size.height - (bottomInset ?? metrics.bottomInset) - metrics.height;
  final inset = metrics.minimizedInset;
  final h = metrics.minimizedSize;
  final groupRight = group.left + group.width;
  final tab = Rect.fromLTWH(
    group.left + inset,
    barTop + metrics.height - inset - h,
    h,
    h,
  );
  final minimizedSearch = Rect.fromLTWH(groupRight - inset - h, tab.top, h, h);
  const accessoryGap = TabBarLayout.accessoryGap;
  const accessoryHeight = TabBarLayout.accessoryHeight;
  final focusedHeight = metrics.searchFieldHeight;
  final focusedTop =
      size.height - keyboard - SearchTuning.tabKeyboardGap - focusedHeight;
  final (focusedLeft, focusedRight) = switch (metrics.searchFieldShare) {
    null => (
      SearchTuning.focusedSideInset,
      w - SearchTuning.focusedSideInset,
    ),
    final share => (w * (1 - share) / 2, w * (1 + share) / 2),
  };
  final close = Rect.fromLTWH(
    focusedRight - focusedHeight,
    focusedTop,
    focusedHeight,
    focusedHeight,
  );
  final geometry = SearchTabGeometry(
    bar: Rect.fromLTWH(group.left, barTop, barWidth, metrics.height),
    search: Rect.fromLTWH(
      groupRight - circle,
      barTop + (metrics.height - circle) / 2,
      circle,
      circle,
    ),
    minimizedSearch: minimizedSearch,
    tab: tab,
    field: Rect.fromLTRB(
      tab.right + SearchTuning.gap,
      tab.top,
      groupRight - inset,
      tab.bottom,
    ),
    focusedField: Rect.fromLTRB(
      focusedLeft,
      focusedTop,
      close.left - SearchTuning.tabCloseGap,
      focusedTop + focusedHeight,
    ),
    close: close,
    accessory: Rect.fromLTWH(
      group.left,
      barTop - accessoryGap - accessoryHeight,
      group.width,
      accessoryHeight,
    ),
    inlineAccessory: Rect.fromLTRB(
      tab.right + TabBarLayout.inlineGap,
      tab.top,
      minimizedSearch.left - TabBarLayout.inlineGap,
      tab.top + metrics.inlineAccessoryHeight,
    ),
    searchingAccessory: Rect.fromLTRB(
      tab.left,
      tab.top - accessoryGap - accessoryHeight,
      groupRight - inset,
      tab.top - accessoryGap,
    ),
  );
  if (textDirection == TextDirection.ltr) return geometry;
  Rect mirror(Rect r) =>
      Rect.fromLTRB(w - r.right, r.top, w - r.left, r.bottom);
  return SearchTabGeometry(
    bar: mirror(geometry.bar),
    search: mirror(geometry.search),
    minimizedSearch: mirror(geometry.minimizedSearch),
    tab: mirror(geometry.tab),
    field: mirror(geometry.field),
    focusedField: mirror(geometry.focusedField),
    close: mirror(geometry.close),
    accessory: mirror(geometry.accessory),
    inlineAccessory: mirror(geometry.inlineAccessory),
    searchingAccessory: mirror(geometry.searchingAccessory),
  );
}

/// The focus transition of an iOS 27 search field.
///
/// One progress, 0 at rest and 1 focused, drives the whole transition on
/// [SearchTuning.transitionSpring], starting
/// [SearchTuning.transitionDelay] after the change: the field's
/// frame, the close button arriving (its opacity is the progress, its
/// scale 1.2 at nothing) and the toolbar's other items leaving the same
/// way in reverse. A change in the middle of another reverses from where
/// it stands, velocity included. A focus that brings up the keyboard waits
/// for it ([focusAfterKeyboard], [keyboardRose]).
///
/// The progress rests within 0.001 of its travel. NEAR: the field lands by
/// up to 0.3 pt over a 300 pt rise, looser than [MotionRest.length];
/// resting at 0.1 pt keeps a cancel two frames longer.
///
/// The field's touch lift is the glass search field's own press
/// ([GlassPressMotion.search]).
///
/// Times are seconds on the motion's timeline.
///
/// See also:
///
///  * `GlassToolbar`, whose bar moves between the two configurations.
///  * `SearchTabMotion`, the focus of a tab bar's search.
///  * `StackedSearchMotion`, a field stacked under a navigation bar.
final class SearchMotion._(Spring spring, {super.clock}) extends Motion {
  /// Creates the motion of a resting field, stepped by [clock] on screen.
  SearchMotion({MotionClock? clock})
    : this._(SearchTuning.transitionSpring, clock: clock);

  /// Creates a search motion whose focus rides `spring`.
  this
    : _progress = MotionValue<double>(0, spring: spring, restDistance: _rest) {
    own(_progress);
  }

  final MotionValue<double> _progress;
  bool _focused = false;
  bool _waiting = false;
  bool _turned = false;
  double? _turnedAt;

  static double _rest() => 1e-3;

  static const _turn = #turn;

  /// The time from the keyboard's first frame to the start of a focus
  /// transition: UIKit holds the transition of a focus that brings up the
  /// keyboard until the keyboard starts to rise.
  ///
  /// Fitted to an iPhone 16 Pro (search passport, "Spec - bottom search
  /// toolbar").
  static const double keyboardLag = 0.015;

  /// The scale an item appears from and leaves at, around its center,
  /// while it fades: the close button arrives from this, the toolbar's other
  /// items leave toward it.
  ///
  /// Measured (search passport, "Spec - bottom search toolbar").
  static const double appearScale = 1.2;

  /// Whether the field is focused or heading there.
  bool get isFocused => _focused;

  /// Whether the transition has started toward the focus and not yet back:
  /// it turns after [isFocused] does, once the delay or the keyboard has
  /// been waited for.
  bool get isTurnedToFocus => _turned;

  /// When the transition last started, toward the focus or back; null
  /// before it first does.
  double? get turnedAt => _turnedAt;

  /// Whether a focus waits for the keyboard to start rising.
  bool get waitsForKeyboard => _waiting;

  /// The focus progress: 0 at rest, 1 focused.
  double get progress => _progress.valueAt(now);

  /// Focuses the field at time [t]; the transition starts [delay] seconds
  /// later.
  void focus(double t, {double delay = SearchTuning.transitionDelay}) =>
      _turnTo(t, focused: true, delay: delay);

  /// Ends the search at time [t]; the transition starts [delay] seconds
  /// later.
  void unfocus(double t, {double delay = SearchTuning.transitionDelay}) =>
      _turnTo(t, focused: false, delay: delay);

  /// Focuses the field at time [t] while the keyboard is still to rise:
  /// the transition waits for [keyboardRose], and starts anyway [limit]
  /// seconds later.
  void focusAfterKeyboard(
    double t, {
    double limit = SearchTuning.keyboardWaitLimit,
  }) {
    advance(t);
    if (_focused) return;
    _focused = true;
    _waiting = true;
    at(t + limit, _arrive, slot: _turn);
  }

  /// The keyboard started rising at time [t]: a waiting focus starts its
  /// transition [lag] seconds later.
  void keyboardRose(double t, {required double lag}) {
    advance(t);
    if (!_waiting) return;
    _waiting = false;
    at(t + lag, _arrive, slot: _turn);
  }

  /// Puts the transition at rest, focused or not, at time [t].
  void snap(double t, {required bool focused}) {
    advance(t);
    _focused = focused;
    _waiting = false;
    unschedule(_turn);
    _turned = focused;
    _turnedAt = t;
    changed();
    _progress.snap(t, focused ? 1 : 0);
  }

  void _turnTo(double t, {required bool focused, required double delay}) {
    advance(t);
    if (_focused == focused) return;
    _focused = focused;
    _waiting = false;
    at(t + delay, (s) => _turnAt(s, focused: focused), slot: _turn);
  }

  void _arrive(double t) {
    _waiting = false;
    _turnAt(t, focused: true);
  }

  void _turnAt(double t, {required bool focused}) {
    _turned = focused;
    _turnedAt = t;
    changed();
    _progress.retarget(t, focused ? 1 : 0);
  }

  /// The scale of an item that is [presence] there (0 gone, 1 fully
  /// there): [SearchMotion.appearScale] at nothing.
  static double appearScaleFor(double presence) =>
      1 + (SearchMotion.appearScale - 1) * (1 - presence.clamp(0.0, 1.0));
}

/// Package-internal members of [SearchMotion].
@internal
extension SearchMotionInternal on SearchMotion {
  /// Creates the focus of a tab bar's search field, which rides
  /// [SearchTuning.tabFocusSpring].
  static SearchMotion tabFocus({MotionClock? clock}) =>
      SearchMotion._(SearchTuning.tabFocusSpring, clock: clock);

  /// The spring the navigation bar, its large title and the page rise on, out
  /// of the way, as the toolbar's search takes the focus: damping 0.8, response
  /// 0.34.
  ///
  /// The bar is back at rest in the first frame of a cancel.
  ///
  /// Fitted to an iPhone 16 Pro: it is the in-place search bar's spring
  /// ([SearchTuning.stackedSpring]). NEAR: a 27.2 simulator film of the
  /// toolbar's search fits 0.30 / 0.82 on its tail.
  static const toolbarBarSpring = Spring.response(0.34, dampingRatio: 0.8);

  /// The spring the navigation bar's items and inline title fade back in on
  /// after a cancel of the toolbar's search, from [toolbarFadeInDelay] after
  /// it.
  ///
  /// NEAR: UIKit's search transition spring, measured; that this fade rides it
  /// is ours.
  static const toolbarFadeInSpring = Spring.response(0.34, dampingRatio: 0.8);

  /// Seconds the items wait after the cancel before they fade back in.
  ///
  /// NEAR, ours: UIKit shows no such delay.
  static const double toolbarFadeInDelay = 0.06;
}
