import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/wilting_alert.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const HolidayCheck({super.key}) extends StatelessWidget {
  static final _style = GlassAlertStyle(
    builder: (context, details) => WiltingAlert(details: details),
  );

  void _ask(BuildContext context) => unawaited(
    showGlassAlert(
      context: context,
      style: _style,
      title: const Text('Leave the basil dry?'),
      message: const Text(
        'It lasts four days without water. You are away for 12.',
      ),
      actions: [
        const GlassAlertAction.destructive(child: Text('Leave it')),
        const GlassAlertAction(isDefaultAction: true, child: Text('Ask Ida')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => GlassButton.prominent(
    onPressed: () => _ask(context),
    child: const Text('Start the holiday'),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, 0.94), child: HolidayCheck()),
  backdrop: Backdrop.coast,
  height: 640,
  zoom: 1.4,
);
