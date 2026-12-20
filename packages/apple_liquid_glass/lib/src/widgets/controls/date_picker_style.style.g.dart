// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'date_picker_style.dart';

mixin _$GlassDatePickerStyle on GlassStyle<GlassDatePickerStyle> {
  GlassDatePickerStyle get _self => this as GlassDatePickerStyle;

  @override
  GlassDatePickerStyle merge(GlassDatePickerStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassDatePickerStyle(
      accentColor: self.accentColor ?? other.accentColor,
      labelColor: self.labelColor ?? other.labelColor,
      labelFillColor: self.labelFillColor ?? other.labelFillColor,
      weekdayColor: self.weekdayColor ?? other.weekdayColor,
      todayFillColor: self.todayFillColor ?? other.todayFillColor,
      selectedDayTextColor:
          self.selectedDayTextColor ?? other.selectedDayTextColor,
      unavailableDayTextColor:
          self.unavailableDayTextColor ?? other.unavailableDayTextColor,
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      titleTextStyle:
          other.titleTextStyle?.merge(self.titleTextStyle) ??
          self.titleTextStyle,
      weekdayTextStyle:
          other.weekdayTextStyle?.merge(self.weekdayTextStyle) ??
          self.weekdayTextStyle,
      dayTextStyle:
          other.dayTextStyle?.merge(self.dayTextStyle) ?? self.dayTextStyle,
      selectedDayTextStyle:
          other.selectedDayTextStyle?.merge(self.selectedDayTextStyle) ??
          self.selectedDayTextStyle,
      labelTextStyle:
          other.labelTextStyle?.merge(self.labelTextStyle) ??
          self.labelTextStyle,
      wheels: self.wheels?.merge(other.wheels) ?? other.wheels,
      dayBuilder: self.dayBuilder ?? other.dayBuilder,
      titleBuilder: self.titleBuilder ?? other.titleBuilder,
      arrowBuilder: self.arrowBuilder ?? other.arrowBuilder,
      weekdayBuilder: self.weekdayBuilder ?? other.weekdayBuilder,
      monthYearBuilder: self.monthYearBuilder ?? other.monthYearBuilder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassDatePickerStyle copyWith({
    Color? accentColor,
    Color? labelColor,
    Color? labelFillColor,
    Color? weekdayColor,
    Color? todayFillColor,
    Color? selectedDayTextColor,
    Color? unavailableDayTextColor,
    Color? focusColor,
    Color? hoverColor,
    TextStyle? titleTextStyle,
    TextStyle? weekdayTextStyle,
    TextStyle? dayTextStyle,
    TextStyle? selectedDayTextStyle,
    TextStyle? labelTextStyle,
    GlassPickerStyle? wheels,
    GlassDatePickerDayBuilder? dayBuilder,
    GlassDatePickerTitleBuilder? titleBuilder,
    GlassDatePickerArrowBuilder? arrowBuilder,
    GlassDatePickerWeekdayBuilder? weekdayBuilder,
    GlassDatePickerMonthYearBuilder? monthYearBuilder,
  }) {
    final self = _self;
    return GlassDatePickerStyle(
      accentColor: accentColor ?? self.accentColor,
      labelColor: labelColor ?? self.labelColor,
      labelFillColor: labelFillColor ?? self.labelFillColor,
      weekdayColor: weekdayColor ?? self.weekdayColor,
      todayFillColor: todayFillColor ?? self.todayFillColor,
      selectedDayTextColor: selectedDayTextColor ?? self.selectedDayTextColor,
      unavailableDayTextColor:
          unavailableDayTextColor ?? self.unavailableDayTextColor,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      titleTextStyle: titleTextStyle ?? self.titleTextStyle,
      weekdayTextStyle: weekdayTextStyle ?? self.weekdayTextStyle,
      dayTextStyle: dayTextStyle ?? self.dayTextStyle,
      selectedDayTextStyle: selectedDayTextStyle ?? self.selectedDayTextStyle,
      labelTextStyle: labelTextStyle ?? self.labelTextStyle,
      wheels: wheels ?? self.wheels,
      dayBuilder: dayBuilder ?? self.dayBuilder,
      titleBuilder: titleBuilder ?? self.titleBuilder,
      arrowBuilder: arrowBuilder ?? self.arrowBuilder,
      weekdayBuilder: weekdayBuilder ?? self.weekdayBuilder,
      monthYearBuilder: monthYearBuilder ?? self.monthYearBuilder,
    );
  }

  @override
  GlassDatePickerStyle lerp(GlassDatePickerStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassDatePickerStyle(
      accentColor: GlassDynamicColor.lerp(
        self.accentColor,
        other.accentColor,
        t,
      ),
      labelColor: GlassDynamicColor.lerp(self.labelColor, other.labelColor, t),
      labelFillColor: GlassDynamicColor.lerp(
        self.labelFillColor,
        other.labelFillColor,
        t,
      ),
      weekdayColor: GlassDynamicColor.lerp(
        self.weekdayColor,
        other.weekdayColor,
        t,
      ),
      todayFillColor: GlassDynamicColor.lerp(
        self.todayFillColor,
        other.todayFillColor,
        t,
      ),
      selectedDayTextColor: GlassDynamicColor.lerp(
        self.selectedDayTextColor,
        other.selectedDayTextColor,
        t,
      ),
      unavailableDayTextColor: GlassDynamicColor.lerp(
        self.unavailableDayTextColor,
        other.unavailableDayTextColor,
        t,
      ),
      focusColor: GlassDynamicColor.lerp(self.focusColor, other.focusColor, t),
      hoverColor: GlassDynamicColor.lerp(self.hoverColor, other.hoverColor, t),
      titleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.titleTextStyle,
        other.titleTextStyle,
        t,
      ),
      weekdayTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.weekdayTextStyle,
        other.weekdayTextStyle,
        t,
      ),
      dayTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.dayTextStyle,
        other.dayTextStyle,
        t,
      ),
      selectedDayTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.selectedDayTextStyle,
        other.selectedDayTextStyle,
        t,
      ),
      labelTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.labelTextStyle,
        other.labelTextStyle,
        t,
      ),
      wheels: GlassStyle.lerpStyle(self.wheels, other.wheels, t),
      dayBuilder: t < 0.5 ? self.dayBuilder : other.dayBuilder,
      titleBuilder: t < 0.5 ? self.titleBuilder : other.titleBuilder,
      arrowBuilder: t < 0.5 ? self.arrowBuilder : other.arrowBuilder,
      weekdayBuilder: t < 0.5 ? self.weekdayBuilder : other.weekdayBuilder,
      monthYearBuilder: t < 0.5
          ? self.monthYearBuilder
          : other.monthYearBuilder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassDatePickerStyle &&
        other.accentColor == self.accentColor &&
        other.labelColor == self.labelColor &&
        other.labelFillColor == self.labelFillColor &&
        other.weekdayColor == self.weekdayColor &&
        other.todayFillColor == self.todayFillColor &&
        other.selectedDayTextColor == self.selectedDayTextColor &&
        other.unavailableDayTextColor == self.unavailableDayTextColor &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor &&
        other.titleTextStyle == self.titleTextStyle &&
        other.weekdayTextStyle == self.weekdayTextStyle &&
        other.dayTextStyle == self.dayTextStyle &&
        other.selectedDayTextStyle == self.selectedDayTextStyle &&
        other.labelTextStyle == self.labelTextStyle &&
        other.wheels == self.wheels &&
        other.dayBuilder == self.dayBuilder &&
        other.titleBuilder == self.titleBuilder &&
        other.arrowBuilder == self.arrowBuilder &&
        other.weekdayBuilder == self.weekdayBuilder &&
        other.monthYearBuilder == self.monthYearBuilder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.accentColor,
      self.labelColor,
      self.labelFillColor,
      self.weekdayColor,
      self.todayFillColor,
      self.selectedDayTextColor,
      self.unavailableDayTextColor,
      self.focusColor,
      self.hoverColor,
      self.titleTextStyle,
      self.weekdayTextStyle,
      self.dayTextStyle,
      self.selectedDayTextStyle,
      self.labelTextStyle,
      self.wheels,
      self.dayBuilder,
      self.titleBuilder,
      self.arrowBuilder,
      self.weekdayBuilder,
      self.monthYearBuilder,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Color>(
        'accentColor',
        self.accentColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'labelColor',
        self.labelColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'labelFillColor',
        self.labelFillColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'weekdayColor',
        self.weekdayColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'todayFillColor',
        self.todayFillColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'selectedDayTextColor',
        self.selectedDayTextColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'unavailableDayTextColor',
        self.unavailableDayTextColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'focusColor',
        self.focusColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'hoverColor',
        self.hoverColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'titleTextStyle',
        self.titleTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'weekdayTextStyle',
        self.weekdayTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'dayTextStyle',
        self.dayTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'selectedDayTextStyle',
        self.selectedDayTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'labelTextStyle',
        self.labelTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassPickerStyle>(
        'wheels',
        self.wheels,
        defaultValue: null,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassDatePickerDayBuilder>.has(
        'dayBuilder',
        self.dayBuilder,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassDatePickerTitleBuilder>.has(
        'titleBuilder',
        self.titleBuilder,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassDatePickerArrowBuilder>.has(
        'arrowBuilder',
        self.arrowBuilder,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassDatePickerWeekdayBuilder>.has(
        'weekdayBuilder',
        self.weekdayBuilder,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassDatePickerMonthYearBuilder>.has(
        'monthYearBuilder',
        self.monthYearBuilder,
      ),
    );
  }
}
