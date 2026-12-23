import 'package:meta/meta.dart';

/// A form a column takes as a hand drags its edge: a width of its own, such
/// as a hidden column's 0 or a rail of icons, or any width between [min]
/// and [max].
///
/// See also:
///
///  * [ColumnFold], which folds a column through its forms.
@immutable
final class const ColumnForm({
  /// The width the column takes when a hand folds it into this form.
  required final double width,
  double? min,
  double? max,
}) {
  /// Creates a form [width] wide that a drag moves between [min] and [max];
  /// without them the form keeps its width.
  this : min = min ?? width, max = max ?? width;

  /// The narrowest a drag makes the form.
  final double min;

  /// The widest a drag makes the form.
  final double max;

  /// The form's [width] within its limits.
  double get entry => width.clamp(min, max);

  @override
  bool operator ==(Object other) =>
      other is ColumnForm &&
      other.width == width &&
      other.min == min &&
      other.max == max;

  @override
  int get hashCode => Object.hash(width, min, max);

  @override
  String toString() =>
      min == max ? 'ColumnForm($width)' : 'ColumnForm($width, $min - $max)';
}

/// A hand dragging the edge of a column through its [forms], narrowest
/// first, as a sidebar folds into a rail of its icons: the column follows the
/// hand within its form, sticks at the form's limit while the hand goes on,
/// and [distance] past it folds into the next form, from where the same drag
/// goes on.
///
/// A fold puts the column at the new form's [ColumnForm.width], so a column
/// that folds and unfolds in one drag comes back at the width it had, not at
/// the limit it stuck at.
///
/// See also:
///
///  * [ColumnForm], one of the forms it folds through.
///  * `TabSidebarMotion`, which moves a side as it folds.
final class ColumnFold(
  /// The column's forms, narrowest first.
  final List<ColumnForm> forms, {
  required var int _form,
  required var double _width,
  double position = 0,

  /// How far past a form's limit the hand folds the column.
  final double distance = defaultDistance,
}) {
  /// Starts a drag of a column in the form at [form], [width] wide, the hand
  /// at [position] along the drag's axis.
  this
    : assert(forms.isNotEmpty, 'a column has a form'),
      assert(_form >= 0 && _form < forms.length, 'one of the forms'),
      _anchor = position,
      _anchorWidth = _width;

  /// How far past a form's limit a hand goes before the column folds,
  /// the package's own: UIKit's is not measured.
  static const double defaultDistance = 50;

  double _anchor;
  double _anchorWidth;

  /// The form the column is in.
  int get form => _form;

  /// The column's width.
  double get width => _width;

  /// Moves the hand to [position]; true when the column folded into
  /// another form.
  bool update(double position) {
    final shape = forms[_form];
    final asked = _anchorWidth + position - _anchor;
    if (asked < shape.min) {
      if (_form > 0 && shape.min - asked >= distance) {
        _fold(_form - 1, position);
        return true;
      }
      _width = shape.min;
    } else if (asked > shape.max) {
      if (_form < forms.length - 1 && asked - shape.max >= distance) {
        _fold(_form + 1, position);
        return true;
      }
      _width = shape.max;
    } else {
      _width = asked;
    }
    return false;
  }

  void _fold(int form, double position) {
    _form = form;
    _width = forms[form].entry;
    _anchor = position;
    _anchorWidth = _width;
  }

  /// Where a step of [by] points from the keyboard or a screen reader takes a
  /// column in the form at [form], [width] wide: within the form while it has
  /// room, into the narrower form from its minimum, into the wider one from its
  /// maximum.
  ///
  /// Returns the form and the width.
  static ColumnFoldStep step(
    List<ColumnForm> forms, {
    required int form,
    required double width,
    required double by,
  }) {
    final shape = forms[form];
    if (by < 0 && width <= shape.min && form > 0) {
      return ColumnFoldStep(form: form - 1, width: forms[form - 1].entry);
    }
    if (by > 0 && width >= shape.max && form < forms.length - 1) {
      return ColumnFoldStep(form: form + 1, width: forms[form + 1].entry);
    }
    return ColumnFoldStep(
      form: form,
      width: (width + by).clamp(shape.min, shape.max),
    );
  }
}

/// Where a step of [ColumnFold.step] takes a column: the index of its form
/// and its width.
@immutable
final class const ColumnFoldStep({
  /// The index of the column's form among the forms of the step.
  required final int form,

  /// The column's width.
  required final double width,
}) {
  /// Creates a step's result.
  this;

  @override
  bool operator ==(Object other) =>
      other is ColumnFoldStep && other.form == form && other.width == width;

  @override
  int get hashCode => Object.hash(form, width);

  @override
  String toString() => 'ColumnFoldStep($form, $width)';
}
