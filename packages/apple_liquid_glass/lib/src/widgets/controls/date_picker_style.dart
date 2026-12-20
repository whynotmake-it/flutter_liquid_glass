import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/widgets/controls/date_picker.dart';
import 'package:apple_liquid_glass/src/widgets/controls/picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/raw.dart'
    show GlassDatePickerMonthYearDetails, GlassDatePickerWeekdayDetails;

part 'package:apple_liquid_glass/src/widgets/controls/date_picker_style.style.g.dart';

/// The look of a [GlassDatePicker], a [GlassTimePicker] and of the compact
/// picker's labels and wheels; a null field leaves it to the theme's style,
/// then the default, which follows the brightness and Increase Contrast.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the default colors and text
/// sizes of the calendar and the labels (calendar passport, "Geometry" and
/// "Selection and today"; date picker passport, "Recheck").
///
/// See also:
///
///  * [GlassDatePicker] and [GlassTimePicker], which it styles.
///  * `GlassCompactDatePicker`, whose labels and wheels it styles too.
@immutable
class const GlassDatePickerStyle({
  /// The accent: the text of an open label, the month title's chevron,
  /// today's number and, when today is the chosen day, its disc, with the
  /// number on it in the color that reads on it
  /// ([GlassThemeData.primaryContrastingColor]); the theme's primary color,
  /// then systemBlue, by default.
  final Color? accentColor,

  /// The text of a compact label, the month title, a day, the month
  /// chevrons and the disc behind the chosen day when it is not today; label
  /// by default. The wheels' rows take [wheels].
  final Color? labelColor,

  /// The fill of a compact label; tertiarySystemFill by default.
  final Color? labelFillColor,

  /// The weekday initials; secondaryLabel by default.
  final Color? weekdayColor,

  /// The fill behind today when it is not selected; the accent at the
  /// default's opacity by default.
  final Color? todayFillColor,

  /// The chosen day's number on its [labelColor] disc; by default white,
  /// or black on a [labelColor] too light for white, which is the opposite
  /// of label, and the theme's [GlassThemeData.primaryContrastingColor] on
  /// its accent.
  final Color? selectedDayTextColor,

  /// The number of a day the picker does not offer, drawn with no disc, so that
  /// neither today's nor the chosen day's shows on it; quaternaryLabel by
  /// default, as UIKit draws a day its delegate cannot select.
  ///
  /// Measured (calendar passport, "Decorations, multi-date selection and
  /// unselectable days").
  final Color? unavailableDayTextColor,

  /// The keyboard focus ring of a part; by default the ring Flutter's
  /// Cupertino controls derive from the accent.
  final Color? focusColor,

  /// What a part adds under the pointer; by default the wash of a glass
  /// body.
  final Color? hoverColor,

  /// The month title, over the default 17 points, semibold.
  final TextStyle? titleTextStyle,

  /// The weekday initials, over the default 13 points, semibold, in
  /// [weekdayColor].
  final TextStyle? weekdayTextStyle,

  /// A day's number, over the default 20 points.
  ///
  /// The calendar draws it in the color the day's state gives.
  final TextStyle? dayTextStyle,

  /// The chosen day's number, over the default 20 points, semibold.
  final TextStyle? selectedDayTextStyle,

  /// A compact label, over the default 17 points.
  ///
  /// The label draws it in [labelColor], or the accent while it is open.
  final TextStyle? labelTextStyle,

  /// The wheels: the time, count-down and month and year pickers' and the
  /// calendar's month and year wheels, over the theme's [GlassPickerStyle]
  /// and a picker's defaults, as one `UIPickerView` styles every wheel.
  final GlassPickerStyle? wheels,

  /// Builds each day of the calendar's month, as wide as its cell
  /// ([GlassDatePickerDayDetails.size]), in place of the default
  /// [GlassDatePickerDayCell] in this style's colors and text styles, which
  /// it may keep; null leaves it to the theme's builder, then the default.
  final GlassDatePickerDayBuilder? dayBuilder,

  /// Builds the calendar's month title in place of the default
  /// [GlassDatePickerTitleLabel], which it may keep; null leaves it to the
  /// theme's builder, then the default.
  final GlassDatePickerTitleBuilder? titleBuilder,

  /// Builds each of the calendar's two month arrows in place of the default
  /// [GlassDatePickerArrowChevron], which it may keep; null leaves it to the
  /// theme's builder, then the default.
  final GlassDatePickerArrowBuilder? arrowBuilder,

  /// Builds the head of each of the calendar's weekday columns in place of
  /// the default initial in [weekdayTextStyle]; null leaves it to the
  /// theme's builder, then the default.
  final GlassDatePickerWeekdayBuilder? weekdayBuilder,

  /// Builds what the calendar's title opens in place of the default month
  /// and year wheels in [wheels], the ones a [GlassMonthYearPicker] shows;
  /// null leaves it to the theme's builder, then the default.
  final GlassDatePickerMonthYearBuilder? monthYearBuilder,
}) extends GlassStyle<GlassDatePickerStyle> with _$GlassDatePickerStyle {
  /// Creates a style.
  this;
}

/// Package-internal members of [GlassDatePickerStyle].
@internal
extension GlassDatePickerStyleInternal on GlassDatePickerStyle {
  /// The text role of the calendar's month title.
  static const titleRole = GlassTextRole.headline;

  /// The text role of the weekday initials.
  static const weekdayRole = GlassTextRole.footnote;

  /// The text role of the day numbers.
  static const dayRole = GlassTextRole.title3;

  /// The text role of the pickers' other text: the labels and the wheels'
  /// surroundings.
  static const labelRole = GlassTextRole.body;

  /// The largest text scale the fixed-size calendar follows: body text's
  /// size at the first accessibility size, 28 points. At AX3 UIKit draws the
  /// calendar's text at that step's sizes (calendar passport, "Geometry").
  static const double maxTextScale = 28 / 17;

  /// The colors a resolved look's parts show the keyboard focus and the
  /// pointer over them in at [context].
  GlassHighlightLook highlightsAt(BuildContext context) =>
      GlassHighlightLook.of(
        context,
        focusColor: focusColor,
        hoverColor: hoverColor,
        tint: accentColor,
      );

  /// [style] over the theme's style over the measured defaults at
  /// [context], with every color but the focus and hover colors and every
  /// text style set; [wheels] stays as the two styles give it, for the
  /// wheels to resolve over the theme's [GlassPickerStyle].
  ///
  /// The defaults follow the ambient brightness and Increase Contrast; an
  /// accent without a today fill of its own lends the today fill its color
  /// at the default's opacity. Dynamic colors resolve at [context];
  /// the text styles are merged, and each part resolves its own with
  /// [GlassTextScale.resolve] at the scale it draws at.
  static GlassDatePickerStyle resolve(
    BuildContext context,
    GlassDatePickerStyle? style,
  ) {
    final colors = GlassTheme.colorsOf(context);
    final look = GlassTheme.resolveStyle(
      context,
      style,
      GlassDatePickerStyle(
        labelColor: GlassDynamicColor.plain(colors.label),
        labelFillColor: GlassDynamicColor.plain(
          GlassDynamicColor.resolve(GlassColors.tertiarySystemFill, context),
        ),
        weekdayColor: GlassDynamicColor.plain(colors.secondaryLabel),
        unavailableDayTextColor: colors.quaternaryLabel,
        titleTextStyle: GlassTheme.textStyleOf(
          context,
          titleRole,
        ).merge(_title),
        dayTextStyle: GlassTheme.textStyleOf(context, dayRole).merge(_day),
        selectedDayTextStyle: GlassTheme.textStyleOf(
          context,
          dayRole,
        ).merge(_daySelected),
        labelTextStyle: GlassTheme.textStyleOf(
          context,
          labelRole,
        ).merge(_compact),
      ),
    );
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    Color? maybeResolved(Color? color) =>
        GlassDynamicColor.maybeResolve(color, context);
    final accent = GlassDynamicColor.plain(
      GlassTheme.tintOf(context, color: look.accentColor),
    );
    final labelColor = resolved(look.labelColor!);
    final weekdayColor = resolved(look.weekdayColor!);
    return GlassDatePickerStyle(
      labelFillColor: resolved(look.labelFillColor!),
      labelColor: labelColor,
      accentColor: accent,
      weekdayColor: weekdayColor,
      todayFillColor:
          maybeResolved(look.todayFillColor) ??
          accent.withValues(alpha: _todayFillAlpha),
      selectedDayTextColor:
          maybeResolved(look.selectedDayTextColor) ??
          GlassTheme.contentColorOf(context)(labelColor),
      unavailableDayTextColor: resolved(look.unavailableDayTextColor!),
      focusColor: maybeResolved(look.focusColor),
      hoverColor: maybeResolved(look.hoverColor),
      titleTextStyle: look.titleTextStyle,
      weekdayTextStyle: GlassTheme.textStyleOf(context, weekdayRole)
          .merge(_weekday)
          .copyWith(color: weekdayColor)
          .merge(look.weekdayTextStyle),
      dayTextStyle: look.dayTextStyle,
      selectedDayTextStyle: look.selectedDayTextStyle,
      labelTextStyle: look.labelTextStyle,
      wheels: look.wheels,
      dayBuilder: look.dayBuilder,
      titleBuilder: look.titleBuilder,
      arrowBuilder: look.arrowBuilder,
      weekdayBuilder: look.weekdayBuilder,
      monthYearBuilder: look.monthYearBuilder,
    );
  }
}

/// The pickers' text: body text in the label color.
@internal
extension GlassDatePickerLabel on GlassDatePickerStyle {
  /// The style of the pickers' text at [context], resolved at [scale].
  TextStyle labelStyle(BuildContext context, GlassTextScale scale) =>
      scale.resolve(
        GlassTheme.textStyleOf(
          context,
          GlassDatePickerStyleInternal.labelRole,
        ).merge(TextStyle(color: labelColor)),
      );
}

// The weights and line boxes UIKit draws the date picker's text styles in.
const _title = TextStyle(height: 1.2);
final _weekday = TextStyle(
  fontWeight: FontWeight.w600,
  height: GlassDatePickerStyleInternal.weekdayRole.height,
);
const _day = TextStyle(height: 1.2);
const _daySelected = TextStyle(fontWeight: FontWeight.w600, height: 1.2);
final _compact = TextStyle(
  height: GlassDatePickerStyleInternal.labelRole.height,
);

// Today's disc: the accent at 12 percent (calendar passport).
const double _todayFillAlpha = 0x1F / 255;
