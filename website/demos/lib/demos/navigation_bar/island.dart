import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CookingPage({super.key}) extends StatefulWidget {
  @override
  State<CookingPage> createState() => _CookingPageState();
}

class _CookingPageState() extends State<CookingPage> {
  static const _steps = [
    'Salt the water until it tastes of the sea.',
    'Toast the pepper in a dry pan.',
    'Cook the pasta a minute less than the packet says.',
    'Keep a cup of the water. You always need it.',
  ];

  var _docked = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: const Text('Cacio e pepe'),
      trailing: [
        if (_docked)
          GlassBarButton(
            key: const ValueKey(#timer),
            label: const Text('8:40'),
            semanticLabel: 'Pasta timer, 8 minutes 40',
            onPressed: () => setState(() => _docked = false),
          ),
      ],
    ),
    child: Builder(
      builder: (context) => Stack(
        fit: StackFit.expand,
        children: [
          const Steps(_steps),
          if (!_docked)
            Align(
              alignment: const Alignment(0, 0.8),
              child: GlassIsland(
                id: #timer,
                namespace: GlassNavigationBar.maybeNamespaceOf(context),
                shape: const LiquidRoundedSuperellipse(radius: 34),
                child: TimerCard(onDock: () => setState(() => _docked = true)),
              ),
            ),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class const TimerCard({required final VoidCallback onDock, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onDock,
    child: const SizedBox(
      width: 300,
      height: 130,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Pasta'),
          Text(
            '8:40',
            style: TextStyle(fontSize: 52, fontWeight: FontWeight.w300),
          ),
        ],
      ),
    ),
  );
}

class const Steps(final List<String> steps, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassContentScroll(
    child: ListView(
      children: [
        Image(image: Photo.dunes.image, height: 250, fit: BoxFit.cover),
        for (final step in steps) GlassListRow(title: Text(step)),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: CookingPage(), frame: DemoFrame.phone, height: 640);
