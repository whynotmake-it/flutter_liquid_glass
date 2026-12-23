import 'package:flutter/scheduler.dart';

/// Runs [callback] now, or after the frame while the framework builds or
/// finalizes the tree: a callback may rebuild ancestors, and a touch ended by
/// a widget's own update or dispose reports in those phases.
///
/// A callback that sets a state checks that it is still mounted.
void runAfterBuild(VoidCallback callback) {
  final binding = SchedulerBinding.instance;
  if (binding.schedulerPhase != SchedulerPhase.persistentCallbacks) {
    callback();
    return;
  }
  // After the frame: a callback may rebuild ancestors, which the build and
  // finalize phases it arrives in do not allow.
  binding.addPostFrameCallback((_) => callback());
}
