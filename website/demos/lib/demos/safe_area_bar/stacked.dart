import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BasketPage({super.key}) extends StatelessWidget {
  static const _basket = [
    ('Heirloom tomatoes', '4.20'),
    ('Sourdough, half', '3.10'),
    ('Goat cheese', '6.80'),
    ('Basil, a pot', '2.40'),
    ('Olive oil', '11.50'),
    ('Peaches, 1 kg', '3.90'),
    ('Eggs, 10', '3.60'),
    ('Sea salt', '2.10'),
    ('Red onions', '1.40'),
    ('Oat milk', '1.90'),
    ('Dark chocolate', '2.80'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Basket')),
    // #docregion look
    child: GlassSafeAreaBar(
      edge: AxisDirection.down,
      bar: const _Checkout(total: '43.70'),
      child: GlassSafeAreaBar(
        edge: AxisDirection.down,
        bar: const _Delivery('Tomorrow, 9 to 11'),
        child: GlassContentScroll(
          child: ListView(
            children: [
              for (final (name, price) in _basket)
                GlassListRow(title: Text(name), detail: Text(price)),
            ],
          ),
        ),
      ),
    ),
    // #enddocregion look
  );
}

class const _Checkout({required final String total}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 6, 16, 8),
    child: Row(
      children: [
        Expanded(
          child: GlassDefaultTextStyle(
            role: GlassTextRole.title3,
            child: Text('Total $total'),
          ),
        ),
        GlassButton.prominent(onPressed: () {}, child: const Text('Pay')),
      ],
    ),
  );
}

class const _Delivery(final String when) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: GlassSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          children: [
            const Expanded(child: Text('Delivery')),
            Text(when),
          ],
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: BasketPage(), frame: DemoFrame.phone, height: 585);
