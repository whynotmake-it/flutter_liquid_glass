import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/widgets/controls/button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/raw.dart' show GlassButtonDetails;

part 'package:apple_liquid_glass/src/widgets/controls/button_style.style.g.dart';

/// The look of a [GlassButton], like Flutter's `ButtonStyle`.
///
/// A [WidgetStateProperty] field is resolved against the button's states, and
/// every other field holds one value for all of them. A button looks a field
/// up in its own style, then in the theme's, then in its defaults, state by
/// state: a property that gives null for a state leaves that state to the
/// next one, and `WidgetStatePropertyAll(null)` hands every state on. [merge]
/// combines two styles the same way.
///
/// A theme keeps one [GlassButtonStyle] for every kind of [GlassButton], as
/// Flutter's `FilledButtonTheme` styles each `FilledButton` and its tonal
/// form; each kind keeps its own defaults under it. A style for one kind
/// alone is that button's own `style`.
///
/// See also:
///
///  * [GlassButton], the button it styles.
///  * `ButtonStyle`, Flutter's style of the same shape.
@immutable
class const GlassButtonStyle({
  /// The tint of a glass button's glass, or the fill of a gray, tinted or
  /// filled one; an untinted glass button's resolves to null, and a plain
  /// button draws no body to color but the fill of its selected state.
  final WidgetStateProperty<Color?>? backgroundColor,

  /// The color of the label's text, and of its icons without [iconColor].
  final WidgetStateProperty<Color?>? foregroundColor,

  /// The color of the label's icons.
  final WidgetStateProperty<Color?>? iconColor,

  /// The style of the label's text, merged over the text style of the
  /// [controlSize]'s role from the theme; its color comes from
  /// [foregroundColor].
  final WidgetStateProperty<TextStyle?>? textStyle,

  /// The preset size, as UIKit's `buttonSize` and SwiftUI's `controlSize`:
  /// the text role and the insets the button takes where [textStyle] and
  /// [padding] leave them, and the corner of a flat fill; null is
  /// [GlassControlSize.medium], UIKit's default.
  final GlassControlSize? controlSize,

  /// The space around the label.
  final WidgetStateProperty<EdgeInsetsGeometry?>? padding,

  /// The smallest size of the button.
  final WidgetStateProperty<Size?>? minimumSize,

  /// The size of the label's icons.
  ///
  /// It wins over an ambient `IconTheme`'s size, and so does the button's
  /// default where no style sets it, as with Flutter's `ButtonStyle.iconSize`;
  /// an [Icon] that sets its own size keeps it.
  final WidgetStateProperty<double?>? iconSize,

  /// The outline of the button's glass, or of its fill, as UIKit's
  /// `cornerStyle` and SwiftUI's `buttonBorderShape` set it; null keeps a glass
  /// button's capsule and a gray, tinted or filled button's dynamic corner.
  ///
  /// A plain button draws no body, so it shapes only its hover fill and focus
  /// ring with it.
  ///
  /// UIKit resolves its corner styles from the button's height: `capsule` is
  /// half of it, `large` a quarter, `medium` 0.175 of it and `small` an eighth;
  /// a [LiquidRoundedSuperellipse] of that radius draws each of them.
  ///
  /// Measured on the iOS 27.2 simulator (button passport, "Corner radius").
  final LiquidShape? shape,

  /// The ring around a button focused from the keyboard; null derives it
  /// from the glass's tint as Flutter's Cupertino button does, and a
  /// transparent color draws none.
  final Color? focusColor,

  /// What a mouse over the button adds to its glass; null for a pressed
  /// glass's wash at half strength, and a transparent color shows none.
  final Color? hoverColor,

  /// Builds the button's look in place of the default one; the button then
  /// ignores the other fields but [shape], still its outline, and
  /// [backgroundColor], still the tint a menu or a sheet that grows out of it
  /// starts from.
  ///
  /// Null leaves it to the theme's builder, then the default look.
  final GlassButtonBuilder? builder,
}) extends GlassStyle<GlassButtonStyle> with _$GlassButtonStyle {
  /// Creates a style.
  this;
}
