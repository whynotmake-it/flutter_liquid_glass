import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/widgets/controls/activity_indicator.dart';
import 'package:apple_liquid_glass/src/widgets/controls/button_style.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassTextRole;
export 'package:apple_liquid_glass/raw.dart' show GlassButtonRole;
export 'package:liquid_glass_renderer/painting.dart'
    show
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape;

/// A button's constructor: whether it is prominent and how it draws.
enum _Variant(
  final _Drawn drawn, {

  /// Whether the button takes the accent as its glass's tint.
  final bool isProminent = false,
}) {
  regular(_Drawn.glass),
  prominent(_Drawn.glass, isProminent: true),
  clear(_Drawn.clearGlass),
  prominentClear(_Drawn.clearGlass, isProminent: true),
  plain(_Drawn.plain),
  gray(_Drawn.flat),
  tinted(_Drawn.flat),
  filled(_Drawn.flat),
}

/// How a button's body draws: on glass, on clear glass, as its content
/// alone, or on a flat fill.
enum _Drawn() {
  glass,
  clearGlass,
  plain,
  flat,
}

/// The preset sizes of a button: its text, insets and corners (UIKit
/// `UIButton.Configuration.Size`, SwiftUI `controlSize`). Medium is the
/// default, as in UIKit.
///
/// The text grows on its role's curve: 36 and 40 points at the third
/// accessibility size. UIKit's mini is small on an iPhone.
///
/// A button takes its size from its style
/// ([GlassButtonStyle.controlSize]), so a nested [GlassTheme] whose button
/// style sets one sizes every button under it, as UIKit sizes each button
/// alone: on iOS only buttons take a size preset, so no other control reads
/// it.
///
/// Measured on the iOS 27.2 simulator for every preset, glass ones
/// included (button passport, "Sizes" and "Corner radius").
enum GlassControlSize(
  /// The role of the button's text.
  final GlassTextRole textRole,

  /// The space between the button's edges and its label.
  final EdgeInsets padding,

  /// The corner of a gray, tinted or filled button's fill, at most half the
  /// button's height; glass buttons are capsules at every size.
  final double cornerRadius,
) {
  /// 28 points tall for one line of 15 point text.
  small(
    GlassTextRole.subheadline,
    EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    14,
  ),

  /// 34.33 points tall for one line of 17 point text.
  medium(
    GlassTextRole.body,
    EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    17,
  ),

  /// 50.33 points tall for one line of 17 point text.
  large(
    GlassTextRole.body,
    EdgeInsets.symmetric(horizontal: 20, vertical: 15),
    25,
  ),
}

/// An iOS 27 button: a glass capsule around a text or icon label.
///
/// UIKit: `UIButton.Configuration.glass()`. SwiftUI:
/// `.buttonStyle(.glass)`. Flutter: `FilledButton`.
///
/// Pass the label as [child] and the action as [onPressed]; a null
/// [onPressed] disables the button. [GlassButton.prominent] tints the
/// glass with the theme's primary color; [GlassButton.clear] and
/// [GlassButton.prominentClear] use clear glass, for buttons over photos
/// and video, where the label needs contrast of its own;
/// [GlassButton.plain] draws no glass, only its label in the primary
/// color, for text actions in content. [style], usually
/// built with [styleFrom], changes colors, text, padding and size. The
/// button stands anywhere; a `GlassMenuAnchor` around it gives it a menu.
///
/// ```dart
/// GlassButton.prominent(
///   onPressed: () => debugPrint('saved'),
///   child: const Text('Save'),
/// )
/// ```
///
/// Its body is a [GlassSurface] drawn by the renderer above it. The liquid
/// renderer draws liquid glass that bends and lights what lies behind it
/// and glows under the finger; the fake renderer blurs and lights it, with
/// no bending and no glow; the flat renderer, which also draws when no
/// `GlassScope` is above, draws a translucent fill with a hairline rim and
/// a soft shadow, and reads nothing behind it.
///
/// A touch lifts, leans and lights the body as [RawGlassButton] does. A
/// prominent button draws its label in the color that reads on whichever
/// tint its style gives it ([GlassThemeData.primaryContrastingColor]). A
/// disabled regular button keeps its glass, a disabled prominent one is
/// tinted systemGray4, and every disabled button draws its label in
/// tertiaryLabel. Its menu form, UIKit's `UIButton.menu`, is a
/// `GlassMenuAnchor` around it: the button describes its glass to the
/// anchor ([GlassSource]), and the menu grows out of it and carries its
/// tint and label as it grows.
///
/// Fidelity. Measured on an iPhone 16 Pro with iOS 27.0.1: the press, and the
/// disabled look in light and dark (glass button passport, "Spec" and
/// "Disabled"). Measured: a prominent label's white or black, as
/// `UIButton.Configuration` gives it under Mac Catalyst (glass button passport,
/// "Prominent title on a light tint"). Measured on the iOS 27.2 simulator: the
/// label's text and insets at each [GlassControlSize] (button passport,
/// "Sizes"). The icon size is not measured.
///
/// See also:
///
///  * [RawGlassButton], the core it is built on.
///  * [GlassButtonStyle], its look.
///  * `GlassMenuAnchor`, which gives it a menu.
///  * `FilledButton`, Flutter's Material button.
class GlassButton extends StatelessWidget {
  /// Creates a regular glass button.
  const GlassButton({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.regular;

  /// Creates a prominent glass button, tinted with the theme's primary
  /// color.
  ///
  /// UIKit: `UIButton.Configuration.prominentGlass()`. SwiftUI:
  /// `.buttonStyle(.glassProminent)`. A disabled one is tinted systemGray4.
  const GlassButton.prominent({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.prominent;

  /// Creates a clear glass button, for buttons over rich media; its label
  /// needs contrast of its own.
  ///
  /// UIKit: `UIButton.Configuration.clearGlass()`.
  const GlassButton.clear({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.clear;

  /// Creates a prominent clear glass button: clear glass under a grey, its
  /// title in the label color, as iOS 27 draws it. iOS scales the grey by the
  /// brightness of what lies under each point; this draws the grey it gives a
  /// backdrop of middle brightness, within about five levels of it over white,
  /// black and middle grey.
  ///
  /// Measured on the iOS 27.2 simulator (button passport, "Look per trait").
  ///
  /// UIKit: `UIButton.Configuration.prominentClearGlass()`.
  const GlassButton.prominentClear({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.prominentClear;

  /// Creates a plain button: its label in the theme's primary color, with
  /// no glass and no background.
  ///
  /// UIKit: `UIButton.Configuration.plain()`. SwiftUI:
  /// `.buttonStyle(.borderless)`. Flutter: `TextButton`.
  ///
  /// It is UIKit's medium plain button: 17 point text 12 points in from
  /// its sides and 7 from its top and bottom, 34.33 points tall for one
  /// line. A press dims the label to 0.75 of its color at once and a lift
  /// brings it back at once, with no lift, lean or glow; a finger takes it
  /// within 44 by 44 points around a smaller button, and a release within
  /// 70 points of it presses it, as UIKit's. A disabled one draws its label
  /// in tertiaryLabel. Focused from the keyboard it draws Flutter's
  /// Cupertino focus ring around its capsule, and a mouse over it dims the
  /// label half as much as a press, or fills its capsule with the style's
  /// [GlassButtonStyle.hoverColor].
  ///
  /// Fidelity. Measured on the iOS 27.2 simulator: the size, insets, text and
  /// press (button passport, "Sizes" and "Pressed under a real touch"). Not
  /// measured: the disabled plain button (borrowed from the other presets), the
  /// focus ring and the hover.
  const GlassButton.plain({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.plain;

  /// Creates a gray button: its label in the label color on a gray fill,
  /// with no glass.
  ///
  /// UIKit: `UIButton.Configuration.gray()`. SwiftUI:
  /// `.buttonStyle(.bordered)`. Flutter: `FilledButton.tonal`.
  ///
  /// The fill is secondarySystemFill ((120, 120, 128) at 0.16 in light,
  /// 0.32 in dark); the shape is UIKit's dynamic corner, 17 points on a
  /// medium button (14 small, 25 large). A press dims the fill and the
  /// label to 0.75 of their alpha at once, as a [GlassButton.plain] dims
  /// its label; a disabled one draws (120, 120, 128) at 0.12 (0.24 in
  /// dark, 0.18 and 0.30 under Increase Contrast) under a tertiaryLabel
  /// label.
  ///
  /// Fidelity. Measured on the iOS 27.2 simulator: the fill, the label, the
  /// sizes, the corners and the press of each preset (button passport, "Look
  /// per trait", "Corner radius" and "Pressed under a real touch").
  const GlassButton.gray({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.gray;

  /// Creates a tinted button: its label in the theme's primary color on a
  /// fill of that color at 0.18 (0.25 in dark), with no glass.
  ///
  /// UIKit: `UIButton.Configuration.tinted()`. SwiftUI:
  /// `.buttonStyle(.bordered)` with a tint. The shape and the disabled look are
  /// [GlassButton.gray]'s; a press dims the fill to 0.65 of its alpha and the
  /// label to 0.75.
  ///
  /// Measured on the iOS 27.2 simulator (button passport, "Look per trait" and
  /// "Pressed under a real touch").
  const GlassButton.tinted({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.tinted;

  /// Creates a filled button: its label in white, or the color that reads
  /// on the fill, on a fill of the theme's primary color, with no glass.
  ///
  /// UIKit: `UIButton.Configuration.filled()`. SwiftUI:
  /// `.buttonStyle(.borderedProminent)`. Flutter: `FilledButton`. The
  /// shape, the press and the disabled look are [GlassButton.gray]'s.
  const GlassButton.filled({
    required this.onPressed,
    required this.child,
    this.style,
    this.statesController,
    this.isSelected,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.loading = false,
    this.autorepeat = false,
    this.subtitle,
    this.role = GlassButtonRole.normal,
    super.key,
  }) : _variant = _Variant.filled;

  /// Called when the button is pressed; null disables it.
  final VoidCallback? onPressed;

  /// The label.
  final Widget child;

  /// The look, over the theme's and the button's defaults.
  final GlassButtonStyle? style;

  /// Where the button writes its states, or null for its own.
  ///
  /// Its pressed state is UIKit's touch events: on while a finger holds the
  /// button (`isHeld`), off as it slides away (`touchDragExit`) and on as it
  /// comes back (`touchDragEnter`), and off at a lift away from it
  /// (`touchUpOutside`) or a cancel (`touchCancel`), where [onPressed] does not
  /// run.
  final WidgetStatesController? statesController;

  /// Whether the button is a toggle that is on, as UIKit's `isSelected`; null
  /// for a button that is not a toggle ([RawGlassButton.isSelected]).
  ///
  /// A toggle that is on takes UIKit's selected look: a plain or gray button
  /// the tinted button's look, with a tinted fill a plain button otherwise
  /// lacks, a tinted button the filled one's, and a regular glass button the
  /// tint in its glass under a label in the color that reads on it. The
  /// filled, prominent and clear buttons look the same either way. A disabled
  /// toggle draws as a disabled button. An app's [WidgetState.selected] on
  /// [statesController] gives the same look, as a `ButtonStyle` resolves it
  /// on Flutter's buttons, but tells accessibility nothing.
  ///
  /// Measured on the iOS 27.2 simulator, in light and at rest (button
  /// passport, "Selected look"). NEAR: the dark look takes the tinted
  /// button's dark fill, and a press dims as the look the toggle takes does
  /// (a tinted look's fill to 0.65, a filled look's to 0.75); on regular
  /// glass UIKit lays a vibrant plate of the tint over
  /// the glass, drawn here as the tint in the glass, as a prominent button's.
  /// None of these was measured, nor a disabled toggle's look.
  final bool? isSelected;

  /// The button's focus node, or null for its own.
  final FocusNode? focusNode;

  /// Whether the button takes focus when it first appears.
  final bool autofocus;

  /// What accessibility reads for the button; null lets its label speak.
  final String? semanticLabel;

  /// Whether a spinning [GlassActivityIndicator] shows in the label: in place
  /// of an [Icon] label, else before the label, the button growing by its
  /// width, as UIKit's `showsActivityIndicator` puts its spinner in the image's
  /// place: a 75 point medium button turns 95.33 wide.
  ///
  /// The button still takes taps; set [onPressed] to null to refuse them while
  /// the work runs. The spinner is part of the default look: a button with a
  /// [GlassButtonStyle.builder] shows none of its own.
  ///
  /// Measured on the iOS 27.2 simulator (button passport, "Sizes").
  final bool loading;

  /// Whether a held button presses again 0.5 s after the touch and on UIKit's
  /// autorepeat clock after, as SwiftUI's `buttonRepeatBehavior(.enabled)`
  /// ([RawGlassButton.autorepeat]).
  ///
  /// Measured: the stepper's clock (stepper passport, "The repeat clock").
  final bool autorepeat;

  /// A second line under [child], as UIKit's `UIButton.Configuration`
  /// `subtitle`: footnote text, 13 points regular at the default text size, 1
  /// point under the title (its `titlePadding`), centered with it: a medium
  /// button with a subtitle is 51 tall.
  ///
  /// Measured on the iOS 27.2 simulator (button passport, "Sizes").
  final Widget? subtitle;

  /// What the button does in its group, as UIKit's `UIButton.role`: a
  /// [GlassButtonRole.primary] button draws its title semibold in its control
  /// size's text role, so it grows by the wider text, and nothing else
  /// changes; a [GlassButtonStyle.textStyle] merges over that text, so only
  /// a weight of its own replaces the semibold. A style's builder reads the
  /// role as [GlassButtonDetails.role].
  ///
  /// Measured on the iOS 27.2 simulator (button passport, "Roles").
  final GlassButtonRole role;

  final _Variant _variant;

  bool get _prominent => _variant.isProminent;

  /// The grey prominent clear glass lays over the clear glass: (120, 120,
  /// 128) times the 0.76 iOS 27 gives it over a backdrop of middle
  /// brightness (it scales it by 0.475 of the backdrop's luma plus 0.525),
  /// at 0.16 in light, 0.32 in dark, 0.24 and 0.40 under Increase Contrast.
  static const _prominentClearGrey =
      GlassDynamicColor.withBrightnessAndContrast(
        color: Color.fromRGBO(92, 92, 98, 0.16),
        darkColor: Color.fromRGBO(92, 92, 98, 0.32),
        highContrastColor: Color.fromRGBO(92, 92, 98, 0.24),
        darkHighContrastColor: Color.fromRGBO(92, 92, 98, 0.40),
      );

  bool get _clear => _variant.drawn == _Drawn.clearGlass;

  bool get _plain => _variant.drawn == _Drawn.plain;

  bool get _flat => _variant.drawn == _Drawn.flat;

  /// A style from plain values: each `disabled` value applies to a
  /// disabled button, the other to every other state, and a null value
  /// keeps the default.
  static GlassButtonStyle styleFrom({
    Color? backgroundColor,
    Color? disabledBackgroundColor,
    Color? foregroundColor,
    Color? disabledForegroundColor,
    Color? iconColor,
    Color? disabledIconColor,
    TextStyle? textStyle,
    EdgeInsetsGeometry? padding,
    Size? minimumSize,
    double? iconSize,
    GlassControlSize? controlSize,
    LiquidShape? shape,
    Color? focusColor,
    Color? hoverColor,
  }) => GlassButtonStyle(
    backgroundColor: GlassStyle.enabledOrDisabled(
      backgroundColor,
      disabledBackgroundColor,
    ),
    foregroundColor: GlassStyle.enabledOrDisabled(
      foregroundColor,
      disabledForegroundColor,
    ),
    iconColor: GlassStyle.enabledOrDisabled(iconColor, disabledIconColor),
    textStyle: GlassStyle.allOrNull(textStyle),
    controlSize: controlSize,
    padding: GlassStyle.allOrNull(padding),
    minimumSize: GlassStyle.allOrNull(minimumSize),
    iconSize: GlassStyle.allOrNull(iconSize),
    shape: shape,
    focusColor: focusColor,
    hoverColor: hoverColor,
  );

  // A subtitle's distance under the title (button passport).
  static const double _titlePadding = 1;

  // Not measured (glass-button passport).
  static const _iconSize = 22.0;

  // A pressed plain button's title alpha, and a pressed gray or filled
  // button's fill and title alpha (button passport).
  static const double _pressedPlain = 0.75;

  // A pressed tinted button's fill alpha; its title takes [_pressedPlain]
  // (button passport).
  static const double _pressedTintedFill = 0.65;

  // A disabled gray, tinted or filled button's fill: (120, 120, 128) at
  // 0.12 and 0.24 in dark, 0.18 and 0.30 under Increase Contrast (dark mode
  // passport).
  static const _disabledFill = GlassDynamicColor.withBrightnessAndContrast(
    color: Color(0x1F787880),
    darkColor: Color(0x3D787880),
    highContrastColor: Color(0x2E787880),
    darkHighContrastColor: Color(0x4D787880),
  );

  // A tinted button's fill: the tint at 0.18 in light and 0.25 in dark
  // (button passport), read from this color's alpha.
  static const _tintedAlpha = GlassDynamicColor.withBrightness(
    color: Color(0x2E000000),
    darkColor: Color(0x40000000),
  );

  static const _transparent = Color(0x00000000);

  /// The button's own look at [context] under the [given] style: every
  /// field but [GlassButtonStyle.iconColor], which takes the foreground's,
  /// [GlassButtonStyle.shape], whose absence gives a flat fill its control
  /// size's corner, and [GlassButtonStyle.builder] is set, and
  /// [GlassButtonStyle.backgroundColor] only on a prominent or flat button
  /// and for the selected state of a plain or regular one.
  ///
  /// [GlassButtonStyle.focusColor] and [GlassButtonStyle.hoverColor] stay
  /// unset too, so the ring and the hover wash derive from the fill. The text
  /// and the padding follow the control size the button's style or the
  /// theme's sets; the text is its role's style from the theme
  /// ([GlassTheme.textStyleOf]), semibold on a [GlassButtonRole.primary]
  /// button.
  GlassButtonStyle _defaultsOf(BuildContext context, GlassButtonStyle? given) {
    final disabledLabel = GlassTheme.colorsOf(context).tertiaryLabel;
    final size = given?.controlSize ?? GlassControlSize.medium;
    final text = GlassTheme.textStyleOf(context, size.textRole);
    final sized = GlassButtonStyle(
      textStyle: WidgetStatePropertyAll(
        role == GlassButtonRole.primary
            ? text.copyWith(fontWeight: FontWeight.w600)
            : text,
      ),
      padding: WidgetStatePropertyAll(size.padding),
      minimumSize: const WidgetStatePropertyAll(Size.zero),
      iconSize: const WidgetStatePropertyAll(_iconSize),
      controlSize: size,
    );
    final tint = GlassTheme.tintOf(context);
    final tintedFill = tint.withValues(
      alpha: GlassDynamicColor.resolve(_tintedAlpha, context).a * tint.a,
    );
    final content = GlassTheme.contentColorOf(context);
    if (_plain) {
      return sized.copyWith(
        backgroundColor: WidgetStateMapper<Color?>({
          WidgetState.disabled: null,
          WidgetState.selected: tintedFill,
        }),
        foregroundColor: WidgetStateMapper<Color?>({
          WidgetState.disabled: disabledLabel,
          WidgetState.any: tint,
        }),
      );
    }
    final label = GlassTheme.colorsOf(context).label;
    if (_flat) {
      final solid = _variant != _Variant.gray;
      return sized.copyWith(
        backgroundColor: WidgetStateMapper<Color?>({
          WidgetState.disabled: _disabledFill,
          WidgetState.selected: solid ? tint : tintedFill,
          WidgetState.any: switch (_variant) {
            _Variant.tinted => tintedFill,
            _Variant.filled => tint,
            _ => GlassColors.secondarySystemFill,
          },
        }),
        foregroundColor: WidgetStateMapper<Color?>({
          WidgetState.disabled: disabledLabel,
          WidgetState.selected: solid ? content(tint) : tint,
          WidgetState.any: switch (_variant) {
            _Variant.tinted => tint,
            _Variant.filled => content(tint),
            _ => label,
          },
        }),
      );
    }
    // Prominent clear glass lays a grey over the clear glass, under a title
    // of the label color, where prominent glass takes the tint; selected
    // regular glass takes the tint too.
    final fill = _prominent
        ? WidgetStateMapper<Color?>({
            WidgetState.disabled: GlassColors.systemGray4,
            WidgetState.any: _clear ? _prominentClearGrey : tint,
          })
        : _clear
        ? null
        : WidgetStateMapper<Color?>({
            WidgetState.disabled: null,
            WidgetState.selected: tint,
          });
    final ownFill = given?.backgroundColor != null;
    final drawnFill = fill == null
        ? null
        : GlassStyle.mergeStates(given?.backgroundColor, fill);
    return sized.copyWith(
      backgroundColor: fill,
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) return disabledLabel;
        final drawn = drawnFill?.resolve(states);
        final tinted = _prominent || states.contains(WidgetState.selected);
        return drawn == null || !tinted || (_clear && !ownFill)
            ? label
            : content(drawn);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final given = GlassTheme.givenStyle(context, style);
    final look = GlassTheme.resolveStyle(
      context,
      style,
      _defaultsOf(context, given),
    );
    final button = RawGlassButton(
      onPressed: onPressed,
      shape: look.shape ?? LiquidRoundedSuperellipse.capsule,
      statesController: statesController,
      isSelected: isSelected,
      focusNode: focusNode,
      autofocus: autofocus,
      semanticLabel: semanticLabel,
      autorepeat: autorepeat,
      role: role,
      builder:
          look.builder ??
          (context, details) => _plain || _flat
              ? _plainBody(context, details, look)
              : _defaultBody(context, details, look),
      child: switch (subtitle) {
        null => child,
        final subtitle => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(height: _titlePadding),
            GlassDefaultTextStyle(
              role: GlassTextRole.footnote,
              child: subtitle,
            ),
          ],
        ),
      },
    );
    if (!GlassSource.isSourceAt(context)) return button;
    final states = {
      if (onPressed == null) WidgetState.disabled,
      if (isSelected ?? false) WidgetState.selected,
    };
    return GlassSource(
      description: GlassSourceDescription(
        tint: StateColors(
          context,
          states,
        ).maybe(look.backgroundColor),
        semanticLabel: semanticLabel,
      ),
      child: button,
    );
  }

  Widget _defaultBody(
    BuildContext context,
    GlassButtonDetails details,
    GlassButtonStyle look,
  ) {
    final states = details.states;
    final tint = look.backgroundColor?.resolve(states);
    return GlassSurface.live(
      frame: details.body,
      glass: _clear ? Glass.clear(tint: tint) : Glass.regular(tint: tint),
      states: details.statesListenable,
      focusColor: look.focusColor,
      hoverColor: look.hoverColor,
      child: _label(context, look, states, details.label),
    );
  }

  Widget _plainBody(
    BuildContext context,
    GlassButtonDetails details,
    GlassButtonStyle look,
  ) {
    final states = details.states;
    final hover = look.hoverColor;
    double dimTo(double pressed) => states.contains(WidgetState.pressed)
        ? pressed
        : hover == null && states.contains(WidgetState.hovered)
        ? GlassHighlights.hoverDimOf(pressed)
        : 1.0;
    final dim = dimTo(_pressedPlain);
    final selected = states.contains(WidgetState.selected);
    final tintedLook = _variant == _Variant.tinted
        ? !selected
        : selected && _variant != _Variant.filled;
    final fillDim = tintedLook ? dimTo(_pressedTintedFill) : dim;
    final label = _label(context, look, states, details.label, dim: dim);
    final colors = StateColors(context, states);
    return GlassHighlightPaint(
      states: details.statesListenable,
      shape: look.shape ?? LiquidRoundedSuperellipse.capsule,
      focusColor: look.focusColor,
      hoverColor: hover ?? _transparent,
      tint: colors(look.foregroundColor),
      child: switch (_flat || selected
          ? colors.maybe(look.backgroundColor)
          : null) {
        final fill? => GlassButtonFill(
          color: fill,
          opacity: fillDim,
          shape: look.shape,
          controlSize: look.controlSize!,
          child: label,
        ),
        null => label,
      },
    );
  }

  Widget _label(
    BuildContext context,
    GlassButtonStyle look,
    Set<WidgetState> states,
    Widget label, {
    double dim = 1,
  }) {
    T resolve<T>(WidgetStateProperty<T?>? property) =>
        property!.resolve(states) as T;
    Color dimmed(Color color) =>
        dim == 1 ? color : color.withValues(alpha: color.a * dim);
    final color = StateColors(context, states);
    final foreground = dimmed(color(look.foregroundColor));
    final icon = dimmed(color(look.iconColor, color(look.foregroundColor)));
    return GlassButtonLabel(
      foregroundColor: foreground,
      iconColor: icon,
      controlSize: look.controlSize!,
      textStyle: resolve<TextStyle>(look.textStyle),
      iconSize: resolve<double>(look.iconSize),
      padding: resolve<EdgeInsetsGeometry>(look.padding),
      minimumSize: resolve<Size>(look.minimumSize),
      loading: loading,
      child: label,
    );
  }
}

class _FillPainter(
  final Color color,
  final double dim,
  final LiquidShape? shape,
  final double corner,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    (shape ??
            LiquidRoundedSuperellipse(
              radius: math.min(corner, size.height / 2),
            ))
        .paintInterior(
          canvas,
          Offset.zero & size,
          Paint()..color = color.withValues(alpha: color.a * dim),
        );
  }

  @override
  bool shouldRepaint(_FillPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dim != dim ||
      oldDelegate.shape != shape ||
      oldDelegate.corner != corner;
}

/// The label of a glass button, a part of its look a raw button's builder
/// may keep: [child] centered in [padding], at least [minimumSize], its text
/// in [textStyle] over [controlSize]'s role and in [foregroundColor], grown
/// on that role's curve, its icons [iconSize] in [iconColor]; while
/// [loading], an activity indicator before it, in place of an icon.
///
/// By default the medium preset ([GlassControlSize.medium]), with 22 point
/// icons, whose size is not measured.
///
/// See also:
///
///  * [GlassButton], whose label it lays out.
///  * [GlassButtonFill], the fill under a gray, tinted or filled button's
///    label.
///  * [RawGlassButton], whose builder may keep it.
class const GlassButtonLabel({
  /// The text's color, and the icons' without [iconColor], resolved.
  required final Color foregroundColor,

  /// The label: a [Text], an [Icon] or a row of both.
  required final Widget child,

  /// The icons' color, resolved, or null for [foregroundColor].
  final Color? iconColor,

  /// The text's own style, merged over the style of [controlSize]'s role
  /// from the theme before the text size scales it.
  final TextStyle? textStyle,

  /// The preset size: the role the text takes and grows on, and the
  /// padding where [padding] is null.
  final GlassControlSize controlSize = GlassControlSize.medium,

  /// The icons' size.
  final double iconSize = GlassButton._iconSize,

  /// The space around the label, or null for [controlSize]'s.
  final EdgeInsetsGeometry? padding,

  /// The least size of the label with its padding.
  final Size minimumSize = Size.zero,

  /// Whether an activity indicator stands before the text, in place of an
  /// icon.
  final bool loading = false,
  super.key,
}) extends StatelessWidget {
  /// Lays out [child] as a glass button's label.
  this;

  @override
  Widget build(BuildContext context) {
    final role = controlSize.textRole;
    final scale = GlassTextScale.of(context, role: role);
    final style = GlassTheme.textStyleOf(context, role).merge(textStyle);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minimumSize.width,
        minHeight: minimumSize.height,
      ),
      child: Padding(
        padding: padding ?? controlSize.padding,
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: IconTheme.merge(
            data: IconThemeData(
              color: iconColor ?? foregroundColor,
              size: iconSize,
            ),
            child: DefaultTextStyle.merge(
              style: scale.resolve(style.copyWith(color: foregroundColor)),
              child: !loading
                  ? scale.apply(child)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlassActivityIndicator(
                          style: GlassActivityIndicatorStyle(
                            color: foregroundColor,
                          ),
                        ),
                        if (child is! Icon) scale.apply(child),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('foregroundColor', foregroundColor))
      ..add(ColorProperty('iconColor', iconColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<TextStyle>(
          'textStyle',
          textStyle,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<GlassControlSize>(
          'controlSize',
          controlSize,
          defaultValue: GlassControlSize.medium,
        ),
      )
      ..add(
        DoubleProperty(
          'iconSize',
          iconSize,
          defaultValue: GlassButton._iconSize,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Size>(
          'minimumSize',
          minimumSize,
          defaultValue: Size.zero,
        ),
      )
      ..add(FlagProperty('loading', value: loading, ifTrue: 'loading'));
  }
}

/// The fill of a gray, tinted or filled glass button, a part of its look a raw
/// button's builder may keep: [color] at [opacity] in [shape], else in iOS 27's
/// rounded rectangle whose corner is [controlSize]'s own radius
/// ([GlassControlSize.cornerRadius]), at most half the height; [child] over
/// it.
///
/// Measured on the iOS 27.2 simulator (button passport, "Corner radius").
///
/// See also:
///
///  * [GlassButton.gray], [GlassButton.tinted] and [GlassButton.filled], which
///    draw it.
///  * [GlassButtonLabel], which usually stands on it.
class const GlassButtonFill({
  /// The fill, resolved.
  required final Color color,

  /// How much of [color]'s alpha shows: a pressed button's dimming.
  final double opacity = 1,

  /// The fill's shape, or null for iOS's rounded rectangle.
  final LiquidShape? shape,

  /// The preset size whose corner the rounded rectangle takes.
  final GlassControlSize controlSize = GlassControlSize.medium,

  /// What stands over the fill, usually a [GlassButtonLabel].
  final Widget? child,
  super.key,
}) extends StatelessWidget {
  /// Fills the button's box under [child].
  this;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _FillPainter(color, opacity, shape, controlSize.cornerRadius),
    child: child,
  );
}
