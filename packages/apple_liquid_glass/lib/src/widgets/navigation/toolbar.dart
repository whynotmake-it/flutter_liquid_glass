import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/motion_laws/search_motion.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_field.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_entry.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_navigators.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_page_scaffold.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show Glass, GlassBarMetrics;

part 'package:apple_liquid_glass/src/widgets/navigation/toolbar.style.g.dart';

/// The look of a [GlassToolbar].
///
/// See also:
///
///  * [GlassToolbar], which wears it.
///  * [GlassBarItemStyle], the look of the toolbar's items.
///  * `GlassNavigationBarStyle`, the style of the navigation bar.
@immutable
class const GlassToolbarStyle({
  /// Whether the toolbar draws as it does in light or in dark, whatever its
  /// page does: its items and their glass, its search field and its menus
  /// (SwiftUI `toolbarColorScheme`); the page's by default.
  final Brightness? brightness,

  /// The look of the toolbar's items and of its search's close button.
  final GlassBarItemStyle? itemStyle,

  /// The geometry of the toolbar's capsules and buttons; null for iOS's,
  /// [GlassBarMetrics.toolbar], or [GlassBarMetrics.compactToolbar] in a window
  /// compact in height ([GlassToolbar.metricsOf]).
  ///
  /// The toolbar is as tall as their [GlassBarMetrics.capsuleHeight], which
  /// the page lays its content out by.
  ///
  /// Fidelity. Only iOS's metrics are measured.
  final GlassBarMetrics? metrics,

  /// The glass of the toolbar's capsules; regular by default. Its tint fills
  /// every capsule, as SwiftUI's `toolbarBackground` does; a prominent
  /// item's capsule keeps its own tint on the same glass.
  final Glass? glass,
}) extends GlassStyle<GlassToolbarStyle> with _$GlassToolbarStyle {
  /// Creates a style.
  this;
}

/// An iOS 27 toolbar: glass capsules floating over the bottom of the
/// screen.
///
/// UIKit: `UIToolbar` with `toolbarItems`. SwiftUI: `toolbar` with
/// `ToolbarItem(placement: .bottomBar)`. Flutter: a bottom bar of
/// `CupertinoButton`s.
///
/// The [items] stand in capsules 48 points tall, adjacent items sharing one, a
/// [GlassBarSpacer.flexible] where UIKit puts its flexible space; capsules that
/// come within 12 points fuse on liquid glass. They sit 28 points from the
/// sides and the bottom of the screen; in a window compact in height, a phone
/// in landscape, the capsules are 44 tall and 24 points above the bottom, and
/// the largest text changes neither. A keyboard covers them: they stay at the
/// bottom under it, as UIKit's navigation controller toolbar does. Put it in a
/// [GlassPageScaffold]'s toolbar. The glass pages of a navigator share one
/// toolbar, as UIKit's navigation controller does: when a page's items change,
/// or another page comes, its capsules change as `setToolbarItems(_:animated:)`
/// changes them. It draws in its page's traits, light or dark among them, or in
/// the [GlassToolbarStyle.brightness] of its own.
///
/// A [GlassBarItem.search] makes it iOS 27's bottom search bar
/// (`UISearchController` in the toolbar): the field is one of the bar's
/// items, on a capsule of its own that a touch lifts as it lifts the bar's
/// others, filling the room between the items before and after it, 12
/// points from each, every item 48 points tall. Its [GlassSearchController]
/// opens and closes the search, and hears when the field's focus or close
/// button does. Focusing the field starts the search as the keyboard starts
/// to rise: on one spring (0.25 s, bounce 0.1) the field widens to 8 points
/// from the sides and rises to 10 points above the keyboard, the other items
/// swell to 1.2 and fade where they stand, and a close button, a button of
/// the bar, travels in with the field from the end of the row at rest,
/// growing from 1.2 and sharpening from a blur, its glass with it. The close
/// button ends the search 0.067 s later: the text clears, the keyboard
/// leaves, the field returns from where it was, without following the
/// keyboard down, the close button fades where it stood, and the items come
/// back from where they would stand focused over no keyboard. Tapping
/// elsewhere leaves the search active, as in UIKit. As UIKit does, the field
/// aims at the keyboard's final top where the platform announces it
/// ([GlassKeyboard.of], on iOS); elsewhere it follows the keyboard's height
/// in each frame ([GlassKeyboard.heightOf]), as it does while a finger drags
/// the keyboard. Without a keyboard the search starts 0.3 s after the focus,
/// a guard of this package: UIKit has no such wait.
///
/// On Android the field trails a rising keyboard by a frame or two: Flutter
/// reports the keyboard's inset after the system has moved the keyboard, so
/// for the first tenth of a second of a fast rise the field sits under it.
///
/// Fidelity. Measured: the capsules' sizes and places (bars passport, "Metrics"
/// and "Container spacing"; toolbar passport, "Which height when"). Fitted to
/// iPhone 16 Pro frames: the change of the items (bars passport, "Per-segment
/// transitions") and the delays of the bottom search (search passport, "Bottom
/// search toolbar"). Measured: the bottom search's spring (search passport,
/// "Bottom search toolbar").
///
/// See also:
///
///  * [GlassPageScaffold], the page that holds it.
///  * `GlassNavigationBar`, the bar at the top.
///  * [GlassToolbarStyle], its look.
///  * `GlassSafeAreaBar`, a bar of an app's own at an edge.
class const GlassToolbar({
  /// The capsules' items, leading to trailing.
  required final List<GlassBarEntry> items,

  /// The look of this toolbar, over the theme's [GlassToolbarStyle].
  final GlassToolbarStyle? style,

  /// Builds each button's content in place of the glyph or label the bar
  /// draws; the bar keeps the capsule, the input, the menu and what screen
  /// readers hear. Null draws the bar's own.
  ///
  /// Neither the back button nor a custom item goes through it.
  final GlassBarItemBuilder? itemBuilder,

  /// What accessibility reads for the search's close button; the localized
  /// "Close" when null.
  final String? closeSemanticLabel,
  super.key,
}) extends StatefulWidget implements GlassScaffoldBar {
  /// Creates a toolbar of [items].
  this;

  /// A style from plain values: the toolbar's [GlassToolbarStyle.brightness],
  /// the items' colors and text as [GlassBarItem.styleFrom] takes them, the
  /// capsules' [GlassToolbarStyle.glass] and the [GlassToolbarStyle.metrics].
  static GlassToolbarStyle styleFrom({
    Brightness? brightness,
    Color? foregroundColor,
    Color? disabledForegroundColor,
    Color? prominentColor,
    Color? prominentForegroundColor,
    TextStyle? textStyle,
    Glass? glass,
    GlassBarMetrics? metrics,
  }) => GlassToolbarStyle(
    brightness: brightness,
    itemStyle: GlassBarItem.styleFrom(
      foregroundColor: foregroundColor,
      disabledForegroundColor: disabledForegroundColor,
      prominentColor: prominentColor,
      prominentForegroundColor: prominentForegroundColor,
      textStyle: textStyle,
    ),
    glass: glass,
    metrics: metrics,
  );

  // Measured (bars passport, "Metrics"), the bottom search's rest inset.
  static const double _inset = SearchTuning.restInset;

  // Measured (toolbar passport, "Which height when").
  static const double _compactBottomInset = 24;

  /// The height of the items of a toolbar at [context]: its capsules'
  /// ([metricsOf]), 48 in a window regular in height and 44 in one compact
  /// in height.
  static double heightOf(BuildContext context) =>
      metricsOf(context).capsuleHeight;

  /// The space between the screen's bottom and the items of a toolbar at
  /// [context], past what the system takes ([BarRoom.bottomOf]): 28, or 24
  /// in a window compact in height ([GlassEnvironment.verticalSizeClass]).
  ///
  /// Measured (bars passport, "Metrics"; toolbar passport, "Which height
  /// when").
  static double bottomInsetOf(BuildContext context) =>
      GlassEnvironment.of(context).isRegularHeight
      ? _inset
      : _compactBottomInset;

  /// The space between the screen's sides and the outer items of a toolbar
  /// at [context]: 28 in every window.
  ///
  /// Measured (bars passport, "Metrics").
  static double sideInsetOf(BuildContext context) => _inset;

  /// The geometry of the capsules and buttons of a toolbar at [context]:
  /// the theme's [GlassToolbarStyle.metrics], else iOS's,
  /// [GlassBarMetrics.toolbar] in a window regular in height and
  /// [GlassBarMetrics.compactToolbar] in one compact in height.
  static GlassBarMetrics metricsOf(BuildContext context) =>
      GlassTheme.styleOf<GlassToolbarStyle>(context)?.metrics ??
      _windowMetricsOf(context);

  static GlassBarMetrics _windowMetricsOf(BuildContext context) =>
      GlassEnvironment.of(context).isRegularHeight
      ? GlassBarMetrics.toolbar
      : GlassBarMetrics.compactToolbar;

  GlassToolbarStyle _lookAt(BuildContext context) => GlassTheme.resolveStyle(
    context,
    style,
    GlassToolbarStyle(metrics: _windowMetricsOf(context)),
  );

  /// The items' height and inset in a window regular in height; a
  /// [GlassPageScaffold] asks [extentOf], which reads the toolbar's style and
  /// the window's.
  @override
  Size get preferredSize =>
      Size.fromHeight(GlassBarMetrics.toolbar.capsuleHeight + _inset);

  /// The height of the items at [context], their [style]'s metrics over the
  /// theme's ([heightOf] without a style), above their inset from the
  /// screen's bottom ([bottomInsetOf]), or above what the system takes there
  /// where that is more.
  @override
  double extentOf(BuildContext context) =>
      BarRoom.bottomOf(context, inset: bottomInsetOf(context)) +
      _lookAt(context).metrics!.capsuleHeight;

  @override
  GlassBarEdge get edge => GlassBarEdge.floating;

  /// 0: a toolbar scrolls nothing away.
  @override
  double scrolledUnderAfterOf(BuildContext context) => 0;

  @override
  State<GlassToolbar> createState() => _GlassToolbarState();
}

class _GlassToolbarState() extends State<GlassToolbar> {
  late final _bar = GlassBarClient(this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bar.resolve(context);
  }

  @override
  void dispose() {
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: GlassTraitsOverrideData(
      brightness: GlassTheme.givenStyle(context, widget.style)?.brightness,
    ),
    child: Builder(builder: _build),
  );

  Widget _build(BuildContext context) {
    final items = widget.items;
    final link = _bar.target;
    final style = widget._lookAt(context);
    final metrics = style.metrics!;
    final look = glassBarLookAt(
      context,
      style.itemStyle,
      metrics,
      glass: style.glass,
      itemBuilder: widget.itemBuilder,
    );
    assert(
      items.whereType<GlassBarSearchItem>().length <= 1,
      'A toolbar holds one search item.',
    );
    assert(
      !items.any(
        (entry) =>
            entry is GlassBarCustomItem && entry.child is GlassSearchField,
      ),
      'A search field in a toolbar is a GlassBarItem.search, which gives it '
      "the search's motion.",
    );
    final shown = GlassTabShown.of(context);
    if (!shown) {
      _bar.withdraw();
    } else {
      link.host.declareToolbar(
        link,
        items,
        look: look,
        by: this,
        closeLabel: widget.closeSemanticLabel,
        searching: PageLift.searchingOf(context),
      );
    }
    final standalone = _bar.standalone;
    final rest = BarRoom.bottomOf(
      context,
      inset: GlassToolbar.bottomInsetOf(context),
    );
    if (standalone == null) {
      return SizedBox(height: metrics.capsuleHeight + rest);
    }
    // The bar's box reaches above its row while its search stands away.
    return GlassBarView(
      host: standalone,
      only: GlassBarKind.toolbar,
      bottom: rest,
      sides: BarRoom.sidesOf(context, inset: GlassToolbar.sideInsetOf(context)),
    );
  }
}
