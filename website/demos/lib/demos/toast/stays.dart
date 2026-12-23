import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Upload({super.key}) extends StatelessWidget {
  // #docregion look
  void _fail(BuildContext context) => showGlassToast(
    context: context,
    duration: null,
    builder: (context, toast) => GlassToast(
      icon: Icon(
        CupertinoIcons.exclamationmark_triangle_fill,
        color: GlassColors.systemOrange.resolveFrom(context),
      ),
      title: const Text('Upload stopped'),
      subtitle: const Text('3 of 12 photos are still on this phone'),
      action: GlassButton.plain(
        onPressed: () {
          toast.dismiss();
          _finish(context);
        },
        child: const Text('Try again'),
      ),
    ),
  );
  // #enddocregion look

  void _finish(BuildContext context) => showGlassToast(
    context: context,
    duration: const Duration(seconds: 1),
    builder: (context, toast) => GlassToast(
      icon: Icon(
        CupertinoIcons.checkmark_circle_fill,
        color: GlassColors.systemGreen.resolveFrom(context),
      ),
      title: const Text('12 photos uploaded'),
    ),
  );

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: GlassButton(
      onPressed: () => _fail(context),
      child: const Text('Upload album'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Upload(),
  backdrop: Backdrop.city,
  height: 340,
  zoom: 1.5,
  brightness: Brightness.dark,
);
