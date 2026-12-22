import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A message of a conversation, at the side of who wrote it.
class const MessageBubble({
  required final String text,
  required final bool mine,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: mine
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: GlassDynamicColor.resolve(
              mine ? GlassColors.systemBlue : GlassColors.systemGray5,
              context,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 17,
                color: mine
                    ? const Color(0xFFFFFFFF)
                    : GlassDynamicColor.resolve(GlassColors.label, context),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
