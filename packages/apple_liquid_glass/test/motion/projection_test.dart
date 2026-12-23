import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lands the velocity times the rate ahead', () {
    const sheet = Projection(lookahead: 0.143);
    expect(sheet.landing(100, 1000), 100 + 1000 * 0.143);
    expect(
      Projection.normal.landing(0, -10),
      -10 * ScrollDeceleration.normal.projectionTime,
    );
  });

  test("fast is UIKit's fast deceleration, 0.99 / (1 - 0.99) / 1000, kept as "
      'the literal the quotient in doubles falls short of', () {
    expect(Projection.fast.lookahead, 0.099);
    expect(0.99 / (1000 * (1 - 0.99)), lessThan(0.099));
    expect(
      Projection.fast.lookahead,
      moreOrLessEquals(0.99 / (1000 * (1 - 0.99)), epsilon: 1e-15),
    );
  });

  test('a release slower than minSpeed lands where it is', () {
    final p = Projection.fast.copyWith(minSpeed: 250);
    expect(p.landing(100, 249.999), 100);
    expect(p.landing(100, -249.999), 100);
    expect(p.landing(100, 250), 100 + 250 * 0.099);
    expect(p.landing(100, -250), 100 - 250 * 0.099);
  });

  test('from stepVelocity a release that would settle on the stop nearest '
      'it goes one stop on, from that stop or past it that way', () {
    const p = Projection(lookahead: 0.01);
    const stops = <double>[0, 100, 200];
    int pick(double at, double velocity) =>
        p.stopIndexFor(at, velocity, stops, stepVelocity: 1000);
    expect(pick(100, 999.999), 1, reason: 'under the step speed');
    expect(pick(100, 1000), 2, reason: 'on a stop, up');
    expect(pick(100, -1000), 0, reason: 'on a stop, down');
    expect(pick(105, 1000), 2, reason: 'past the stop, moving on');
    expect(pick(95, 1000), 1, reason: 'short of the stop, moving to it');
    expect(pick(200, 5000), 2, reason: 'no stop beyond the last');
    expect(pick(50, 1000), 1, reason: 'a tie takes the lower stop first');
    expect(pick(50, -1000), 0, reason: 'from the lower stop of a tie');
  });

  test('a projected travel shorter than minDistance is dropped', () {
    const p = Projection(lookahead: 0.1, minDistance: 10);
    expect(p.landing(5, 50), 5);
    expect(p.landing(5, 100), 15);
  });

  test('settles on the stop nearest the landing, the lower one on a tie', () {
    const p = Projection(lookahead: 0.1);
    expect(p.stopIndexFor(0, 400, [0, 30, 60]), 1);
    expect(p.stopIndexFor(0, 150, [0, 30]), 0);
  });

  test('a release with no stop to settle on is an argument error', () {
    expect(
      () => Projection.fast.stopIndexFor(0, 400, const []),
      throwsArgumentError,
    );
  });

  test('takes the first exit, in order, its landing passes or it flicks '
      'toward; none otherwise', () {
    const p = Projection(lookahead: 0.1);
    const dismiss = ProjectionExit(threshold: 200, flickVelocity: 1000);
    const back = ProjectionExit(
      threshold: -50,
      direction: ProjectionDirection.backward,
    );
    const further = ProjectionExit(threshold: 100);
    expect(p.exitFor(150, 600, [dismiss]), dismiss);
    expect(p.exitFor(10, 1001, [dismiss]), dismiss);
    expect(p.exitFor(10, 900, [dismiss]), isNull);
    expect(p.exitFor(0, -600, [dismiss, back]), back);
    expect(p.exitFor(150, 600, [further, dismiss]), further);
    expect(p.exitFor(150, 600, const []), isNull);
  });
}
