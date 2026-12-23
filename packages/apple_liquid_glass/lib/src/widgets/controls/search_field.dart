import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/surfaces/highlight.dart';
import 'package:apple_liquid_glass/src/widgets/controls/clear_button.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_glyphs.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/src/widgets/controls/text_loupe.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/edit_menu.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/raw.dart' show GlassSearchFieldDetails;

part 'package:apple_liquid_glass/src/widgets/controls/search_field.style.g.dart';

/// The space between the clear button and the field's trailing edge.
const double _clearInset = 13.33;

/// The look of a [GlassSearchField], like Flutter's `ButtonStyle`.
///
/// Every property but [focusColor], [hoverColor] and [builder] resolves
/// against the field's states (focused, pressed, hovered, disabled) and
/// falls through, state by state, from this style to the theme's to the
/// field's defaults: a null for a state leaves that state to the next one.
///
/// See also:
///
///  * [GlassSearchField], the field it styles, and
///    [GlassSearchField.styleFrom], which builds one from plain values.
///  * [RawGlassSearchField], its core.
@immutable
class const GlassSearchFieldStyle({
  /// A tint over the field's glass, or, disabled, the plain fill that
  /// replaces it; by default no tint, and disabled 0x767680 at 6 percent in
  /// light and 12 percent in dark.
  final WidgetStateProperty<Color?>? backgroundColor,

  /// The color of the text; the label of [GlassTheme.colorsOf] by default.
  final WidgetStateProperty<Color?>? foregroundColor,

  /// The color of the placeholder; by default secondaryLabel while the field
  /// has the focus, and lighter on the glass without it.
  final WidgetStateProperty<Color?>? placeholderColor,

  /// The color of the magnifier and of the clear button's disc;
  /// the label of [GlassTheme.colorsOf] by default.
  final WidgetStateProperty<Color?>? iconColor,

  /// The color of the text cursor; by default the tint's, 66, 107, 242 in light
  /// and dark with the default system tint ([GlassTheme.caretColorOf]).
  ///
  /// The selection's grabbers take it, and the selection at 0.2 in light and
  /// 0.35 in dark; with the default caret they are 20, 111, 225 and 0, 84, 166
  /// instead.
  ///
  /// Measured (text field passport, "Caret, selection, marked text colours").
  final WidgetStateProperty<Color?>? cursorColor,

  /// The text style of the text and the placeholder: 17 points, medium, by
  /// default.
  ///
  /// Measured on iOS 27 (search passport, "Spec - field").
  final WidgetStateProperty<TextStyle?>? textStyle,

  /// The ring around the clear button focused from the keyboard; null derives
  /// it from systemBlue as Flutter's Cupertino controls do, and a transparent
  /// color draws none.
  ///
  /// The field itself shows its focus by its cursor.
  final Color? focusColor,

  /// What a mouse over the field adds to its glass, and over the clear
  /// button to its disc; null for a pressed glass's wash at half strength,
  /// and a transparent color shows none.
  final Color? hoverColor,

  /// Builds the field in place of its default look, which then ignores the
  /// other fields.
  ///
  /// Null leaves it to the theme's builder, then the default look.
  final GlassSearchFieldBuilder? builder,
}) extends GlassStyle<GlassSearchFieldStyle> with _$GlassSearchFieldStyle {
  /// Creates a style.
  this;
}

/// An iOS 27 search field: a glass capsule with a magnifier, the query and
/// a clear button.
///
/// UIKit: `UISearchTextField`. SwiftUI: the field of `searchable`. Flutter:
/// `CupertinoSearchTextField`.
///
/// Read the query from [onChanged] and [onSubmitted], or from a
/// [controller] the app owns; [placeholder] replaces the localized
/// "Search". [enabled] false disables the field. It stands anywhere a text
/// field does, or under a navigation bar's large title as
/// `GlassNavigationBar.searchField`.
///
/// ```dart
/// GlassSearchField(
///   placeholder: 'Search plants',
///   onChanged: (query) => setState(() => filter = query),
/// )
/// ```
///
/// The capsule is a [GlassSurface]: liquid glass on the liquid renderer,
/// blurred and lit glass on the fake renderer, and a translucent fill with
/// a hairline rim and a soft shadow on the flat renderer, which also draws
/// when no `GlassScope` is above.
///
/// The field is 48 points tall and shows the clear button while it holds
/// text; its lift and input are [RawGlassSearchField]'s. A long press or a
/// handle drag raises iOS 27's text loupe over the caret, as in a text
/// field (`TextLoupeMotion`). Disabled, the field drops its glass for a
/// plain fill on every renderer and keeps its magnifier and placeholder.
///
/// Fidelity. Measured on iOS 27: the capsule of 48 points (search passport,
/// "Spec - field"). Measured on an iPhone 16 Pro with iOS 27.0.1: the disabled
/// look (search passport, "Disabled field").
///
/// See also:
///
///  * [RawGlassSearchField], the core it is built on.
///  * [GlassSearchFieldStyle], its look.
///  * `GlassTextField`, a field that is not a search.
///  * `CupertinoSearchTextField`, Flutter's iOS search field.
class const GlassSearchField({
  /// The text, or null for the field's own.
  final TextEditingController? controller,

  /// The field's focus node, or null for its own.
  final FocusNode? focusNode,

  /// What the empty field shows, in the style's placeholder color and text
  /// style; the localized "Search" when null.
  final String? placeholder,

  /// Called with the text as the user edits it or clears it.
  final ValueChanged<String>? onChanged,

  /// Called when the user finishes editing with the keyboard's action
  /// key, before [onSubmitted]; null lets the field submit and give up
  /// the focus.
  final VoidCallback? onEditingComplete,

  /// Called with the text when the user submits it from the keyboard.
  final ValueChanged<String>? onSubmitted,

  /// Called for a pointer down outside the field while it has the focus;
  /// null gives up the focus where the platform does.
  final TapRegionCallback? onTapOutside,

  /// Called for a tap on the field while it takes input, focused or not: on
  /// the text the first tap of a series, as `TextField.onTap` hears it, and
  /// around the text each tap that no button in the field takes; null for
  /// nothing.
  final VoidCallback? onTap,

  /// The keyboard, or null for text.
  final TextInputType? keyboardType,

  /// The keyboard's action key.
  ///
  /// See [RawGlassSearchField.textInputAction].
  final TextInputAction textInputAction = TextInputAction.search,

  /// How the keyboard capitalizes what the user types: sentences by
  /// default, as UIKit's search field does.
  final TextCapitalization textCapitalization = TextCapitalization.sentences,

  /// What the platform's autofill may fill the field with, or null for
  /// nothing.
  final Iterable<String>? autofillHints,

  /// What the field passes its text through as the user edits it.
  ///
  /// See [RawGlassSearchField.inputFormatters].
  final List<TextInputFormatter>? inputFormatters,

  /// The most characters the user can type, or null for any number.
  final int? maxLength,

  /// Whether the field takes input.
  final bool enabled = true,

  /// Whether the query shows unchanged by the user: it still takes the
  /// focus and a selection to copy, the keyboard does not show, and the
  /// clear button does nothing.
  final bool readOnly = false,

  /// Whether the field takes focus when it first appears.
  final bool autofocus = false,

  /// The keyboard's brightness, or null for the traits'; the field keeps its
  /// own look.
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

  /// The controller of the query's own scroll, or null for its own; the
  /// field never disposes a given one.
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

  /// The look, over the theme's and the field's defaults.
  final GlassSearchFieldStyle? style,

  /// What accessibility reads for the field; the localized "Search" when
  /// null.
  final String? semanticLabel,

  /// Restores the field's own text, with no [controller], under this id;
  /// null restores nothing.
  final String? restorationId,

  /// What accessibility reads for the clear button; the localized "Clear
  /// text" when null.
  final String? clearSemanticLabel,

  /// The field's states, or null for its own: the field writes focused,
  /// pressed, hovered and disabled to it.
  final WidgetStatesController? statesController,

  /// Builds the edit menu of the field's selection: by default
  /// [GlassEditMenu.editableText], the platform's own menu.
  ///
  /// Null does not turn the menu off: the field then shows the platform's own
  /// where one can show.
  final EditableTextContextMenuBuilder? contextMenuBuilder = _editMenu,
  super.key,
}) extends StatelessWidget {
  /// Creates a search field.
  this;

  static Widget _editMenu(BuildContext context, EditableTextState state) =>
      GlassEditMenu.editableText(editableTextState: state);

  static const _ownText = TextStyle(fontWeight: FontWeight.w500, height: 1.2);

  /// A style from plain values: each `disabled` value applies to a disabled
  /// field, the other to every other state, and a null value keeps the
  /// default. [backgroundColor] tints the glass, and
  /// [disabledBackgroundColor] is the plain fill that replaces it.
  static GlassSearchFieldStyle styleFrom({
    Color? backgroundColor,
    Color? disabledBackgroundColor,
    Color? foregroundColor,
    Color? disabledForegroundColor,
    Color? placeholderColor,
    Color? iconColor,
    Color? disabledIconColor,
    Color? cursorColor,
    TextStyle? textStyle,
    Color? focusColor,
    Color? hoverColor,
  }) => GlassSearchFieldStyle(
    backgroundColor: GlassStyle.enabledOrDisabled(
      backgroundColor,
      disabledBackgroundColor,
    ),
    foregroundColor: GlassStyle.enabledOrDisabled(
      foregroundColor,
      disabledForegroundColor,
    ),
    placeholderColor: GlassStyle.allOrNull(placeholderColor),
    iconColor: GlassStyle.enabledOrDisabled(iconColor, disabledIconColor),
    cursorColor: GlassStyle.allOrNull(cursorColor),
    textStyle: GlassStyle.allOrNull(textStyle),
    focusColor: focusColor,
    hoverColor: hoverColor,
  );

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(context, style, _defaults(context));
    return RawGlassSearchField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      onSubmitted: onSubmitted,
      onTapOutside: onTapOutside,
      onTap: onTap,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      enabled: enabled,
      readOnly: readOnly,
      autofocus: autofocus,
      keyboardAppearance: keyboardAppearance,
      smartDashesType: smartDashesType,
      smartQuotesType: smartQuotesType,
      spellCheckConfiguration: spellCheckConfiguration,
      undoController: undoController,
      scrollController: scrollController,
      selectionControls: selectionControls,
      cursorWidth: cursorWidth,
      cursorRadius: cursorRadius,
      mouseCursor: mouseCursor,
      semanticLabel: semanticLabel,
      restorationId: restorationId,
      statesController: statesController,
      contextMenuBuilder: contextMenuBuilder,
      builder:
          look.builder ??
          (context, details) => _SearchFieldLook(
            details: details,
            style: look,
            placeholder: placeholder,
            clearSemanticLabel: clearSemanticLabel,
          ),
    );
  }

  static GlassSearchFieldStyle _defaults(BuildContext context) {
    final label = GlassTheme.colorsOf(context).label;
    return GlassSearchFieldStyle(
      backgroundColor: const WidgetStateMapper<Color?>({
        WidgetState.disabled: SearchFieldTuning.disabledFill,
        WidgetState.any: null,
      }),
      foregroundColor: WidgetStatePropertyAll(label),
      placeholderColor: SearchFieldTuning.placeholderColors,
      iconColor: WidgetStatePropertyAll(label),
      cursorColor: WidgetStatePropertyAll(GlassTheme.caretColorOf(context)),
      textStyle: WidgetStatePropertyAll(
        GlassTheme.textStyleOf(
          context,
          _textRole,
        ).merge(GlassSearchField._ownText),
      ),
    );
  }
}

/// The measured insets and colors of [GlassSearchField] and the tab bar's
/// search tab.
@internal
abstract final class SearchFieldTuning() {
  /// The space between the field's leading edge and the magnifier.
  ///
  /// Measured on an iPhone 16 Pro (search passport, "Spec - field").
  static const double glyphInset = 12;

  /// The space between the field's leading edge and its text.
  ///
  /// Measured on an iPhone 16 Pro (search passport, "Spec - field").
  static const double textInset = 40.67;

  /// The largest text scale the field's text follows, not measured.
  static const double maxTextScale = 1.5;

  /// The plain fill of a disabled field: 0x767680 at 6 percent in light and 12
  /// percent in dark.
  ///
  /// Measured on an iPhone 16 Pro with iOS 27.0.1 (search passport, "Disabled
  /// field").
  static const disabledFill = GlassDynamicColor.withBrightness(
    color: Color(0x0F767680),
    darkColor: Color(0x1F767680),
  );

  /// The placeholder: secondaryLabel while the field has the focus, and lighter
  /// on the glass without it.
  ///
  /// Measured on an iPhone 16 Pro (search passport, "Spec - field").
  static final WidgetStateProperty<Color?> placeholderColors =
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? const GlassDynamicColor.withBrightness(
                color: Color(0x993C3C43),
                darkColor: Color(0x8AEBEBF5),
              )
            : const GlassDynamicColor.withBrightness(
                color: Color(0x69000000),
                darkColor: Color(0x59FFFFFF),
              ),
      );
}

class const _SearchFieldLook({
  required final GlassSearchFieldDetails details,
  required final GlassSearchFieldStyle style,
  required final String? placeholder,
  required final String? clearSemanticLabel,
}) extends StatefulWidget {
  @override
  State<_SearchFieldLook> createState() => _SearchFieldLookState();
}

class _SearchFieldLookState() extends State<_SearchFieldLook> {
  MotionSelection<GlassFrame>? _scaledBy;
  late MotionSelection<double> _scaleX;
  late MotionSelection<double> _scaleY;

  void _scaleOf(MotionSelection<GlassFrame> frame) {
    if (identical(frame, _scaledBy)) return;
    _scaledBy = frame;
    _scaleX = MotionSelection(() => frame.value.scaleX, clock: frame.clock);
    _scaleY = MotionSelection(() => frame.value.scaleY, clock: frame.clock);
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    final look = widget.style;
    final states = details.states;
    final controller = details.controller;
    final color = StateColors(context, states);
    final background = look.backgroundColor?.resolve(states);
    final icon = color(look.iconColor);
    final placeholderColor = color(look.placeholderColor);
    final scale = GlassTextScale.of(
      context,
      max: SearchFieldTuning.maxTextScale,
      role: _textRole,
    );
    final text = scale.resolve(
      look.textStyle!
          .resolve(states)!
          .copyWith(
            color: color(look.foregroundColor),
          ),
    );
    final placeholder = ListenableBuilder(
      listenable: controller,
      builder: (context, _) => controller.text.isEmpty
          ? ExcludeSemantics(
              child: DefaultTextStyle(
                style: text.copyWith(color: placeholderColor),
                maxLines: 1,
                softWrap: false,
                child: scale.apply(
                  Text(
                    widget.placeholder ??
                        GlassLocalizations.of(context).searchLabel,
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
    final clear = Padding(
      padding: const EdgeInsetsDirectional.only(
        start: 8,
        end: _clearInset,
      ),
      // The target reaches past the glyph only inside its parents' boxes.
      child: SizedBox(
        height: glassMinimumTargetExtent,
        child: Center(
          child: GlassClearButton.searchField(
            onPressed: details.clear,
            fill: icon,
            cross: GlassDynamicColor.resolve(
              const GlassDynamicColor.withBrightness(
                color: Color(0xFFFFFFFF),
                darkColor: Color(0xFF000000),
              ),
              context,
            ),
            focusColor: look.focusColor,
            hoverColor: look.hoverColor,
            semanticLabel: widget.clearSemanticLabel,
          ),
        ),
      ),
    );
    final content = Padding(
      padding: const EdgeInsetsDirectional.only(
        start: SearchFieldTuning.glyphInset,
      ),
      child: Row(
        children: [
          GlassSearchIcon(color: icon),
          SizedBox(
            width:
                SearchFieldTuning.textInset -
                SearchFieldTuning.glyphInset -
                GlassSearchIcon.defaultSize.width,
          ),
          Expanded(
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                placeholder,
                details.text(
                  style: text,
                  cursorColor: color(look.cursorColor),
                  backgroundCursorColor: placeholderColor,
                  scale: scale,
                  loupeBuilder: GlassTextLoupe.builder,
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (context, child) => controller.text.isEmpty
                ? const SizedBox(width: _clearInset)
                : child!,
            child: clear,
          ),
        ],
      ),
    );
    final glass = Glass.regular(tint: background);
    if (states.contains(WidgetState.disabled)) {
      return GlassSurface(role: GlassRole.track, glass: glass, child: content);
    }
    if (GlassSearchFieldHost.maybeOf(context)?.glass == null) {
      return GlassSurface.live(
        frame: details.frame,
        glass: glass,
        states: details.statesListenable,
        focusColor: GlassHighlightsInternal.noRing,
        hoverColor: look.hoverColor,
        child: content,
      );
    }
    _scaleOf(details.frame);
    // A surface fades its content with its glass, and a stacked field's
    // glyph and text stay while its glass comes and goes.
    return Stack(
      fit: StackFit.expand,
      children: [
        GlassSurface.live(
          frame: details.frame,
          glass: glass,
          states: details.statesListenable,
          focusColor: GlassHighlightsInternal.noRing,
          hoverColor: look.hoverColor,
          child: const SizedBox.expand(),
        ),
        MotionTransition(scaleX: _scaleX, scaleY: _scaleY, child: content),
      ],
    );
  }
}

// The role of the typed text and the placeholder alike.
const _textRole = GlassTextRole.body;
