import 'package:apple_liquid_glass_example/looks/ink_field.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 2.1,
  fade: 0.4,
  steps: [
    Tap(0.5, find.byType(InkField).at(0)),
    const Type(1, 1.8, 'Wren Hale'),
    Tap(2.4, find.byType(InkField).at(1)),
    const Type(3, 4.2, 'Sweet peas, leeks'),
  ],
);
