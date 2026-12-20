import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_tuning.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_parts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show Spring;

part 'package:apple_liquid_glass/src/widgets/presentations/menu_style.style.g.dart';

/// The look of a glass menu's rows; a null field leaves it to the theme's
/// style, then the default, which follows the brightness.
///
/// The builders draw a menu's rows, headers and highlight in place of the
/// default parts ([GlassMenuRow], [GlassMenuSectionHeader],
/// [GlassMenuHighlight]). The menu keeps what each part stands for around
/// whatever a builder draws: its place, its semantics, its touch and key
/// target. A builder runs when the menu builds its rows, not as the menu
/// moves: what moves reaches it as a listenable in its details.
///
/// Fidelity. Measured on an iPhone 16 Pro, iOS 27: the defaults (menu API
/// passport, "Measured").
///
/// See also:
///
///  * `GlassMenuAnchor` and `GlassContextMenu`, which wear it.
///  * [GlassMenuMetrics], the layout of the inside of a menu.
@immutable
class const GlassMenuStyle({
  /// The row titles, whose color also draws row glyphs, over the default 17
  /// points in label at 96 percent.
  ///
  /// The menu measures its titles in it to lay out the rows.
  final TextStyle? textStyle,

  /// The titles and glyphs of destructive rows; systemRed by default.
  final Color? destructiveColor,

  /// The pill under the highlighted row.
  final Color? highlightColor,

  /// Subtitles and section headers; secondaryLabel by default.
  final Color? secondaryColor,

  /// Disabled rows and the loading row; tertiaryLabel by default.
  final Color? disabledColor,

  /// The hairline between groups of rows.
  final Color? separatorColor,

  /// The platter under the selected palette cell.
  final Color? paletteSelectionColor,

  /// The layout of the menu's inside: its width, its rows, its header, its
  /// separators and its cells; [GlassMenuMetrics.standard], the measured
  /// iOS 27 menu, by default.
  ///
  /// The menu grows it with the text size as it grows the standard one
  /// ([GlassMenuMetrics.scaled]). UIKit gives an app no say over these, so a
  /// menu laid out by other metrics no longer matches iOS's.
  final GlassMenuMetrics? metrics,

  /// Builds a row or a cell of an item or a submenu in place of
  /// [GlassMenuRow].
  ///
  /// Null leaves it to the theme's builder, then [GlassMenuRow].
  final GlassMenuRowBuilder? rowBuilder,

  /// Builds a section's header in place of [GlassMenuSectionHeader].
  ///
  /// A submenu card's header always draws its own: the title that grows out
  /// of the row and turns bold, the chevron that turns to go back and the
  /// separator under it, which no part draws for a builder.
  ///
  /// Null leaves it to the theme's builder, then [GlassMenuSectionHeader].
  final GlassMenuHeaderBuilder? headerBuilder,

  /// Builds the highlight under the highlighted row in place of
  /// [GlassMenuHighlight].
  ///
  /// Null leaves it to the theme's builder, then [GlassMenuHighlight].
  final GlassMenuHighlightBuilder? highlightBuilder,

  /// The springs and the hold the menu moves on in place of the measured
  /// ones.
  ///
  /// It merges field by field: an instance's hold delay keeps the theme's
  /// open spring. Null leaves it to the theme's style, then the measured
  /// motion.
  final GlassMenuMotionStyle? motion,
}) extends GlassStyle<GlassMenuStyle> with _$GlassMenuStyle {
  /// Creates a style.
  this;
}

/// The springs and the hold a glass menu moves on in place of the measured
/// iOS 27 ones; a null field leaves it to the theme's style, then the
/// measured motion.
///
/// Each field replaces one spring or delay of the law the menu runs, a
/// button's menu or a context menu, whose morphs differ. The rest of the
/// law stays measured: the fades, kicks and blurs that follow the springs.
/// Under Reduce Motion the menu opens and closes on the measured springs,
/// whatever [open] and [close] say.
///
/// Fidelity. UIKit gives an app no say over a menu's motion, so a menu on
/// other springs no longer moves as iOS's.
///
/// See also:
///
///  * [GlassMenuStyle.motion], which holds it.
@immutable
class const GlassMenuMotionStyle({
  /// The spring the menu opens on, out of its source, unless Reduce Motion
  /// is on.
  ///
  /// Null keeps the measured one: the morph's eject spring, which differs
  /// between a button's menu and a context menu.
  final Spring? open,

  /// The spring the menu closes on, back into its source, unless Reduce
  /// Motion is on.
  ///
  /// Null keeps the measured one: the morph's absorb spring.
  final Spring? close,

  /// Seconds a finger rests on a menu's button before the menu opens under
  /// it without a release; 0.22 by default.
  ///
  /// A context menu opens as its preview lifts, which this leaves as
  /// measured.
  final double? holdDelay,

  /// The spring a submenu card grows out of its row on and goes back into
  /// it on, at every depth.
  ///
  /// Null keeps the measured ones, which differ between the push out of the
  /// root menu, a push out of a card and the way back.
  final Spring? submenu,

  /// The spring the highlight slides on from one row to the next.
  final Spring? highlight,
}) with Diagnosticable, _$GlassMenuMotionStyle {
  /// Creates a style.
  this;

  /// The style between [a] and [b] at [t].
  static GlassMenuMotionStyle? lerp(
    GlassMenuMotionStyle? a,
    GlassMenuMotionStyle? b,
    double t,
  ) => _$lerpGlassMenuMotionStyle(a, b, t);
}

/// Package-internal members of [GlassMenuStyle].
@internal
extension GlassMenuStyleInternal on GlassMenuStyle {
  /// [style] over the theme's style over the measured defaults at
  /// [context] ([MenuLook]), with every field set and every color resolved.
  ///
  /// The destructive, secondary and disabled colors are the system's
  /// ([GlassColors.systemRed], [GlassColors.secondaryLabel],
  /// [GlassColors.tertiaryLabel]), so they follow Increase Contrast as iOS
  /// 27's menu does. A [GlassColorScheme] replaces the title color with its
  /// label and the disabled color with its tertiary label. The menu shows
  /// in an overlay, outside the text style of the screen its button sits
  /// on, so [textStyle] is the whole style of its titles: it replaces the
  /// overlay's ambient text style instead of merging into it.
  static GlassMenuStyle resolve(BuildContext context, GlassMenuStyle? style) {
    if (style != null && (_resolved[style] ?? false)) return style;
    Color resolved(Color color) =>
        GlassDynamicColor.plain(GlassDynamicColor.resolve(color, context));
    final colors = GlassTheme.colorsOf(context);
    final look = GlassTheme.resolveStyle(
      context,
      style,
      GlassMenuStyle(
        textStyle: GlassTheme.textStyleOf(context, MenuLook.titleRole).merge(
          TextStyle(
            color:
                GlassTheme.colorSchemeOf(context)?.label ?? MenuLook.titleColor,
          ),
        ),
        destructiveColor: GlassColors.systemRed,
        highlightColor: MenuLook.highlightColor,
        secondaryColor: colors.secondaryLabel,
        disabledColor: colors.tertiaryLabel,
        separatorColor: MenuLook.separatorColor,
        paletteSelectionColor: MenuLook.paletteSelectionColor,
        metrics: GlassMenuMetrics.standard,
      ),
    );
    final text = look.textStyle!;
    final result = GlassMenuStyle(
      textStyle: text.copyWith(color: resolved(text.color!)),
      destructiveColor: resolved(look.destructiveColor!),
      highlightColor: resolved(look.highlightColor!),
      secondaryColor: resolved(look.secondaryColor!),
      disabledColor: resolved(look.disabledColor!),
      separatorColor: resolved(look.separatorColor!),
      paletteSelectionColor: resolved(look.paletteSelectionColor!),
      metrics: look.metrics,
      rowBuilder: look.rowBuilder,
      headerBuilder: look.headerBuilder,
      highlightBuilder: look.highlightBuilder,
      motion: look.motion,
    );
    _resolved[result] = true;
    return result;
  }

  /// The law a menu wearing this style runs: the measured button's menu, or
  /// the context menu when [context], with the springs and the hold
  /// [motion] sets in their place.
  MenuTuning tuning({required bool context}) {
    final base = context ? MenuTuning.context : MenuTuning.standard;
    final motion = this.motion;
    if (motion == null) return base;
    return base.copyWith(
      open: motion.open,
      close: motion.close,
      holdDuration: motion.holdDelay,
      submenu: motion.submenu,
      highlight: motion.highlight,
    );
  }

  static final _resolved = Expando<bool>('resolved menu style');
}

/// The measured look of a glass menu's rows.
///
/// Fidelity. Measured on an iPhone 16 Pro, iOS 27, unless a value says
/// otherwise (menu API passport, "Measured").
@internal
abstract final class MenuLook() {
  /// The text role of a row's title: body, 17 points at the default text
  /// size.
  static const titleRole = GlassTextRole.body;

  /// The text role of a row's subtitle and of a section header: footnote,
  /// 13 points at the default text size.
  static const subtitleRole = GlassTextRole.footnote;

  /// The color of row titles: the label at 96 percent.
  static const titleColor = GlassDynamicColor.withBrightness(
    color: Color(0xF5000000),
    darkColor: Color(0xF5FFFFFF),
  );

  /// The fill of the pill under the highlighted row.
  ///
  /// NEAR, ours: the highlight's background was not measured.
  static const highlightColor = GlassDynamicColor.withBrightness(
    color: Color(0x1F000000),
    darkColor: Color(0x29FFFFFF),
  );

  /// The hairline between groups of rows, which renders 229 on the 249 light
  /// platter and 50 on the 32 dark one.
  ///
  /// Measured on iOS 27.0 (menu API passport, "Recheck").
  static const separatorColor = GlassDynamicColor.withBrightness(
    color: Color(0x14000000),
    darkColor: Color(0x14FFFFFF),
  );

  /// The platter under the selected palette cell, which renders 233 on the 249
  /// light platter and 53 on the 32 dark one.
  ///
  /// Measured off iOS 27 stills.
  static const paletteSelectionColor = GlassDynamicColor.withBrightness(
    color: Color(0x10000000),
    darkColor: Color(0x18FFFFFF),
  );

  /// The row glyph size, in points.
  ///
  /// Measured on the view tree of an iOS 27 menu.
  static const double rowIconSize = 20;

  /// The gap below a row title.
  ///
  /// Measured on the view tree of an iOS 27 menu, in its 60 point subtitle row.
  static const double subtitleGap = 2.67;

  /// The checkmark bounds.
  static const Size checkSize = Size(13.33, 12.33);

  /// The mixed-state dash bounds.
  static const Size mixedSize = Size(12.67, 3.67);

  /// The submenu chevron bounds.
  ///
  /// Measured on the iOS 27.2 simulator (menu API passport, "Recheck").
  static const Size chevronSize = Size(9.33, 12.67);

  /// The selection glyph slot; a layout default, not measured.
  static const double markSlot = 16;

  /// The row image slot; a layout default, not measured.
  static const double imageSlot = 30;

  /// The width of the 17 point title a small cell shows in place of its hidden
  /// glyph.
  ///
  /// Measured on the iOS 27.2 simulator (menu API passport, "Element size,
  /// title lines, image visibility, order, highlight handler").
  static const double smallTitleWidth = 38;

  /// The horizontal inset of the highlight pill from the menu's sides.
  ///
  /// Measured on the iOS simulator (menu button passport, "How UIKit renders
  /// it").
  static const double highlightInset = 10;

  /// The cell highlight radius; a rendering default, not measured.
  static const double cellHighlightRadius = 12;

  /// The menu scroll indicator width; a rendering default, not measured.
  static const double scrollThickness = 3;

  /// The menu scroll indicator edge inset; a rendering default, not measured.
  static const double scrollInset = 4;
}
