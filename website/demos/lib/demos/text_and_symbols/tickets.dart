import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TicketTotal({super.key}) extends StatefulWidget {
  @override
  State<TicketTotal> createState() => _TicketTotalState();
}

class _TicketTotalState() extends State<TicketTotal> {
  var _tickets = 2;

  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // #docregion look
        MotionNumericText(
          '\$${(_tickets * 48.5).toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 68,
            fontWeight: FontWeight.w700,
            letterSpacing: -2,
            color: resolved(GlassColors.label),
          ),
        ),
        // #enddocregion look
        const SizedBox(height: 26),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            MotionNumericText(
              '$_tickets tickets',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: resolved(GlassColors.secondaryLabel),
              ),
            ),
            GlassStepper(
              value: _tickets.toDouble(),
              min: 1,
              max: 24,
              onChanged: (tickets) =>
                  setState(() => _tickets = tickets.round()),
              semanticLabel: 'Tickets',
            ),
          ],
        ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: TicketTotal()),
  height: 420,
  zoom: 1.8,
);
