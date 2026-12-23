import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BookingCode({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTextField(
    labelText: 'Booking code',
    placeholder: 'ABC-123',
    textCapitalization: TextCapitalization.characters,
    autocorrect: false,
    enableSuggestions: false,
    inputFormatters: const [BookingCodeFormatter()],
    style: GlassTextField.styleFrom(
      borderStyle: GlassTextFieldBorderStyle.roundedRect,
    ),
  );
}

// #docregion look
/// Capitals in two groups of three: `kx492b` turns into `KX4-92B`.
class const BookingCodeFormatter() extends TextInputFormatter {
  static final _others = RegExp('[^A-Z0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String format(String text) {
      final code = text.toUpperCase().replaceAll(_others, '');
      if (code.length <= 3) return code;
      return '${code.substring(0, 3)}-${code.substring(3).characters.take(3)}';
    }

    final cursor = newValue.selection.extentOffset.clamp(
      0,
      newValue.text.length,
    );
    final before = format(newValue.text.substring(0, cursor));
    return TextEditingValue(
      text: format(newValue.text),
      selection: TextSelection.collapsed(offset: before.length),
    );
  }
}
// #enddocregion look
// #enddocregion

const demo = Demo(child: BookingCode(), height: 280, zoom: 2.4);
