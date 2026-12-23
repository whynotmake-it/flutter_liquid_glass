import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion/presentation.dart'
    show PresentationContext;
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
/// A trip over its photo: two glass buttons, a menu and a card.
class const TripScreen({super.key}) extends StatefulWidget {
  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState() extends State<TripScreen> {
  var _offline = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [_Back(), _More()],
        ),
        const Spacer(),
        GlassSurface(
          shape: const LiquidRoundedSuperellipse(radius: 30),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GlassDefaultTextStyle(
                  role: GlassTextRole.title2,
                  style: TextStyle(fontWeight: FontWeight.w700),
                  child: Text('Mallorca in May'),
                ),
                const GlassDefaultTextStyle(
                  role: GlassTextRole.subheadline,
                  style: TextStyle(color: GlassColors.secondaryLabel),
                  child: Text('Four days, two ferries'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: GlassDefaultTextStyle(
                        role: GlassTextRole.body,
                        child: Text('Maps offline'),
                      ),
                    ),
                    GlassSwitch(
                      value: _offline,
                      semanticLabel: 'Maps offline',
                      onChanged: (on) => setState(() => _offline = on),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    GlassButton.prominent(
                      onPressed: () {},
                      child: const Text('Book'),
                    ),
                    GlassButton.gray(
                      onPressed: () {},
                      child: const Text('Route'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class const _Back() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () {},
    semanticLabel: 'Back',
    child: const Icon(CupertinoIcons.chevron_back),
  );
}

class const _More() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      GlassMenuItem(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Packing list',
        icon: const Icon(CupertinoIcons.bag),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Cancel trip',
        icon: const Icon(CupertinoIcons.trash),
        destructive: true,
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      semanticLabel: 'More',
      child: const Icon(CupertinoIcons.ellipsis),
    ),
  );
}
// #enddocregion

/// The size a [TripScreen] lays out at in this area's demos.
const tripSize = Size(380, 440);

/// Two screens side by side over their photo, each in a navigator of its own
/// so its menus stay on its side, with what it shows written over it.
class const SideBySide({
  required final (String, Widget) left,
  required final (String, Widget) right,
  final Photo photo = Photo.coast,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, (name, screen)) in [left, right].indexed) ...[
        if (index > 0) const SizedBox(width: 2),
        Expanded(
          child: _Half(
            child: Navigator(
              onGenerateRoute: (settings) => GlassPageRoute<void>(
                settings: settings,
                builder: (context) => Stack(
                  fit: StackFit.expand,
                  children: [
                    Image(image: photo.image, fit: BoxFit.cover),
                    FittedBox(
                      child: SizedBox.fromSize(size: tripSize, child: screen),
                    ),
                    Align(
                      alignment: const Alignment(0, -0.86),
                      child: _Name(name),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class const _Half({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => MediaQuery(
      data: MediaQuery.of(context).copyWith(size: constraints.biggest),
      child: PresentationContext(child: ClipRect(child: child)),
    ),
  );
}

class const _Name(final String name) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const ShapeDecoration(
      color: Color(0xB3000000),
      shape: StadiumBorder(),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Text(
        name,
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
