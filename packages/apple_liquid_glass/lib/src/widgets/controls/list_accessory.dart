part of 'list.dart';

/// When a [GlassListAccessory] shows.
///
/// A row edits while its list edits and the row shows an edit control, its
/// own ([GlassListAccessory.delete], [GlassListAccessory.insert]) or one
/// its list implies (the reorder grip, the selection circle). A row with no
/// edit control in an editing list does not edit and keeps its accessories.
///
/// UIKit: `UICellAccessory.DisplayedState`.
enum GlassListAccessoryDisplay() {
  /// Whether or not the row edits.
  always,

  /// Only while the row edits.
  whenEditing,

  /// Only while the row does not edit.
  whenNotEditing,
}

enum _AccessoryKind() {
  disclosureIndicator,
  checkmark,
  detail,
  outlineDisclosure,
  custom,
  delete,
  insert,
  reorder,
  multiselect;

  bool get edits => index >= delete.index;
}

/// One accessory of a [GlassListRow], in its [GlassListRow.accessories].
///
/// The row lays its trailing accessories out at its end in the order it
/// lists them, with the gaps and end insets UIKit's cell gives them; the
/// edit controls ([GlassListAccessory.delete], [GlassListAccessory.insert],
/// [GlassListAccessory.multiselect]) stand at its leading side and the
/// reorder grip at its end, as UIKit places them. Each shows as its
/// [displayed] says, and not at all while [hidden].
///
/// The checkmark and the info button are drawn in the row's icon color, with
/// the ink and strokes of UIKit's `checkmark` and `info.circle` symbols.
/// NEAR: the info button and the edit controls draw a table's glyphs, the
/// detail button's 21.67 points of ink and the edit control's 22 point
/// circle; a collection view list's `detail`, delete, insert and multiselect
/// accessories draw 17 points of ink.
///
/// UIKit: `UICellAccessory`. SwiftUI: a `NavigationLink`'s chevron and the
/// edit mode's controls. Flutter: `CupertinoListTile.trailing` with
/// `CupertinoListTileChevron`.
///
/// Measured on the iOS 27.2 simulator (lists passport, "Accessory glyphs,
/// outline rows and expand animation"; list-config-api passport,
/// "Accessories in a cell").
@immutable
class GlassListAccessory {
  /// The disclosure chevron of a row that pushes a screen.
  const GlassListAccessory.disclosureIndicator({
    this.displayed = GlassListAccessoryDisplay.whenNotEditing,
    this.hidden = false,
  }) : _kind = _AccessoryKind.disclosureIndicator,
       onPressed = null,
       semanticLabel = null,
       confirm = null,
       child = null,
       statesController = null,
       focusNode = null;

  /// A checkmark: the row is the chosen one of a list of options.
  const GlassListAccessory.checkmark({
    this.displayed = GlassListAccessoryDisplay.whenNotEditing,
    this.hidden = false,
  }) : _kind = _AccessoryKind.checkmark,
       onPressed = null,
       semanticLabel = null,
       confirm = null,
       child = null,
       statesController = null,
       focusNode = null;

  /// An info button; a tap on it calls [onPressed] instead of the row's
  /// [GlassListRow.onPressed], and a screen reader reads [semanticLabel].
  ///
  /// Before a [GlassListAccessory.disclosureIndicator] it is UIKit's
  /// `detailDisclosureButton`.
  const GlassListAccessory.detail({
    this.onPressed,
    this.semanticLabel,
    this.statesController,
    this.focusNode,
    this.displayed = GlassListAccessoryDisplay.whenNotEditing,
    this.hidden = false,
  }) : _kind = _AccessoryKind.detail,
       confirm = null,
       child = null;

  /// The chevron of an outline row whose children it shows and hides: in a
  /// 44 point button 5 points from the row's end, in the secondary color,
  /// pointing forward and turning down while [GlassListRow.expanded].
  ///
  /// A tap on it calls [onPressed], which usually turns
  /// [GlassListRow.expanded] and adds or removes the child rows; a screen
  /// reader reads [semanticLabel], or expand and collapse.
  ///
  /// Measured on the iOS 27.2 simulator (lists passport, "headerMode
  /// .firstItemInSection and outline rows").
  const GlassListAccessory.outlineDisclosure({
    this.onPressed,
    this.semanticLabel,
    this.statesController,
    this.focusNode,
    this.displayed = GlassListAccessoryDisplay.whenNotEditing,
    this.hidden = false,
  }) : _kind = _AccessoryKind.outlineDisclosure,
       confirm = null,
       child = null;

  /// The app's own [child] at the row's end, before the row's glyphs, on the
  /// card's color: a label, a switch, a pop-up button.
  const GlassListAccessory.custom(
    Widget this.child, {
    this.displayed = GlassListAccessoryDisplay.whenNotEditing,
    this.hidden = false,
  }) : _kind = _AccessoryKind.custom,
       onPressed = null,
       semanticLabel = null,
       confirm = null,
       statesController = null,
       focusNode = null;

  /// The red minus of a row the user may delete, shown while its list
  /// edits: a tap on it opens the row's trailing Delete action, which calls
  /// [onPressed] once [confirm] answers true where there is one.
  const GlassListAccessory.delete({
    required VoidCallback this.onPressed,
    this.confirm,
    this.hidden = false,
    this.statesController,
    this.focusNode,
  }) : _kind = _AccessoryKind.delete,
       displayed = GlassListAccessoryDisplay.whenEditing,
       semanticLabel = null,
       child = null;

  /// The green plus of a row the user may insert, shown while its list
  /// edits: a tap on it calls [onPressed].
  const GlassListAccessory.insert({
    required VoidCallback this.onPressed,
    this.hidden = false,
    this.statesController,
    this.focusNode,
  }) : _kind = _AccessoryKind.insert,
       displayed = GlassListAccessoryDisplay.whenEditing,
       semanticLabel = null,
       confirm = null,
       child = null;

  /// The reorder grip, which a row in a list that reorders shows while the
  /// list edits whether or not it lists it; list it [hidden] to keep a row
  /// in place.
  const GlassListAccessory.reorder({
    this.hidden = false,
  }) : _kind = _AccessoryKind.reorder,
       displayed = GlassListAccessoryDisplay.whenEditing,
       onPressed = null,
       semanticLabel = null,
       confirm = null,
       child = null,
       statesController = null,
       focusNode = null;

  /// The selection circle, which a row with a value shows while its list
  /// edits and selects whether or not it lists it; list it [hidden] to keep
  /// a row out of the selection.
  const GlassListAccessory.multiselect({
    this.hidden = false,
  }) : _kind = _AccessoryKind.multiselect,
       displayed = GlassListAccessoryDisplay.whenEditing,
       onPressed = null,
       semanticLabel = null,
       confirm = null,
       child = null,
       statesController = null,
       focusNode = null;

  final _AccessoryKind _kind;

  /// When the accessory shows: an edit control
  /// ([GlassListAccessory.delete], [GlassListAccessory.insert],
  /// [GlassListAccessory.reorder], [GlassListAccessory.multiselect]) only
  /// while the row edits.
  final GlassListAccessoryDisplay displayed;

  /// Whether the accessory does not show at all (UIKit's `isHidden`).
  final bool hidden;

  /// Called when the accessory is pressed: the info button, the outline
  /// chevron, the insert control, or the Delete action of the delete one.
  final VoidCallback? onPressed;

  /// What a screen reader reads for the info button or the outline chevron.
  final String? semanticLabel;

  /// Asked before the delete control's Delete action calls [onPressed]; an
  /// answer of false keeps the row.
  final Future<bool> Function()? confirm;

  /// The app's widget of a [GlassListAccessory.custom].
  final Widget? child;

  /// Where the button this accessory shows writes its states, or null for its
  /// own: the info button, the outline chevron, or the delete or insert disc
  /// while the list edits.
  final WidgetStatesController? statesController;

  /// The focus node of the button this accessory shows, or null for its own:
  /// the info button, the outline chevron, or the delete or insert disc while
  /// the list edits.
  final FocusNode? focusNode;

  bool _showsWhile({required bool edits}) =>
      !hidden &&
      switch (displayed) {
        GlassListAccessoryDisplay.always => true,
        GlassListAccessoryDisplay.whenEditing => edits,
        GlassListAccessoryDisplay.whenNotEditing => !edits,
      };
}
