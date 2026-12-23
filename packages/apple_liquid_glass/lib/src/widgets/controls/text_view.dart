import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/src/widgets/controls/text_loupe.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/edit_menu.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/controls/text_view.style.g.dart';

/// The look of a [GlassTextView], like Flutter's `ButtonStyle`.
///
/// [textStyle] and [cursorColor] resolve against the view's states
/// (focused, hovered, disabled) and fall through, state by state, from this
/// style to the theme's to the view's defaults: a null for a state leaves
/// that state to the next one, and the text styles a state resolves to on
/// more than one of them merge attribute by attribute.
///
/// See also:
///
///  * [GlassTextView], the view it styles.
///  * `GlassTextFieldStyle`, the look of a text field, with the border,
///    placeholder, error and fill a text view does not draw.
@immutable
class const GlassTextViewStyle({
  /// The text style of the text: the theme's body style, 17 points regular,
  /// in the label of [GlassTheme.colorsOf], by default.
  ///
  /// Measured on the iOS 27.2 simulator (text field passport, "Text view").
  final WidgetStateProperty<TextStyle?>? textStyle,

  /// The color of the text cursor, of the selection's grabbers, and at a fifth
  /// of its alpha (0.35 in dark) of the selection; by default the tint's,
  /// UIKit's legacy blues with the default system tint
  /// ([GlassTheme.caretColorOf]).
  ///
  /// Measured (text field passport, "Caret, selection, marked text colours").
  final WidgetStateProperty<Color?>? cursorColor,

  /// The space between the view's edges and its text; by default 8 at the
  /// top and the bottom and 5 at the sides.
  final EdgeInsetsGeometry? padding,
}) extends GlassStyle<GlassTextViewStyle> with _$GlassTextViewStyle {
  /// Creates a style.
  this;
}

/// An iOS text view: text of any length that fills its box with no border
/// and scrolls within it, its scroll indicator showing while it scrolls.
///
/// UIKit: `UITextView`. SwiftUI: `TextEditor`. Flutter: a `TextField` with
/// `expands` and no decoration.
///
/// ```dart
/// SizedBox(
///   height: 200,
///   child: GlassTextView(controller: notes),
/// )
/// ```
///
/// It fills the height it is given, so give it one. The text is the body style
/// in the label color, 8 points inside the top and the bottom and 5 inside the
/// sides, and [style] sets its text style, its caret and that space; the
/// scroll indicator is 3 points wide, black at 0.35 with 1.5 point corners,
/// and fades out once the text rests. Input, focus, the selection, the loupe
/// and the edit menu are [RawGlassTextField]'s.
///
/// Fidelity. Measured on the iOS 27.2 simulator (`UITextView`): the insets and
/// the scroll indicator (text field passport, "Text view"). The indicator's
/// color in dark mode, white at 0.35, is this package's.
///
/// See also:
///
///  * [GlassTextViewStyle], its look.
///  * `GlassTextField`, a field of a few lines.
///  * [RawGlassTextField], the core it is built on.
///  * `TextField`, whose `expands` form Flutter offers.
class const GlassTextView({
  /// The text, or null for the view's own.
  final TextEditingController? controller,

  /// The view's focus node, or null for its own.
  final FocusNode? focusNode,

  /// The controller of the text's scroll, which the scroll indicator
  /// follows, or null for the view's own.
  final ScrollController? scrollController,

  /// Called with the text as the user edits it.
  final ValueChanged<String>? onChanged,

  /// The keyboard the view raises: multiline by default.
  final TextInputType keyboardType = TextInputType.multiline,

  /// What the keyboard capitalizes: sentences by default.
  final TextCapitalization textCapitalization = TextCapitalization.sentences,

  /// Whether the keyboard corrects spelling.
  final bool autocorrect = true,

  /// Whether the keyboard suggests words.
  final bool enableSuggestions = true,

  /// Whether the view takes input.
  final bool enabled = true,

  /// Whether the text can be selected and copied but not edited.
  final bool readOnly = false,

  /// Whether the view takes focus when it first appears.
  final bool autofocus = false,

  /// The look, over the theme's and the view's defaults.
  final GlassTextViewStyle? style,

  /// What accessibility reads for the view, or null for nothing.
  final String? semanticLabel,

  /// Restores the view's own text, with no [controller], under this id;
  /// null restores nothing.
  final String? restorationId,

  /// The view's states, or null for its own: the view writes focused,
  /// hovered and disabled to it.
  final WidgetStatesController? statesController,
  super.key,
}) extends StatefulWidget {
  /// Creates a text view.
  this;

  /// The space between the view's edges and its text by default
  /// ([GlassTextViewStyle.padding]): 8 at the top and the bottom, 5 at the
  /// sides.
  static const EdgeInsets _textInset = EdgeInsets.symmetric(
    horizontal: 5,
    vertical: 8,
  );

  /// The scroll indicator: black at 0.35 in light, white at 0.35 in dark.
  static const _indicatorColor = GlassDynamicColor.withBrightness(
    color: Color(0x59000000),
    darkColor: Color(0x59FFFFFF),
  );

  /// The scroll indicator's width.
  static const double _indicatorThickness = 3;

  @override
  State<GlassTextView> createState() => _GlassTextViewState();
}

class _GlassTextViewState() extends State<GlassTextView> {
  ScrollController? _ownScroll;

  ScrollController get _scroll =>
      widget.scrollController ?? (_ownScroll ??= ScrollController());

  @override
  void dispose() {
    _ownScroll?.dispose();
    super.dispose();
  }

  static GlassTextViewStyle _defaults(BuildContext context) =>
      GlassTextViewStyle(
        textStyle: WidgetStatePropertyAll(
          GlassTheme.textStyleOf(
            context,
            _textRole,
          ).copyWith(color: GlassTheme.colorsOf(context).label),
        ),
        cursorColor: WidgetStatePropertyAll(GlassTheme.caretColorOf(context)),
        padding: GlassTextView._textInset,
      );

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(
      context,
      widget.style,
      _defaults(context),
    );
    final scroll = _scroll;
    return RawGlassTextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      onChanged: widget.onChanged,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.textCapitalization,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      semanticLabel: widget.semanticLabel,
      restorationId: widget.restorationId,
      statesController: widget.statesController,
      maxLines: null,
      expands: true,
      scrollController: scroll,
      contextMenuBuilder: (context, state) =>
          GlassEditMenu.editableText(editableTextState: state),
      builder: (context, details) => GlassHighlightPaint(
        states: details.statesListenable,
        hoverColor: const Color(0x00000000),
        shape: const LiquidRoundedRectangle(radius: 0),
        child: _indicated(context, details, look, scroll),
      ),
    );
  }

  Widget _indicated(
    BuildContext context,
    GlassTextFieldDetails details,
    GlassTextViewStyle look,
    ScrollController scroll,
  ) {
    final states = details.states;
    final scale = GlassTextScale.of(context, role: _textRole);
    final text = look.textStyle!.resolve(states)!;
    return RawScrollbar(
      controller: scroll,
      thickness: GlassTextView._indicatorThickness,
      radius: const Radius.circular(GlassTextView._indicatorThickness / 2),
      thumbColor: GlassDynamicColor.resolve(
        GlassTextView._indicatorColor,
        context,
      ),
      child: Padding(
        padding: look.padding!,
        child: details.text(
          style: scale.resolve(
            text.copyWith(
              color: GlassDynamicColor.maybeResolve(text.color, context),
            ),
          ),
          cursorColor: StateColors(context, states)(look.cursorColor),
          scale: scale,
          loupeBuilder: GlassTextLoupe.builder,
        ),
      ),
    );
  }
}

const _textRole = GlassTextRole.body;
