import 'dart:io';

import 'package:api_listing/api_listing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'every dart sample in the dartdoc, the README and the skills compiles',
    () async {
      final report = await analyzeDocSamples(Directory.current);
      expect(report.samples, isPositive);
      if (report.failures.isNotEmpty) fail(report.failures.join('\n'));
    },
    timeout: const Timeout.factor(4),
  );
}
