import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
const _notch = Radius.circular(9);
const _corner = Radius.circular(20);

// #docregion look
Path _pass(Size size) => Path()
  ..moveTo(_corner.x, 0)
  ..lineTo(size.width - _notch.x, 0)
  ..arcToPoint(Offset(size.width, _notch.y), radius: _notch, clockwise: false)
  ..lineTo(size.width, size.height - _notch.y)
  ..arcToPoint(
    Offset(size.width - _notch.x, size.height),
    radius: _notch,
    clockwise: false,
  )
  ..lineTo(_corner.x, size.height)
  ..arcToPoint(Offset(0, size.height - _corner.y), radius: _corner)
  ..lineTo(0, _corner.y)
  ..arcToPoint(Offset(_corner.x, 0), radius: _corner)
  ..close();

Path _stub(Size size) => _pass(size).transform(
  (Matrix4.translationValues(
    size.width,
    0,
    0,
  )..scaleByDouble(-1, 1, 1, 1)).storage,
);
// #enddocregion look

class const BoardingPass({super.key}) extends StatefulWidget {
  @override
  State<BoardingPass> createState() => _BoardingPassState();
}

class _BoardingPassState() extends State<BoardingPass> {
  static const _tint = Color(0x99FF5533);
  final _torn = MotionValue<double>(0);
  late final _shift = MotionSelection(
    () => Offset(16 * _torn.value, 10 * _torn.value),
  );
  late final _tilt = MotionSelection(() => 0.13 * _torn.value);

  void _tear() => withSpring(
    Spring.bouncy,
    () => _torn.target = _torn.target == 0 ? 1 : 0,
  );

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: const TextStyle(color: Color(0xFFFFFFFF)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GlassSurface(
          outline: GlassPathBorder(_pass),
          glass: Glass.clear(tint: _tint),
          child: SizedBox(width: 226, height: 116, child: _Route()),
        ),
        GestureDetector(
          onTap: _tear,
          child: MotionTransition(
            offset: _shift,
            rotation: _tilt,
            alignment: Alignment.topLeft,
            child: const GlassSurface(
              outline: GlassPathBorder(_stub),
              glass: Glass.clear(tint: _tint),
              child: SizedBox(
                width: 92,
                height: 116,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 10,
                  children: [_Field('Seat', '14A'), _Field('Gate', 'B7')],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class const _Route() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 22, vertical: 16),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('LIS', style: _code),
            Icon(CupertinoIcons.airplane, color: Color(0xFFFFFFFF)),
            Text('OSL', style: _code),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [_Field('Departs', '09:40'), _Field('Arrives', '14:55')],
        ),
      ],
    ),
  );

  static const _code = TextStyle(fontSize: 30, fontWeight: FontWeight.w700);
}

class const _Field(final String name, final String value)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(name, style: const TextStyle(fontSize: 11)),
      Text(
        value,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: BoardingPass(),
  backdrop: Backdrop.coast,
  height: 340,
  zoom: 1.8,
  narrowest: 380,
);
