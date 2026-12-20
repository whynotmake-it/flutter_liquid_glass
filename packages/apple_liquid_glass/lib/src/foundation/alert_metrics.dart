import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The geometry of an iOS 27 alert and action sheet: the platter, its text,
/// its text fields and its buttons; iOS's by default.
///
/// The presentation keeps [screenMargin] from the screen's sides and
/// [safeAreaInset] inside the safe area; `GlassAlert` lays its platter out
/// by the rest, [width] wide or [popoverWidth] in a popover, and
/// `GlassAlertActions` its buttons. A body of the app's own
/// (`GlassAlertStyle.builder`) reads them as it likes.
///
/// Fidelity. Measured on an iPhone 16 Pro, iOS 27, unless a field says
/// otherwise (alerts passport, "Alert").
///
/// See also:
///
///  * `GlassAlertStyle.metrics`, which holds them.
@immutable
final class const GlassAlertMetrics({
  /// The width of an alert's platter, 320 by default.
  final double width = 320,

  /// The width of an action sheet shown as a popover, 240 by default
  /// (alerts passport, "Action sheet popover").
  final double popoverWidth = 240,

  /// The radius of the platter's corners, 34 by default.
  final double cornerRadius = 34,

  /// The least space between the platter and the screen's sides, 20 by
  /// default: an engineering layout default, not measured.
  final double screenMargin = 20,

  /// How far inside the safe area an alert too tall for it stops, at its top
  /// and its bottom, 27 by default: 724 tall on an 874 point screen with
  /// insets of 62 and 34.
  final double safeAreaInset = 27,

  /// The space between the platter's top and its first text label, 22 by
  /// default.
  ///
  /// Measured on iOS 27 alerts on an iPhone 16 Pro: the title `UILabel` rests
  /// 22 points under the platter's top in a column alert (313 in a platter at
  /// 291) and in a row alert with a text field (218 in 196).
  final double headerTop = 22,

  /// The space between the platter's sides and its text, 30 by default.
  final double textInset = 30,

  /// The space between the title and the message, 22 pixels at 3x by
  /// default.
  ///
  /// Measured (see [headerTop]): the message `UILabel` starts at 340.67 under a
  /// title label of 20.33 points ending at 333.33 (245.67 under 238.33 in the
  /// row alert). The labels are as tall as UIKit makes them.
  final double titleGap = 22 / 3,

  /// The space below the text when both a title and a message show, 13
  /// pixels at 3x by default.
  ///
  /// Measured (see [headerTop]): the header scroll view ends at 363 under a
  /// message label ending at 358.67, so a title and a one-line message make a
  /// 72 point header, as the recorded platters (264 points with three actions)
  /// and the action sheet popover's header hold.
  final double headerBottom = 13 / 3,

  /// The space below the text when a title or a message shows alone, 11
  /// pixels at 3x by default.
  ///
  /// Not measured: no capture holds an alert with a title or a message
  /// alone, so the 46 point header it gives under a 20.33 point label is not
  /// replayed.
  final double singleHeaderBottom = 11 / 3,

  /// The space between the platter's sides and its buttons, and below the
  /// last button, 16 by default.
  final double buttonInset = 16,

  /// The height of a button, 48 by default.
  final double buttonHeight = 48,

  /// The space between two buttons, 8 by default.
  final double buttonGap = 8,

  /// The space between a button's sides and its label, 12 by default (UIKit
  /// layout captures).
  final double buttonTextInset = 12,

  /// The space between the platter's sides and its group of text fields, 15
  /// by default (alerts passport, 27.2).
  final double fieldInset = 15,

  /// The space between the message and the first text field, 16.33 by
  /// default (alerts passport, 27.2).
  final double fieldsTop = 16.33,

  /// The space between the last text field and the buttons, 20 by default
  /// (alerts passport, 27.2).
  final double buttonsBelowFields = 20,
}) with Diagnosticable {
  /// Describes an alert's geometry; a field left out takes iOS's.
  this;

  /// iOS 27's `UIAlertController`.
  static const ios = GlassAlertMetrics();

  /// These metrics with the given fields replaced.
  GlassAlertMetrics copyWith({
    double? width,
    double? popoverWidth,
    double? cornerRadius,
    double? screenMargin,
    double? safeAreaInset,
    double? headerTop,
    double? textInset,
    double? titleGap,
    double? headerBottom,
    double? singleHeaderBottom,
    double? buttonInset,
    double? buttonHeight,
    double? buttonGap,
    double? buttonTextInset,
    double? fieldInset,
    double? fieldsTop,
    double? buttonsBelowFields,
  }) => GlassAlertMetrics(
    width: width ?? this.width,
    popoverWidth: popoverWidth ?? this.popoverWidth,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    screenMargin: screenMargin ?? this.screenMargin,
    safeAreaInset: safeAreaInset ?? this.safeAreaInset,
    headerTop: headerTop ?? this.headerTop,
    textInset: textInset ?? this.textInset,
    titleGap: titleGap ?? this.titleGap,
    headerBottom: headerBottom ?? this.headerBottom,
    singleHeaderBottom: singleHeaderBottom ?? this.singleHeaderBottom,
    buttonInset: buttonInset ?? this.buttonInset,
    buttonHeight: buttonHeight ?? this.buttonHeight,
    buttonGap: buttonGap ?? this.buttonGap,
    buttonTextInset: buttonTextInset ?? this.buttonTextInset,
    fieldInset: fieldInset ?? this.fieldInset,
    fieldsTop: fieldsTop ?? this.fieldsTop,
    buttonsBelowFields: buttonsBelowFields ?? this.buttonsBelowFields,
  );

  /// The metrics between [a] and [b] at [t]; a null end jumps to the other
  /// at the middle.
  static GlassAlertMetrics? lerp(
    GlassAlertMetrics? a,
    GlassAlertMetrics? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    double at(double Function(GlassAlertMetrics m) field) =>
        lerpDouble(field(a), field(b), t)!;
    return GlassAlertMetrics(
      width: at((m) => m.width),
      popoverWidth: at((m) => m.popoverWidth),
      cornerRadius: at((m) => m.cornerRadius),
      screenMargin: at((m) => m.screenMargin),
      safeAreaInset: at((m) => m.safeAreaInset),
      headerTop: at((m) => m.headerTop),
      textInset: at((m) => m.textInset),
      titleGap: at((m) => m.titleGap),
      headerBottom: at((m) => m.headerBottom),
      singleHeaderBottom: at((m) => m.singleHeaderBottom),
      buttonInset: at((m) => m.buttonInset),
      buttonHeight: at((m) => m.buttonHeight),
      buttonGap: at((m) => m.buttonGap),
      buttonTextInset: at((m) => m.buttonTextInset),
      fieldInset: at((m) => m.fieldInset),
      fieldsTop: at((m) => m.fieldsTop),
      buttonsBelowFields: at((m) => m.buttonsBelowFields),
    );
  }

  List<double> get _fields => [
    width,
    popoverWidth,
    cornerRadius,
    screenMargin,
    safeAreaInset,
    headerTop,
    textInset,
    titleGap,
    headerBottom,
    singleHeaderBottom,
    buttonInset,
    buttonHeight,
    buttonGap,
    buttonTextInset,
    fieldInset,
    fieldsTop,
    buttonsBelowFields,
  ];

  @override
  bool operator ==(Object other) =>
      other is GlassAlertMetrics && listEquals(other._fields, _fields);

  @override
  int get hashCode => Object.hashAll(_fields);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('width', width))
      ..add(DoubleProperty('popoverWidth', popoverWidth))
      ..add(DoubleProperty('cornerRadius', cornerRadius))
      ..add(DoubleProperty('screenMargin', screenMargin))
      ..add(DoubleProperty('safeAreaInset', safeAreaInset))
      ..add(DoubleProperty('headerTop', headerTop))
      ..add(DoubleProperty('textInset', textInset))
      ..add(DoubleProperty('titleGap', titleGap))
      ..add(DoubleProperty('headerBottom', headerBottom))
      ..add(DoubleProperty('singleHeaderBottom', singleHeaderBottom))
      ..add(DoubleProperty('buttonInset', buttonInset))
      ..add(DoubleProperty('buttonHeight', buttonHeight))
      ..add(DoubleProperty('buttonGap', buttonGap))
      ..add(DoubleProperty('buttonTextInset', buttonTextInset))
      ..add(DoubleProperty('fieldInset', fieldInset))
      ..add(DoubleProperty('fieldsTop', fieldsTop))
      ..add(DoubleProperty('buttonsBelowFields', buttonsBelowFields));
  }
}
