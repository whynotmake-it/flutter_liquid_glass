part of 'list.dart';

/// A row of an inset grouped list: a title with an optional subtitle,
/// symbol, value, control and accessory.
///
/// UIKit: a `UITableViewCell` with a `UIListContentConfiguration` (cell,
/// subtitle cell, value cell). SwiftUI: a row of a `List`. Flutter:
/// `CupertinoListTile`.
///
/// Pass a [title], or a [child] that fills the text area instead. Add a
/// [subtitle], a [leading] symbol, a [detail] value, and [accessories]: a
/// control such as a `GlassSwitch`, the disclosure chevron, the edit
/// controls. With [onPressed] the row is a button; [enabled] false turns it
/// off. Put rows in a [GlassListSection], which draws the card and the
/// separators.
///
/// ```dart
/// GlassListRow(
///   leading: const Icon(CupertinoIcons.bell),
///   title: const Text('Notifications'),
///   subtitle: const Text('Sounds, badges'),
///   accessories: const [GlassListAccessory.disclosureIndicator()],
///   onPressed: () => debugPrint('open notifications'),
/// )
/// ```
///
/// It draws no glass on any renderer: a row looks the same under the
/// liquid, fake and flat renderers and with no `GlassScope` above.
///
/// The [title] reads 17 points in the label color with an optional 15 point
/// [subtitle] below it; a [detail] in the secondary color sits at the trailing
/// edge when the text and the detail fit side by side on one line each, and 4
/// points under the text, from its start, when they do not and at the
/// accessibility text sizes, as UIKit's value cell stacks them; a [leading]
/// symbol takes a 24 point slot where the text would start and moves the text
/// and the separator 40 points further in; a leading image wider than the
/// slot widens it and moves the text and separator along. A custom
/// accessory (`GlassListAccessory.custom`) and the chevron end 20 points from
/// the card's edge, a 19 x 17.33 checkmark 22.5 and a 25.67 info button
/// 19.17, centered in the row as UIKit centers an accessory view. The
/// accessories take their room first and the text the rest, as UIKit's
/// content view ends where the first accessory begins; where they would
/// leave the text less than half the row, the text keeps its longest word,
/// up to half the row, and an app's accessory narrows to what is left, as a
/// compact date picker shows its numeric date: no accessory runs past the
/// row.
/// A single-line row is 53 points tall, and each line of
/// text is as tall as UIKit makes a label: its line height rounded up to
/// the device pixel. The text styles of [GlassListStyle] and its
/// [GlassListStyle.minRowHeight] change these sizes for an app's own type.
///
/// A pressable row fills with its overlay color while a finger is down on
/// it, with UIKit's timing: inside a scroll view after its 0.15 s touch
/// delay, gone at once when a scroll takes the touch, faded out over 0.5 s
/// after a tap. Space and Enter press it. [onLongPress] is called when a
/// finger holds the row still for 0.5 s; the fill then goes at once and the
/// release presses nothing. A row with [onLongPress] alone does not fill. A
/// [selected] row keeps that fill
/// whatever touches do, pressable or not, and a screen reader reads it as
/// selected; when it stops being selected the fill fades out as after a tap.
/// Its text keeps the label color. Focused from the keyboard it
/// draws Flutter's Cupertino focus ring inside its edge, where the card
/// clips, and a mouse over it fills it with half its overlay color; its
/// info button does the same around its circle. A row that is not
/// [enabled] ignores touches and dims its text and leading symbol as
/// UIKit's content configuration does: the title and the symbol take the
/// tertiary label of [GlassTheme.colorsOf], the subtitle and detail its
/// quaternary label; its control, accessory and fill keep their look. A
/// row without [onPressed] is not disabled and keeps its colors. Inside a
/// section the row draws the separator below itself, except on the
/// section's last row (a plain section's last row draws one unless a footer
/// follows). Right-to-left text mirrors the row and the chevron.
///
/// Below a [GlassListEditing] that is editing, a row listing
/// [GlassListAccessory.delete] or [GlassListAccessory.insert] or, where the
/// editing selects, with an [id] shows its edit control and moves its text
/// to 60 points; see [GlassListEditing]. In a [GlassSliverListSection] whose
/// rows reorder it also shows the reorder control at its trailing edge
/// ([GlassListAccessory.reorder]).
///
/// Fidelity. Measured on iOS 27: the sizes and insets (lists passport, "Spec -
/// geometry" and "Recheck"). Measured on the iOS 27.2 simulator: the selected
/// fill (inset grouped: a full-bleed rectangle in the overlay color, light,
/// dark and Increase Contrast; lists passport, "Colors"), the disabled colors
/// in light mode (dark takes the same label colors; states passport, "Disabled
/// recheck") and the stacked detail at the third accessibility text size (its
/// leading edge not measured; lists passport, "Traits"). Measured: the touch
/// delay and the fade of the press (lists passport, "Not reproduced / open").
/// The width at which a detail leaves the side of the text is UIKit's
/// documented rule (`prefersSideBySideTextAndSecondaryText`), not measured. Not
/// measured either: the place of a leading image wider than 24 points, the
/// room the text keeps beside accessories that want the whole row, the
/// disabled accessories, and the focus ring and hover response, which are
/// approximations of the platform.
///
/// See also:
///
///  * [RawGlassListRow], the core it is built on.
///  * [GlassListStyle], its look.
///  * [GlassListSection], the card it stands on.
///  * [GlassSwipeActions], which gives it swipe actions.
///  * `CupertinoListTile`, Flutter's iOS row.
class const GlassListRow({
  /// The primary text, usually a [Text].
  final Widget? title,

  /// The secondary line below [title].
  final Widget? subtitle,

  /// The value in the secondary color: at the trailing edge, or under the
  /// text when the two do not fit side by side.
  final Widget? detail,

  /// The symbol or image before the text, usually an [Icon]; 22 points in the
  /// icon color unless it sets its own.
  ///
  /// It keeps its own size.
  final Widget? leading,

  /// The row's accessories: its trailing glyphs and the app's own widgets
  /// in the order it lists them, and the edit controls it shows while its
  /// list edits. A row in a list that reorders shows the reorder grip, and a
  /// row with an [id] in a list that edits and selects the selection
  /// circle, unless it lists that accessory itself; at most one info button
  /// or outline chevron, and not a delete and an insert control together.
  final List<GlassListAccessory> accessories = const [],

  /// Content that fills the text area instead of [title] and [subtitle].
  final Widget? child,

  /// Called when the row is pressed; null, with [onLongPress] null too,
  /// makes the row inert.
  final VoidCallback? onPressed,

  /// Called when a finger holds the row for 0.5 s, as a
  /// `UILongPressGestureRecognizer` on a cell sees it.
  ///
  /// Measured: the recognizer's default of 0.5 s.
  final VoidCallback? onLongPress,

  /// Whether the row takes presses.
  final bool enabled = true,

  /// Whether the row is the selected one, such as the page a sidebar shows
  /// now (UIKit `isSelected` in a table that keeps its selection): it keeps
  /// its overlay fill until this turns false.
  final bool selected = false,

  /// Whether a separator stands below the row, or null for its section's
  /// choice ([GlassListSection.showsSeparators]); the last row of a section
  /// has none, but in a plain section without a footer.
  final bool? showsSeparator,

  /// The look, over the section's and the theme's.
  final GlassListStyle? style,

  /// Where the row writes its states, or null for its own.
  final WidgetStatesController? statesController,

  /// The row's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the row takes focus when it first appears.
  final bool autofocus = false,

  /// What identifies the row in a [GlassListEditing.selection] and to a
  /// [GlassListContextMenu]; null for the id the row has in its section's
  /// `ids`, which an id given here must equal. In editing that selects, a
  /// row with an id shows a ring at its leading side, filled with a check
  /// while selected, and a tap on the row selects or deselects it.
  final Object? id,

  /// Whether an outline row shows its children: its
  /// [GlassListAccessory.outlineDisclosure] chevron points down, turning there
  /// and back on the critically damped 0.25 s spring of UIKit's collection view
  /// lists.
  ///
  /// The child rows themselves come and go as the list's rows do, on its table
  /// spring.
  ///
  /// Measured (list API passport, "Collection view lists animate on a faster
  /// spring").
  final bool expanded = false,

  /// How deep in an outline the row stands: each level moves its content,
  /// separator and edit control 10 points in, and an indented row's content
  /// inset drops from 20 to 16 points, as UIKit's `indentationLevel` does.
  ///
  /// Null for the level its section's `outlineLevelOf` gives the row's id,
  /// which a level given here must equal; 0 outside an outline.
  ///
  /// Measured on the iOS 27.2 simulator (lists passport, "headerMode
  /// .firstItemInSection and outline rows").
  final int? indentationLevel,

  /// Whether the row heads its section, as the first item of a UIKit list whose
  /// `headerMode` is `.firstItemInSection` does, usually with a
  /// [GlassListAccessory.outlineDisclosure] over the rows it holds: at least
  /// 40.33 points tall, its title 17 point semibold in the secondary color 10
  /// points from its top and bottom.
  ///
  /// It does not count as an outline level: its children stand at level 0.
  ///
  /// Measured on the iOS 27.2 simulator (lists passport, "headerMode
  /// .firstItemInSection and outline rows").
  final bool header = false,
  super.key,
}) extends StatefulWidget {
  /// Creates a row.
  this
    : assert(
        indentationLevel == null || indentationLevel >= 0,
        'A level is 0 or more.',
      ),
      assert(
        title != null || child != null,
        'A row needs a title or a child.',
      );

  @override
  State<GlassListRow> createState() => _GlassListRowState();
}

// The control a row in editing shows at its leading side.
enum _EditKind() {
  delete,
  insert,
  select,
}

class _GlassListRowState() extends State<GlassListRow> {
  final _swipe = GlassSwipeActionsController();

  // The width of the leading slot, which moves the separator's start.
  final _leadingWidth = ValueNotifier<double>(_Metrics.leadingWidth);

  // The change into and out of editing, made the first time the row goes
  // into editing, and the controls it shows while it runs, kept until the
  // row rests out of editing.
  ListEditMotion? _editMotion;
  MotionSelection<double>? _editProgress;
  MotionSelection<bool>? _editGone;
  bool? _editing;
  _EditKind? _shownEdit;
  bool _shownGrip = false;

  ListEditMotion get _edit {
    if (_editMotion case final motion?) return motion;
    final motion = _editMotion = ListEditMotion(
      clock: MotionClockScope.of(context),
    );
    _editProgress = motion.select(
      (m) => m.progress.valueAt(m.now).clamp(0.0, 1.0),
    );
    _editGone = motion.select((m) => m.restsOut)..addListener(_editEnded);
    return motion;
  }

  // The turn of an outline row's chevron, made the first time the row
  // shows one, following [GlassListRow.expanded] from then on.
  OutlineDisclosureMotion? _outline;
  MotionSelection<double>? _outlineTurnValue;

  ValueListenable<double> get _outlineTurn {
    final motion = _outline ??= OutlineDisclosureMotion(
      expanded: widget.expanded,
      clock: MotionClockScope.of(context),
    );
    motion.expand(motion.clock.now, expanded: widget.expanded);
    return _outlineTurnValue ??= motion.select(
      (m) => m.turn.valueAt(m.now),
    );
  }

  // How far into editing the row is: 0 for a row never edited.
  ValueListenable<double> get _progress =>
      _editProgress ?? const AlwaysStoppedAnimation<double>(0);

  @override
  void dispose() {
    _editGone?.removeListener(_editEnded);
    _swipe.dispose();
    _leadingWidth.dispose();
    super.dispose();
  }

  void _editEnded() {
    if (!mounted || !(_editGone?.value ?? false) || (_editing ?? false)) {
      return;
    }
    if (_shownEdit == null && !_shownGrip) return;
    setState(() {
      _shownEdit = null;
      _shownGrip = false;
    });
  }

  // Into or out of editing: at once at the first build, on the table
  // spring after.
  void _syncEdit({required _EditKind? edit, required bool grip}) {
    final editing = edit != null || grip;
    if (edit != null) _shownEdit = edit;
    if (grip) _shownGrip = true;
    if (_editing == editing) return;
    final first = _editing == null;
    _editing = editing;
    if (first && !editing) return;
    final motion = _edit;
    motion.edit(motion.clock.now, editing: editing, animated: !first);
  }

  void _measureLeading(double t, Size size) => _leadingWidth.value = size.width;

  GlassListAccessory? _listed(_AccessoryKind kind) => widget.accessories
      .where((accessory) => accessory._kind == kind)
      .firstOrNull;

  // How far the trailing glyphs [after] one and the end inset of the [last]
  // one stand from the row's end: UIKit's end inset of the glyph that ends
  // the row, and the gaps and widths of those after.
  static double _trailingInset(
    List<GlassListAccessory> after, {
    required GlassListAccessory last,
    required ({Size chevron, Size checkmark}) glyphs,
    required bool accessibility,
  }) {
    final end = switch (last._kind) {
      _AccessoryKind.outlineDisclosure => _Metrics.outlineEndInset,
      _AccessoryKind.checkmark =>
        accessibility ? _Metrics.accessoryInset : _Metrics.checkmarkInset,
      _AccessoryKind.detail => _Metrics.infoInset,
      _ => _Metrics.accessoryInset,
    };
    var inset = end;
    for (final accessory in after) {
      inset +=
          _Metrics.gap +
          switch (accessory._kind) {
            _AccessoryKind.checkmark => glyphs.checkmark.width,
            _AccessoryKind.detail => _Metrics.infoSize,
            _AccessoryKind.outlineDisclosure => _Metrics.outlineSize,
            _AccessoryKind.custom => 0,
            _ => glyphs.chevron.width,
          };
    }
    return inset;
  }

  // The row's id: its list's, or its own.
  Object? _idIn(BuildContext context) {
    final listed = RawGlassList.maybeIdOf(context);
    assert(
      widget.id == null || listed == null || widget.id == listed,
      'The row of id ${widget.id} stands at the id $listed in its section.',
    );
    return listed ?? widget.id;
  }

  // How deep the row indents: its own level, or its list's.
  int _levelIn(BuildContext context) {
    final listed = RawGlassList.levelOf(context);
    final own = widget.indentationLevel;
    final level = listed == null ? 0 : math.max(listed, 0);
    assert(
      own == null || listed == null || own == level,
      'The row of indentationLevel $own stands at the level $listed in its '
      "section's outline.",
    );
    return own ?? level;
  }

  @override
  Widget build(BuildContext context) {
    final place = _RowPlace.maybeOf(context);
    final section = place?.look ?? _sectionLook(context, null);
    final look = widget.style?.merge(section) ?? section;
    final editing = GlassListEditing.maybeOf(context);
    final id = _idIn(context);
    bool shows(_AccessoryKind kind) => !(_listed(kind)?.hidden ?? false);
    final delete = _listed(_AccessoryKind.delete);
    final insert = _listed(_AccessoryKind.insert);
    assert(
      delete == null || insert == null,
      'A row deletes or inserts, not both.',
    );
    final edit = editing == null || !editing.editing
        ? null
        : editing.selects && id != null && shows(_AccessoryKind.multiselect)
        ? _EditKind.select
        : delete != null && !delete.hidden
        ? _EditKind.delete
        : insert != null && !insert.hidden
        ? _EditKind.insert
        : null;
    assert(
      edit != _EditKind.select || editing!.accepts(id),
      'The row of id $id (${widget.title ?? widget.child}) has an id its '
      "GlassListEditing's selection does not hold.",
    );
    final picked = edit == _EditKind.select && editing!.isSelected(id);
    final grip =
        editing != null &&
        editing.editing &&
        shows(_AccessoryKind.reorder) &&
        RawGlassList.reordersOf(context);
    final edits = edit != null || grip;
    final shown = [
      for (final accessory in widget.accessories)
        if (!accessory._kind.edits && accessory._showsWhile(edits: edits))
          accessory,
    ];
    final buttons = shown.where(
      (a) =>
          a._kind == _AccessoryKind.detail ||
          a._kind == _AccessoryKind.outlineDisclosure,
    );
    assert(
      buttons.length <= 1,
      'A row shows one info button or outline chevron.',
    );
    final button = buttons.firstOrNull;
    assert(
      button == null ||
          !shown
              .skip(shown.indexOf(button))
              .any((a) => a._kind == _AccessoryKind.custom),
      "An app's accessory stands before the info button or outline chevron.",
    );
    final outline = button?._kind == _AccessoryKind.outlineDisclosure;
    final check = shown.any((a) => a._kind == _AccessoryKind.checkmark);
    final glyphs = _Metrics.marksAt(
      GlassTextRole.body.sizeFor(GlassTextScale.of(context).scaler),
    );
    final turn = outline ? _outlineTurn : null;
    _syncEdit(edit: edit, grip: grip);
    final menus = id == null ? null : _MenuScope.maybeOf(context)?.menu;
    assert(
      menus == null || menus._accepts(id),
      'The row of id $id (${widget.title ?? widget.child}) has an id of '
      'type ${id.runtimeType}, not the ${menus._idType} its '
      'GlassListContextMenu takes.',
    );
    final primary = menus == null || !menus._acts ? null : menus._act;
    final row = RawGlassListRow(
      onPressed: edit == _EditKind.select
          ? () => editing!.toggle(id)
          : edits
          ? null
          : widget.onPressed ??
                (primary == null || (editing?.editing ?? false)
                    ? null
                    : () => primary({id})),
      onLongPress: edits ? null : widget.onLongPress,
      enabled: widget.enabled,
      selected: edit == _EditKind.select
          ? picked
          : !edits && (widget.selected || check),
      highlighted: edit == _EditKind.select ? picked : widget.selected,
      statesController: widget.statesController,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onInfoPressed: button?.onPressed,
      infoStatesController: button?.statesController,
      infoFocusNode: button?.focusNode,
      infoSemanticLabel:
          button?.semanticLabel ??
          (outline
              ? (widget.expanded
                    ? GlassLocalizations.of(context).collapseLabel
                    : GlassLocalizations.of(context).expandLabel)
              : null),
      infoCenterInset: button == null
          ? 0
          : _trailingInset(
                  shown.sublist(shown.indexOf(button) + 1),
                  last: shown.last,
                  glyphs: glyphs,
                  accessibility: GlassTextScale.of(
                    context,
                  ).isAccessibilitySize,
                ) +
                (outline ? _Metrics.outlineSize : _Metrics.infoSize) / 2,
      infoBuilder: turn != null
          ? (context, details) => GlassHighlightPaint(
              states: details.statesListenable,
              focusColor: look.focusColor,
              hoverColor: _hover(look, details.states, context),
              shape: const LiquidOval(),
              child: GlassListRowMark.outlineDisclosure(
                turn: turn,
                color: StateColors(context, details.states)(
                  look.secondaryColor,
                ),
              ),
            )
          : button != null
          ? (context, details) => GlassHighlightPaint(
              states: details.statesListenable,
              focusColor: look.focusColor,
              hoverColor: _hover(look, details.states, context),
              shape: const LiquidOval(),
              child: _Glyph.info(
                StateColors(context, _enabledLook(details.states))(
                  look.iconColor,
                ),
              ),
            )
          : null,
      builder: (context, details) => _row(
        context,
        details,
        look: look,
        place: place,
        shown: shown,
        edit: edit,
        grip: grip,
        picked: picked,
      ),
    );
    final held = menus == null
        ? row
        : _held(context, menus, row, editing: editing, id: id);
    if (delete == null) return held;
    return GlassSwipeActions(
      trailingFullSwipe: false,
      controller: _swipe,
      trailing: [
        if (edit == _EditKind.delete)
          GlassSwipeAction(
            title: GlassLocalizations.of(context).deleteLabel,
            destructive: true,
            onPressed: delete.onPressed!,
            confirm: delete.confirm,
          ),
      ],
      child: held,
    );
  }

  // A held row acts on the selection it is in, or on itself.
  static Widget _held(
    BuildContext context,
    GlassListContextMenu<Object?> menus,
    Widget row, {
    required GlassListEditingDetails? editing,
    required Object? id,
  }) {
    final selected =
        editing != null && editing.editing && editing.isSelected(id);
    final entries = menus._entries(
      context,
      selected ? editing.selection : {id},
    );
    return GlassContextMenu(
      menuChildren: entries,
      enabled: entries.isNotEmpty,
      child: row,
    );
  }

  static Set<WidgetState> _enabledLook(Set<WidgetState> states) =>
      states.difference(const {WidgetState.disabled});

  static Color _hover(
    GlassListStyle look,
    Set<WidgetState> states,
    BuildContext context,
  ) {
    final fill = StateColors(context, states)(look.overlayColor);
    return look.hoverColor ?? GlassHighlights.hoverFillOf(fill);
  }

  Widget _row(
    BuildContext context,
    GlassListRowDetails details, {
    required GlassListStyle look,
    required _RowPlace? place,
    required List<GlassListAccessory> shown,
    required _EditKind? edit,
    required bool grip,
    required bool picked,
  }) {
    final states = details.states;
    final edits = switch (edit) {
      _EditKind.delete => _listed(_AccessoryKind.delete),
      _EditKind.insert => _listed(_AccessoryKind.insert),
      _EditKind.select || null => null,
    };
    final color = StateColors(context, states);
    final secondary = color(look.secondaryColor);
    final icon = color(look.iconColor);
    final markColor = StateColors(
      context,
      _enabledLook(states),
    )(look.iconColor);
    final scale = GlassTextScale.of(context);
    final body = GlassTextRole.body.sizeFor(scale.scaler);
    final glyphs = _Metrics.marksAt(body);
    final titleRole = widget.header ? _Metrics.header : _Metrics.body;
    final titleScale = GlassTextScale.of(context, role: titleRole);
    final bodyScale = GlassTextScale.of(context, role: _Metrics.body);
    final subtitleScale = GlassTextScale.of(context, role: _Metrics.subtitle);
    final titleStyle = titleScale.resolve(
      GlassTheme.textStyleOf(context, titleRole)
          .merge(look.titleTextStyle)
          .copyWith(
            color: widget.header ? secondary : color(look.foregroundColor),
          ),
    );
    final detailStyle = bodyScale.resolve(
      GlassTheme.textStyleOf(
        context,
        _Metrics.body,
      ).merge(look.detailTextStyle).copyWith(color: secondary),
    );
    final subtitleStyle = subtitleScale.resolve(
      GlassTheme.textStyleOf(
        context,
        _Metrics.subtitle,
      ).merge(look.subtitleTextStyle).copyWith(color: secondary),
    );
    final inset = place?.layout.contentInset ?? GlassListSection._contentInset;
    final padding = look.contentPadding?.resolve(Directionality.of(context));
    final level = _levelIn(context);
    final indent = _Metrics.indentationWidth * level;
    final start =
        indent +
        switch (padding) {
          null when level > 0 => _Metrics.indentedInset,
          null => inset,
          final padding =>
            Directionality.of(context) == TextDirection.ltr
                ? padding.left
                : padding.right,
        };
    final end = switch (padding) {
      null => inset,
      final padding =>
        Directionality.of(context) == TextDirection.ltr
            ? padding.right
            : padding.left,
    };
    final leading = widget.leading;
    final subtitle = widget.subtitle;
    final detail = widget.detail;
    final restEnd = shown.isEmpty
        ? end
        : _trailingInset(
            const [],
            last: shown.last,
            glyphs: glyphs,
            accessibility: scale.isAccessibilitySize,
          );
    final editStart = _shownEdit != null
        ? _Metrics.editingInset + indent
        : start;
    final editEnd = _shownGrip
        ? _Metrics.gripEndInset + _Metrics.gripWidth + _Metrics.gripGap
        : restEnd;
    // A row that highlights has more than the card's color under its control.
    final highlights =
        widget.onPressed != null || widget.selected || edit == _EditKind.select;
    final card = place != null && !highlights
        ? StateColors(context, const {})(place.look.backgroundColor)
        : null;
    final titles = DefaultTextStyle(
      style: titleStyle,
      child:
          widget.child ??
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.title case final title?)
                titleScale.apply(_LabelHeight(child: title)),
              if (subtitle != null)
                DefaultTextStyle(
                  style: subtitleStyle,
                  child: subtitleScale.apply(_LabelHeight(child: subtitle)),
                ),
            ],
          ),
    );
    final vertical = widget.header
        ? _Metrics.headerRowPadding
        : _Metrics.rowPadding;
    final text = Padding(
      padding: EdgeInsets.only(
        top: padding?.top ?? vertical,
        bottom: padding?.bottom ?? vertical,
      ),
      child: Row(
        children: [
          if (leading != null) ...[
            MotionMeasure(
              onSize: _measureLeading,
              child: _LeadingSlot(
                width: _Metrics.leadingWidthAt(body),
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: _Metrics.leadingIconSizeAt(body),
                    color: icon,
                  ),
                  child: leading,
                ),
              ),
            ),
            const SizedBox(width: _Metrics.leadingGap),
          ],
          Expanded(
            child: switch (detail) {
              null => titles,
              final detail => _ValueRow(
                stacked: scale.isAccessibilitySize,
                text: titles,
                detail: DefaultTextStyle(
                  style: detailStyle,
                  child: bodyScale.apply(_LabelHeight(child: detail)),
                ),
              ),
            },
          ),
        ],
      ),
    );
    final row = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: widget.header
            ? _Metrics.headerRowHeight
            : look.minRowHeight ?? _Metrics.minRowHeightFor(scale),
      ),
      child: _EditPadding(
        start: start,
        editStart: editStart,
        end: restEnd,
        editEnd: editEnd,
        progress: _progress,
        direction: Directionality.of(context),
        child: _AccessoryRow(
          children: [
            text,
            for (final accessory in shown)
              switch (accessory._kind) {
                _AccessoryKind.custom => GlassSolidBackdrop(
                  color: card,
                  child: accessory.child!,
                ),
                _AccessoryKind.checkmark => _Glyph.checkmark(
                  markColor,
                  size: glyphs.checkmark,
                ),
                _AccessoryKind.detail => const SizedBox.square(
                  dimension: _Metrics.infoSize,
                ),
                _AccessoryKind.outlineDisclosure => const SizedBox.square(
                  dimension: _Metrics.outlineSize,
                ),
                _ => _Chevron(
                  color: color(look.disclosureColor),
                  size: glyphs.chevron,
                ),
              },
          ],
        ),
      ),
    );
    final separated =
        place != null &&
        (!place.last || place.endSeparator) &&
        (widget.showsSeparator ?? place.separators);
    final surface = separated
        ? _RowSeparator(
            color: color(look.separatorColor),
            textStart: start,
            editTextStart: editStart,
            edit: _progress,
            indent: look.separatorIndent,
            endIndent: look.separatorEndIndent ?? inset,
            leadingWidth: leading == null ? null : _leadingWidth,
            direction: Directionality.of(context),
            child: row,
          )
        : row;
    final shownEdit = _shownEdit;
    final rtl = context.isRightToLeft;
    final slide = _Metrics.editingInset - start;
    final marked = Stack(
      children: [
        surface,
        if (shownEdit != null)
          PositionedDirectional(
            start: 0,
            width: _Metrics.editingInset,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: edit == null,
              child: MotionTransition(
                offset: _edit.select(
                  (m) => Offset(
                    (rtl ? 1 : -1) *
                        slide *
                        (1 - m.progress.valueAt(m.now).clamp(0.0, 1.0)),
                    0,
                  ),
                ),
                opacity: _editProgress,
                child: _EditMark(
                  kind: shownEdit,
                  picked: picked,
                  onPressed: switch (edit) {
                    _EditKind.delete => _swipe.open,
                    _EditKind.insert => edits?.onPressed,
                    _EditKind.select || null => null,
                  },
                  statesController: edits?.statesController,
                  focusNode: edits?.focusNode,
                ),
              ),
            ),
          ),
        if (_shownGrip)
          PositionedDirectional(
            end: 0,
            width: _Metrics.gripWidth + _Metrics.gripEndInset,
            top: 0,
            bottom: 0,
            child: MotionTransition(
              opacity: _editProgress,
              child: RawGlassReorderHandle(
                enabled: grip,
                child: _Grip(
                  color: GlassTheme.colorsOf(context).tertiaryLabel,
                ),
              ),
            ),
          ),
      ],
    );
    return (look.builder ?? _body)(
      context,
      GlassListRowBodyDetails(
        states: details.states,
        statesListenable: details.statesListenable,
        highlight: details.highlight,
        highlights: highlights,
        onCard: place != null,
        style: look,
        content: marked,
      ),
    );
  }

  static Widget _body(BuildContext context, GlassListRowBodyDetails details) =>
      GlassListRowBody(details: details);
}

/// A glass list row's default body, the part of its look a
/// [GlassListStyle.builder] may keep: the row's content under its focus
/// ring and fill, hover wash and press, the press in the style's overlay
/// color. Focused from the keyboard, the row fills with its tint at 0.12
/// under the ring, as a UIKit list cell does; the ring and the fills follow
/// the corners the card gives the row.
///
/// On a section's card on glass the press shifts the card's glass the rest
/// of the way to a selected cell instead of laying a fill over it.
///
/// Measured on the iOS 27.2 simulator (lists passport, "Spec - colors").
class const GlassListRowBody({
  /// The row's body details.
  required final GlassListRowBodyDetails details,
  super.key,
}) extends StatelessWidget {
  /// Creates a row's default body.
  this;

  @override
  Widget build(BuildContext context) {
    if (!details.highlights) return details.content;
    final look = details.style;
    final press = StateColors(context, details.states)(look.overlayColor);
    // A press on a stock card on glass shifts the card's glass the rest of
    // the way to a selected cell, reading it only while it shows; a row on
    // no card keeps the plain press.
    final vibrant = details.onCard && GlassMaterialContext.of(context).isGlass;
    final corners = _RowCorners.of(context);
    final focuses = (look.focusColor?.a ?? 1) > 0;
    return GlassHighlightPaint(
      states: details.statesListenable,
      focusColor: look.focusColor,
      focusFillColor: focuses
          ? GlassTheme.tintOf(context).withValues(alpha: _Metrics.focusFill)
          : null,
      hoverColor:
          look.hoverColor ??
          (vibrant ? GlassHighlights.hoverFillOf(press) : null),
      pressColor: vibrant ? null : press,
      pressed: details.highlight,
      shape: LiquidRoundedSuperellipse.vertical(
        top: corners.topLeft.x,
        bottom: corners.bottomLeft.x,
      ),
      inside: true,
      child: vibrant
          ? GlassVibrantFill(
              color: press,
              vibrancy: _Metrics.pressVibrancy,
              strength: details.highlight,
              child: details.content,
            )
          : details.content,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('highlights', value: details.highlights))
      ..add(FlagProperty('onCard', value: details.onCard));
  }
}

class const _RowPlace({
  required final bool last,
  required final bool separators,
  required final GlassListLayout layout,
  // Whether the last row draws a separator too.
  required final bool endSeparator,
  required final GlassListStyle look,
  required super.child,
}) extends InheritedWidget {
  static _RowPlace? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RowPlace>();

  @override
  bool updateShouldNotify(_RowPlace oldWidget) =>
      last != oldWidget.last ||
      separators != oldWidget.separators ||
      layout != oldWidget.layout ||
      endSeparator != oldWidget.endSeparator ||
      look != oldWidget.look;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel.header({
    required this.look,
    required this.layout,
    required this.label,
    this.afterGap = false,
  }) : _header = true;

  const _SectionLabel.footer({
    required this.look,
    required this.layout,
    required this.label,
  }) : _header = false,
       afterGap = false;

  final GlassListStyle look;
  final GlassListLayout layout;
  final Widget? label;
  final bool _header;

  // Whether a header's gap above it stands apart, as a pinned header's
  // does, so the header is its own height.
  final bool afterGap;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    if (label == null) {
      final empty = _header ? layout.noHeaderTop : layout.noFooterBottom;
      final spacing = look.sectionSpacing;
      return SizedBox(
        height: spacing == null || empty == 0
            ? empty
            : spacing *
                  empty /
                  (_Metrics.noHeaderTop + _Metrics.noFooterBottom),
      );
    }
    final role = _header ? _Metrics.header : _Metrics.footer;
    final scale = GlassTextScale.of(context, role: role);
    final style = scale.resolve(
      GlassTheme.textStyleOf(context, role)
          .merge(_header ? look.headerTextStyle : look.footerTextStyle)
          .copyWith(
            color: StateColors(context, const {})(look.secondaryColor),
          ),
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        layout.contentInset,
        _header
            ? layout.headerTop - (afterGap ? layout.headerGap : 0)
            : layout.footerTop,
        layout.contentInset,
        _header ? layout.headerBottom : layout.footerBottom,
      ),
      child: Semantics(
        header: _header,
        child: DefaultTextStyle.merge(
          style: style,
          child: scale.apply(_LabelHeight(child: label)),
        ),
      ),
    );
  }
}
