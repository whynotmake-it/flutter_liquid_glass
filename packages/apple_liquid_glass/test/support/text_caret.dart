import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The caret of the one EditableText, in global coordinates.
Rect caretRect(WidgetTester tester) {
  final state = tester.state<EditableTextState>(find.byType(EditableText));
  final editable = state.renderEditable;
  final local = editable.getLocalRectForCaret(
    state.textEditingValue.selection.extent,
  );
  return MatrixUtils.transformRect(editable.getTransformTo(null), local);
}
