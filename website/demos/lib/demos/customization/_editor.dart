import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

enum PhotoLook(final String title, final ColorFilter filter) {
  original('Original', ColorFilter.mode(Color(0x00000000), BlendMode.dst)),
  warm(
    'Warm',
    ColorFilter.matrix([
      1.18, 0.08, 0.00, 0, 12, //
      0.03, 1.00, 0.00, 0, 2, //
      0.00, 0.02, 0.62, 0, 0, //
      0, 0, 0, 1, 0,
    ]),
  ),
  mono(
    'Mono',
    ColorFilter.matrix([
      0.33, 0.62, 0.05, 0, 0, //
      0.33, 0.62, 0.05, 0, 0, //
      0.33, 0.62, 0.05, 0, 0, //
      0, 0, 0, 1, 0,
    ]),
  );

  static const photo = Photo.coast;
}

class const FilteredPhoto(final PhotoLook look, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: look.filter,
    child: SizedBox.expand(
      child: Image(image: PhotoLook.photo.image, fit: BoxFit.cover),
    ),
  );
}

/// A photo in the look its control picks, over that control.
class const PhotoEditor({
  required final Widget Function(
    PhotoLook look,
    ValueChanged<PhotoLook> onChanged,
  )
  control,
  super.key,
}) extends StatefulWidget {
  @override
  State<PhotoEditor> createState() => _PhotoEditorState();
}

class _PhotoEditorState() extends State<PhotoEditor> {
  var _look = PhotoLook.original;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        SizedBox(
          height: 130,
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: FilteredPhoto(_look, key: ValueKey(_look)),
            ),
          ),
        ),
        SizedBox(
          height: 72,
          child: Center(
            child: widget.control(
              _look,
              (look) => setState(() => _look = look),
            ),
          ),
        ),
      ],
    ),
  );
}
