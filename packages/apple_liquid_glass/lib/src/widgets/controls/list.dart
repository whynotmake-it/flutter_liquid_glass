import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart'
    show MotionSelect, MotionSelection, RenderListening;
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/surfaces/solid_backdrop.dart';
import 'package:apple_liquid_glass/src/widgets/controls/list_style.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/src/widgets/controls/swipe_actions.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/pinned_headers.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassListRowAnimation;

part 'package:apple_liquid_glass/src/widgets/controls/list_accessory.dart';
part 'package:apple_liquid_glass/src/widgets/controls/list_field_row.dart';
part 'package:apple_liquid_glass/src/widgets/controls/list_marks.dart';
part 'package:apple_liquid_glass/src/widgets/controls/list_render.dart';
part 'package:apple_liquid_glass/src/widgets/controls/list_row.dart';

/// The page behind an inset grouped list.
///
/// UIKit: `systemGroupedBackground`. SwiftUI: a `List` with
/// `.insetGrouped`. Flutter: `CupertinoColors.systemGroupedBackground`.
///
/// On glass ([GlassMaterialContext]) it is clear, so in a floating sheet the
/// sheet's glass shows between the sections, and it fades in with the sheet's
/// opaque background as the sheet docks, as UIKit's grouped table in a sheet
/// does.
///
/// Measured on an iPhone 16 Pro with iOS 27 (sheets passport, "Spec -
/// background").
///
/// See also:
///
///  * [GlassListSection] and [GlassSliverListSection], the sections it stands
///    behind.
///  * [GlassColors.systemGroupedBackground], its color.
class const GlassListBackground({
  /// The color of the page.
  final Color color = GlassColors.systemGroupedBackground,

  /// The list.
  final Widget? child,
  super.key,
}) extends StatelessWidget {
  /// Creates the background.
  this;

  @override
  Widget build(BuildContext context) => GlassVibrantFill(
    color: GlassDynamicColor.resolve(color, context),
    child: child,
  );
}

/// Puts the list rows below it into editing, as UIKit's `isEditing` on a
/// table and SwiftUI's `editMode` do.
///
/// UIKit: `UITableView.isEditing`, `allowsMultipleSelectionDuringEditing`.
/// SwiftUI: `EditMode`, `List(selection:)`. Flutter: none.
///
/// While [editing], a [GlassListRow] shows a control at its leading side,
/// 19.17 points from the card's edge, and its text moves to 60 points from
/// it in every [GlassListLayout]: a red minus for a row listing
/// [GlassListAccessory.delete], whose tap reveals a trailing Delete action as
/// a swipe does, a green plus for one listing [GlassListAccessory.insert],
/// and, with a [selection], a ring for each row with an id (its section's,
/// or its own `GlassListRow.id`), filled with a check while [selection]
/// holds the id, whose tap on the row selects or deselects it. Rows hide
/// their accessories and trailing controls, and take no tap of their own.
/// A row with none of these keeps its layout, as a UIKit row that does not
/// indent while editing. One scope above a list's sections holds one
/// selection across them.
///
/// The change into and out of editing runs on UIKit's table spring,
/// critically damped at 0.3: the text moves, the edit control slides in
/// from the start and fades in, and the reorder control fades in; the
/// accessories hide and show at once.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the places and colors (list
/// API passport, "Editing mode"). Measured: the spring (list API passport,
/// "Table animations"). The minus of a row showing its Delete action does not
/// turn. Rows reorder by hand in a [GlassSliverListSection] with
/// `onReorderItem`, whose rows then show UIKit's reorder control. NEAR: UIKit
/// also fades its accessories out and in.
///
/// See also:
///
///  * [GlassListRow], whose controls it shows.
///  * [GlassSliverListSection], whose rows reorder under it.
///  * [GlassListContextMenu], which acts on its selection.
class const GlassListEditing<T extends Object?>({
  /// Whether the rows are in editing.
  required final bool editing,

  /// The rows, usually in one or more list sections.
  required final Widget child,

  /// The ids of the selected rows; editing selects while it has one, and a
  /// tap on a row in editing toggles the row's id in it. Null for editing
  /// that does not select.
  ///
  /// The controller is the app's: the editing never disposes it.
  final GlassListSelectionController<T>? selection,
  super.key,
}) extends StatelessWidget {
  /// Puts the rows below into editing while [editing].
  this;

  /// The editing around [context], or null.
  static GlassListEditingDetails? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EditingScope>()?.details;

  @override
  Widget build(BuildContext context) => _EditingScope(
    details: GlassListEditingDetails._(editing, selection),
    notifier: selection,
    child: child,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('editing', value: editing, ifTrue: 'editing'))
      ..add(
        DiagnosticsProperty<GlassListSelectionController<T>>(
          'selection',
          selection,
          defaultValue: null,
        ),
      );
  }
}

/// What a [GlassListEditing] tells the rows below it: whether they are in
/// editing, and which of them are selected, by id.
///
/// A row an app builds on `RawGlassListRow` reads it from
/// [GlassListEditing.maybeOf] as a [GlassListRow] does.
@immutable
final class const GlassListEditingDetails._(
  /// Whether the rows are in editing.
  final bool editing,
  final GlassListSelectionController<Object?>? _selection,
) {
  /// Whether editing selects rows: the editing has a selection.
  bool get selects => _selection != null;

  /// The ids of the selected rows; empty for editing that does not select.
  Set<Object?> get selection => _selection?.value ?? const {};

  /// Whether the row of [id] is selected.
  bool isSelected(Object? id) => _selection?.value.contains(id) ?? false;

  /// Whether [id] is of the type the selection holds; true for editing that
  /// does not select.
  bool accepts(Object? id) => _selection?._accepts(id) ?? true;

  /// Selects the row of [id], or deselects it when it is selected; nothing
  /// for editing that does not select.
  ///
  /// [id] must be of the type the selection holds ([accepts]).
  void toggle(Object? id) {
    assert(
      accepts(id),
      'The id $id is a ${id.runtimeType}, not the ${_selection?._idType} '
      'the selection holds.',
    );
    _selection?.toggle(id);
  }
}

class const _EditingScope({
  required final GlassListEditingDetails details,
  required super.notifier,
  required super.child,
}) extends InheritedNotifier<Listenable> {
  // The notifier tells the rows of a change of the selection; a change of
  // editing, or of the controller, tells them too.
  @override
  bool updateShouldNotify(_EditingScope oldWidget) =>
      details.editing != oldWidget.details.editing ||
      notifier != oldWidget.notifier;
}

/// The selected rows of a [GlassListEditing], by id, as SwiftUI's
/// `List(selection:)` binding holds them.
///
/// UIKit: `UITableView.indexPathsForSelectedRows`. SwiftUI:
/// `List(selection:)`. Flutter: none.
///
/// Its [value] is a new set on each change, so its listeners hear each
/// one.
///
/// ```dart
/// final selection = GlassListSelectionController<String>();
///
/// @override
/// Widget build(BuildContext context) => GlassListEditing(
///   editing: true,
///   selection: selection,
///   child: GlassListSection(
///     ids: const ['Fern', 'Fig'],
///     children: const [
///       GlassListRow(title: Text('Fern')),
///       GlassListRow(title: Text('Fig')),
///     ],
///   ),
/// );
/// ```
///
/// See also:
///
///  * [GlassListEditing], whose rows it selects.
///  * [GlassListContextMenu], which acts on it.
class GlassListSelectionController<T extends Object?>([Set<T>? selection])
    extends ValueNotifier<Set<T>> {
  /// Creates a controller holding [selection], or nothing selected.
  this : super(selection ?? <T>{});

  /// Selects [id], or deselects it when it is selected.
  void toggle(T id) =>
      value = value.contains(id) ? ({...value}..remove(id)) : {...value, id};

  /// Selects [id].
  void select(T id) {
    if (!value.contains(id)) value = {...value, id};
  }

  /// Deselects [id].
  void deselect(T id) {
    if (value.contains(id)) value = {...value}..remove(id);
  }

  /// Deselects every row.
  void clear() {
    if (value.isNotEmpty) value = <T>{};
  }

  bool _accepts(Object? id) => id is T;

  Type get _idType => T;
}

/// Context menus over the list rows below it by their ids, as SwiftUI's
/// context menus over a list's selection.
///
/// UIKit: `UICollectionViewDelegate`
/// `contextMenuConfigurationForItemsAt:point:`. SwiftUI:
/// `contextMenu(forSelectionType:menu:primaryAction:)`. Flutter: none.
///
/// A [GlassListRow] with an id below it (its section's, or its own
/// `GlassListRow.id`), held, opens a [GlassContextMenu] of the entries
/// [menuBuilder] gives for the ids it acts on: the whole selection of a
/// [GlassListEditing] that selects when the held row is in it, the row's own
/// id otherwise. No entries, no menu. [onPrimaryAction] runs with the row's
/// id on a tap of a row without an `onPressed` of its own, out of editing,
/// as SwiftUI's primary action on iOS. Each id must be a [T].
///
/// Fidelity. Which values a menu acts on follows SwiftUI's documentation;
/// the hold, the menu and its preview of the held row are
/// [GlassContextMenu]'s. Not captured: how UIKit previews several selected
/// rows held together.
///
/// See also:
///
///  * `GlassContextMenu`, the menu it opens.
///  * [GlassListEditing], whose selection it acts on.
class const GlassListContextMenu<T extends Object?>({
  /// The entries of the menu over the ids of the rows a held row acts on.
  required final List<GlassMenuEntry> Function(BuildContext context, Set<T> ids)
  menuBuilder,

  /// The rows, usually in one or more list sections.
  required final Widget child,

  /// Called with a tapped row's id, out of editing, for a row without an
  /// `onPressed` of its own; null for rows a tap leaves alone.
  final ValueChanged<Set<T>>? onPrimaryAction,
  super.key,
}) extends StatelessWidget {
  /// Gives the rows below context menus of [menuBuilder]'s entries.
  this;

  @override
  Widget build(BuildContext context) => _MenuScope(menu: this, child: child);

  List<GlassMenuEntry> _entries(BuildContext context, Set<Object?> ids) =>
      menuBuilder(context, {for (final id in ids) id as T});

  bool get _acts => onPrimaryAction != null;

  void _act(Set<Object?> ids) =>
      onPrimaryAction?.call({for (final id in ids) id as T});

  bool _accepts(Object? id) => id is T;

  Type get _idType => T;

  // Read as Object, the calls compare without the type they take.
  Object get _builderKey => menuBuilder;

  Object? get _actionKey => onPrimaryAction;
}

class const _MenuScope({
  required final GlassListContextMenu<Object?> menu,
  required super.child,
}) extends InheritedWidget {
  static _MenuScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MenuScope>();

  @override
  bool updateShouldNotify(_MenuScope oldWidget) =>
      menu._builderKey != oldWidget.menu._builderKey ||
      menu._actionKey != oldWidget.menu._actionKey;
}

// A card's margin from the list's edges, past the safe area's sides as
// UIKit's inset grouped table keeps its cards inside the safe area: on an
// iPhone in landscape, or beside a tab sidebar.
EdgeInsets _sectionMargin(
  BuildContext context,
  GlassListLayout layout,
  GlassListStyle look,
) {
  final safe = MediaQuery.paddingOf(context);
  final margin = layout == GlassListLayout.insetGrouped
      ? look.sectionMargin ?? GlassListSection.margin
      : 0.0;
  return EdgeInsets.only(left: margin + safe.left, right: margin + safe.right);
}

/// How a list section lays out its rows, as UIKit's table styles do.
///
/// UIKit: `UITableView.Style`. SwiftUI: `listStyle`. Flutter:
/// `CupertinoListSection` and `CupertinoListSection.insetGrouped`.
///
/// Fidelity. Measured: the inset grouped corners of 26 points (lists passport,
/// "Table constants"). Measured on the iOS 27.2 simulator: the grouped and
/// plain layouts (lists passport, "Recheck: grouped and plain tables").
enum GlassListLayout() {
  /// Rows on a card [GlassListSection.margin] in from the list's sides,
  /// with 26 point corners, their text 20 points into it (UIKit
  /// `.insetGrouped`).
  insetGrouped,

  /// Rows on a card as wide as the list, square, with a separator across
  /// its whole width at its top and bottom and the text 16 points in;
  /// headers, footers and the space between sections are the inset
  /// grouped ones (UIKit `.grouped`).
  grouped,

  /// Rows as wide as the list on the page's own color, systemBackground,
  /// the text 16 points in: a header stands 22 points below the rows above
  /// it and 28 tall, a footer 28 tall, and a section without either runs
  /// straight on from the one above; the last row keeps its separator
  /// unless a footer follows (UIKit `.plain`).
  plain,
}

// The metrics a layout changes (list passport, table dumps of the three
// styles on the iOS 27.2 simulator, 402 wide).
extension on GlassListLayout {
  bool get _plain => this == GlassListLayout.plain;

  double get contentInset => this == GlassListLayout.insetGrouped
      ? GlassListSection._contentInset
      : 16;

  double get headerGap => _plain ? 22 : 0;

  double get headerTop => _plain ? headerGap + 4 : _Metrics.headerTop;

  double get headerBottom => _plain ? 28 - 4 - 20.33 : _Metrics.headerBottom;

  double get noHeaderTop => _plain ? 0 : _Metrics.noHeaderTop;

  double get footerTop => _plain ? 6 : _Metrics.footerTop;

  double get footerBottom => _plain ? 28 - 6 - 15.67 : _Metrics.footerBottom;

  double get noFooterBottom => _plain ? 0 : _Metrics.noFooterBottom;
}

// A grouped card's separators across its whole width at its top and
// bottom.
class _EdgeLines(
  final Color color, {
  required final bool top,
  required final bool bottom,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint();
    line.color = color;
    const thickness = _Metrics.separatorThickness;
    if (top) canvas.drawRect(Rect.fromLTWH(0, 0, size.width, thickness), line);
    if (bottom) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height - thickness, size.width, thickness),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_EdgeLines oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.top != top ||
      oldDelegate.bottom != bottom;
}

// The fill of a card in [look], or of a [lifted] piece of it, and whether
// the card is glass for its rows. A card of its own colour, or one held up,
// is no glass for its rows.
(Widget, bool) _cardFill(
  BuildContext context,
  GlassListStyle look, {
  bool lifted = false,
}) {
  final fill = StateColors(context, const {})(look.backgroundColor);
  final stock =
      fill ==
      GlassDynamicColor.resolve(
        GlassColors.secondarySystemGroupedBackground,
        context,
      );
  if (stock && !lifted && GlassMaterialContext.maybeOf(context) != null) {
    return (
      GlassVibrantFill(color: fill, vibrancy: _Metrics.cardVibrancy),
      true,
    );
  }
  final plain = lifted
      ? fill.withValues(alpha: fill.a * _Metrics.liftedFill)
      : fill;
  return (ColoredBox(color: plain), false);
}

// The card of a section, or a piece of it: its fill where it [fills] its
// piece, its corners where the layout rounds them and a grouped card's edge
// lines. A section of rows that never come or go fills its card once under
// all of them ([_SliverCardFill]); a row that can come, go or be held up
// fills its own piece, which goes with it.
Widget _card(
  BuildContext context, {
  required GlassListLayout layout,
  required GlassListStyle look,
  required bool separators,
  required BorderRadius radius,
  required bool top,
  required bool bottom,
  required bool fills,
  required Widget child,
  bool lifted = false,
}) {
  final (fill, vibrant) = _cardFill(context, look, lifted: lifted);
  final material = GlassMaterialContext.maybeOf(context);
  var card = material == null
      ? child
      : GlassMaterialScope(
          glass: vibrant ? material.glass : GlassMaterialContext.opaque.glass,
          child: child,
        );
  // A lift changes only what lies under the row, which keeps its place in
  // the tree and with it the finger that holds it.
  if (fills) {
    card = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: fill),
        card,
      ],
    );
  }
  final color = StateColors(context, const {});
  if (layout == GlassListLayout.grouped && separators && (top || bottom)) {
    card = CustomPaint(
      foregroundPainter: _EdgeLines(
        color(look.separatorColor),
        top: top,
        bottom: bottom,
      ),
      child: card,
    );
  }
  if (layout != GlassListLayout.insetGrouped) return card;
  return ClipRSuperellipse(borderRadius: radius, child: card);
}

/// One section of an inset grouped list, as iOS 27 settings screens draw
/// it: a header, rows on one rounded card, and a footer.
///
/// UIKit: a `UITableView` section, `.insetGrouped`. SwiftUI: `Section` in a
/// `List`. Flutter: `CupertinoListSection.insetGrouped`.
///
/// Pass the rows as [children], usually [GlassListRow]s, and an optional
/// [header] and [footer], usually [Text]. Sections stack in a scroll view,
/// such as a `ListView` over a [GlassListBackground]; for a long list
/// whose rows build lazily, use [GlassSliverListSection]. [style] changes
/// the look of the section and its rows.
///
/// Its rows lay out as slivers, so it has no intrinsic size and lays them
/// out at the full width it is given, which must be bounded, as a
/// `ListView` bounds it; an `IntrinsicWidth` or `IntrinsicHeight` around it
/// asserts. In a [CustomScrollView], [GlassSliverListSection] is the same
/// section as a sliver.
///
/// ```dart
/// GlassListSection(
///   header: const Text('Network'),
///   footer: const Text('Shown to devices nearby.'),
///   children: [
///     GlassListRow(
///       leading: const Icon(CupertinoIcons.wifi),
///       title: const Text('Wi-Fi'),
///       detail: const Text('Home'),
///       accessories: const [GlassListAccessory.disclosureIndicator()],
///       onPressed: () => debugPrint('open Wi-Fi'),
///     ),
///   ],
/// )
/// ```
///
/// It draws no glass on any renderer: the card is a plain fill that
/// looks the same under the liquid, fake and flat renderers and with no
/// `GlassScope` above.
///
/// [GlassListRow]s on the card draw the separators between them; other
/// children are laid out on the card as they are. The space between two
/// sections comes from their own headers and footers (35 points between a
/// card without a footer and one without a header). The card is [margin]
/// in from the safe area's sides with 26 point corners, its rows' text
/// 20 points inside it, and it paints in a layer of its own, so a
/// scroll moving it composites that layer instead of repainting its rows.
///
/// [layout] lays the section out as UIKit's grouped and plain tables do
/// instead: a plain list stands on [GlassColors.systemBackground], which a
/// [GlassListBackground] of that color gives it.
///
/// Fidelity. Measured on iOS 27: the insets, corners and spacing (lists
/// passport, "Spec - geometry"), and on iOS 27.2 the card's [margin], the
/// text's inset and the grouped and plain layouts (lists passport, "Recheck"
/// and "Recheck: grouped and plain tables"). NEAR: a grouped or plain card
/// stops at the safe area's sides, where UIKit's rows run to the screen's edges
/// with their content inside the safe area; a plain header scrolls with its
/// rows, where UIKit's stays pinned at the bar while its section scrolls under
/// it, as a [GlassSliverListSection]'s does; its label stands 0.67 points
/// shorter than UIKit's 21.
///
/// See also:
///
///  * [GlassSliverListSection], which builds its rows lazily.
///  * [GlassListRow], its usual rows.
///  * [GlassListStyle], its look.
///  * `CupertinoListSection`, Flutter's iOS section.
class const GlassListSection({
  /// The rows on the card.
  required final List<Widget> children,

  /// The identity of each row, in the order of [children], which lets the
  /// rows animate as they come, go and move, and reorder (see
  /// [GlassSliverListSection.ids]); null for rows known by their place.
  ///
  /// With ids each row is a layer of its own, about two layers a row (the
  /// layer that moves it and its picture), which glass over the list, such
  /// as a bar's, replays as it reads what lies under it; without them the
  /// card's rows paint as one picture.
  final List<Object>? ids,

  /// How rows animate as they come, go and move, with [ids].
  final GlassListRowAnimation rowAnimation = GlassListRowAnimation.automatic,

  /// The outline level of the row of an id, with [ids]; see
  /// [GlassSliverListSection.outlineLevelOf].
  final int? Function(Object id)? outlineLevelOf,

  /// Called when the user drags a row from `fromIndex` to `toIndex`; the
  /// rows need [ids].
  final void Function(int fromIndex, int toIndex)? onReorderItem,

  /// The label above the card, usually a [Text]: 17 points semibold in the
  /// secondary color unless it sets its own style.
  final Widget? header,

  /// The label below the card, usually a [Text]: 13 points in the
  /// secondary color unless it sets its own style.
  final Widget? footer,

  /// Whether the rows draw the separators between them (UIKit
  /// `showsSeparators`, SwiftUI `listRowSeparator`); a row can say
  /// otherwise for itself ([GlassListRow.showsSeparator]).
  final bool showsSeparators = true,

  /// How the section lays out its card and rows.
  final GlassListLayout layout = GlassListLayout.insetGrouped,

  /// The look of the section and its rows, over the theme's.
  final GlassListStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates a section.
  this
    : assert(
        ids == null || ids.length == children.length,
        'One id per row.',
      ),
      assert(
        onReorderItem == null || ids != null,
        'Rows reorder by their ids.',
      ),
      assert(
        outlineLevelOf == null || ids != null,
        'An outline gives the levels of ids.',
      );

  /// How far a section's card stands in from the list's edges, past the
  /// safe area's sides, in points: what to line up a page's own content
  /// with the cards' edges by.
  static const double margin = 16;

  /// How far a row's text, the separators and the header and footer labels
  /// stand in from the card's leading edge, in points; and a row without an
  /// accessory ends its text as far in from the trailing edge.
  static const double _contentInset = 20;

  /// A [GlassListStyle] from plain values, like `GlassButton.styleFrom`: a
  /// color for every state, or its `disabled...` twin for a disabled row.
  static GlassListStyle styleFrom({
    Color? backgroundColor,
    Color? overlayColor,
    Color? separatorColor,
    Color? foregroundColor,
    Color? disabledForegroundColor,
    Color? secondaryColor,
    Color? disabledSecondaryColor,
    Color? iconColor,
    Color? disabledIconColor,
    Color? disclosureColor,
    Color? disabledDisclosureColor,
    Color? focusColor,
    Color? hoverColor,
    TextStyle? titleTextStyle,
    TextStyle? subtitleTextStyle,
    TextStyle? detailTextStyle,
    TextStyle? headerTextStyle,
    TextStyle? footerTextStyle,
    double? minRowHeight,
    EdgeInsetsGeometry? contentPadding,
    double? separatorIndent,
    double? separatorEndIndent,
    double? sectionMargin,
    double? sectionSpacing,
    GlassListRowBodyBuilder? builder,
  }) => GlassListStyle(
    backgroundColor: GlassStyle.allOrNull(backgroundColor),
    overlayColor: GlassStyle.allOrNull(overlayColor),
    separatorColor: GlassStyle.allOrNull(separatorColor),
    foregroundColor: GlassStyle.enabledOrDisabled(
      foregroundColor,
      disabledForegroundColor,
    ),
    secondaryColor: GlassStyle.enabledOrDisabled(
      secondaryColor,
      disabledSecondaryColor,
    ),
    iconColor: GlassStyle.enabledOrDisabled(iconColor, disabledIconColor),
    disclosureColor: GlassStyle.enabledOrDisabled(
      disclosureColor,
      disabledDisclosureColor,
    ),
    focusColor: focusColor,
    hoverColor: hoverColor,
    titleTextStyle: titleTextStyle,
    subtitleTextStyle: subtitleTextStyle,
    detailTextStyle: detailTextStyle,
    headerTextStyle: headerTextStyle,
    footerTextStyle: footerTextStyle,
    minRowHeight: minRowHeight,
    contentPadding: contentPadding,
    separatorIndent: separatorIndent,
    separatorEndIndent: separatorEndIndent,
    sectionMargin: sectionMargin,
    sectionSpacing: sectionSpacing,
    builder: builder,
  );

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: _SliverBox(
      sliver: _section(
        context,
        itemBuilder: (context, i) => children[i],
        itemCount: children.length,
        ids: ids,
        rowAnimation: rowAnimation,
        outlineLevelOf: outlineLevelOf,
        onReorderItem: onReorderItem,
        header: header,
        footer: footer,
        showsSeparators: showsSeparators,
        layout: layout,
        style: style,
        box: true,
      ),
    ),
  );
}

bool _endSeparator(GlassListLayout layout, Widget? footer) =>
    layout == GlassListLayout.plain && footer == null;

/// A [GlassListSection] as a sliver that builds its rows lazily, for a
/// long list in a [CustomScrollView].
///
/// UIKit: a `UITableView` section of many cells. SwiftUI: `Section` in a
/// `List`. Flutter: `SliverList.builder`.
///
/// It looks like [GlassListSection]: [header], the [itemCount] rows that
/// [itemBuilder] builds on one rounded card, [footer]. Rows are built only
/// while they are in view, each in a layer of its own. With [ids], a
/// change of the rows inside a `withSpring` animates as UIKit's table
/// animates `deleteRows`, `insertRows` and `moveRow` ([rowAnimation],
/// [RawGlassList]).
///
/// With [onReorderItem], rows reorder by hand in editing: below a
/// [GlassListEditing] that is editing, each [GlassListRow] shows UIKit's
/// reorder control at its trailing edge, whose touch lifts the row and
/// moves it with the finger. A lifted row stands above the others with a
/// shadow (black at 0.2, a blur of 16, 2 down) and its fill at 0.8, takes
/// the corners of the place it stands in and draws no separator; its
/// shadow falls as it lands, as UIKit's does. [onReorderItem] hears the
/// row's index and the index it takes, as Flutter's `onReorderItem`.
///
/// In the plain [layout] the header pins, as UIKit's plain table pins it: once
/// its place passes the bar's far edge (the scroll view's top outside a
/// `GlassContentScroll`) it stands there, clear, over the rows scrolling under
/// it, and the bar's edge effect grows by its height to cover them; the
/// section's last row pushes it up, and it fades over its height as it goes.
/// The edge effect keeps the height until the next header reaches the bar.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the lifted row's shadow (list
/// API passport, "Reorder drag") and the pinned header (lists passport,
/// "Recheck: grouped and plain tables"). Measured: the lifted row's fill at 0.8
/// (lists passport, "Table constants"). UIKit blurs what lies under the lifted
/// row's fill, which this fill does not.
///
/// See also:
///
///  * [GlassListSection], the box form.
///  * [RawGlassList], the rows it animates and reorders.
///  * [GlassListEditing], which puts its rows into editing.
///  * [SliverList], Flutter's lazy list.
class const GlassSliverListSection({
  /// Builds the row at an index, usually a [GlassListRow].
  required final IndexedWidgetBuilder itemBuilder,

  /// The number of rows.
  required final int itemCount,

  /// What identifies each row across changes of the rows, or null to
  /// identify them by position, which animates nothing.
  ///
  /// With ids each row is a layer of its own, about two layers a row (the
  /// layer that moves it and its picture), which glass over the list, such
  /// as a bar's, replays as it reads what lies under it.
  final List<Object>? ids,

  /// How a deleted row leaves and an inserted one arrives when [ids] change
  /// inside a `withSpring`, as UIKit's `UITableView.RowAnimation`; every row
  /// moves on UIKit's table spring (critically damped, 0.3) whatever spring the
  /// change came with.
  ///
  /// Measured (list API passport, "Table animations").
  final GlassListRowAnimation rowAnimation = GlassListRowAnimation.automatic,

  /// The outline level of the row of an id, as a UIKit section snapshot
  /// holds its hierarchy: 0 for a top row, one more for each level down,
  /// -1 for a row that heads the section without being a level of it (a
  /// [GlassListRow.header]), null for a row that takes no part in the
  /// outline. Needs [ids].
  ///
  /// An outline row's expansion brings the rows below it in from under it,
  /// and its collapse takes them back there, rows not built yet included;
  /// a [GlassListRow] without an `indentationLevel` of its own indents by
  /// its level.
  final int? Function(Object id)? outlineLevelOf,

  /// Called when a row dragged by its reorder control is dropped somewhere
  /// else, with the index it had and the index it takes once moved; null for
  /// rows that do not reorder.
  ///
  /// Needs [ids].
  final void Function(int fromIndex, int toIndex)? onReorderItem,

  /// The label above the card; see [GlassListSection.header].
  final Widget? header,

  /// The label below the card; see [GlassListSection.footer].
  final Widget? footer,

  /// Whether the rows draw the separators between them.
  ///
  /// See [GlassListSection.showsSeparators].
  final bool showsSeparators = true,

  /// How the section lays out its card and rows.
  ///
  /// See [GlassListSection.layout].
  final GlassListLayout layout = GlassListLayout.insetGrouped,

  /// The look of the section and its rows, over the theme's.
  final GlassListStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates a section of [itemCount] rows built by [itemBuilder].
  this
    : assert(ids == null || ids.length == itemCount, 'One id per row.'),
      assert(
        onReorderItem == null || ids != null,
        'Rows reorder by their ids.',
      ),
      assert(
        outlineLevelOf == null || ids != null,
        'An outline gives the levels of ids.',
      );

  @override
  Widget build(BuildContext context) => _section(
    context,
    itemBuilder: itemBuilder,
    itemCount: itemCount,
    ids: ids,
    rowAnimation: rowAnimation,
    outlineLevelOf: outlineLevelOf,
    onReorderItem: onReorderItem,
    header: header,
    footer: footer,
    showsSeparators: showsSeparators,
    layout: layout,
    style: style,
    box: false,
  );
}

/// A list section as slivers, the one core of both sections. In a viewport
/// a plain section's header pins and each row of a lazy list is its own
/// layer; in a [box] the rows of a list without ids paint with the section,
/// as one picture, and nothing pins.
Widget _section(
  BuildContext context, {
  required IndexedWidgetBuilder itemBuilder,
  required int itemCount,
  required List<Object>? ids,
  required GlassListRowAnimation rowAnimation,
  required int? Function(Object id)? outlineLevelOf,
  required void Function(int fromIndex, int toIndex)? onReorderItem,
  required Widget? header,
  required Widget? footer,
  required bool showsSeparators,
  required GlassListLayout layout,
  required GlassListStyle? style,
  required bool box,
}) {
  final look = _sectionLook(context, style, layout);
  Widget piece(BuildContext context, int i) => _SliverRow(
    index: i,
    count: itemCount,
    layout: layout,
    look: look,
    separators: showsSeparators,
    endSeparator: _endSeparator(layout, footer),
    fills: ids != null,
    row: itemBuilder(context, i),
  );

  final indexOf = {for (final (i, id) in (ids ?? const []).indexed) id: i};
  final pins = !box && layout == GlassListLayout.plain && header != null;
  final scope = pins ? PinnedHeaderScope.maybeOf(context) : null;
  final slivers = [
    if (pins) ...[
      SliverToBoxAdapter(child: SizedBox(height: layout.headerGap)),
      PinnedSectionHeader(
        scope: scope,
        child: _SectionLabel.header(
          look: look,
          layout: layout,
          label: header,
          afterGap: true,
        ),
      ),
    ] else
      SliverToBoxAdapter(
        child: _SectionLabel.header(
          look: look,
          layout: layout,
          label: header,
        ),
      ),
    if (ids case final ids?)
      RawGlassList(
        ids: ids,
        planner: ListRowPlanner(
          rowAnimation: rowAnimation,
          levelOf: outlineLevelOf,
        ),
        onReorderItem: onReorderItem,
        itemBuilder: (context, id) => piece(context, indexOf[id]!),
      )
    else
      _SliverCardFill(
        fill: _cardFill(context, look).$1,
        corners: layout == GlassListLayout.insetGrouped
            ? const BorderRadius.all(Radius.circular(_Metrics.cornerRadius))
            : BorderRadius.zero,
        rows: SliverList.builder(
          itemCount: itemCount,
          itemBuilder: piece,
          addRepaintBoundaries: !box,
        ),
      ),
    SliverToBoxAdapter(
      child: _SectionLabel.footer(
        look: look,
        layout: layout,
        label: footer,
      ),
    ),
  ];
  final section = SliverPadding(
    padding: _sectionMargin(context, layout, look),
    sliver: pins
        ? PinnedSectionLayout(
            headers: scope?.headers,
            gap: layout.headerGap,
            slivers: slivers,
          )
        : SliverMainAxisGroup(slivers: slivers),
  );
  return SwipeGroup(
    child: GlassTheme(
      data: GlassThemeData(
        styles: [
          GlassSwipeActionsStyle(
            revealColor:
                GlassTheme.styleOf<GlassSwipeActionsStyle>(
                  context,
                )?.revealColor ??
                (layout == GlassListLayout.plain
                    ? GlassColors.systemBackground
                    : GlassColors.systemGroupedBackground),
          ),
        ],
      ),
      child: box
          ? section
          : GlassSectionIndexTarget(
              offset: header != null ? layout.headerGap : 0,
              sliver: section,
            ),
    ),
  );
}

/// A row of a [GlassSliverListSection] on its piece of the card: the
/// corners and separator of the place it stands in, a dragged row's new
/// place counted, and a lifted row's look.
class const _SliverRow({
  required final int index,
  required final int count,
  required final GlassListLayout layout,
  required final GlassListStyle look,
  required final bool separators,
  required final bool endSeparator,
  required final bool fills,
  required final Widget row,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(_Metrics.cornerRadius);
    final at = RawGlassList.positionOf(context) ?? index;
    final last = at == count - 1;
    final lift = RawGlassList.liftOf(context);
    final corners = BorderRadius.vertical(
      top: at == 0 ? radius : Radius.zero,
      bottom: last ? radius : Radius.zero,
    );
    return _LiftShadow(
      lift: lift,
      radius: layout == GlassListLayout.insetGrouped
          ? corners
          : BorderRadius.zero,
      child: _card(
        context,
        layout: layout,
        look: look,
        separators: separators,
        radius: corners,
        top: at == 0,
        bottom: last,
        fills: fills,
        lifted: lift != null,
        child: _RowCorners(
          corners: layout == GlassListLayout.insetGrouped
              ? corners
              : BorderRadius.zero,
          child: _RowPlace(
            last: last,
            separators: separators && lift == null,
            layout: layout,
            endSeparator: endSeparator,
            look: look,
            child: row,
          ),
        ),
      ),
    );
  }
}

// The corners of a row's piece of its section's card: the card's where the
// row is its first or last, so the row's focus ring and fills follow them.
class const _RowCorners({
  required final BorderRadius corners,
  required super.child,
}) extends InheritedWidget {
  static BorderRadius of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RowCorners>()?.corners ??
      BorderRadius.zero;

  @override
  bool updateShouldNotify(_RowCorners oldWidget) =>
      oldWidget.corners != corners;
}

GlassListStyle _sectionLook(
  BuildContext context,
  GlassListStyle? style, [
  GlassListLayout layout = GlassListLayout.insetGrouped,
]) {
  final colors = GlassTheme.colorsOf(context);
  final GlassResolvedColorScheme(:label, tertiaryLabel: tertiary) = colors;
  return GlassTheme.resolveStyle(
    context,
    style,
    GlassListStyle(
      backgroundColor: WidgetStatePropertyAll(
        layout == GlassListLayout.plain
            ? GlassColors.systemBackground
            : GlassColors.secondarySystemGroupedBackground,
      ),
      overlayColor: const WidgetStatePropertyAll(GlassColors.systemGray4),
      separatorColor: const WidgetStatePropertyAll(
        GlassColors.separator,
      ),
      foregroundColor: WidgetStateMapper<Color?>({
        WidgetState.disabled: tertiary,
        WidgetState.any: label,
      }),
      secondaryColor: WidgetStateMapper<Color?>({
        WidgetState.disabled: colors.quaternaryLabel,
        WidgetState.any: colors.secondaryLabel,
      }),
      iconColor: WidgetStateMapper<Color?>({
        WidgetState.disabled: tertiary,
        WidgetState.any: GlassTheme.tintOf(context),
      }),
      disclosureColor: WidgetStatePropertyAll(tertiary),
    ),
  );
}

/// The metrics of an inset grouped list on a 402 point screen (list
/// passport, simulator view tree and screenshots).
abstract final class _Metrics() {
  /// The corner radius of a section's card, fitted to its outline (0.3
  /// pt); its corners are continuous.
  static const double cornerRadius = 26;

  /// The alpha of the tint a row focused from the keyboard fills with,
  /// under the system's focus ring (list API passport, background
  /// configuration states).
  static const double focusFill = 0.12;

  /// The trailing inset of a row's control and of the disclosure chevron.
  static const double accessoryInset = 20;

  /// The trailing inset of a checkmark: 2.5 inside the [accessoryInset] up
  /// to the largest text size, on it at accessibility sizes.
  static const double checkmarkInset = 22.5;

  /// The trailing inset of an info button without a chevron after it.
  static const double infoInset = 19.17;

  /// The gap between a row's title and its detail, and between the text
  /// and the accessory.
  static const double gap = 8;

  /// The space between a row's text and the detail under it: 4 at the
  /// third accessibility text size, where a value row is 131 tall and its
  /// detail starts 67.5 down, under a title line 48 tall and 15.5 down.
  static const double stackedDetailGap = 4;

  /// The height of a single-line row at the default text size.
  static const double minRowHeight = 53;

  /// The least height of a row at [scale]: [minRowHeight] at the default
  /// text size, growing with the body line height, point for point, up to
  /// the XXXL size (lists passport: the body line height, capped at XXXL, plus
  /// 30; the measured 53 at the default size sets where it starts).
  static double minRowHeightFor(GlassTextScale scale) {
    const body = GlassTextRole.body;
    final line = math.min(
      body.lineHeightFor(scale.scaler),
      body.lineHeights[6],
    );
    return minRowHeight + line - body.lineHeights[3];
  }

  /// The space above and below a row's text.
  static const double rowPadding = 15.5;

  /// The least height of a section's header row (UIKit's
  /// `headerMode .firstItemInSection`, iOS 27.2 simulator).
  static const double headerRowHeight = 40.33;

  /// The space above and below a header row's title.
  static const double headerRowPadding = 10;

  /// The width of the leading slot, which centers a symbol 28 points from
  /// the card's edge.
  static const double leadingWidth = 24;

  /// The gap after the leading slot.
  static const double leadingGap = 16;

  /// The point size of a row's leading symbol at the default text size.
  static const double leadingIconSize = 22;

  /// The width of the leading slot where body text is [body] points: the
  /// text after it starts at 60, 62.33, 64.33 and 67.67 points from the
  /// card's edge from Large to the largest size before the accessibility
  /// ones, which keep the largest (iOS 27.2 simulator).
  static double leadingWidthAt(double body) =>
      _leadingWidths[_stepAt(body, _largestStandardStep)];

  static const List<double> _leadingWidths = [
    leadingWidth,
    26.33,
    28.33,
    31.67,
  ];

  /// The leading symbol's point size where body text is [body] points: it
  /// grows with the text, as a system symbol does, up to the largest size
  /// before the accessibility ones.
  static double leadingIconSizeAt(double body) =>
      leadingIconSize *
      (body.clamp(_fromLarge.first, _fromLarge[_largestStandardStep]) /
          _fromLarge.first);

  // Body text's sizes from the default setting, Large, up.
  static final List<double> _fromLarge = GlassTextRole.body.sizes.sublist(
    GlassTextRole.body.sizes.indexOf(GlassTextRole.body.size),
  );

  // The settings from Large to the largest before the accessibility ones.
  static const int _largestStandardStep = 3;

  // How many settings past Large body text of [body] points is, at most
  // [last]: the largest whose size it reaches within half a point.
  static int _stepAt(double body, int last) {
    var step = 0;
    while (step < last && body + 0.5 >= _fromLarge[step + 1]) {
      step++;
    }
    return step;
  }

  /// The thickness of a separator.
  static const double separatorThickness = 1;

  /// Where a row's text starts in editing, past its edit control, in every
  /// layout (list API passport, the three table styles).
  static const double editingInset = 60;

  /// The opacity of a lifted row's fill: UIKit's lifted fill reads
  /// (252,252,253) over systemGroupedBackground and white over a white row
  /// (list API passport, reorder drag).
  static const double liftedFill = 0.8;

  /// A stock card on glass: the glass under it 0.06 of full white darker
  /// in light and lighter in dark, opaque (iOS 27.2 draws the cell's white
  /// through a vibrant colour matrix over a sheet's glass).
  static const cardVibrancy = GlassVibrancy(light: -15.3, dark: 15.3);

  /// A row's press on a stock card on glass: iOS 27.2 draws the selected
  /// cell as the glass under it 0.12 darker in light and 0.11 lighter in
  /// dark, the card 0.06 either way, so over the card the press shifts it
  /// the rest of the way.
  static const pressVibrancy = GlassVibrancy(light: -15.3, dark: 12.75);

  /// A lifted row's shadow: black at 0.2, a blur of 16, 2 down (UIKit's
  /// lift view, list API passport).
  static const double liftShadowOpacity = 0.2;
  static const double liftShadowBlur = 16;
  static const double liftShadowOffset = 2;

  /// UIKit's reorder control: 27 wide, the row's height, its end 20 from the
  /// card's edge in every layout, with a value ending 8 before it; its glyph
  /// three lines 1.33 thick, 4.67 apart.
  static const double gripWidth = 27;
  static const double gripEndInset = 20;
  static const double gripGap = 8;

  /// Where a row's edit control starts from the card's leading edge.
  static const double editMarkStart = 19.17;

  /// The box of a row's edit control, and the circle drawn in it.
  static const double editMarkBox = 25.67;
  static const double editMarkCircle = 22;

  /// The least start of a separator from the card's leading edge: a grouped
  /// or plain row's text starts 16 in and its separator 20.
  static const double separatorStart = 20;

  /// The space above a section header's label.
  static const double headerTop = 11.67;

  /// The space between a section header's label and its card.
  static const double headerBottom = 6;

  /// The space above a card without a header.
  static const double noHeaderTop = 17.67;

  /// The space between a card and its footer's label.
  static const double footerTop = 7.67;

  /// The space below a section footer's label.
  static const double footerBottom = 6.67;

  /// The space below a card without a footer.
  static const double noFooterBottom = 17.33;

  /// The size of the disclosure chevron's glyph box at the default text
  /// size.
  static const Size chevronSize = Size(10.33, 14);

  /// The box of a checkmark at the default text size.
  static const Size checkmarkSize = Size(19, 17.33);

  /// The chevron's and the checkmark's boxes at each text size from Large
  /// to the fifth accessibility size; below Large they keep Large's. The
  /// checkmark draws a scale smaller from the third accessibility size on
  /// (iOS 27.2 simulator).
  static const List<(Size, Size)> _marks = [
    (chevronSize, checkmarkSize),
    (Size(12, 16), Size(21.67, 19.67)),
    (Size(12.67, 17.67), Size(24, 21.33)),
    (Size(14, 19.67), Size(26.33, 24)),
    (Size(17.33, 23.67), Size(31.33, 28.67)),
    (Size(20.33, 28), Size(37.33, 34.33)),
    (Size(24.33, 33.67), Size(36, 32.67)),
    (Size(28.33, 39.67), Size(42.33, 38.67)),
    (Size(32, 44.67), Size(48, 43.33)),
  ];

  /// The chevron's and the checkmark's boxes where body text is [body]
  /// points: those of the largest text size at or under it.
  static ({Size chevron, Size checkmark}) marksAt(double body) {
    final marks = _marks[_stepAt(body, _marks.length - 1)];
    return (chevron: marks.$1, checkmark: marks.$2);
  }

  /// The diameter of an info button's circle.
  static const double infoSize = 25.67;

  /// How far each outline level moves a row's content in (UIKit's
  /// `indentationWidth`).
  static const double indentationWidth = 10;

  /// The content inset of an indented row, before its levels: UIKit drops
  /// the 20 point margin to 16 once a row is indented, so text stands at
  /// 36, 42 and 52 on a card at 16 for levels 0, 1 and 2.
  static const double indentedInset = 16;

  /// The side of an outline row's disclosure button.
  static const double outlineSize = 44;

  /// How far an outline row's disclosure button ends from the row's end.
  static const double outlineEndInset = 5;

  /// The text role of a row's title and detail.
  static const body = GlassTextRole.body;

  /// The text role of the line under a row's title.
  static const subtitle = GlassTextRole.subheadline;

  /// The text role of a section's header and of a header row's title.
  static const header = GlassTextRole.headline;

  /// The text role of a section's footer.
  static const footer = GlassTextRole.footnote;
}
