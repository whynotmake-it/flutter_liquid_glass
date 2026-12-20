import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/presentation/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Panel() extends Motion with Presented {
  final List<double> opened = [];
  int leaves = 0;

  @override
  PresenceStatus get presence => PresenceStatus.shown;

  @override
  void open(double t) => opened.add(t);

  @override
  bool leave(double t) {
    leaves++;
    return true;
  }
}

final class _Log() {
  final List<_Panel> motions = [];
  final List<DismissTrigger> vetoes = [];
}

PresentationSession _session(_Log log, {MotionSource? source}) {
  final presentation = Presentation<String, _Panel>(
    motion: (_) {
      final motion = _Panel();
      log.motions.add(motion);
      return motion;
    },
    builder: (context, _) => const SizedBox(),
    source: source,
    dismiss: DismissPolicy.allButOutside,
    modal: (_) => false,
    dismissResult: 'cancel',
    onVeto: log.vetoes.add,
  );
  return PresentationSession(
    presentation: () => presentation,
    dismiss: (_) {},
  );
}

PresentationEnvironment _environment(double time) => PresentationEnvironment(
  clock: MotionClock.instance,
  time: time,
  bounds: Size.zero,
  traits: const MotionTraits(),
);

void main() {
  test('the commit makes and opens the motion, leases the source and reads '
      'the modality', () {
    final log = _Log();
    final source = MotionSource();
    final session = _session(log, source: source);
    expect(session.motion, isNull);
    expect(session.modal.value, isTrue);
    session.commit(_environment(3));
    expect(session.motion, same(log.motions.single));
    expect(log.motions.single.opened, [3]);
    expect(source.isHidden, isTrue);
    expect(session.modal.value, isFalse);
    expect(session.isDismissing, isFalse);
    session.dispose();
  });

  test('a refused trigger calls onVeto; an allowed one does not', () {
    final log = _Log();
    final session = _session(log);
    session.commit(_environment(0));
    expect(session.admits(DismissTrigger.outsideTap), isFalse);
    expect(session.admits(DismissTrigger.escape), isTrue);
    expect(log.vetoes, [DismissTrigger.outsideTap]);
    session.dispose();
  });

  test("a leave keeps the presentation's mapped result and starts the "
      "motion's leave", () {
    final log = _Log();
    final session = _session(log);
    session.commit(_environment(0));
    expect(session.resultOf('ok'), 'ok');
    expect(
      session.leave(session.resultOf(null)),
      isTrue,
    );
    expect(session.isDismissing, isTrue);
    expect(session.dismissing.value, isTrue);
    expect(session.result, 'cancel');
    expect(log.motions.single.leaves, 1);
    session.dispose();
  });

  test('the end runs once: the source is released, the result kept for the '
      'shell to tell, and only the first call ends it', () {
    final log = _Log();
    final source = MotionSource();
    final session = _session(log, source: source);
    session.commit(_environment(0));
    session.leave('done');
    expect(session.end(), isTrue);
    expect(session.end(), isFalse);
    expect(source.isHidden, isFalse);
    expect(session.motion, isNull);
    expect(session.result, 'done');
    session.dispose();
  });

  test('a reopen brings a leaving presentation back without its result', () {
    final log = _Log();
    final session = _session(log);
    session.commit(_environment(0));
    session.leave('gone');
    session.reopen();
    expect(session.isDismissing, isFalse);
    expect(session.dismissing.value, isFalse);
    expect(session.result, isNull);
    expect(log.motions.single.opened, hasLength(2));
    session.dispose();
  });

  testWidgets('a leave while the frame builds is read at once and made '
      'inert in the next publish phase', (tester) async {
    final log = _Log();
    final session = _session(log);
    session.commit(_environment(0));
    bool? isDismissingInBuild;
    bool? dismissingInBuild;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          session.leave(null);
          isDismissingInBuild = session.isDismissing;
          dismissingInBuild = session.dismissing.value;
          return const SizedBox();
        },
      ),
    );
    expect(isDismissingInBuild, isTrue);
    expect(dismissingInBuild, isFalse);
    await tester.pump();
    expect(session.dismissing.value, isTrue);
    session.dispose();
  });
}
