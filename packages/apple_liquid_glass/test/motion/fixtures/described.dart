import 'package:flutter/foundation.dart';

/// The properties [object] shows at the info level, each as it prints.
List<String> described(Diagnosticable object) => [
  for (final property in object.toDiagnosticsNode().getProperties())
    if (!property.isFiltered(DiagnosticLevel.info)) property.toString(),
];
