import 'trace.dart';

/// A recorder of the controls passport: where its recordings live and where
/// it centers every control in the window.
enum ControlsCapture(
  /// The folder of its recordings.
  final String dir,

  /// The window-space center x of every control it recorded, in points.
  final double controlX,
) {
  /// The iOS 27 simulator.
  simulator('test/fixtures/ios27/controls', 220),

  /// The iPhone 16 Pro.
  device('test/fixtures/ios27-device/controls', 201);

  /// Loads its recording [file].
  Trace load(String file) => Trace.load('$dir/$file');
}
