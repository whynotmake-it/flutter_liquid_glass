import 'package:apple_liquid_glass_example/looks/drop_stepper.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Bouquet({super.key}) extends StatefulWidget {
  @override
  State<Bouquet> createState() => _BouquetState();
}

class _BouquetState() extends State<Bouquet> {
  var _stems = 7.0;

  @override
  // #docregion look
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: DropStepper(
      value: _stems,
      max: 25,
      semanticLabel: 'Stems in the bouquet',
      onChanged: (stems) => setState(() => _stems = stems),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Bouquet(),
  backdrop: Backdrop.bloom,
  height: 300,
  zoom: 3,
  padding: EdgeInsets.all(8),
);
