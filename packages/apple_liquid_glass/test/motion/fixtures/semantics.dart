import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The labels of the view's semantics tree, empty ones left out: in the
/// tree's order, or with [traversalOrder] in the order a screen reader
/// visits them. It fails without a semantics tree (`ensureSemantics`).
List<String> semanticLabels(
  WidgetTester tester, {
  bool traversalOrder = false,
}) {
  final root =
      tester.binding.renderViews.first.owner?.semanticsOwner?.rootSemanticsNode;
  if (root == null) {
    throw StateError('No semantics tree: call tester.ensureSemantics().');
  }
  final labels = <String>[];
  bool visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    if (traversalOrder) {
      node
          .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
          .forEach(visit);
    } else {
      node.visitChildren(visit);
    }
    return true;
  }

  visit(root);
  return labels;
}
