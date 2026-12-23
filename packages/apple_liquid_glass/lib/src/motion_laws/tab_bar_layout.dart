import 'dart:math' as math;
import 'dart:ui' show Rect, Size, TextDirection, lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/motion_laws/search_motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show EdgeInsetsDirectional;

export 'package:apple_liquid_glass/foundation.dart' show GlassEnvironment;

/// What a tab bar hosts beside its tabs, which decides how wide it lays
/// out and where it stands in a wider box.
///
/// See also:
///
///  * [TabBarLayout], which lays tabs out for one.
///  * [GlassTabBarMetrics], the numbers it lays out by.
enum TabBarHost() {
  /// Nothing: up to three tabs take only the width they need, centered.
  none,

  /// A bottom accessory: the bar spans the width it is given.
  accessory,

  /// A circle at the trailing end, a search tab's or an action's: two tabs
  /// keep their own width (188 points), three and more span the room (290
  /// points on a 402 point screen), and the bar starts at the leading side.
  ///
  /// Measured on the iOS 27.2 simulator (search-tab-bar passport,
  /// "Recheck").
  circle,

  /// A circle at the trailing end under a bottom accessory: the accessory
  /// alone has the bar span the room beside the circle, whatever its tabs
  /// (two tabs of 141 points in 290 on a 402 point screen).
  ///
  /// Measured on the iOS 27.2 simulator (search-tab-bar passport, "Search
  /// with `bottomAccessory`, landscape, and iPad").
  circleWithAccessory;

  /// Whether a circle stands beside the bar, at its trailing end.
  bool get besideCircle => this == circle || this == circleWithAccessory;
}

/// The numbers a floating tab bar lays itself out by: a phone's [compact] bar
/// or the [wide] one, as iOS 27 lays them out, or a design system's own.
///
/// UIKit lays the bar out wide where the window is regular across, or
/// compact up and down with the bar at least [wideFrom] wide: an iPhone in
/// landscape. This package also gives the wide bar to a tablet or desktop
/// window where a tab sidebar does not stand beside the content, where
/// UIKit puts a bar of the tabs at the top ([of]).
///
/// Metrics of another size move by the same measured laws: the lens rests
/// on their buttons and lifts over them by iOS's points, the bar flexes as
/// iOS flexes glass of its size, the minimized circle and the search tab
/// morph between the rects these metrics give, a tab's glyph, title and
/// badge stand where these metrics place them, and the springs are times.
/// The fixed distances of [TabBarLayout] (the lens's inset, the circle's
/// gap, the accessory's height and gap, the inline accessory's gap, the
/// title's margin, the least tab) stay iOS's.
///
/// Fidelity: a value from another source says so on itself.
///
/// Measured on an iPhone 16 Pro and the iOS 27.2 simulator: [compact] and
/// [wide] (tab-bar passport, "Spec - geometry and look"; tab-bar-minimize
/// passport, "Wide bottom floating tab bar").
///
/// See also:
///
///  * [TabBarLayout], which lays tabs out with them.
///  * `GlassTabBar`, the bar drawn at them.
@immutable
final class const GlassTabBarMetrics({
  /// The bar's height, whatever its titles.
  required final double height,

  /// The space between the bar and the window's bottom.
  required final double bottomInset,

  /// The least space between the bar group and the window's sides.
  required final double sideInset,

  /// Whether a tab's title stands beside its glyph rather than under it.
  required final bool titlesBeside,

  /// The size of a tab's glyph: 24 under the title, 20 beside it.
  ///
  /// Measured on the iOS 27.2 simulator: the 20 (tab-bar passport,
  /// "Landscape on the iPhone").
  required final double glyphSize,

  /// The height of a tab's glyph center in the bar: 24 points under the title;
  /// the bar's middle beside it.
  required final double glyphCenter,

  /// The space between the bar's edge and its first tab's slot.
  required final double slotInset,

  /// [slotInset] for a bar of more than four tabs.
  required final double crowdedSlotInset,

  /// The space between two tabs' slots where the tabs do not share the bar.
  required final double gap,

  /// What a tab claims past its content where the tabs share the bar.
  required final double fillAdjustment,

  /// Whether a bar that hosts nothing is as wide as its tabs' content.
  required final bool sizesToContent,

  /// The widest a bar group hosting an accessory or a circle goes, or null
  /// for no limit.
  required final double? hostedMaximum,

  /// The width of a bar without a bound: an iPhone's 402 points less 21 at
  /// each side, or a hosted wide group's limit.
  required final double unboundWidth,

  /// The diameter of a search tab's or an action's circle beside the bar.
  required final double circleSize,

  /// The diameter of the circle the minimized bar becomes.
  required final double minimizedSize,

  /// The space between the minimized circle and the expanded bar's leading
  /// and bottom edges.
  required final double minimizedInset,

  /// The height of the accessory beside the minimized bar.
  required final double inlineAccessoryHeight,

  /// The height of a focused search tab's field and of its close button.
  required final double searchFieldHeight,

  /// The share of the window's width a focused search tab's field and its
  /// close button take together at the middle, or null for the width less
  /// 8 points at each side.
  required final double? searchFieldShare,

  /// The space between the bar and the bottom of a sheet that ends above
  /// the window's bottom, such as a form card: in such a sheet the bar takes
  /// it for [bottomInset], and the side inset clamps it between
  /// [sheetSideInset] and [sideInset].
  ///
  /// Measured (tab-bar passport, "The tab bar inside a sheet"): its sheet
  /// records, 13 on both. NEAR: the records also hold a maximum vertical inset
  /// no reader was found for; nothing caps the bottom here.
  final double sheetBottomInset = 13,

  /// The least space between the bar group and the sides of a sheet that
  /// ends above the window's bottom.
  ///
  /// Measured (tab-bar passport, "The tab bar inside a sheet"): 18 under the
  /// bar's title, 38 beside it, where the side inset is 38 alone.
  final double sheetSideInset = 18,

  /// The height of a tab's title's bottom edge in the bar: a title in a
  /// taller script grows upward from it.
  ///
  /// Read where a title stands under its glyph ([titlesBeside] false).
  ///
  /// Measured (tab-bar passport, "Spec - geometry and look").
  final double titleBottom = 51,

  /// How far a badge's leading edge stands inside its glyph's trailing edge.
  ///
  /// Read where a title stands under its glyph ([titlesBeside] false).
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Hiding, tabs,
  /// prominence and badges").
  final double badgeInset = 5,

  /// How far a badge's top stands below its tab's button's top.
  ///
  /// Read where a title stands under its glyph ([titlesBeside] false).
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Hiding, tabs,
  /// prominence and badges").
  final double badgeDrop = 2,

  /// How far the selected tab's badge stands inside its glyph's trailing
  /// edge on the minimized circle.
  ///
  /// Measured on the iOS 27.2 simulator on the 48 point circle (tab-bar
  /// passport, "Hiding, tabs, prominence and badges"); the wide
  /// bar's 44 point circle is not measured and takes the same.
  final double circleBadgeInset = 7,

  /// How far the selected tab's badge's top stands below the minimized
  /// circle's top.
  ///
  /// Measured on the iOS 27.2 simulator on the 48 point circle (tab-bar
  /// passport, "Hiding, tabs, prominence and badges"); the wide
  /// bar's 44 point circle is not measured and takes the same.
  final double circleBadgeDrop = 2,

  /// The space between a tab's glyph and the title beside it.
  ///
  /// Read where a title stands beside its glyph ([titlesBeside]).
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Landscape on
  /// the iPhone").
  final double besideGap = 8,

  /// How far a badge's leading edge stands before the trailing edge of the
  /// title beside its glyph; its top stands on the tab's button's.
  ///
  /// Read where a title stands beside its glyph ([titlesBeside]).
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Landscape on
  /// the iPhone").
  final double besideBadgeOverlap = 6,

  /// The space between the bottom accessory's glass and its content, above
  /// the bar and beside the minimized circle.
  ///
  /// NEAR, ours: UIKit shows none.
  final EdgeInsetsDirectional accessoryPadding =
      const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
}) with Diagnosticable {
  /// Describes a tab bar's geometry.
  this;

  /// A phone's bar: 62 points tall, the title under the glyph, 21 points
  /// from the window's sides and bottom; a focused search tab's field as
  /// tall as a toolbar's, 8 points from the window's sides.
  static const compact = GlassTabBarMetrics(
    height: 62,
    bottomInset: 21,
    sideInset: 21,
    titlesBeside: false,
    glyphSize: 24,
    glyphCenter: 24,
    slotInset: 24,
    crowdedSlotInset: 15,
    gap: 32,
    fillAdjustment: 12,
    sizesToContent: false,
    hostedMaximum: null,
    unboundWidth: 360,
    circleSize: 62,
    minimizedSize: 48,
    minimizedInset: 7,
    inlineAccessoryHeight: 48,
    searchFieldHeight: SearchTuning.fieldHeight,
    searchFieldShare: null,
  );

  /// The wide bar: 44 points tall, the title beside the glyph, the bar as wide
  /// as its tabs at the middle, 20 points above the window's bottom and at
  /// least 38 from its sides; hosting a circle or an accessory, the group is at
  /// most 640 wide and its tabs share the bar.
  ///
  /// A focused search tab's field is as tall as the bar, and with its close
  /// button takes [SearchTabGeometry.wideFocusedShare] of the window's width at
  /// the middle.
  static const wide = GlassTabBarMetrics(
    height: 44,
    bottomInset: 20,
    sideInset: 38,
    sheetSideInset: 38,
    titlesBeside: true,
    glyphSize: 20,
    glyphCenter: 22,
    slotInset: 10,
    crowdedSlotInset: 10,
    gap: 16,
    fillAdjustment: 0,
    sizesToContent: true,
    hostedMaximum: 640,
    unboundWidth: 640,
    circleSize: 44,
    minimizedSize: 44,
    minimizedInset: 0,
    inlineAccessoryHeight: 44,
    searchFieldHeight: 44,
    searchFieldShare: SearchTabGeometry.wideFocusedShare,
  );

  /// The metrics of a bar [width] wide in [environment].
  static GlassTabBarMetrics of(GlassEnvironment environment, double width) =>
      environment.isRegularWidth ||
          (!environment.isRegularHeight && width >= wideFrom)
      ? wide
      : compact;

  /// The width from which a bar compact up and down lays out wide.
  ///
  /// Measured (tab-bar passport, "Spec - geometry and look").
  static const double wideFrom = 568;

  /// The height of a tab's button, and of the resting lens on it.
  double get buttonHeight => height - 2 * TabBarLayout.buttonInset;

  /// The widest a bar hosting [host] goes, or null for no limit: a hosted
  /// group's limit, less the circle and its gap beside a circle.
  double? barMaximum(TabBarHost host) => switch ((hostedMaximum, host)) {
    (null, _) || (_, TabBarHost.none) => null,
    (final group?, TabBarHost.accessory) => group,
    (final group?, TabBarHost.circle || TabBarHost.circleWithAccessory) =>
      group - TabBarLayout.circleGap - circleSize,
  };

  /// These metrics with the given fields replaced; a null [hostedMaximum]
  /// or [searchFieldShare] keeps this one's.
  GlassTabBarMetrics copyWith({
    double? height,
    double? bottomInset,
    double? sideInset,
    double? sheetBottomInset,
    double? sheetSideInset,
    bool? titlesBeside,
    double? glyphSize,
    double? glyphCenter,
    double? slotInset,
    double? crowdedSlotInset,
    double? gap,
    double? fillAdjustment,
    bool? sizesToContent,
    double? hostedMaximum,
    double? unboundWidth,
    double? circleSize,
    double? minimizedSize,
    double? minimizedInset,
    double? inlineAccessoryHeight,
    double? searchFieldHeight,
    double? searchFieldShare,
    double? titleBottom,
    double? badgeInset,
    double? badgeDrop,
    double? circleBadgeInset,
    double? circleBadgeDrop,
    double? besideGap,
    double? besideBadgeOverlap,
    EdgeInsetsDirectional? accessoryPadding,
  }) => GlassTabBarMetrics(
    height: height ?? this.height,
    bottomInset: bottomInset ?? this.bottomInset,
    sideInset: sideInset ?? this.sideInset,
    sheetBottomInset: sheetBottomInset ?? this.sheetBottomInset,
    sheetSideInset: sheetSideInset ?? this.sheetSideInset,
    titlesBeside: titlesBeside ?? this.titlesBeside,
    glyphSize: glyphSize ?? this.glyphSize,
    glyphCenter: glyphCenter ?? this.glyphCenter,
    slotInset: slotInset ?? this.slotInset,
    crowdedSlotInset: crowdedSlotInset ?? this.crowdedSlotInset,
    gap: gap ?? this.gap,
    fillAdjustment: fillAdjustment ?? this.fillAdjustment,
    sizesToContent: sizesToContent ?? this.sizesToContent,
    hostedMaximum: hostedMaximum ?? this.hostedMaximum,
    unboundWidth: unboundWidth ?? this.unboundWidth,
    circleSize: circleSize ?? this.circleSize,
    minimizedSize: minimizedSize ?? this.minimizedSize,
    minimizedInset: minimizedInset ?? this.minimizedInset,
    inlineAccessoryHeight: inlineAccessoryHeight ?? this.inlineAccessoryHeight,
    searchFieldHeight: searchFieldHeight ?? this.searchFieldHeight,
    searchFieldShare: searchFieldShare ?? this.searchFieldShare,
    titleBottom: titleBottom ?? this.titleBottom,
    badgeInset: badgeInset ?? this.badgeInset,
    badgeDrop: badgeDrop ?? this.badgeDrop,
    circleBadgeInset: circleBadgeInset ?? this.circleBadgeInset,
    circleBadgeDrop: circleBadgeDrop ?? this.circleBadgeDrop,
    besideGap: besideGap ?? this.besideGap,
    besideBadgeOverlap: besideBadgeOverlap ?? this.besideBadgeOverlap,
    accessoryPadding: accessoryPadding ?? this.accessoryPadding,
  );

  /// The metrics between [a] and [b] at [t]; a null end, the flags and a
  /// limit or share one end lacks jump to the other at the middle.
  static GlassTabBarMetrics? lerp(
    GlassTabBarMetrics? a,
    GlassTabBarMetrics? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    double at(double Function(GlassTabBarMetrics m) value) =>
        lerpDouble(value(a), value(b), t)!;
    T snap<T>(T Function(GlassTabBarMetrics m) value) =>
        t < 0.5 ? value(a) : value(b);
    double? either(double? Function(GlassTabBarMetrics m) value) {
      final (from, to) = (value(a), value(b));
      if (from == null || to == null) return t < 0.5 ? from : to;
      return lerpDouble(from, to, t);
    }

    return GlassTabBarMetrics(
      height: at((m) => m.height),
      bottomInset: at((m) => m.bottomInset),
      sideInset: at((m) => m.sideInset),
      sheetBottomInset: at((m) => m.sheetBottomInset),
      sheetSideInset: at((m) => m.sheetSideInset),
      titlesBeside: snap((m) => m.titlesBeside),
      glyphSize: at((m) => m.glyphSize),
      glyphCenter: at((m) => m.glyphCenter),
      slotInset: at((m) => m.slotInset),
      crowdedSlotInset: at((m) => m.crowdedSlotInset),
      gap: at((m) => m.gap),
      fillAdjustment: at((m) => m.fillAdjustment),
      sizesToContent: snap((m) => m.sizesToContent),
      hostedMaximum: either((m) => m.hostedMaximum),
      unboundWidth: at((m) => m.unboundWidth),
      circleSize: at((m) => m.circleSize),
      minimizedSize: at((m) => m.minimizedSize),
      minimizedInset: at((m) => m.minimizedInset),
      inlineAccessoryHeight: at((m) => m.inlineAccessoryHeight),
      searchFieldHeight: at((m) => m.searchFieldHeight),
      searchFieldShare: either((m) => m.searchFieldShare),
      titleBottom: at((m) => m.titleBottom),
      badgeInset: at((m) => m.badgeInset),
      badgeDrop: at((m) => m.badgeDrop),
      circleBadgeInset: at((m) => m.circleBadgeInset),
      circleBadgeDrop: at((m) => m.circleBadgeDrop),
      besideGap: at((m) => m.besideGap),
      besideBadgeOverlap: at((m) => m.besideBadgeOverlap),
      accessoryPadding: EdgeInsetsDirectional.lerp(
        a.accessoryPadding,
        b.accessoryPadding,
        t,
      )!,
    );
  }

  List<Object?> get _values => [
    height,
    bottomInset,
    sideInset,
    sheetBottomInset,
    sheetSideInset,
    titlesBeside,
    glyphSize,
    glyphCenter,
    slotInset,
    crowdedSlotInset,
    gap,
    fillAdjustment,
    sizesToContent,
    hostedMaximum,
    unboundWidth,
    circleSize,
    minimizedSize,
    minimizedInset,
    inlineAccessoryHeight,
    searchFieldHeight,
    searchFieldShare,
    titleBottom,
    badgeInset,
    badgeDrop,
    circleBadgeInset,
    circleBadgeDrop,
    besideGap,
    besideBadgeOverlap,
    accessoryPadding,
  ];

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('height', height))
      ..add(DoubleProperty('bottomInset', bottomInset))
      ..add(DoubleProperty('sideInset', sideInset))
      ..add(
        FlagProperty(
          'titlesBeside',
          value: titlesBeside,
          ifTrue: 'titles beside',
        ),
      )
      ..add(DoubleProperty('glyphSize', glyphSize))
      ..add(DoubleProperty('glyphCenter', glyphCenter))
      ..add(DoubleProperty('slotInset', slotInset))
      ..add(DoubleProperty('crowdedSlotInset', crowdedSlotInset))
      ..add(DoubleProperty('gap', gap))
      ..add(DoubleProperty('fillAdjustment', fillAdjustment))
      ..add(
        FlagProperty(
          'sizesToContent',
          value: sizesToContent,
          ifTrue: 'sizes to content',
        ),
      )
      ..add(DoubleProperty('hostedMaximum', hostedMaximum))
      ..add(DoubleProperty('unboundWidth', unboundWidth))
      ..add(DoubleProperty('circleSize', circleSize))
      ..add(DoubleProperty('minimizedSize', minimizedSize))
      ..add(DoubleProperty('minimizedInset', minimizedInset))
      ..add(DoubleProperty('inlineAccessoryHeight', inlineAccessoryHeight))
      ..add(DoubleProperty('searchFieldHeight', searchFieldHeight))
      ..add(DoubleProperty('searchFieldShare', searchFieldShare))
      ..add(DoubleProperty('sheetBottomInset', sheetBottomInset))
      ..add(DoubleProperty('sheetSideInset', sheetSideInset))
      ..add(DoubleProperty('titleBottom', titleBottom))
      ..add(DoubleProperty('badgeInset', badgeInset))
      ..add(DoubleProperty('badgeDrop', badgeDrop))
      ..add(DoubleProperty('circleBadgeInset', circleBadgeInset))
      ..add(DoubleProperty('circleBadgeDrop', circleBadgeDrop))
      ..add(DoubleProperty('besideGap', besideGap))
      ..add(DoubleProperty('besideBadgeOverlap', besideBadgeOverlap))
      ..add(
        DiagnosticsProperty<EdgeInsetsDirectional>(
          'accessoryPadding',
          accessoryPadding,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(other, this) ||
      other is GlassTabBarMetrics && listEquals(other._values, _values);

  @override
  int get hashCode => Object.hashAll(_values);
}

/// How a floating tab bar sizes itself and its tabs as on iOS 27.
///
/// A [GlassTabBarMetrics.compact] bar of four or more tabs, or one that hosts a
/// bottom accessory or a trailing circle, spans what is available whatever
/// its titles say, and its tabs adapt inside it. A bar of two or three tabs
/// is as wide as its widest title asks. A [GlassTabBarMetrics.wide] bar is as
/// wide as its tabs' content, each tab as wide as its own, unless it hosts
/// an accessory or a circle, where its tabs share the bar up to the hosted
/// limit. Height never depends on the titles.
///
/// Measured on an iPhone 16 Pro with 2 to 5 tabs and short, Russian and
/// very long titles, and on the wide bars of the iOS 27.2 simulator in
/// landscape (tab-bar passport, "Spec - geometry and look" and "Landscape
/// on the iPhone").
///
/// See also:
///
///  * [GlassTabBarMetrics], the numbers it lays out by.
///  * [TabBarHost], what stands beside the tabs.
@immutable
final class const TabBarLayout._({
  /// The bar's width.
  required final double width,

  /// Each tab's button along the bar: UIKit's buttons, and the lens that
  /// rests on them, overlap their neighbours.
  required final List<TabBarButtonSpan> buttons,
}) {
  /// Lays out tabs whose content is [naturals] wide in [available] points
  /// for a bar hosting [host], by [metrics].
  ///
  /// A wide bar whose tabs' content does not fit [available] shares it as a
  /// hosting bar does, the widest tabs giving room back first: this
  /// package's rule, UIKit's is not read.
  factory TabBarLayout.of(
    List<double> naturals, {
    required double available,
    TabBarHost host = TabBarHost.none,
    GlassTabBarMetrics metrics = GlassTabBarMetrics.compact,
  }) {
    final count = naturals.length;
    if (count == 0) return const TabBarLayout._(width: 0, buttons: []);
    if (metrics.sizesToContent && host == TabBarHost.none) {
      final sized = _sizedToContent(naturals, available, metrics);
      if (sized != null) return sized;
      return TabBarLayout._shared(naturals, available, metrics, fills: true);
    }
    final fills = switch (host) {
      TabBarHost.none => count > 3,
      TabBarHost.accessory => true,
      TabBarHost.circle => count > 2 || metrics.sizesToContent,
      TabBarHost.circleWithAccessory => true,
    };
    return TabBarLayout._shared(
      naturals,
      math.min(available, metrics.barMaximum(host) ?? double.infinity),
      metrics,
      fills: fills,
      circle: host.besideCircle,
    );
  }

  // [circle]: a circle stands beside the bar, and as one of the bar's items
  // it counts with the tabs toward the crowded inset.
  factory TabBarLayout._shared(
    List<double> naturals,
    double available,
    GlassTabBarMetrics metrics, {
    required bool fills,
    bool circle = false,
  }) {
    final count = naturals.length;
    var inset = count + (circle ? 1 : 0) > 4
        ? metrics.crowdedSlotInset
        : metrics.slotInset;
    final ideals = [
      for (final natural in naturals)
        math.max(minimumItem, natural + (fills ? metrics.fillAdjustment : 0)),
    ];
    final widest = ideals.reduce(math.max);
    final total = ideals.reduce((a, b) => a + b);
    final double width;
    if (fills) {
      width = available;
    } else {
      final asked =
          2 * inset +
          (count - 1) * metrics.gap +
          count * math.max(minimumItem, naturals.reduce(math.max));
      width = math.min(available, asked);
    }
    final room = width - 2 * inset;
    final even = (room - (count - 1) * (fills ? 2 : metrics.gap)) / count;
    final fitted = math.min(math.min(widest, room), even);
    List<double> uniform(double item) => List.filled(count, item);
    List<double> unequal() {
      final inner = width - 2 * inset;
      if (total >= inner) return ideals;
      return [for (final ideal in ideals) ideal * inner / total];
    }

    List<double> items;
    if (!fills) {
      items = uniform(fitted);
    } else if ((room - total) / (count - 1) < 14) {
      inset = math.min(inset, 14);
      items = unequal();
    } else if (widest <= minimumItem) {
      items = uniform(math.max(fitted, room / count - (inset - buttonInset)));
    } else {
      inset = math.min(inset, 18);
      items = widest <= even
          ? uniform(
              math.max(
                fitted,
                (width - 2 * inset) / count - (inset - buttonInset),
              ),
            )
          : unequal();
    }
    final inner = width - 2 * inset;
    items = _fit(items, inner);
    final used = items.reduce((a, b) => a + b);
    final gap = fills
        ? count == 1
              ? 0.0
              : (inner - used) / (count - 1)
        : metrics.gap;
    final outset = inset - buttonInset;
    final buttons = <TabBarButtonSpan>[];
    var left = inset;
    for (final item in items) {
      buttons.add(
        TabBarButtonSpan(center: left + item / 2, width: item + 2 * outset),
      );
      left += item + gap;
    }
    return TabBarLayout._(width: width, buttons: buttons);
  }

  static TabBarLayout? _sizedToContent(
    List<double> naturals,
    double available,
    GlassTabBarMetrics metrics,
  ) {
    final inset = metrics.slotInset;
    final slots = [
      for (final natural in naturals) math.max(minimumItem, natural),
    ];
    final width =
        2 * inset +
        slots.reduce((a, b) => a + b) +
        (slots.length - 1) * metrics.gap;
    if (width > available) return null;
    final outset = inset - buttonInset;
    final buttons = <TabBarButtonSpan>[];
    var left = inset;
    for (final slot in slots) {
      buttons.add(
        TabBarButtonSpan(center: left + slot / 2, width: slot + 2 * outset),
      );
      left += slot + metrics.gap;
    }
    return TabBarLayout._(width: width, buttons: buttons);
  }

  // Tabs past the room give it back, the widest over the minimum first.
  static List<double> _fit(List<double> items, double room) {
    final fitted = List.of(items);
    var excess = fitted.reduce((a, b) => a + b) - room;
    while (excess > 1e-9) {
      final over = [
        for (final (i, item) in fitted.indexed)
          if (item > minimumItem) i,
      ];
      if (over.isEmpty) {
        final each = excess / fitted.length;
        return [for (final item in fitted) item - each];
      }
      final top = over.map((i) => fitted[i]).reduce(math.max);
      final widest = over.where((i) => fitted[i] >= top - 1e-9).toList();
      final next = over
          .map((i) => fitted[i])
          .where((item) => item < top - 1e-9)
          .fold(minimumItem, math.max);
      final take = math.min(top - next, excess / widest.length);
      for (final i in widest) {
        fitted[i] -= take;
      }
      excess -= take * widest.length;
    }
    return fitted;
  }

  /// The least width of a tab's content: UIKit's minimum item dimension.
  ///
  /// Measured (tab-bar passport, "Spec - geometry and look").
  static const double minimumItem = 54;

  /// The space between a tab's button and the bar's edge.
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Recheck").
  static const double buttonInset = 4;

  /// The space between a bar and the circle it hosts.
  ///
  /// Measured on the iOS 27.2 simulator (search-tab-bar passport, "Recheck").
  static const double circleGap = 8;

  /// The space between the expanded bar and the bottom accessory above it: the
  /// accessory's bottom stands this far above the bar's top.
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Recheck").
  static const double accessoryGap = 8;

  /// The height of the bottom accessory above the bar (content may opt into
  /// 48 to 64 points there, which this package does not offer).
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Recheck").
  static const double accessoryHeight = 48;

  /// The space between the minimized circle and the inline accessory, and
  /// between the accessory and a minimized search circle.
  ///
  /// Measured (tab-bar-minimize passport, "Spec - geometry").
  static const double inlineGap = 14;

  /// How much narrower than its button a title has to be: the button's rounded
  /// shape leaves it this much, in points.
  ///
  /// Measured (tab-bar passport, "Spec - geometry and look").
  static const double titleMargin = 21.72;

  /// Where the glyph of a tab whose title stands beside it
  /// ([GlassTabBarMetrics.titlesBeside]) centers across a slot [slotWidth]
  /// wide, from the slot's left edge.
  ///
  /// The glyph and its title, [natural] wide together with
  /// [GlassTabBarMetrics.besideGap] between them, center in the slot as
  /// one, no wider than the slot less its outset; the glyph, [glyphWidth]
  /// wide, stands at their leading end, the right one when [textDirection] is
  /// right-to-left. The tab
  /// places its glyph here, and a bar collapsing into its circle starts the
  /// selected glyph's travel here.
  static double glyphCenterBeside(
    double slotWidth,
    double natural,
    double glyphWidth,
    GlassTabBarMetrics metrics, {
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final content = math.min(
      natural,
      slotWidth - 2 * (metrics.slotInset - buttonInset),
    );
    final start = (slotWidth - content) / 2;
    return textDirection == TextDirection.rtl
        ? start + content - glyphWidth / 2
        : start + glyphWidth / 2;
  }

  @override
  bool operator ==(Object other) =>
      other is TabBarLayout &&
      other.width == width &&
      listEquals(other.buttons, buttons);

  @override
  int get hashCode => Object.hash(width, Object.hashAll(buttons));

  @override
  String toString() => 'TabBarLayout($width, $buttons)';
}

/// Where a tab's button stands along its bar.
///
/// See also:
///
///  * [TabBarLayout.buttons], which lists them.
@immutable
final class const TabBarButtonSpan({
  /// The button's center, in points from the bar's left edge.
  required final double center,

  /// The button's width, in points; it overlaps its neighbours.
  required final double width,
}) {
  /// Creates the span.
  this;

  @override
  bool operator ==(Object other) =>
      other is TabBarButtonSpan &&
      other.center == center &&
      other.width == width;

  @override
  int get hashCode => Object.hash(center, width);

  @override
  String toString() => 'TabBarButtonSpan($center, $width)';
}

/// The rectangles of a floating tab bar group in a box of a given size:
/// the group span, the minimized leading circle, the trailing circle
/// (expanded and minimized), and the bottom accessory (expanded above the bar
/// and inline beside the minimized circle(s)).
@immutable
final class const TabBarGroupGeometry({
  /// The bar group span inside its box (bounded by `metrics.hostedMaximum`
  /// when hosted).
  required final Rect group,

  /// The minimized bar's circle at the leading edge of [group].
  required final Rect leadingCircle,

  /// The trailing circle (prominent tab, action, search, or custom trailing)
  /// at rest.
  required final Rect trailingCircle,

  /// The trailing circle when the bar is minimized.
  required final Rect minimizedTrailingCircle,

  /// The bottom accessory standing above the bar across [group].
  required final Rect expandedAccessory,

  /// The bottom accessory standing inline beside [leadingCircle] (and before
  /// [minimizedTrailingCircle] when a trailing slot is present).
  required final Rect inlineAccessory,
}) {
  /// Creates a tab bar group geometry record.
  this;

  @override
  bool operator ==(Object other) =>
      other is TabBarGroupGeometry &&
      other.group == group &&
      other.leadingCircle == leadingCircle &&
      other.trailingCircle == trailingCircle &&
      other.minimizedTrailingCircle == minimizedTrailingCircle &&
      other.expandedAccessory == expandedAccessory &&
      other.inlineAccessory == inlineAccessory;

  @override
  int get hashCode => Object.hash(
    group,
    leadingCircle,
    trailingCircle,
    minimizedTrailingCircle,
    expandedAccessory,
    inlineAccessory,
  );

  @override
  String toString() => 'TabBarGroupGeometry($group)';
}

/// Computes the canonical [TabBarGroupGeometry] for a box of [size] under
/// [metrics], with optional [hosted] bounding, [hasTrailing] circle, and
/// [textDirection].
TabBarGroupGeometry tabBarGroupGeometry({
  required Size size,
  required GlassTabBarMetrics metrics,
  bool hosted = true,
  bool hasTrailing = false,
  TextDirection textDirection = TextDirection.ltr,
}) {
  final limit = hosted ? metrics.hostedMaximum : null;
  final width = limit == null ? size.width : math.min(size.width, limit);
  final group = Rect.fromLTWH((size.width - width) / 2, 0, width, size.height);
  final inset = metrics.minimizedInset;
  final minSize = metrics.minimizedSize;
  final circle = metrics.circleSize;

  Rect mirror(Rect rect) => textDirection == TextDirection.rtl
      ? Rect.fromLTRB(
          size.width - rect.right,
          rect.top,
          size.width - rect.left,
          rect.bottom,
        )
      : rect;

  final leading = Rect.fromLTWH(
    group.left + inset,
    group.bottom - inset - minSize,
    minSize,
    minSize,
  );
  final trailing = Rect.fromLTWH(
    group.right - circle,
    group.bottom - metrics.height + (metrics.height - circle) / 2,
    circle,
    circle,
  );
  final minimizedTrailing = Rect.fromLTWH(
    group.right - inset - minSize,
    group.bottom - inset - minSize,
    minSize,
    minSize,
  );
  final inlineLeft = leading.right + TabBarLayout.inlineGap;
  final inlineRight = hasTrailing
      ? minimizedTrailing.left - TabBarLayout.inlineGap
      : group.right - inset;

  return TabBarGroupGeometry(
    group: group,
    leadingCircle: mirror(leading),
    trailingCircle: mirror(trailing),
    minimizedTrailingCircle: mirror(minimizedTrailing),
    expandedAccessory: Rect.fromLTWH(
      group.left,
      0,
      group.width,
      TabBarLayout.accessoryHeight,
    ),
    inlineAccessory: mirror(
      Rect.fromLTRB(
        inlineLeft,
        leading.top,
        math.max(inlineLeft, inlineRight),
        leading.top + metrics.inlineAccessoryHeight,
      ),
    ),
  );
}
