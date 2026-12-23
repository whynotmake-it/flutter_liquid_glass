import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoPrint({super.key}) extends StatefulWidget {
  @override
  State<PhotoPrint> createState() => _PhotoPrintState();
}

class _PhotoPrintState() extends State<PhotoPrint> {
  // #docregion look
  final _margin = MotionValue(const EdgeInsets.fromLTRB(12, 12, 12, 40));
  final _corner = MotionValue(BorderRadius.circular(3));
  final _paper = MotionValue(const Color(0xFFFFFFFF));
  var _framed = true;

  void _toggle() {
    _framed = !_framed;
    withSpring(const Spring(duration: 0.6, bounce: 0.35), () {
      _margin.target = _framed
          ? const EdgeInsets.fromLTRB(12, 12, 12, 40)
          : EdgeInsets.zero;
      _corner.target = BorderRadius.circular(_framed ? 3 : 44);
      _paper.target = _framed
          ? const Color(0xFFFFFFFF)
          : const Color(0x00FFFFFF);
    });
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _toggle,
    child: SizedBox(
      width: 200,
      height: 230,
      child: MotionDriven(
        template: () => DecoratedBox(
          decoration: BoxDecoration(
            color: _paper.value,
            borderRadius: _corner.value,
          ),
          child: Padding(
            padding: _margin.value.clamp(
              EdgeInsets.zero,
              EdgeInsetsGeometry.infinity,
            ),
            child: ClipRRect(borderRadius: _corner.value),
          ),
        ),
        child: Image(image: Photo.dunes.image, fit: BoxFit.cover),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: PhotoPrint(),
  backdrop: Backdrop.color(Color(0xFFCBD9D4), dark: Color(0xFF223B34)),
  height: 400,
  zoom: 1.45,
);
