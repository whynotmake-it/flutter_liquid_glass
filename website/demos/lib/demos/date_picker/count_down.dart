import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ProofingTimer({super.key}) extends StatefulWidget {
  @override
  State<ProofingTimer> createState() => _ProofingTimerState();
}

class _ProofingTimerState() extends State<ProofingTimer> {
  var _proofs = const Duration(hours: 1, minutes: 30);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassCountDownPicker(
    value: _proofs,
    onChanged: (proofs) => setState(() => _proofs = proofs),
    minuteInterval: 5,
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: ProofingTimer(),
  height: 380,
  zoom: 1.5,
  padding: EdgeInsets.zero,
);
