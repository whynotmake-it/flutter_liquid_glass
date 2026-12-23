import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/raw/editable.dart';
import 'package:apple_liquid_glass/src/raw/text_loupe.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Builds a text field from [details]; it runs when the field builds, such
/// as when its states change.
typedef GlassTextFieldBuilder = Widget Function(
  BuildContext context,
  GlassTextFieldDetails details,
);

/// What a [GlassTextFieldBuilder] builds a text field from.
///
/// See also:
///
///  * [RawGlassTextField], which describes its look with these.
///  * `GlassClearButton.textField`, the iOS clear button a builder may keep.
final class const GlassTextFieldDetails._(
  final GlassEditableTextOf _text, {

  /// The states the field is in: focused, hovered, disabled, and those the
  /// field says of itself, such as error.
  required final Set<WidgetState> states,

  /// The field's states as they change.
  required final ValueListenable<Set<WidgetState>> statesListenable,

  /// The field's text; a look listens to it to show a placeholder.
  required final TextEditingController controller,

  /// The most lines the text shows, or null for as many as it holds.
  required final int? maxLines,

  /// How the text aligns, for a placeholder to align the same way.
  required final TextAlign textAlign,

  /// Clears the text as a clear button does, telling the field's
  /// `onChanged`; null while the field is disabled or read only.
  required final VoidCallback? clear,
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
  /// `GlassSearchFieldDetails.text` takes the same values.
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

/// A text field with no look of its own: [builder] decides how it looks
/// and places the editable text it gets from [GlassTextFieldDetails.text].
///
/// UIKit: `UITextField`, and `UITextView` for more than one line. Flutter:
/// `EditableText` with a `TextField`'s gestures.
///
/// A tap anywhere on the field focuses it; on the text it also places the
/// caret. The field is one Tab stop, shows the text cursor to a mouse, and
/// says focused while its text has the focus. The keyboard capitalizes
/// sentences by default, as UIKit's does. A touch's selection shows
/// UIKit's handles; the edit menu is [contextMenuBuilder]'s, by default the
/// platform's own. A long press or a handle drag raises the loupe of iOS 27
/// (`TextLoupeMotion`) over the caret when the builder gives one a look
/// ([GlassTextFieldDetails.text]); a handle raises it once its drag starts,
/// as Flutter's handles report it, where iOS raises it at the grab (NEAR).
///
/// A look of its own: the text over a single underline; the core keeps
/// the editing, the selection, the loupe and the edit menu.
///
/// ```dart
/// RawGlassTextField(
///   builder: (context, details) => DecoratedBox(
///     decoration: const BoxDecoration(
///       border: Border(bottom: BorderSide(color: brand)),
///     ),
///     child: details.text(
///       style: const TextStyle(fontSize: 17, color: ink),
///       cursorColor: brand,
///       scale: GlassTextScale.of(context),
///     ),
///   ),
/// )
/// ```
///
/// See also:
///
///  * `GlassTextField` and `GlassTextView`, the iOS fields built on it.
///  * `GlassTextFieldStyle`, the look of the text field.
///  * `RawGlassSearchField`, the core of a search field.
///  * [EditableText], the Flutter widget that edits its text.
class const RawGlassTextField({
  /// Builds the field's look.
  required final GlassTextFieldBuilder builder,

  /// The text, or null for the field's own.
  final TextEditingController? controller,

  /// The field's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Called with the text as the user edits it.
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

  /// Whether the field takes input.
  final bool enabled = true,

  /// Whether the text shows unchanged by the user: it still takes the
  /// focus and a selection to copy, and the keyboard does not show.
  final bool readOnly = false,

  /// Whether the field takes focus when it first appears.
  final bool autofocus = false,

  /// Whether the text shows as dots, as a password does.
  final bool obscureText = false,

  /// The most lines the text shows before it scrolls, or null for as many
  /// as it holds.
  final int? maxLines = 1,

  /// The fewest lines the field is tall, or null for [maxLines]: such a field
  /// is always [maxLines] tall, or as tall as its text without them.
  final int? minLines,

  /// The most characters the user can type, or null for any number.
  final int? maxLength,

  /// How the text and its placeholder align in the field.
  final TextAlign textAlign = TextAlign.start,

  /// How the text scrolls past [maxLines], or null for the platform's.
  final ScrollPhysics? scrollPhysics,

  /// The controller of the text's own scroll, which a look's scroll
  /// indicator follows, or null for the text's own.
  final ScrollController? scrollController,

  /// Whether the text fills the field's height, scrolling within it, as a
  /// text view's does; it needs no [maxLines] nor [minLines].
  final bool expands = false,

  /// Builds the edit menu of the field's selection, or null for the
  /// platform's own where one can show.
  final EditableTextContextMenuBuilder? contextMenuBuilder,

  /// The keyboard, or null for text on one line and multiline text on more.
  final TextInputType? keyboardType,

  /// The keyboard's action key, or null for the platform's default.
  final TextInputAction? textInputAction,

  /// How the keyboard capitalizes what the user types.
  final TextCapitalization textCapitalization = TextCapitalization.sentences,

  /// Whether the keyboard corrects what the user types.
  final bool autocorrect = true,

  /// Whether the keyboard suggests words.
  final bool enableSuggestions = true,

  /// What the platform's autofill may fill the field with, such as
  /// `AutofillHints.email`, or null for nothing.
  final Iterable<String>? autofillHints,

  /// What the field passes its text through as the user edits it.
  final List<TextInputFormatter>? inputFormatters,

  /// The keyboard's brightness, or null for the traits' (`GlassTraits`); the
  /// field's own look does not follow it.
  final Brightness? keyboardAppearance,

  /// Whether the keyboard turns two hyphens into a dash, or null for yes
  /// unless the text is obscured.
  final SmartDashesType? smartDashesType,

  /// Whether the keyboard turns straight quotes into curly ones, or null for
  /// yes unless the text is obscured.
  final SmartQuotesType? smartQuotesType,

  /// How the field checks its spelling, or null for none.
  ///
  /// A configuration that turns the check on gives its
  /// [SpellCheckConfiguration.misspelledTextStyle], which marks a misspelled
  /// word: the field sets none itself, and an assertion asks for it.
  final SpellCheckConfiguration? spellCheckConfiguration,

  /// The undo and redo history of the text, or null for the field's own.
  final UndoHistoryController? undoController,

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

  /// What accessibility reads for the field, or null for nothing.
  final String? semanticLabel,

  /// Restores the field's own text and selection, with no [controller], under
  /// this id, as a `TextField`'s; null restores nothing.
  ///
  /// A field with a controller is restored by its owner.
  final String? restorationId,

  /// What accessibility reads after the field's value, such as its
  /// placeholder, or null for nothing.
  final String? semanticHint,

  /// What the field says of itself, such as error: never disabled, which
  /// is [enabled], nor a state its input keeps.
  final Set<WidgetState> states = const {},

  /// Where the field publishes its states, or null for its own.
  ///
  /// The field writes disabled, focused, the states its input keeps and
  /// [states]; a state an app puts there that the field does not write,
  /// such as selected, stays.
  final WidgetStatesController? statesController,
  super.key,
}) extends StatefulWidget {
  /// Creates a text field.
  this
    : assert(
        !obscureText || maxLines == 1,
        'Obscured text shows one line.',
      ),
      assert(maxLines == null || maxLines > 0, 'A field shows a line.'),
      assert(
        !expands || (maxLines == null && minLines == null),
        'Text that fills the field takes no line counts.',
      ),
      assert(
        minLines == null || maxLines == null || minLines <= maxLines,
        'minLines is at most maxLines.',
      ),
      assert(maxLength == null || maxLength > 0, 'A field holds a character.');

  @override
  State<RawGlassTextField> createState() => _RawGlassTextFieldState();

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
      ..add(DiagnosticsProperty<bool>('enabled', enabled, defaultValue: true))
      ..add(FlagProperty('readOnly', value: readOnly, ifTrue: 'readOnly'))
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(
        FlagProperty('obscureText', value: obscureText, ifTrue: 'obscureText'),
      )
      ..add(IntProperty('maxLines', maxLines, defaultValue: null))
      ..add(IntProperty('minLines', minLines, defaultValue: null))
      ..add(IntProperty('maxLength', maxLength, defaultValue: null))
      ..add(
        EnumProperty<TextAlign>(
          'textAlign',
          textAlign,
          defaultValue: TextAlign.start,
        ),
      )
      ..add(
        DiagnosticsProperty<ScrollPhysics>(
          'scrollPhysics',
          scrollPhysics,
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
      ..add(FlagProperty('expands', value: expands, ifTrue: 'expands'))
      ..add(
        ObjectFlagProperty<EditableTextContextMenuBuilder>.has(
          'contextMenuBuilder',
          contextMenuBuilder,
        ),
      )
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
          defaultValue: null,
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
        DiagnosticsProperty<bool>(
          'autocorrect',
          autocorrect,
          defaultValue: true,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'enableSuggestions',
          enableSuggestions,
          defaultValue: true,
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
      ..add(StringProperty('semanticHint', semanticHint, defaultValue: null))
      ..add(IterableProperty<WidgetState>('states', states))
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      );
  }
}

class _RawGlassTextFieldState()
    extends State<RawGlassTextField>
    with
        ControlStates<RawGlassTextField>,
        RestorationMixin<RawGlassTextField>,
        GlassEditable<RawGlassTextField> {
  @override
  String? get restorationId => widget.restorationId;

  final _regionFocus = FocusNode(skipTraversal: true);
  late final _tap = _FocusOnTap(this);
  late final List<Interaction> _interactions = [_tap, caretPress, tapReport];

  @override
  VoidCallback? get onTap => widget.onTap;

  @override
  TextEditingController? get givenController => widget.controller;

  @override
  FocusNode? get givenFocusNode => widget.focusNode;

  @override
  bool get editable => widget.enabled;

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  void focusChanged() => setState(() {});

  void _clear() {
    controller.clear();
    widget.onChanged?.call('');
  }

  @override
  void dispose() {
    _regionFocus.dispose();
    super.dispose();
  }

  Widget _text({
    required TextStyle style,
    required Color cursorColor,
    required GlassTextScale scale,
    Color? selectionColor,
    Color? handleColor,
    Color? backgroundCursorColor,
    GlassTextLoupeBuilder? loupeBuilder,
  }) {
    final multiline = widget.maxLines != 1;
    return editableText(
      style: style,
      textScale: scale,
      cursorColor: cursorColor,
      backgroundCursorColor: backgroundCursorColor,
      selectionColor: selectionColor,
      handleColor: handleColor,
      semanticLabel: widget.semanticLabel,
      semanticHint: widget.semanticHint,
      keyboardType:
          widget.keyboardType ??
          (multiline ? TextInputType.multiline : TextInputType.text),
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      obscureText: widget.obscureText,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      autofocus: widget.autofocus,
      autofillHints: widget.autofillHints,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      onEditingComplete: widget.onEditingComplete,
      onSubmitted: widget.onSubmitted,
      onTapOutside: widget.onTapOutside,
      readOnly: widget.readOnly,
      textAlign: widget.textAlign,
      scrollPhysics: widget.scrollPhysics,
      scrollController: widget.scrollController,
      expands: widget.expands,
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
  }

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    enabled: widget.enabled,
    states: widget.states,
    isFocused: focusNode.hasFocus,
    statesController: widgetStates,
    focusNode: _regionFocus,
    mouseCursor:
        widget.mouseCursor ??
        (widget.enabled ? SystemMouseCursors.text : SystemMouseCursors.basic),
    child: withStates(
      (context, states) => widget.builder(
        context,
        GlassTextFieldDetails._(
          _text,
          states: states,
          statesListenable: widgetStates,
          controller: controller,
          maxLines: widget.maxLines,
          textAlign: widget.textAlign,
          clear: widget.enabled && !widget.readOnly ? _clear : null,
        ),
      ),
    ),
  );
}

/// Focuses the field on a tap; it never holds the touch, so the text's own
/// gestures and a scroll still take it.
final class _FocusOnTap(final _RawGlassTextFieldState _owner)
    extends Interaction {
  this : super(role: InteractionRole.content);

  late final _tap = TapInteraction(
    onTap: (t) => _owner.focusNode.requestFocus(),
  );

  @override
  bool accepts(PointerDownInput down) =>
      super.accepts(down) && !_owner.focusNode.hasFocus;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when !accepts(input):
        break;
      default:
        _tap.handle(input);
    }
    return InteractionUpdate.none;
  }
}
