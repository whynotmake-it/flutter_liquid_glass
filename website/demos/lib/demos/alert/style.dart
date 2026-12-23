import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LeaveQueue({super.key}) extends StatelessWidget {
  // #docregion look
  static const _coral = Color(0xFFE5533D);

  void _ask(BuildContext context) => showGlassAlert(
    context: context,
    title: const Text('Leave the queue?'),
    message: const Text('You are fourth in line.'),
    style: const GlassAlertStyle(
      titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
      actionColor: _coral,
      defaultActionColor: Color(0xFFFFFFFF),
      defaultActionFillColor: _coral,
      metrics: GlassAlertMetrics(cornerRadius: 22, buttonHeight: 44),
    ),
    actions: const [
      GlassAlertAction.cancel(child: Text('Leave')),
      GlassAlertAction(isDefaultAction: true, child: Text('Stay')),
    ],
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => _ask(context),
    child: const Text('Queue'),
  );
}
// #enddocregion

const demo = Demo(
  child: LeaveQueue(),
  backdrop: Backdrop.dunes,
  height: 420,
  zoom: 1.5,
);
