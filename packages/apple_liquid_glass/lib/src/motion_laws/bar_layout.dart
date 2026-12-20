import 'dart:math' as math;

import 'package:apple_liquid_glass/src/foundation/bar_metrics.dart';
import 'package:apple_liquid_glass/src/motion_laws/bar_frames.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassBarMetrics;

/// What a bar button shows, which sets how its content is padded.
enum GlassBarButtonKind() {
  /// An icon, padded by [GlassBarMetrics.iconPadding].
  icon,

  /// A label, padded by [GlassBarMetrics.labelPadding].
  label,

  /// The back button: a chevron and an optional label, alone in its
  /// capsule, which it fills.
  back,

  /// Content of the app's own, at its laid-out width.
  custom,

  /// A search field: alone in its capsule, which it fills, as tall as the
  /// capsule, its width what its content asks.
  field,
}

/// One button to lay out.
///
/// See also:
///
///  * [GlassBarCapsuleSpec], the capsule its buttons share.
///  * [layoutGlassBar], which places them.
@immutable
class const GlassBarButtonSpec(
  /// The button's identity across layouts.
  final Object id,

  /// The width of its content: the icon, the label, or for a back button
  /// its label alone (0 for none).
  final double contentWidth,

  /// What the button shows.
  final GlassBarButtonKind kind,
) {
  /// A button [id] whose content is [contentWidth] wide.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassBarButtonSpec &&
      other.id == id &&
      other.contentWidth == contentWidth &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(id, contentWidth, kind);

  @override
  String toString() => 'GlassBarButtonSpec($id, $contentWidth, $kind)';
}

/// One capsule to lay out: adjacent buttons sharing one piece of glass.
///
/// See also:
///
///  * [GlassBarButtonSpec], one of its buttons.
///  * [layoutGlassBar], which places them.
@immutable
class const GlassBarCapsuleSpec(
  /// The buttons, in reading order.
  final List<GlassBarButtonSpec> buttons, {

  /// The room a fixed space leaves before the capsule, on top of the
  /// bar's gap.
  final double spaceBefore = 0,

  /// Whether the capsule takes the room the bar's runs leave, as a
  /// navigation bar's title item and a toolbar's search field do: its one
  /// button fills it, less [GlassBarMetrics.capsulePadding] at each side.
  ///
  /// A flexible capsule holds one button, which [layoutGlassBar] asserts;
  /// see it for how the room is shared.
  final bool flexible = false,
}) {
  /// A capsule of [buttons], [spaceBefore] further from the capsule before
  /// it than the bar's gap.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassBarCapsuleSpec &&
      listEquals(other.buttons, buttons) &&
      other.spaceBefore == spaceBefore &&
      other.flexible == flexible;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(buttons), spaceBefore, flexible);

  @override
  String toString() =>
      'GlassBarCapsuleSpec($buttons, spaceBefore: $spaceBefore, '
      'flexible: $flexible)';
}

/// The identity of a button whose id another button of the same bar took
/// before it: the [index]-th repeat of [id] in reading order (from 1), as
/// UIKit's unique semantic id pairs a semantic id with an index.
@immutable
class const GlassBarItemId(
  /// The id the button carries.
  final Object id,

  /// How many buttons of the bar carry [id] before this one.
  final int index,
) {
  /// Identifies the [index]-th repeat of [id].
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassBarItemId && other.id == id && other.index == index;

  @override
  int get hashCode => Object.hash(id, index);

  @override
  String toString() => 'GlassBarItemId($id, $index)';
}

/// The part of a bar a capsule belongs to: the run before the title, the
/// runs a toolbar's flexible spaces leave between the ends, or the run
/// after it.
///
/// It is the [GlassBarCapsuleLayout.segment] of a leading or trailing
/// capsule; a capsule of the center runs carries the pair of [center] and
/// the run's index, so a change pairs capsules only within one run.
enum GlassBarSegment() {
  /// The run that starts at the leading side.
  leading,

  /// The runs between the leading and trailing ones.
  center,

  /// The run that ends at the trailing side.
  trailing,
}

/// Lays out a bar [width] wide with its capsules' top at [top]: [leading] from
/// [leadingInset], [trailing] ending [trailingInset] from the far side, and
/// each of [center], the runs a toolbar's flexible spaces leave between them,
/// centered in an equal share of the room between; capsules of a run
/// [GlassBarMetrics.groupGap] apart.
///
/// With a [GlassBarCapsuleSpec.flexible] capsule anywhere in the bar, the
/// runs stand [GlassBarMetrics.groupGap] apart one after another between the
/// insets, the center runs giving up their equal shares, and the width they
/// leave goes to the flexible capsules in equal parts, added to the width
/// each one's button makes it; where the runs do not fit, a flexible capsule
/// keeps that width. A navigation bar's title item is
/// `center: [[GlassBarCapsuleSpec([item], flexible: true)]]`: it fills the
/// room between the sides, [GlassBarMetrics.groupGap] from each. This law is
/// the package's own: UIKit sizes a title view by its content.
///
/// Capsules are anonymous, keyed by their place from their run's edge, so a
/// change pairs them by the nearest center within their segment, as UIKit's
/// bars pair their groups. A right-to-left [textDirection] mirrors the bar.
///
/// See also:
///
///  * [overflowGlassNavigationBar] and [overflowGlassToolbar], which pick
///    what stays when a bar is too narrow.
List<GlassBarCapsuleLayout> layoutGlassBar({
  required List<GlassBarCapsuleSpec> leading,
  required List<GlassBarCapsuleSpec> trailing,
  required double width,
  required double top,
  required double leadingInset,
  required double trailingInset,
  required GlassBarMetrics metrics,
  List<List<GlassBarCapsuleSpec>> center = const [],
  TextDirection textDirection = TextDirection.ltr,
}) {
  final runs = [leading, ...center, trailing];
  final flexible = runs
      .expand((run) => run)
      .where((capsule) => capsule.flexible)
      .length;
  var grow = 0.0;
  if (flexible > 0) {
    final shown = [
      for (final run in runs)
        if (run.isNotEmpty) run,
    ];
    final natural =
        shown.fold<double>(0, (a, run) => a + _runWidth(run, metrics)) +
        metrics.groupGap * (shown.length - 1);
    grow =
        math.max(0, width - leadingInset - trailingInset - natural) / flexible;
  }
  final out = <GlassBarCapsuleLayout>[];
  var x = leadingInset;
  for (var i = 0; i < leading.length; i++) {
    x += leading[i].spaceBefore;
    final c = _capsule(
      leading[i],
      x,
      top,
      metrics,
      GlassBarSegment.leading,
      i,
      grow: grow,
    );
    out.add(c);
    x = c.rect.right + metrics.groupGap;
  }
  final leadingEnd = leading.isEmpty ? leadingInset : x - metrics.groupGap;
  var right = width - trailingInset;
  for (var i = 0; i < trailing.length; i++) {
    final spec = trailing[trailing.length - 1 - i];
    final c = _capsule(
      spec,
      0,
      top,
      metrics,
      GlassBarSegment.trailing,
      i,
      grow: grow,
    );
    final shifted = _shift(c, right - c.rect.width);
    out.add(shifted);
    right = shifted.rect.left - metrics.groupGap - spec.spaceBefore;
  }
  final trailingStart = trailing.isEmpty
      ? width - trailingInset
      : right + metrics.groupGap;
  if (center.isNotEmpty) {
    final share = (trailingStart - leadingEnd) / center.length;
    var cx = x;
    for (var r = 0; r < center.length; r++) {
      final segment = (GlassBarSegment.center, r);
      final run = [
        for (var i = 0; i < center[r].length; i++)
          _capsule(
            center[r][i],
            0,
            top,
            metrics,
            segment,
            i,
            grow: grow,
          ),
      ];
      if (run.isEmpty) continue;
      if (flexible == 0) {
        final runWidth = _runWidth(center[r], metrics);
        cx = leadingEnd + share * r + (share - runWidth) / 2;
      }
      for (var i = 0; i < run.length; i++) {
        cx += center[r][i].spaceBefore;
        out.add(_shift(run[i], cx));
        cx += run[i].rect.width + metrics.groupGap;
      }
    }
  }
  if (textDirection == TextDirection.ltr) return out;
  return [
    for (final c in out)
      GlassBarCapsuleLayout(
        c.id,
        _mirror(c.rect, width),
        items: [
          for (final i in c.items)
            GlassBarItemLayout(i.id, _mirror(i.rect, width)),
        ],
        segment: c.segment,
        anonymous: c.anonymous,
      ),
  ];
}

/// The space between two parts of a navigation bar that have width: its
/// leading items, its title and its trailing items.
const double _partSpacing = 12;

/// What a navigation bar's resolution leaves unfilled or overfilled
/// without counting it.
const double _slack = 1e-4;

/// The narrowest a navigation bar's title truncates to before it goes
/// whole, at every text size.
///
/// Measured on the iOS 27.2 simulator.
const double glassBarTitleMinWidth = glassBarTitleNarrowest;

/// Whether a navigation bar's title [natural] points wide shows in [room]
/// points, truncated where it does not fit, as iOS 27 decides: a title
/// wider than [glassBarTitleMinWidth] truncates down to it and then goes
/// whole; a narrower one truncates down to nothing.
///
/// Measured on the iOS 27.2 simulator.
bool glassBarTitleShows(double natural, double room) =>
    natural > glassBarTitleMinWidth
    ? room >= glassBarTitleMinWidth - _slack
    : room > 0;

/// What stands in a navigation bar's title slot, which sets when it gives
/// up its room as the bar narrows ([overflowGlassNavigationBar]).
enum GlassBarTitleKind() {
  /// A plain title: it truncates, to [glassBarTitleMinWidth] for a wider
  /// one, and then goes, before any button folds into the overflow menu.
  ///
  /// Measured on the iOS 27.2 simulator.
  text,

  /// A title with a menu: it keeps its width until the trailing side is
  /// down to the overflow button alone, and goes before the leading buttons
  /// do.
  ///
  /// Measured on the iOS 27.2 simulator.
  menu,

  /// A title item, a capsule in the title's place: it keeps its width until
  /// the trailing side is down to the overflow button alone and the leading
  /// buttons have gone, and only then narrows, never whole. Beside a lone
  /// trailing button and no leading ones it narrows and the button stays, as
  /// a trailing side of one button never overflows on its own.
  ///
  /// NEAR: not captured; a title with a menu's order, with the leading
  /// buttons going before it.
  item,
}

/// What of a navigation bar shows and what goes into its menu as it
/// overflows.
///
/// See also:
///
///  * [overflowGlassNavigationBar], which answers it.
@immutable
final class const GlassNavigationBarOverflow({
  /// The leading side as it shows, the fixed capsules first.
  required final List<GlassBarCapsuleSpec> leading,

  /// The trailing side as it shows, the more button included where it
  /// shows.
  required final List<GlassBarCapsuleSpec> trailing,

  /// The ids of the buttons in the menu, in the menu's order: the leading
  /// ones first, each side in the order its buttons come back (by its
  /// priorities, then from the leading side); none when all fit.
  required final List<Object> overflowed,

  /// The width the title resolves to, at or below 0 where it has none.
  required final double title,

  /// Whether the more button shows.
  required final bool more,
}) {
  /// Creates the overflow.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassNavigationBarOverflow &&
      listEquals(other.leading, leading) &&
      listEquals(other.trailing, trailing) &&
      listEquals(other.overflowed, overflowed) &&
      other.title == title &&
      other.more == more;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(leading),
    Object.hashAll(trailing),
    Object.hashAll(overflowed),
    title,
    more,
  );

  @override
  String toString() =>
      'GlassNavigationBarOverflow(leading: $leading, trailing: $trailing, '
      'overflowed: $overflowed, title: $title, more: $more)';
}

/// Which buttons of a navigation bar keep their place in a bar [width]
/// wide, and which go into the overflow menu of [more], as iOS 27's bar
/// decides.
///
/// The bar's parts stand 12 points apart between [leadingInset] and
/// [trailingInset]: [fixed], the leading capsules that always stay (the
/// back button, a container's), the page's [leading] capsules, the title,
/// [title] points wide (0 for none), and the [trailing] capsules. Where
/// they do not fit, one part after another narrows by as much as the bar
/// still lacks, or whole where that saves no more or the part goes only
/// whole, and room a part frees is not handed to another. The trailing
/// side overflows, down to [more] alone; then the leading capsules go into
/// the menu, all of them at once; the title gives up its room among them as
/// its [titleKind] says. In a [regularWidth] bar a title with a menu wider
/// than [glassBarTitleMinWidth] truncates to it first. A title item's
/// [title] is its [GlassBarMetrics.titleItemMinWidth].
///
/// When a side overflows, or a title with a menu has no room left, [more]
/// takes its place at the trailing end first and the bar is resolved again
/// with it. A trailing side of one button never overflows on its own. Then
/// the trailing buttons come back
/// one by one, by [trailingPriorities] (higher first, one per button in
/// reading order) and then from the leading side, until one would make the
/// side wider than its room: it and every one after it go into the menu.
/// The kept buttons keep their order and capsules; [more] joins the last
/// capsule when that is not flexible and holds only icons and none of
/// [apart], the buttons that stand in a capsule of their own (a prominent
/// one, one with no shared glass), else stands alone in a round capsule.
///
/// Returns the sides as they show, the buttons in the menu, the width the
/// title resolves to and whether [more] shows.
///
/// Measured on the iOS 27.2 simulator (bars passport, "Recheck: overflow,
/// styles, title menu, back modes").
///
/// See also:
///
///  * [overflowGlassToolbar], the toolbar's.
///  * [layoutGlassBar], which lays out what stays.
GlassNavigationBarOverflow overflowGlassNavigationBar({
  required List<GlassBarCapsuleSpec> fixed,
  required List<GlassBarCapsuleSpec> leading,
  required List<GlassBarCapsuleSpec> trailing,
  required List<int> leadingPriorities,
  required List<int> trailingPriorities,
  required GlassBarButtonSpec more,
  required double width,
  required double leadingInset,
  required double trailingInset,
  required GlassBarMetrics metrics,
  double title = 0,
  GlassBarTitleKind titleKind = GlassBarTitleKind.text,
  bool regularWidth = false,
  Set<Object> apart = const {},
}) {
  final leadingButtons = [for (final c in leading) ...c.buttons];
  final trailingButtons = [for (final c in trailing) ...c.buttons];
  assert(
    leadingPriorities.length == leadingButtons.length &&
        trailingPriorities.length == trailingButtons.length,
    'one priority per button',
  );
  final available = width - leadingInset - trailingInset;
  final leadingWidth = _runWidth(leading, metrics);
  final trailingWidth = _runWidth(trailing, metrics);
  final titleMenu = titleKind == GlassBarTitleKind.menu;

  // The widths the leading side, the title and the trailing side resolve
  // to, the trailing side [full] points wide at rest and [least] at its
  // narrowest.
  ({double leading, double title, double trailing}) resolve(
    double full,
    double least,
  ) {
    const fixedPart = 0;
    const leadingPart = 1;
    const titlePart = 2;
    const trailingPart = 3;
    final parts = <int, _Part>{
      if (fixed.isNotEmpty)
        fixedPart: (width: _runWidth(fixed, metrics), gives: []),
      if (leading.isNotEmpty)
        leadingPart: (
          width: leadingWidth,
          gives: [(priority: titleMenu ? 26 : 10, width: 0.0, whole: true)],
        ),
      if (title > 0)
        titlePart: (
          width: title,
          gives: [
            if (titleKind == GlassBarTitleKind.item)
              (priority: 11, width: 0.0, whole: false)
            else ...[
              if (title > glassBarTitleMinWidth)
                (
                  priority: titleMenu && !regularWidth ? 20 : 6,
                  width: glassBarTitleMinWidth,
                  whole: false,
                ),
              (
                priority: titleMenu ? 25 : 7,
                width: 0.0,
                whole: title > glassBarTitleMinWidth,
              ),
            ],
          ],
        ),
      if (full > 0)
        trailingPart: (
          width: full,
          gives: [(priority: titleMenu ? 8 : 9, width: least, whole: false)],
        ),
    };
    final widths = _resolveWidths(parts, available);
    return (
      leading: widths[leadingPart] ?? 0,
      title: widths[titlePart] ?? 0,
      trailing: widths[trailingPart] ?? 0,
    );
  }

  final first = resolve(
    trailingWidth,
    trailingButtons.length < 2 ? trailingWidth : 0,
  );
  if (first.leading >= leadingWidth - _slack &&
      first.trailing >= trailingWidth - _slack &&
      (!titleMenu || title <= 0 || first.title > 0)) {
    return GlassNavigationBarOverflow(
      leading: [...fixed, ...leading],
      trailing: trailing,
      overflowed: const <Object>[],
      title: first.title,
      more: false,
    );
  }
  final every = {for (var i = 0; i < trailingButtons.length; i++) i};
  final target = resolve(
    _runWidth(_keeping(trailing, every, more, apart), metrics),
    _runWidth(_keeping(trailing, const {}, more, apart), metrics),
  );
  final trailingOrder = _admission(trailingPriorities);
  var kept = <int>{};
  var shown = _keeping(trailing, kept, more, apart);
  for (final i in trailingOrder) {
    final next = {...kept, i};
    final run = _keeping(trailing, next, more, apart);
    if (_runWidth(run, metrics) > target.trailing + _slack) break;
    kept = next;
    shown = run;
  }
  final keepsLeading = target.leading >= leadingWidth - _slack;
  return GlassNavigationBarOverflow(
    leading: [...fixed, if (keepsLeading) ...leading],
    trailing: shown,
    overflowed: [
      if (!keepsLeading)
        for (final i in _admission(leadingPriorities)) leadingButtons[i].id,
      for (final i in trailingOrder)
        if (!kept.contains(i)) trailingButtons[i].id,
    ],
    title: target.title,
    more: true,
  );
}

/// What of a toolbar shows and what goes into its menu as it overflows.
///
/// See also:
///
///  * [overflowGlassToolbar], which answers it.
@immutable
final class const GlassToolbarOverflow({
  /// The leading run as it shows.
  required final List<GlassBarCapsuleSpec> leading,

  /// The center runs as they show.
  required final List<List<GlassBarCapsuleSpec>> center,

  /// The trailing run as it shows.
  required final List<GlassBarCapsuleSpec> trailing,

  /// The ids of the buttons in the menu, in reading order; none when all
  /// fit.
  required final List<Object> overflowed,

  /// Whether the more button shows, at the end of the last run that shows.
  required final bool more,
}) {
  /// Creates the overflow.
  this;

  @override
  bool operator ==(Object other) {
    if (other is! GlassToolbarOverflow ||
        other.center.length != center.length) {
      return false;
    }
    for (var i = 0; i < center.length; i++) {
      if (!listEquals(other.center[i], center[i])) return false;
    }
    return listEquals(other.leading, leading) &&
        listEquals(other.trailing, trailing) &&
        listEquals(other.overflowed, overflowed) &&
        other.more == more;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(leading),
    Object.hashAll([for (final run in center) Object.hashAll(run)]),
    Object.hashAll(trailing),
    Object.hashAll(overflowed),
    more,
  );

  @override
  String toString() =>
      'GlassToolbarOverflow(leading: $leading, center: $center, '
      'trailing: $trailing, overflowed: $overflowed, more: $more)';
}

/// Which buttons of a toolbar keep their place in a bar [width] wide, and
/// which go into the overflow menu of [more], by iOS 27's element
/// priorities: the toolbar runs the navigation bar's priorities, its centre
/// elements overflowing first, then its trailing ones, then its leading
/// ones.
///
/// The runs stand between [leadingInset] and [trailingInset], 12 points
/// apart: [leading], the [center] runs and [trailing], each a run of
/// capsules [GlassBarMetrics.groupGap] apart. While they do not fit with
/// [more] at the end of the last run that shows, buttons go into the menu
/// one by one: the center runs' first, then the trailing run's, then the
/// leading run's, each run's in the reverse of the order they come back in
/// by [priorities] (one list per run, leading, center runs, trailing; higher
/// first, then from the leading side). The kept buttons keep their order
/// and capsules; [more] joins the last capsule when that is not flexible and
/// holds only icons and none of [apart], else stands alone in a round
/// capsule.
///
/// Returns the runs as they show, the buttons in the menu and whether
/// [more] shows.
///
/// Measured (toolbar passport, "Overflow, leading spill and centre groups").
/// Not measured: the toolbar's own overflow.
///
/// See also:
///
///  * [overflowGlassNavigationBar], the navigation bar's.
///  * [layoutGlassBar], which lays out what stays.
GlassToolbarOverflow overflowGlassToolbar({
  required List<GlassBarCapsuleSpec> leading,
  required List<List<GlassBarCapsuleSpec>> center,
  required List<GlassBarCapsuleSpec> trailing,
  required List<List<int>> priorities,
  required GlassBarButtonSpec more,
  required double width,
  required double leadingInset,
  required double trailingInset,
  required GlassBarMetrics metrics,
  Set<Object> apart = const {},
}) {
  final runs = [leading, ...center, trailing];
  final buttons = [
    for (final run in runs) [for (final c in run) ...c.buttons],
  ];
  assert(
    priorities.length == runs.length &&
        [
          for (var r = 0; r < runs.length; r++)
            priorities[r].length == buttons[r].length,
        ].every((ok) => ok),
    'one priority per button',
  );
  final available = width - leadingInset - trailingInset;
  final kept = [
    for (final run in buttons) {for (var i = 0; i < run.length; i++) i},
  ];

  // The runs as they show with [kept], [more] at the end of the last one
  // that shows when [withMore].
  List<List<GlassBarCapsuleSpec>> shown({required bool withMore}) {
    var last = -1;
    for (var r = 0; r < runs.length; r++) {
      if (kept[r].isNotEmpty) last = r;
    }
    if (withMore && last < 0) last = runs.length - 1;
    return [
      for (var r = 0; r < runs.length; r++)
        if (withMore && r == last)
          _keeping(runs[r], kept[r], more, apart)
        else
          _kept(runs[r], kept[r]),
    ];
  }

  bool fits(List<List<GlassBarCapsuleSpec>> runs) {
    var total = 0.0;
    var parts = 0;
    for (final run in runs) {
      if (run.isEmpty) continue;
      total += _runWidth(run, metrics);
      parts++;
    }
    return total + _partSpacing * math.max(0, parts - 1) <= available + _slack;
  }

  final all = shown(withMore: false);
  if (fits(all)) {
    return GlassToolbarOverflow(
      leading: all.first,
      center: all.sublist(1, all.length - 1),
      trailing: all.last,
      overflowed: const <Object>[],
      more: false,
    );
  }
  final order = [
    for (var r = 1; r < runs.length - 1; r++) r,
    runs.length - 1,
    0,
  ];
  outer:
  for (final r in order) {
    for (final i in _admission(priorities[r]).reversed) {
      if (fits(shown(withMore: true))) break outer;
      kept[r].remove(i);
    }
  }
  final out = shown(withMore: true);
  return GlassToolbarOverflow(
    leading: out.first,
    center: out.sublist(1, out.length - 1),
    trailing: out.last,
    overflowed: [
      for (var r = 0; r < runs.length; r++)
        for (var i = 0; i < buttons[r].length; i++)
          if (!kept[r].contains(i)) buttons[r][i].id,
    ],
    more: true,
  );
}

// [run] with only the buttons at [kept], in reading order, empty capsules
// left out.
List<GlassBarCapsuleSpec> _kept(List<GlassBarCapsuleSpec> run, Set<int> kept) {
  final out = <GlassBarCapsuleSpec>[];
  var i = 0;
  for (final capsule in run) {
    final buttons = [
      for (final button in capsule.buttons)
        if (kept.contains(i++)) button,
    ];
    if (buttons.isNotEmpty) {
      out.add(
        GlassBarCapsuleSpec(
          buttons,
          spaceBefore: capsule.spaceBefore,
          flexible: capsule.flexible,
        ),
      );
    }
  }
  return out;
}

// The order buttons of [priorities] come back in: higher first, then from
// the leading side.
List<int> _admission(List<int> priorities) =>
    List<int>.generate(priorities.length, (i) => i)..sort((a, b) {
      final byPriority = priorities[b].compareTo(priorities[a]);
      return byPriority != 0 ? byPriority : a.compareTo(b);
    });

// A part of a navigation bar: its width at rest and the narrower widths it
// gives, each by priority, lower first; a whole one goes only whole.
typedef _Part = ({
  double width,
  List<({int priority, double width, bool whole})> gives,
});

// The width of each of [parts], keyed by their order across the bar, in
// [available] points, as iOS 27's bar resolves them (iOS 27.2 simulator):
// each part starts at rest, with 12 points after it unless it is the last
// or narrows to nothing; while the parts lack room, the narrower widths
// apply by priority, ties to the part that comes first: one that saves no
// more than the bar still lacks, or goes only whole, applies whole, else
// its part narrows by what the bar lacks, below nothing if need be.
Map<int, double> _resolveWidths(Map<int, _Part> parts, double available) {
  final keys = parts.keys.toList()..sort();
  final last = keys.isEmpty ? null : keys.last;
  double gap(int key, double width) =>
      width > 0 && key != last ? _partSpacing : 0;
  final resolved = {for (final key in keys) key: parts[key]!.width};
  final standing = {...resolved};
  var lacks = -available;
  for (final key in keys) {
    lacks += resolved[key]! + gap(key, standing[key]!);
  }
  final order =
      [
        for (final key in keys)
          for (final give in parts[key]!.gives) (key, give),
      ]..sort((a, b) {
        final byPriority = a.$2.priority.compareTo(b.$2.priority);
        return byPriority != 0 ? byPriority : a.$1.compareTo(b.$1);
      });
  for (final (key, give) in order) {
    if (lacks <= _slack) break;
    final now = resolved[key]!;
    if (give.width >= now) continue;
    final before = gap(key, standing[key]!);
    final saving = now - give.width - gap(key, give.width) + before;
    standing[key] = give.width;
    if (lacks >= saving || give.whole) {
      resolved[key] = give.width;
      lacks -= saving;
    } else {
      final narrowed = now - lacks;
      lacks -= before + now - narrowed - gap(key, narrowed);
      resolved[key] = narrowed;
    }
  }
  return resolved;
}

// [run] with only the buttons at [kept], in reading order, empty capsules
// left out, and [more] at its end.
List<GlassBarCapsuleSpec> _keeping(
  List<GlassBarCapsuleSpec> run,
  Set<int> kept,
  GlassBarButtonSpec more,
  Set<Object> apart,
) {
  final out = _kept(run, kept);
  final last = out.isEmpty ? null : out.last;
  if (last != null &&
      !last.flexible &&
      last.buttons.every(
        (b) => b.kind == GlassBarButtonKind.icon && !apart.contains(b.id),
      )) {
    out[out.length - 1] = GlassBarCapsuleSpec([
      ...last.buttons,
      more,
    ], spaceBefore: last.spaceBefore);
  } else {
    // Alone it is a round capsule, as any lone icon.
    out.add(
      GlassBarCapsuleSpec([
        GlassBarButtonSpec(more.id, 0, GlassBarButtonKind.icon),
      ]),
    );
  }
  return out;
}

double _runWidth(List<GlassBarCapsuleSpec> run, GlassBarMetrics metrics) {
  if (run.isEmpty) return 0;
  var total = metrics.groupGap * (run.length - 1);
  for (final capsule in run) {
    total += capsule.spaceBefore;
    total += _capsule(
      capsule,
      0,
      0,
      metrics,
      GlassBarSegment.trailing,
      0,
    ).rect.width;
  }
  return total;
}

/// The width of a button of [spec] in a bar of [metrics].
@internal
double glassBarButtonWidth(GlassBarButtonSpec spec, GlassBarMetrics metrics) =>
    switch (spec.kind) {
      GlassBarButtonKind.back =>
        metrics.backChevronInset +
            metrics.backChevronWidth +
            (spec.contentWidth <= 0
                ? metrics.backChevronInset
                : metrics.backChevronGap +
                      spec.contentWidth +
                      metrics.backTrailingPadding),
      GlassBarButtonKind.icon => math.max(
        metrics.minButtonWidth,
        spec.contentWidth + 2 * metrics.iconPadding,
      ),
      GlassBarButtonKind.label => math.max(
        metrics.minButtonWidth,
        spec.contentWidth + 2 * metrics.labelPadding,
      ),
      GlassBarButtonKind.custom ||
      GlassBarButtonKind.field => spec.contentWidth,
    };

/// The capsule of [spec] from [start], keyed by its [index] in its
/// [segment]'s run; a flexible one is [grow] points wider than its button
/// makes it.
GlassBarCapsuleLayout _capsule(
  GlassBarCapsuleSpec spec,
  double start,
  double top,
  GlassBarMetrics metrics,
  Object segment,
  int index, {
  double grow = 0,
}) {
  final buttons = spec.buttons;
  assert(
    !spec.flexible || buttons.length == 1,
    'A flexible capsule holds one button.',
  );
  // A glyph wider than the button widens it unpadded (NEAR: no wider glyph
  // is read).
  final lone =
      metrics.loneIconHugsGlyph &&
      buttons.length == 1 &&
      buttons.first.kind == GlassBarButtonKind.icon;
  var widths = lone
      ? [math.max(metrics.minButtonWidth, buttons.first.contentWidth)]
      : [for (final b in buttons) glassBarButtonWidth(b, metrics)];
  // A back button fills its capsule, the chevron on the glass's edge, and a
  // field fills it whole.
  final fills =
      buttons.length == 1 &&
      (buttons.first.kind == GlassBarButtonKind.back ||
          buttons.first.kind == GlassBarButtonKind.field);
  final padding = fills ? 0.0 : metrics.capsulePadding;
  var inner =
      widths.fold<double>(0, (a, w) => a + w) +
      metrics.buttonGap * math.max(0, widths.length - 1);
  final total =
      math.max(metrics.capsuleHeight, inner + 2 * padding) +
      (spec.flexible ? grow : 0);
  if (spec.flexible) {
    inner = total - 2 * padding;
    widths = [inner];
  }
  final rect = Rect.fromLTWH(start, top, total, metrics.capsuleHeight);
  final itemHeight = fills ? metrics.capsuleHeight : metrics.buttonHeight;
  final itemTop = top + (metrics.capsuleHeight - itemHeight) / 2;
  var x = start + (total - inner) / 2;
  final items = <GlassBarItemLayout>[];
  for (var i = 0; i < widths.length; i++) {
    items.add(
      GlassBarItemLayout(
        buttons[i].id,
        Rect.fromLTWH(x, itemTop, widths[i], itemHeight),
      ),
    );
    x += widths[i] + metrics.buttonGap;
  }
  return GlassBarCapsuleLayout(
    (segment, index),
    rect,
    items: items,
    segment: segment,
    anonymous: true,
  );
}

GlassBarCapsuleLayout _shift(GlassBarCapsuleLayout c, double left) {
  final d = Offset(left - c.rect.left, 0);
  return GlassBarCapsuleLayout(
    c.id,
    c.rect.shift(d),
    items: [for (final i in c.items) GlassBarItemLayout(i.id, i.rect.shift(d))],
    segment: c.segment,
    anonymous: c.anonymous,
  );
}

Rect _mirror(Rect r, double width) =>
    Rect.fromLTRB(width - r.right, r.top, width - r.left, r.bottom);
