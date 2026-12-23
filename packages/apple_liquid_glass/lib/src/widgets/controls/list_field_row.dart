part of 'list.dart';

/// A row of an inset grouped list that holds a text field, as a settings
/// form lays one out.
///
/// UIKit: none, a cell an app builds around a `UITextField`. SwiftUI: a
/// `TextField` in a `Form`. Flutter: `CupertinoTextFormFieldRow`.
///
/// ```dart
/// GlassListSection(
///   children: [
///     GlassTextFieldRow(
///       field: GlassTextField(controller: name, placeholder: 'Name'),
///     ),
///     GlassTextFieldRow(
///       field: GlassTextField(
///         controller: email,
///         placeholder: 'Email',
///         keyboardType: TextInputType.emailAddress,
///       ),
///     ),
///   ],
/// )
/// ```
///
/// [field], usually a `GlassTextField` with no border, its default, fills the
/// row's text area: 20 points in from the card's edges, 15 points under the
/// row's top in a row 52 points tall, as SwiftUI's form lays out a text field
/// with no label (the field 22 points tall, its text and placeholder 17 points,
/// the placeholder in UIKit's placeholder color, no clear button and no border,
/// also while editing). A [leading] symbol takes the row's leading slot as on a
/// [GlassListRow]. A style's [GlassListStyle.minRowHeight] and
/// [GlassListStyle.contentPadding], on the row or its section, win over these.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the row and the field's place
/// and look (text field passport, "A field in a settings form row"). A SwiftUI
/// form row is 52 points tall where a UIKit list cell, a [GlassListRow], is 53.
/// What a tap on the row outside the field does is not measured; here it does
/// nothing.
///
/// See also:
///
///  * `GlassTextField`, the field it usually holds.
///  * [GlassListRow], a row of text and accessories.
///  * [GlassListSection], the card it stands on.
class const GlassTextFieldRow({
  /// The text field, usually a `GlassTextField`.
  required final Widget field,

  /// A symbol before the field.
  final Widget? leading,

  /// Whether the row draws its separator, or null for its section's rule.
  final bool? showsSeparator,

  /// The row's look over its section's.
  final GlassListStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Puts [field] in a list row.
  this;

  /// The height of a form row holding a text field.
  static const double _rowHeight = 52;

  /// The space above and below the field.
  static const double _fieldPadding = 15;

  @override
  Widget build(BuildContext context) {
    final place = _RowPlace.maybeOf(context);
    final section = place?.look ?? _sectionLook(context, null);
    final look = style?.merge(section) ?? section;
    final inset = place?.layout.contentInset ?? GlassListSection._contentInset;
    return GlassListRow(
      leading: leading,
      showsSeparator: showsSeparator,
      style: look.copyWith(
        minRowHeight: look.minRowHeight ?? _rowHeight,
        contentPadding:
            look.contentPadding ??
            EdgeInsets.symmetric(horizontal: inset, vertical: _fieldPadding),
      ),
      child: field,
    );
  }
}
