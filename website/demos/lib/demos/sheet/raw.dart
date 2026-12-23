import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TicketPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showPresentation(context, _ticketRoute()),
      child: const Text('Your ticket'),
    ),
  );
}

// #docregion look
PresentationRoute<void> _ticketRoute() => PresentationRoute(
  presentation: Presentation<void, SheetMotion>(
    motion: (environment) => SheetMotion.presented(clock: environment.clock),
    dim: (motion) => motion.isLaidOut ? motion.dimOpacity * motion.dimming : 0,
    builder: (context, motion) {
      final handle = PresentationHandle.of(context);
      return RawGlassSheet(
        motion: motion,
        detents: const [GlassSheetDetent.height(300), GlassSheetDetent.medium],
        canDismiss: () => handle.canDismiss(DismissTrigger.interaction),
        onDismiss: () => handle.dismiss(DismissTrigger.interaction),
        dismissing: handle.dismissing,
        backgroundBuilder: (context, details) => const CustomPaint(
          painter: _Paper(Color(0xFFF6E7C8)),
        ),
        builder: (context) => const Ticket(),
      );
    },
  ),
);
// #enddocregion look

class const _Paper(final Color color) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const tooth = 14.0;
    final paper = Path()..moveTo(0, size.height);
    for (var x = 0.0; x < size.width; x += tooth) {
      paper
        ..lineTo(x, tooth / 2)
        ..lineTo(x + tooth / 2, 0);
    }
    paper
      ..lineTo(size.width, tooth / 2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(paper, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Paper oldDelegate) => color != oldDelegate.color;
}

class const Ticket({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(28),
    child: DefaultTextStyle(
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        height: 1.5,
        color: Color(0xFF3A2A12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Admit one',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 10),
          Text('The Tin Whistlers'),
          Text('Friday 20:00, Row F, Seat 11'),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TicketPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.city,
  height: 520,
);
