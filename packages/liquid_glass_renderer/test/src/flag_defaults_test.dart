import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/rendering/running_under_flutter_test.dart';

void main() {
  test('glass reads its backdrop directly by default under flutter test', () {
    expect(runningUnderFlutterTest, isTrue);
    expect(debugLiquidGlassReadsCopies, isFalse);
  });
}
