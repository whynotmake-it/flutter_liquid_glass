import 'support/journeys.dart';

// The gallery's journeys on the host; integration_test/journeys_device_test
// takes them to a device's engine.
void main() => journeysTests(onDevice: false);
