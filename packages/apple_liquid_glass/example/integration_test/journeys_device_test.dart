// The gallery's journeys (test/support/journeys.dart) on a device's own
// engine, on liquid glass: the flows the Pixel and iPhone runs follow.
//
// flutter test integration_test/journeys_device_test.dart -d <device>
//   --enable-impeller --enable-flutter-gpu
import 'package:integration_test/integration_test.dart';

import '../test/support/journeys.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  journeysTests(onDevice: true);
}
