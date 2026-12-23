import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/search_motion.dart';
import 'package:apple_liquid_glass/src/raw/editable.dart';
import 'package:apple_liquid_glass/src/raw/text_loupe.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassTextScale;
export 'package:apple_liquid_glass/motion/animation.dart' show MotionValue;
export 'package:apple_liquid_glass/motion/input.dart' show PointerFollower;

/// Builds a search field from [details]; it runs when the field builds,
/// such as when its states change, never on a frame of its motion.
typedef GlassSearchFieldBuilder = Widget Function(
  BuildContext context,
  GlassSearchFieldDetails details,
);

/// What a [GlassSearchFieldBuilder] builds a search field from.
///
/// See also:
///
///  * [RawGlassSearchField], which describes its look with these.
///  * `GlassSearchIcon` and `GlassCloseIcon`, the iOS glyphs a builder may
///    keep.
final class const GlassSearchFieldDetails._(
  final GlassEditableTextOf _text, {

  /// The frame of the field's glass as a touch lifts it; under a
  /// navigation bar's large title its opacity follows the glass's presence,
  /// and the field's text and glyphs stay.
  required final MotionSelection<GlassFrame> frame,

  /// The states the field is in: focused, pressed, hovered, disabled.
  required final Set<WidgetState> states,

  /// The field's text; a look listens to it to show a placeholder or a
  /// clear button.
  required final TextEditingController controller,

  /// Clears the text and reports it, or null while the field is disabled or
  /// read only.
  required final VoidCallback? clear,

  /// The field's states as they change: a look hands it to the
  /// `GlassSurface` of its glass, whose renderer then draws the hover
  /// response (and a focus ring, unless the look turns it off).
  final ValueListenable<Set<WidgetState>>? statesListenable,
}) {
  /// The editable text with its gestures and semantics, drawn in [style] at
  /// [scale] with a [cursorColor] cursor, [selectionColor] behind the selected
  /// text and UIKit's handles in [handleColor] on a touch's selection; the
  /// selection and the handles are by default as UIKit draws them for the
  /// cursor ([GlassColors.selectionFor], [GlassColors.selectionHandleFor]).
  /// [backgroundCursorColor] colors the cursor's resting ghost while a force
  /// press moves it (`EditableText.backgroundCursorColor`), the cursor's color
  /// when null.
  ///
  /// A long press or a handle drag raises the loupe [loupeBuilder] builds over
  /// the caret, or none when it is null.
  ///
  /// Place it once per build. A look may move it from build to build, as a
  /// clear button or an error under the field comes and goes: it keeps its
  /// state, its selection and a raised loupe where it goes.
  ///
  /// `GlassTextFieldDetails.text` takes the same values.
  Widget text({
    required TextStyle style,
    required Color cursorColor,
    required GlassTextScale scale,
    Color? selectionColor,
    Color? handleColor,
    Color? backgroundCursorColor,
    GlassTextLoupeBuilder? loupeBuilder,
  }) => _text(
    style: style,
    cursorColor: cursorColor,
    scale: scale,
    selectionColor: selectionColor,
    handleColor: handleColor,
    backgroundCursorColor: backgroundCursorColor,
    loupeBuilder: loupeBuilder,
  );
}

/// A search field with the measured lift of iOS 27's `UISearchTextField`
/// and no look of its own: [builder] decides how it looks and places the
/// editable text it gets from [GlassSearchFieldDetails.text].
///
/// UIKit: `UISearchTextField`. SwiftUI: the field of `searchable`. Flutter:
/// `CupertinoSearchTextField`.
///
/// It is [height] tall. A touch lifts it [GlassPressMotion.searchDelay] seconds
/// later on the glass button's lift, without stretching, and a tap focuses
/// it. Its text follows the scale the builder draws it at. The keyboard offers
/// no suggestions, as UIKit's search field does not. A long press, or a
/// secondary click on a desktop, shows the platform's own edit menu.
///
/// Fidelity. Fitted to the iOS 27 frames: the delay of the lift,
/// [GlassPressMotion.searchDelay] (search passport, "Spec - field").
///
/// See also:
///
///  * `GlassSearchField`, the iOS search field built on it.
///  * `GlassSearchFieldStyle`, the look of that field.
///  * `GlassSearchController`, a search whose query it can edit.
///  * `CupertinoSearchTextField`, Flutter's iOS search field.
class const RawGlassSearchField({
  /// Builds the field's look.
  required final GlassSearchFieldBuilder builder,

  /// The text, or null for the field's own.
  final TextEditingController? controller,

  /// The field's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Called with the text as the user edits it or clears it.
  final ValueChanged<String>? onChanged,

  /// Called when the user finishes editing with the keyboard's action
  /// key, before [onSubmitted]; null lets the field submit and give up
  /// the focus.
  final VoidCallback? onEditingComplete,

  /// Called with the text when the user submits it from the keyboard.
  final ValueChanged<String>? onSubmitted,

  /// Called for a pointer down outside the field while it has the focus;
  /// null gives up the focus where the platform does (`EditableText`'s
  /// own).
  final TapRegionCallback? onTapOutside,

  /// Called for a tap on the field while it takes input, focused or not: on
  /// the text the first tap of a series, as `TextField.onTap` hears it, and
  /// around the text each tap that no button in the field takes; null for
  /// nothing.
  final VoidCallback? onTap,

  /// The keyboard, or null for text.
  final TextInputType? keyboardType,

  /// The keyboard's action key: Search by default, as UIKit's search
  /// field's return key reads.
  final TextInputAction textInputAction = TextInputAction.search,

  /// How the keyboard capitalizes what the user types: sentences by
  /// default, as UIKit's search field does.
  final TextCapitalization textCapitalization = TextCapitalization.sentences,

  /// What the platform's autofill may fill the field with, or null for
  /// nothing.
  final Iterable<String>? autofillHints,

  /// What the field passes its text through as the user edits it
  /// (UIKit `shouldChangeTextInRanges`).
  final List<TextInputFormatter>? inputFormatters,

  /// The most characters the user can type, or null for any number.
  final int? maxLength,

  /// Whether the field takes input.
  final bool enabled = true,

  /// Whether the query shows unchanged by the user: it still takes the
  /// focus and a selection to copy, the keyboard does not show, and the
  /// look gets no clear.
  final bool readOnly = false,

  /// Whether the field takes focus when it first appears.
  final bool autofocus = false,

  /// The keyboard's brightness, or null for the traits' (`GlassTraits`); the
  /// field's own look does not follow it.
  final Brightness? keyboardAppearance,

  /// Whether the keyboard turns two hyphens into a dash, or null for yes.
  final SmartDashesType? smartDashesType,

  /// Whether the keyboard turns straight quotes into curly ones, or null
  /// for yes.
  final SmartQuotesType? smartQuotesType,

  /// How the field checks its spelling, or null for none.
  ///
  /// A configuration that turns the check on gives its
  /// [SpellCheckConfiguration.misspelledTextStyle], which marks a misspelled
  /// word: the field sets none itself, and an assertion asks for it.
  final SpellCheckConfiguration? spellCheckConfiguration,

  /// The undo and redo history of the query, or null for the field's own.
  final UndoHistoryController? undoController,

  /// The controller of the query's own scroll, or null for its own.
  final ScrollController? scrollController,

  /// The handles of a selection, or null for UIKit's on a touch platform
  /// and none elsewhere.
  final TextSelectionControls? selectionControls,

  /// The width of the cursor.
  final double cursorWidth = 2,

  /// The radius of the cursor's corners, or null for square ones.
  final Radius? cursorRadius,

  /// The cursor over the field, or null for the text cursor, and the arrow
  /// while it is disabled.
  final MouseCursor? mouseCursor,

  /// What accessibility reads for the field; the localized "Search" when
  /// null.
  final String? semanticLabel,

  /// Restores the field's own text and selection, with no [controller], under
  /// this id, as a `TextField`'s; null restores nothing.
  ///
  /// A field with a controller is restored by its owner.
  final String? restorationId,

  /// Where the field publishes its states, or null for its own: focused while
  /// its text has the focus, pressed, hovered and disabled.
  ///
  /// The field writes disabled and the states its input keeps; a state an
  /// app puts there, such as selected or error, stays.
  final WidgetStatesController? statesController,

  /// Builds the edit menu of the field's selection, or null for the
  /// platform's own where one can show.
  final EditableTextContextMenuBuilder? contextMenuBuilder,
  super.key,
}) extends StatefulWidget {
  /// Creates a search field.
  this;

  /// The height of the field when its host sets none, in points.
  ///
  /// Measured on the iOS 27 simulator (search passport, "Spec - field").
  static const double height = SearchTuning.fieldHeight;

  @override
  State<RawGlassSearchField> createState() => _RawGlassSearchFieldState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<TextEditingController>(
          'controller',
          controller,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<String>>.has('onChanged', onChanged),
      )
      ..add(
        ObjectFlagProperty<VoidCallback>.has(
          'onEditingComplete',
          onEditingComplete,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<String>>.has(
          'onSubmitted',
          onSubmitted,
        ),
      )
      ..add(
        ObjectFlagProperty<TapRegionCallback>.has('onTapOutside', onTapOutside),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onTap', onTap))
      ..add(
        DiagnosticsProperty<TextInputType>(
          'keyboardType',
          keyboardType,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<TextInputAction>(
          'textInputAction',
          textInputAction,
          defaultValue: TextInputAction.search,
        ),
      )
      ..add(
        EnumProperty<TextCapitalization>(
          'textCapitalization',
          textCapitalization,
          defaultValue: TextCapitalization.sentences,
        ),
      )
      ..add(
        IterableProperty<String>(
          'autofillHints',
          autofillHints,
          defaultValue: null,
        ),
      )
      ..add(
        IterableProperty<TextInputFormatter>(
          'inputFormatters',
          inputFormatters,
          defaultValue: null,
        ),
      )
      ..add(IntProperty('maxLength', maxLength, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('enabled', enabled, defaultValue: true))
      ..add(FlagProperty('readOnly', value: readOnly, ifTrue: 'readOnly'))
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(
        EnumProperty<Brightness>(
          'keyboardAppearance',
          keyboardAppearance,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<SmartDashesType>(
          'smartDashesType',
          smartDashesType,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<SmartQuotesType>(
          'smartQuotesType',
          smartQuotesType,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<SpellCheckConfiguration>(
          'spellCheckConfiguration',
          spellCheckConfiguration,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<UndoHistoryController>(
          'undoController',
          undoController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<ScrollController>(
          'scrollController',
          scrollController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextSelectionControls>(
          'selectionControls',
          selectionControls,
          defaultValue: null,
        ),
      )
      ..add(DoubleProperty('cursorWidth', cursorWidth, defaultValue: 2))
      ..add(
        DiagnosticsProperty<Radius>(
          'cursorRadius',
          cursorRadius,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<MouseCursor>(
          'mouseCursor',
          mouseCursor,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(StringProperty('restorationId', restorationId, defaultValue: null))
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<EditableTextContextMenuBuilder>.has(
          'contextMenuBuilder',
          contextMenuBuilder,
        ),
      );
  }
}

/// What a bar that hosts search fields tells the [RawGlassSearchField]s
/// below it.
///
/// A navigation bar that stacks a field under its large title sets the
/// field's [height] and how present its glass is ([glass]), so the field
/// draws over the plain fill the bar puts under it; a toolbar draws its
/// field on a capsule of its own, so it sets [glass] to nothing and lifts
/// that capsule under a touch ([press]). A host whose close button ends the
/// search sets [ends], which the fields below hear when the search ends
/// outside them. A field reads the values it needs
/// and ignores the rest; without a host it is [RawGlassSearchField.height]
/// tall and draws its own glass.
///
/// See also:
///
///  * [RawGlassSearchField], which reads it.
///  * `GlassNavigationBar` and `GlassToolbar`, bars that host search fields.
class const GlassSearchFieldHost({
  required super.child,

  /// The height of the fields, or null for [RawGlassSearchField.height].
  final double? height,

  /// How present the fields' glass is, 0 to 1, or null when it is not the
  /// host's to dim: a field that finds a value here draws over the host's
  /// plain fill instead of a glass of its own.
  final MotionValue<double>? glass,

  /// Notifies when a search ends outside the fields, such as at the tap on
  /// the host's close button, or null.
  final Listenable? ends,

  /// What a touch on a field lifts in place of the field's own glass, as a
  /// bar lifts the capsule it draws a field on; null for the field's own.
  final PointerFollower? press,
  super.key,
}) extends InheritedWidget {
  /// Tells the search fields below the values of the bar that hosts them.
  this;

  /// The host around [context], or null.
  static GlassSearchFieldHost? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSearchFieldHost>();

  @override
  bool updateShouldNotify(GlassSearchFieldHost oldWidget) =>
      height != oldWidget.height ||
      glass != oldWidget.glass ||
      ends != oldWidget.ends ||
      press != oldWidget.press;
}

class _RawGlassSearchFieldState()
    extends State<RawGlassSearchField>
    with
        ControlStates<RawGlassSearchField>,
        RestorationMixin<RawGlassSearchField>,
        GlassEditable<RawGlassSearchField> {
  @override
  String? get restorationId => widget.restorationId;

  late final GlassPressMotion _press = GlassPressMotion.search(
    size: const Size(346, RawGlassSearchField.height),
    clock: MotionClockScope.of(context),
  );
  late final _lift = _press.select((p) => p.pressing(const GlassFrame()));
  late final _LiftInput _input = _LiftInput(this);
  late final List<Interaction> _interactions = [
    _input,
    caretPress,
    tapReport,
  ];
  final _regionFocus = FocusNode(skipTraversal: true);

  @override
  VoidCallback? get onTap => widget.onTap;

  @override
  TextEditingController? get givenController => widget.controller;

  @override
  FocusNode? get givenFocusNode => widget.focusNode;

  @override
  bool get editable => widget.enabled;

  // UIKit's search bar takes the focus on the lift of a touch, however long
  // it was held (search passport): the text's selection gestures wait for it.
  @override
  bool get selectionEnabled => editable && focusNode.hasFocus;

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  void dispose() {
    _ends?.removeListener(_ended);
    _regionFocus.dispose();
    super.dispose();
  }

  Listenable? _ends;
  MotionValue<double>? _fadedGlass;
  late MotionSelection<GlassFrame> _faded;

  MotionSelection<GlassFrame> _fadedBy(MotionValue<double> glass) {
    if (identical(glass, _fadedGlass)) return _faded;
    _fadedGlass = glass;
    return _faded = MotionSelection(clock: _lift.clock, () {
      final frame = _lift.value;
      return frame.copyWith(
        opacity: frame.opacity * glass.value.clamp(0.0, 1.0),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ends = GlassSearchFieldHost.maybeOf(context)?.ends;
    if (identical(ends, _ends)) return;
    _ends?.removeListener(_ended);
    _ends = ends;
    ends?.addListener(_ended);
  }

  void _ended() {
    if (controller.text.isNotEmpty) _clear();
    focusNode.unfocus();
  }

  @override
  void focusChanged() {
    setState(() {});
    if (focusNode.hasFocus) _press.pointerCancel(_press.clock.now);
  }

  void _clear() {
    controller.clear();
    widget.onChanged?.call('');
  }

  Widget _text({
    required TextStyle style,
    required Color cursorColor,
    required GlassTextScale scale,
    Color? selectionColor,
    Color? handleColor,
    Color? backgroundCursorColor,
    GlassTextLoupeBuilder? loupeBuilder,
  }) => editableText(
    style: style,
    textScale: scale,
    cursorColor: cursorColor,
    backgroundCursorColor: backgroundCursorColor,
    selectionColor: selectionColor,
    handleColor: handleColor,
    semanticLabel:
        widget.semanticLabel ?? GlassLocalizations.of(context).searchLabel,
    keyboardType: widget.keyboardType,
    textInputAction: widget.textInputAction,
    textCapitalization: widget.textCapitalization,
    autofillHints: widget.autofillHints,
    inputFormatters: widget.inputFormatters,
    maxLength: widget.maxLength,
    // UIKit's search field offers no suggestions. iOS's engine ties
    // spell checking, and with it the prediction bar, to this flag.
    autocorrect: false,
    enableSuggestions: false,
    readOnly: widget.readOnly,
    autofocus: widget.autofocus,
    onChanged: widget.onChanged,
    onEditingComplete: widget.onEditingComplete,
    onSubmitted: widget.onSubmitted,
    onTapOutside: widget.onTapOutside,
    scrollController: widget.scrollController,
    keyboardAppearance: widget.keyboardAppearance,
    smartDashesType: widget.smartDashesType,
    smartQuotesType: widget.smartQuotesType,
    spellCheckConfiguration: widget.spellCheckConfiguration,
    undoController: widget.undoController,
    selectionControls: widget.selectionControls,
    cursorWidth: widget.cursorWidth,
    cursorRadius: widget.cursorRadius,
    contextMenuBuilder: widget.contextMenuBuilder,
    loupeBuilder: loupeBuilder,
  );

  @override
  Widget build(BuildContext context) {
    final host = GlassSearchFieldHost.maybeOf(context);
    final stacked = host?.glass;
    final field = InputRegion(
      interactions: _interactions,
      enabled: widget.enabled,
      isFocused: focusNode.hasFocus,
      statesController: widgetStates,
      focusNode: _regionFocus,
      mouseCursor:
          widget.mouseCursor ??
          (widget.enabled ? SystemMouseCursors.text : SystemMouseCursors.basic),
      child: SizedBox(
        height: host?.height ?? RawGlassSearchField.height,
        child: withStates(
          (context, states) => widget.builder(
            context,
            GlassSearchFieldDetails._(
              _text,
              frame: stacked == null ? _lift : _fadedBy(stacked),
              states: states,
              statesListenable: widgetStates,
              controller: controller,
              clear: widget.enabled && !widget.readOnly ? _clear : null,
            ),
          ),
        ),
      ),
    );
    return MotionScope(motion: _press, child: field);
  }
}

/// Follows a touch on the field to lift it, and focuses the field on a
/// tap; it never holds the touch, so the text's own gestures and a scroll
/// still take it.
final class _LiftInput(final _RawGlassSearchFieldState _owner)
    extends Interaction {
  this : super(role: InteractionRole.content);

  bool _touching = false;
  late final _unclaimingTap = TapInteraction(
    onTap: (t) => _owner.focusNode.requestFocus(),
  );

  // What the touch lifts: the host's capsule where it gives one, else the
  // field's own glass. Read at the touch's start, so one touch feeds one.
  late PointerFollower _lifted = _owner._press;

  @override
  bool get pressed => _touching;

  @override
  bool accepts(PointerDownInput down) =>
      super.accepts(down) && !_owner.focusNode.hasFocus;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _touching = true;
        _lifted =
            GlassSearchFieldHost.maybeOf(_owner.context)?.press ??
            _owner._press;
        _unclaimingTap.handle(input);
        _lifted.down(input);
      case PointerMoveInput() when _touching:
        _unclaimingTap.handle(input);
        _lifted.move(input);
      case PointerUpInput() when _touching:
        _touching = false;
        _lifted.up(input);
        _unclaimingTap.handle(input);
      case PointerCancelInput() when _touching:
        _touching = false;
        _unclaimingTap.handle(input);
        _lifted.cancel(input);
      default:
    }
    return InteractionUpdate.none;
  }
}
