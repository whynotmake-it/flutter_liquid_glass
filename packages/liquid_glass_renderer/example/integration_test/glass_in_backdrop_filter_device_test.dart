import 'package:flutter_test/flutter_test.dart';

import '../../test/src/filter_pass_origin_test.dart' as pass_origin;
import '../../test/src/glass_in_backdrop_filter_test.dart' as filtered;

import 'device_tests.dart';

void main() {
  deviceTests();
  // Each sets up its own.
  group('in a backdrop filter:', filtered.main);
  group('in a pass:', pass_origin.main);
}
